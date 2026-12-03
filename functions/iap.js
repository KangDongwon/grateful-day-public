const { onCall, onRequest, HttpsError } = require("firebase-functions/v2/https");
const { onMessagePublished } = require("firebase-functions/v2/pubsub");
const { defineSecret } = require("firebase-functions/params");
const jwt = require("jsonwebtoken");
const {
  Environment: AppStoreEnvironment,
  SignedDataVerifier,
  VerificationException,
} = require("@apple/app-store-server-library");

const {
  admin,
  db,
  logger,
  appCollections,
  calculateJournalScore,
  dateFromTimestamp,
  dateFromStoreEventTime,
  endOfDayUtc,
  userArchiveJournalEntriesRef,
  PUBLIC_JOURNAL_INDEXES_DOC,
  DEBUG_PUBLIC_JOURNAL_INDEXES_DOC,
  withFunctionLogging,
} = require("./common");

const { patchEntryInPublicIndex } = require("./public_journal_index");

// ---------- constants / secrets ----------
const APP_STORE_PRODUCTION_URL = "https://api.storekit.itunes.apple.com";
const APP_STORE_SANDBOX_URL = "https://api.storekit-sandbox.itunes.apple.com";
const GOOGLE_PLAY_API_BASE_URL = "https://androidpublisher.googleapis.com/androidpublisher/v3";
const GOOGLE_PLAY_METADATA_TOKEN_URL =
  "http://metadata.google.internal/computeMetadata/v1/instance/service-accounts/default/token";
const GOOGLE_PLAY_RTDN_TOPIC = "google-play-rtdn";
const APPLE_PKI_URL = "https://www.apple.com/certificateauthority/";
const DEW_PRODUCTS = {
  "com.dongwon.gratefulday.dew_10": 10,
};
const APP_STORE_ISSUER_ID_SECRET = defineSecret("APP_STORE_ISSUER_ID");
const APP_STORE_KEY_ID_SECRET = defineSecret("APP_STORE_KEY_ID");
const APP_STORE_PRIVATE_KEY_SECRET = defineSecret("APP_STORE_PRIVATE_KEY");

let appleRootCertificatesPromise;
let appStoreNotificationVerifierPromise;

// 클라(JournalEntry._buildId) 와 동일 알고리즘으로 entry id 재계산.
// dateKey 는 클라가 보낸 'yyyymmdd' (로컬 timezone 기준). 서버에서 ms 만으로
// reconstruct 하면 timezone 차이로 자정 근처 일기 날짜가 어긋나므로
// 명시적으로 받음. republish 검증에서 writtenAt 변조 차단용.
// (AI 작성 경로의 buildJournalEntryId 와 이름 충돌 피하기 위해 분리.)
function buildJournalEntryIdFromDateKey(uid, dateKey) {
  const crypto = require("node:crypto");
  const seed = `${uid}_${dateKey}`;
  return crypto.createHash("sha256").update(seed).digest("hex").slice(0, 32);
}

// ---------- config helpers ----------
function appStoreConfig() {
  return {
    issuerId: APP_STORE_ISSUER_ID_SECRET.value() ?? "",
    keyId: APP_STORE_KEY_ID_SECRET.value() ?? "",
    privateKey: APP_STORE_PRIVATE_KEY_SECRET.value() ?? "",
    bundleId: process.env.APP_STORE_BUNDLE_ID ?? "com.dongwon.gratefulday",
  };
}

function isAppStoreConfigReady(config) {
  return Boolean(
    config.issuerId &&
    config.keyId &&
    config.privateKey,
  );
}

function googlePlayConfig() {
  return {
    packageName: process.env.GOOGLE_PLAY_PACKAGE_NAME ?? "com.dongwon.gratefulday",
  };
}

function isGooglePlayConfigReady(config) {
  return Boolean(config.packageName);
}

function appStoreNotificationConfig() {
  const rawAppAppleId = `${process.env.APP_STORE_APPLE_APP_ID ?? ""}`.trim();
  const appAppleId = rawAppAppleId ? Number(rawAppAppleId) : undefined;
  return {
    bundleId: process.env.APP_STORE_BUNDLE_ID ?? "com.dongwon.gratefulday",
    appAppleId: Number.isFinite(appAppleId) ? appAppleId : undefined,
  };
}

// ---------- jwt / jws decoding ----------
function decodeJwtPayloadWithoutVerification(value) {
  const parts = `${value}`.split(".");
  if (parts.length < 2) {
    throw new HttpsError("invalid-argument", "Invalid JWT payload.", {
      code: "invalid_signed_payload",
    });
  }
  return JSON.parse(Buffer.from(parts[1], "base64url").toString("utf8"));
}

function decodeJwsPayload(value) {
  const parts = `${value}`.split(".");
  if (parts.length < 2) {
    throw new HttpsError("internal", "Invalid signed transaction payload.", {
      code: "invalid_signed_transaction",
    });
  }
  return JSON.parse(
    Buffer.from(parts[1], "base64url").toString("utf8"),
  );
}

// ---------- Apple PKI / signed-data verifiers ----------
async function loadAppleRootCertificates() {
  if (appleRootCertificatesPromise) {
    return appleRootCertificatesPromise;
  }

  appleRootCertificatesPromise = (async () => {
    const response = await fetch(APPLE_PKI_URL);
    if (!response.ok) {
      throw new HttpsError("internal", "Unable to load Apple PKI page.", {
        code: "apple_pki_unavailable",
        status: response.status,
      });
    }

    const html = await response.text();
    const linkMatches = [...html.matchAll(/<a[^>]+href="([^"]+)"[^>]*>(.*?)<\/a>/gis)];
    const linksByLabel = new Map();
    for (const match of linkMatches) {
      const href = match[1];
      const label = match[2].replace(/<[^>]*>/g, "").replace(/\s+/g, " ").trim();
      if (!label || !href) {
        continue;
      }
      linksByLabel.set(label, new URL(href, APPLE_PKI_URL).toString());
    }

    const labels = [
      "Apple Inc. Root",
      "Apple Root CA - G2 Root",
      "Apple Root CA - G3 Root",
    ];
    const certificateUrls = labels.map((label) => linksByLabel.get(label)).filter(Boolean);
    if (certificateUrls.length !== labels.length) {
      throw new HttpsError("internal", "Unable to resolve Apple root certificate URLs.", {
        code: "apple_root_certificate_urls_missing",
      });
    }

    const certificates = await Promise.all(certificateUrls.map(async (certificateUrl) => {
      const certificateResponse = await fetch(certificateUrl);
      if (!certificateResponse.ok) {
        throw new HttpsError("internal", "Unable to download Apple root certificate.", {
          code: "apple_root_certificate_download_failed",
          status: certificateResponse.status,
          certificateUrl,
        });
      }
      const arrayBuffer = await certificateResponse.arrayBuffer();
      return Buffer.from(arrayBuffer);
    }));

    return certificates;
  })().catch((error) => {
    appleRootCertificatesPromise = undefined;
    throw error;
  });

  return appleRootCertificatesPromise;
}

async function getAppStoreNotificationVerifiers() {
  if (appStoreNotificationVerifierPromise) {
    return appStoreNotificationVerifierPromise;
  }

  appStoreNotificationVerifierPromise = (async () => {
    const config = appStoreNotificationConfig();
    const appleRootCertificates = await loadAppleRootCertificates();
    const enableOnlineChecks = true;

    const verifiers = [
      {
        environment: "Sandbox",
        verifier: new SignedDataVerifier(
          appleRootCertificates,
          enableOnlineChecks,
          AppStoreEnvironment.SANDBOX,
          config.bundleId,
        ),
      },
    ];

    if (config.appAppleId != null) {
      verifiers.push({
        environment: "Production",
        verifier: new SignedDataVerifier(
          appleRootCertificates,
          enableOnlineChecks,
          AppStoreEnvironment.PRODUCTION,
          config.bundleId,
          config.appAppleId,
        ),
      });
    }

    return verifiers;
  })().catch((error) => {
    appStoreNotificationVerifierPromise = undefined;
    throw error;
  });

  return appStoreNotificationVerifierPromise;
}

async function verifyAppStoreServerNotification({ signedPayload }) {
  const verifiers = await getAppStoreNotificationVerifiers();
  const errors = [];

  for (const { environment, verifier } of verifiers) {
    try {
      const decodedNotification = await verifier.verifyAndDecodeNotification(signedPayload);
      return {
        environment,
        decodedNotification,
      };
    } catch (error) {
      errors.push({
        environment,
        name: error?.name ?? "Error",
        message: error?.message ?? String(error),
      });
    }
  }

  throw new HttpsError("permission-denied", "Unable to verify App Store notification.", {
    code: "app_store_notification_verification_failed",
    errors,
  });
}

// ---------- App Store JWT (server-to-server) ----------
function createAppStoreJwt(config) {
  return jwt.sign(
    {
      iss: config.issuerId,
      aud: "appstoreconnect-v1",
      bid: config.bundleId,
    },
    config.privateKey.replace(/\\n/g, "\n"),
    {
      algorithm: "ES256",
      expiresIn: "5m",
      header: {
        alg: "ES256",
        kid: config.keyId,
        typ: "JWT",
      },
    },
  );
}

async function fetchTransactionInfoFromApple({
  purchaseId,
  environment,
  config,
}) {
  const authToken = createAppStoreJwt(config);
  const requestedBaseUrl = environment === "sandbox"
    ? APP_STORE_SANDBOX_URL
    : APP_STORE_PRODUCTION_URL;
  const fallbackBaseUrl = requestedBaseUrl === APP_STORE_SANDBOX_URL
    ? APP_STORE_PRODUCTION_URL
    : APP_STORE_SANDBOX_URL;

  for (const baseUrl of [requestedBaseUrl, fallbackBaseUrl]) {
    const response = await fetch(
      `${baseUrl}/inApps/v1/transactions/${encodeURIComponent(purchaseId)}`,
      {
        method: "GET",
        headers: {
          Authorization: `Bearer ${authToken}`,
        },
      },
    );

    if (response.ok) {
      return response.json();
    }

    if (response.status === 404) {
      continue;
    }

    const errorBody = await response.text();
    logger.error("App Store transaction lookup failed", {
      purchaseId,
      baseUrl,
      status: response.status,
      errorBody,
    });
    throw new HttpsError("internal", "App Store verification failed.", {
      code: "apple_verification_failed",
      status: response.status,
      terminal: false,
    });
  }

  throw new HttpsError("failed-precondition", "Transaction not found.", {
    code: "apple_transaction_not_found",
    terminal: false,
  });
}

// ---------- Google Play access token / product lookup ----------
async function fetchGoogleServiceAccountAccessToken() {
  const response = await fetch(GOOGLE_PLAY_METADATA_TOKEN_URL, {
    headers: {
      "Metadata-Flavor": "Google",
    },
  });
  if (!response.ok) {
    throw new HttpsError("internal", "Unable to fetch Google access token.", {
      code: "google_play_access_token_unavailable",
      terminal: false,
    });
  }
  const payload = await response.json();
  const accessToken = `${payload?.access_token ?? ""}`.trim();
  if (!accessToken) {
    throw new HttpsError("internal", "Missing Google access token.", {
      code: "google_play_access_token_missing",
      terminal: false,
    });
  }
  return accessToken;
}

async function fetchProductPurchaseFromGooglePlay({
  packageName,
  productId,
  purchaseToken,
}) {
  const accessToken = await fetchGoogleServiceAccountAccessToken();
  const url = `${GOOGLE_PLAY_API_BASE_URL}/applications/${encodeURIComponent(packageName)}` +
    `/purchases/products/${encodeURIComponent(productId)}/tokens/${encodeURIComponent(purchaseToken)}`;
  const response = await fetch(url, {
    headers: {
      Authorization: `Bearer ${accessToken}`,
    },
  });
  if (!response.ok) {
    const details = await response.text();
    logger.error("Google Play purchase lookup failed.", {
      status: response.status,
      packageName,
      productId,
      details,
    });
    throw new HttpsError("failed-precondition", "Google Play verification failed.", {
      code: "google_play_verification_failed",
      status: response.status,
      terminal: false,
    });
  }
  return response.json();
}

// ---------- store-event helpers ----------
function iapCollectionCandidates({ preferDebug }) {
  return preferDebug
    ? [appCollections(true), appCollections(false)]
    : [appCollections(false), appCollections(true)];
}

function normalizedStoreEventId(value) {
  return `${value ?? ""}`.trim().replace(/[^A-Za-z0-9_.:-]/g, "_");
}

function withoutUndefined(value) {
  if (Array.isArray(value)) {
    return value.map(withoutUndefined);
  }
  if (value && typeof value === "object") {
    return Object.fromEntries(
      Object.entries(value)
        .filter(([, entryValue]) => entryValue !== undefined)
        .map(([key, entryValue]) => [key, withoutUndefined(entryValue)]),
    );
  }
  return value;
}

function isAppStoreRefundEvent(notificationType, subtype) {
  const type = `${notificationType ?? ""}`.toUpperCase();
  const normalizedSubtype = `${subtype ?? ""}`.toUpperCase();
  return type === "REFUND" ||
    type === "REVOKE" ||
    normalizedSubtype.includes("REFUND") ||
    normalizedSubtype.includes("REVOKE");
}

function isAppStorePurchaseEvent(notificationType) {
  return `${notificationType ?? ""}`.toUpperCase() === "ONE_TIME_CHARGE";
}

function normalizeAppAccountToken(token) {
  if (!token) return null;
  const stripped = `${token}`.replace(/-/g, "");
  return /^[0-9a-f]{32}$/i.test(stripped) ? stripped : null;
}

function appStoreEnvironmentIsDebug(environment) {
  return `${environment ?? ""}`.toLowerCase() === "sandbox";
}

function appStoreNotificationEvent({ verified, unsignedPayload }) {
  const payload = verified.decodedNotification;
  const data = payload.data ?? {};
  const transactionPayload = data.signedTransactionInfo
    ? decodeJwsPayload(data.signedTransactionInfo)
    : {};
  const notificationType = payload.notificationType ?? unsignedPayload.notificationType ?? null;
  const subtype = payload.subtype ?? unsignedPayload.subtype ?? null;
  const eventTimeMillis = Number(payload.signedDate ?? transactionPayload.revocationDate ?? Date.now());
  const environment = data.environment ?? transactionPayload.environment ?? verified.environment;
  const isRefundEvent = isAppStoreRefundEvent(notificationType, subtype) ||
    transactionPayload.revocationDate != null;
  const eventId = normalizedStoreEventId(
    `app_store:${payload.notificationUUID ?? `${notificationType}:${transactionPayload.transactionId ?? Date.now()}`}`,
  );

  return withoutUndefined({
    store: "app_store",
    eventId,
    eventType: notificationType,
    notificationType,
    subtype,
    environment,
    bundleId: data.bundleId ?? transactionPayload.bundleId ?? null,
    productId: transactionPayload.productId ?? null,
    transactionId: transactionPayload.transactionId ? `${transactionPayload.transactionId}` : null,
    originalTransactionId: transactionPayload.originalTransactionId
      ? `${transactionPayload.originalTransactionId}`
      : null,
    appAccountToken: transactionPayload.appAccountToken ?? null,
    signedTransactionInfo: data.signedTransactionInfo ?? null,
    purchaseToken: null,
    orderId: null,
    eventTime: Number.isFinite(eventTimeMillis)
      ? new Date(eventTimeMillis)
      : new Date(),
    isRefundEvent,
    rawPayload: withoutUndefined({
      unsignedPayload,
      decodedNotification: payload,
      transactionPayload,
    }),
  });
}

function isGooglePlayRefundEvent(rtdnJson) {
  const notificationType = Number(rtdnJson?.oneTimeProductNotification?.notificationType ?? 0);
  // ONE_TIME_PRODUCT_CANCELED
  return notificationType === 2;
}

function appStoreEventKeyCandidates(event) {
  return [
    event.transactionId,
    event.originalTransactionId,
  ].filter((value) => typeof value === "string" && value.trim());
}

function googlePlayEventKeyCandidates(event) { // eslint-disable-line no-unused-vars
  return [
    event.purchaseToken,
    event.orderId,
  ].filter((value) => typeof value === "string" && value.trim());
}

async function findPurchaseSnapshotForStoreEvent({ event, preferDebug }) {
  const candidates = iapCollectionCandidates({ preferDebug });
  for (const collections of candidates) {
    let snapshot = null;
    if (event.store === "app_store") {
      for (const key of appStoreEventKeyCandidates(event)) {
        snapshot = await db.collection(collections.iapPurchases)
          .where("transactionId", "==", key)
          .limit(1)
          .get();
        if (!snapshot.empty) {
          return { collections, doc: snapshot.docs[0] };
        }
        snapshot = await db.collection(collections.iapPurchases)
          .where("originalTransactionId", "==", key)
          .limit(1)
          .get();
        if (!snapshot.empty) {
          return { collections, doc: snapshot.docs[0] };
        }
      }
    } else if (event.store === "google_play") {
      if (event.purchaseToken) {
        snapshot = await db.collection(collections.iapPurchases)
          .where("purchaseToken", "==", event.purchaseToken)
          .limit(1)
          .get();
        if (!snapshot.empty) {
          return { collections, doc: snapshot.docs[0] };
        }
      }
      if (event.orderId) {
        snapshot = await db.collection(collections.iapPurchases)
          .where("googlePlayOrderId", "==", event.orderId)
          .limit(1)
          .get();
        if (!snapshot.empty) {
          return { collections, doc: snapshot.docs[0] };
        }
      }
    }
  }
  return null;
}

async function findUnmatchedRefundEventForPurchase({ collections, normalizedPurchase }) {
  const eventsRef = db.collection(collections.iapStoreEvents);
  const queries = [];
  if (normalizedPurchase.store === "app_store") {
    if (normalizedPurchase.transactionId) {
      queries.push(eventsRef.where("transactionId", "==", normalizedPurchase.transactionId));
    }
    if (normalizedPurchase.originalTransactionId) {
      queries.push(eventsRef.where("originalTransactionId", "==", normalizedPurchase.originalTransactionId));
    }
  } else if (normalizedPurchase.store === "google_play") {
    if (normalizedPurchase.extraData.purchaseToken) {
      queries.push(eventsRef.where("purchaseToken", "==", normalizedPurchase.extraData.purchaseToken));
    }
    if (normalizedPurchase.extraData.orderId) {
      queries.push(eventsRef.where("orderId", "==", normalizedPurchase.extraData.orderId));
    }
  }

  for (const query of queries) {
    const snapshot = await query.limit(10).get();
    for (const doc of snapshot.docs) {
      const data = doc.data() || {};
      if (data.isRefundEvent === true && data.status === "unmatched") {
        return doc;
      }
    }
  }
  return null;
}

async function saveStoreEvent({ collections, event }) {
  const eventRef = db.collection(collections.iapStoreEvents).doc(event.eventId);
  await db.runTransaction(async (transaction) => {
    const eventSnapshot = await transaction.get(eventRef);
    if (eventSnapshot.exists) {
      return;
    }

    transaction.set(eventRef, {
      ...event,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  });
  return eventRef;
}

async function processStoreEventPurchase({ event, preferDebug }) {
  const primaryCollections = iapCollectionCandidates({ preferDebug })[0];
  const { signedTransactionInfo, transactionId, productId } = event;

  if (!signedTransactionInfo) {
    await saveStoreEvent({ collections: primaryCollections, event: { ...event, status: "ignored", reason: "missing_signed_transaction_info", processedAt: admin.firestore.FieldValue.serverTimestamp() } });
    return { status: "ignored" };
  }

  const uid = normalizeAppAccountToken(event.appAccountToken);
  if (!uid) {
    await saveStoreEvent({ collections: primaryCollections, event: { ...event, status: "ignored", reason: "missing_app_account_token", processedAt: admin.firestore.FieldValue.serverTimestamp() } });
    return { status: "ignored" };
  }

  const dewAmount = DEW_PRODUCTS[productId];
  if (!dewAmount) {
    await saveStoreEvent({ collections: primaryCollections, event: { ...event, status: "ignored", reason: "unsupported_product", processedAt: admin.firestore.FieldValue.serverTimestamp() } });
    return { status: "ignored" };
  }

  const transactionPayload = decodeJwsPayload(signedTransactionInfo);
  if (transactionPayload.revocationDate) {
    await saveStoreEvent({ collections: primaryCollections, event: { ...event, status: "ignored", reason: "revoked_transaction", processedAt: admin.firestore.FieldValue.serverTimestamp() } });
    return { status: "ignored" };
  }

  const collections = iapCollectionCandidates({ preferDebug })[0];
  const dewRef = db.collection(collections.userDew).doc(uid);
  const purchaseRef = db.collection(collections.iapPurchases).doc(transactionId);
  const eventRef = db.collection(collections.iapStoreEvents).doc(event.eventId);

  const normalizedPurchase = {
    store: "app_store",
    appId: transactionPayload.bundleId ?? null,
    transactionId: `${transactionPayload.transactionId ?? transactionId}`,
    originalTransactionId: transactionPayload.originalTransactionId ?? null,
    appTransactionId: transactionPayload.appTransactionId ?? null,
    environment: transactionPayload.environment ?? event.environment ?? "production",
    purchaseDate: transactionPayload.purchaseDate
      ? admin.firestore.Timestamp.fromMillis(Number(transactionPayload.purchaseDate))
      : null,
    rawReceipt: signedTransactionInfo,
  };

  const unmatchedRefundEventDoc = await findUnmatchedRefundEventForPurchase({ collections, normalizedPurchase });

  let processedStatus = "processed";

  await db.runTransaction(async (transaction) => {
    const reads = [
      transaction.get(eventRef),
      transaction.get(dewRef),
      transaction.get(purchaseRef),
    ];
    if (unmatchedRefundEventDoc) reads.push(transaction.get(unmatchedRefundEventDoc.ref));
    const [eventSnapshot, dewSnapshot, purchaseSnapshot, refundEventSnapshot] =
      await Promise.all(reads);

    if (eventSnapshot.exists && eventSnapshot.data()?.status === "processed") return;

    const now = admin.firestore.FieldValue.serverTimestamp();
    const nowDate = new Date();
    const createdAt = eventSnapshot.exists ? eventSnapshot.data()?.createdAt ?? now : now;

    if (purchaseSnapshot.exists) {
      processedStatus = "duplicate";
      transaction.set(eventRef, { ...event, status: "duplicate", matchedPurchaseId: purchaseRef.id, processedAt: now, updatedAt: now, createdAt }, { merge: true });
      return;
    }

    const existingRefundEventData = refundEventSnapshot?.exists ? refundEventSnapshot.data() || {} : null;
    const isAlreadyRefunded = Boolean(existingRefundEventData);

    const currentBalance = Number(dewSnapshot.data()?.balance ?? 0);
    const credit = isAlreadyRefunded ? 0 : dewAmount;
    const balanceAfter = currentBalance + credit;

    if (!isAlreadyRefunded) {
      transaction.set(dewRef, {
        uid,
        balance: balanceAfter,
        lastPurchaseProductId: productId,
        lastPurchasedAt: normalizedPurchase.purchaseDate ?? now,
        updatedAt: now,
      }, { merge: true });

      const ledgerRef = dewRef.collection("ledger").doc(transactionId);
      transaction.set(ledgerRef, {
        type: "credit",
        amount: dewAmount,
        balanceAfter,
        reason: "purchase",
        sourcePurchaseId: transactionId,
        createdAt: now,
      });
    }

    transaction.set(purchaseRef, {
      purchaseId: transactionId,
      uid,
      store: "app_store",
      productId,
      dewAmount,
      bundleId: normalizedPurchase.appId,
      packageName: null,
      transactionId: normalizedPurchase.transactionId,
      originalTransactionId: normalizedPurchase.originalTransactionId,
      appTransactionId: normalizedPurchase.appTransactionId,
      environment: normalizedPurchase.environment,
      purchaseDate: normalizedPurchase.purchaseDate,
      balanceBefore: currentBalance,
      balanceAfter,
      refundStatus: isAlreadyRefunded ? "refunded" : "none",
      refundedAt: dateFromStoreEventTime(existingRefundEventData?.eventTime) == null ? null : admin.firestore.Timestamp.fromDate(dateFromStoreEventTime(existingRefundEventData.eventTime)),
      refundStoreEventId: existingRefundEventData?.eventId ?? null,
      refundStoreEventPath: unmatchedRefundEventDoc?.ref.path ?? null,
      refundReason: existingRefundEventData?.notificationType ?? existingRefundEventData?.eventType ?? null,
      verificationSource: "webhook",
      verificationData: null,
      signedTransactionInfo,
      processedVia: "webhook",
      status: "completed",
      createdAt: admin.firestore.Timestamp.fromDate(nowDate),
      updatedAt: now,
    });

    transaction.set(eventRef, { ...event, status: "processed", matchedPurchaseId: purchaseRef.id, matchedPurchasePath: purchaseRef.path, processedAt: now, updatedAt: now, createdAt }, { merge: true });

    if (isAlreadyRefunded && unmatchedRefundEventDoc) {
      transaction.set(unmatchedRefundEventDoc.ref, { status: "processed", matchedPurchaseId: purchaseRef.id, matchedPurchasePath: purchaseRef.path, processedAt: now, updatedAt: now }, { merge: true });
    }
  });

  return { status: processedStatus, purchaseId: transactionId };
}

async function processStoreEvent({ event, preferDebug }) {
  const primaryCollections = iapCollectionCandidates({ preferDebug })[0];

  if (event.store === "app_store" && isAppStorePurchaseEvent(event.notificationType)) {
    return await processStoreEventPurchase({ event, preferDebug });
  }

  if (!event.isRefundEvent) {
    await saveStoreEvent({
      collections: primaryCollections,
      event: {
        ...event,
        status: "ignored",
        reason: `unsupported_notification_type:${event.notificationType ?? "unknown"}`,
        processedAt: admin.firestore.FieldValue.serverTimestamp(),
      },
    });
    return { status: "ignored" };
  }

  const match = await findPurchaseSnapshotForStoreEvent({ event, preferDebug });
  if (!match) {
    await saveStoreEvent({
      collections: primaryCollections,
      event: {
        ...event,
        status: "unmatched",
        reason: "purchase_not_found",
        matchedPurchaseId: null,
      },
    });
    return { status: "unmatched" };
  }

  const eventRef = db.collection(match.collections.iapStoreEvents).doc(event.eventId);
  const purchaseRef = match.doc.ref;
  await db.runTransaction(async (transaction) => {
    const [eventSnapshot, purchaseSnapshot] = await Promise.all([
      transaction.get(eventRef),
      transaction.get(purchaseRef),
    ]);
    if (eventSnapshot.exists && eventSnapshot.data()?.status === "processed") {
      return;
    }

    const purchaseData = purchaseSnapshot.exists
      ? purchaseSnapshot.data() || {}
      : null;
    const purchaseUid = typeof purchaseData?.uid === "string"
      ? purchaseData.uid
      : null;
    const refundDewAmount = Number(purchaseData?.dewAmount ?? 0);
    const isAlreadyRefunded = purchaseData?.refundStatus === "refunded";
    const shouldDebit = purchaseUid && refundDewAmount > 0 && !isAlreadyRefunded;

    let dewRef = null;
    let dewSnapshot = null;
    if (shouldDebit) {
      dewRef = db.collection(match.collections.userDew).doc(purchaseUid);
      dewSnapshot = await transaction.get(dewRef);
    }

    const now = admin.firestore.FieldValue.serverTimestamp();
    transaction.set(eventRef, {
      ...event,
      status: "processed",
      matchedPurchaseId: purchaseRef.id,
      matchedPurchasePath: purchaseRef.path,
      processedAt: now,
      updatedAt: now,
      createdAt: eventSnapshot.exists
        ? eventSnapshot.data()?.createdAt ?? now
        : now,
    }, { merge: true });

    if (purchaseSnapshot.exists) {
      transaction.set(purchaseRef, {
        refundStatus: "refunded",
        refundedAt: dateFromStoreEventTime(event.eventTime) == null
          ? now
          : admin.firestore.Timestamp.fromDate(dateFromStoreEventTime(event.eventTime)),
        refundStoreEventId: event.eventId,
        refundStoreEventPath: eventRef.path,
        refundReason: event.notificationType ?? event.eventType ?? null,
        updatedAt: now,
      }, { merge: true });
    }

    if (shouldDebit && dewSnapshot) {
      const currentBalance = Number(dewSnapshot.data()?.balance ?? 0);
      // 이슬은 이미 사용됐을 수 있어 음수로 떨어질 수 있음 — 그대로 둔다.
      const balanceAfter = currentBalance - refundDewAmount;
      transaction.set(dewRef, {
        uid: purchaseUid,
        balance: balanceAfter,
        updatedAt: now,
      }, { merge: true });

      const ledgerRef = dewRef.collection("ledger").doc(`refund_${purchaseRef.id}`);
      transaction.set(ledgerRef, {
        type: "refund",
        amount: -refundDewAmount,
        balanceAfter,
        reason: "refund",
        sourcePurchaseId: purchaseRef.id,
        createdAt: now,
      });
    }
  });

  return { status: "processed", purchaseId: purchaseRef.id };
}

// ---------- App Store / Google Play notification handlers ----------
async function handleAppStoreNotificationRequest({
  request,
  response,
  expectedEnvironment,
}) {
  if (request.method !== "POST") {
    response.status(405).json({
      ok: false,
      code: "method_not_allowed",
    });
    return;
  }

  const signedPayload = `${request.body?.signedPayload ?? ""}`.trim();
  if (!signedPayload) {
    response.status(400).json({
      ok: false,
      code: "missing_signed_payload",
    });
    return;
  }

  try {
    const unsignedPayload = decodeJwtPayloadWithoutVerification(signedPayload);
    const verified = await verifyAppStoreServerNotification({ signedPayload });
    const storeEvent = appStoreNotificationEvent({ verified, unsignedPayload });
    const eventEnvironment = storeEvent.environment ?? verified.environment;
    const environmentMatches = !expectedEnvironment ||
      `${eventEnvironment}`.toLowerCase() === `${expectedEnvironment}`.toLowerCase();

    if (!environmentMatches) {
      const collections = appCollections(appStoreEnvironmentIsDebug(expectedEnvironment));
      await saveStoreEvent({
        collections,
        event: {
          ...storeEvent,
          expectedEnvironment,
          status: "ignored",
          reason: "environment_mismatch",
          processedAt: admin.firestore.FieldValue.serverTimestamp(),
        },
      });
      logger.warn("Ignored App Store Server Notification for mismatched environment.", {
        expectedEnvironment,
        eventEnvironment,
        eventId: storeEvent.eventId,
        notificationType: storeEvent.notificationType,
      });
      response.status(200).json({
        ok: true,
        received: true,
        status: "ignored",
      });
      return;
    }

    const result = await processStoreEvent({
      event: {
        ...storeEvent,
        expectedEnvironment: expectedEnvironment ?? eventEnvironment,
      },
      preferDebug: appStoreEnvironmentIsDebug(eventEnvironment),
    });

    logger.info("Processed App Store Server Notification.", {
      expectedEnvironment,
      eventEnvironment,
      eventId: storeEvent.eventId,
      notificationType: storeEvent.notificationType,
      status: result.status,
      purchaseId: result.purchaseId ?? null,
    });

    response.status(200).json({
      ok: true,
      received: true,
      status: result.status,
    });
  } catch (error) {
    const details = error instanceof HttpsError
      ? error.details
      : error instanceof VerificationException
        ? {
          code: "app_store_notification_verification_failed",
          message: error.message,
        }
        : {
          code: "app_store_notification_unexpected_error",
          message: error?.message ?? String(error),
        };

    logger.warn("Rejected App Store Server Notification.", {
      errorName: error?.name ?? "Error",
      errorMessage: error?.message ?? String(error),
      details,
    });

    response.status(error instanceof HttpsError ? 401 : 500).json({
      ok: false,
      ...(details && typeof details === "object" ? details : { code: "unknown_error" }),
    });
  }
}

async function handleGooglePlayRtdnEvent(event) {
  const message = event.data?.message;
  const rtdnJson = message?.json ?? {};
  const oneTimeProductNotification = rtdnJson.oneTimeProductNotification ?? null;
  const notificationType = Number(oneTimeProductNotification?.notificationType ?? 0);
  const eventTimeMillis = Number(rtdnJson.eventTimeMillis ?? Date.now());
  const productId = `${oneTimeProductNotification?.sku ?? oneTimeProductNotification?.productId ?? ""}`.trim();
  const purchaseToken = `${oneTimeProductNotification?.purchaseToken ?? ""}`.trim();
  const config = googlePlayConfig();
  let productPurchase = null;
  let orderId = null;

  if (productId && purchaseToken) {
    try {
      productPurchase = await fetchProductPurchaseFromGooglePlay({
        packageName: config.packageName,
        productId,
        purchaseToken,
      });
      orderId = productPurchase.orderId ?? null;
    } catch (error) {
      logger.warn("Google Play RTDN purchase lookup failed; continuing with RTDN payload only.", {
        messageId: message?.messageId ?? null,
        productId,
        purchaseToken,
        errorName: error?.name ?? "Error",
        errorMessage: error?.message ?? String(error),
      });
    }
  }

  const storeEvent = withoutUndefined({
    store: "google_play",
    eventId: normalizedStoreEventId(
      `google_play:${message?.messageId ?? `${purchaseToken || "unknown"}:${notificationType}:${eventTimeMillis}`}`,
    ),
    eventType: oneTimeProductNotification ? "one_time_product" : "unknown",
    notificationType,
    subtype: null,
    environment: "production",
    packageName: rtdnJson.packageName ?? config.packageName,
    productId: productId || null,
    transactionId: orderId,
    originalTransactionId: null,
    purchaseToken: purchaseToken || null,
    orderId,
    eventTime: Number.isFinite(eventTimeMillis) ? new Date(eventTimeMillis) : new Date(),
    isRefundEvent: isGooglePlayRefundEvent(rtdnJson),
    rawPayload: {
      messageId: message?.messageId ?? null,
      publishTime: message?.publishTime ?? null,
      attributes: message?.attributes ?? {},
      rtdn: withoutUndefined(rtdnJson),
      productPurchase: withoutUndefined(productPurchase),
    },
  });

  const result = await processStoreEvent({
    event: storeEvent,
    preferDebug: false,
  });

  logger.info("Processed Google Play RTDN.", {
    messageId: message?.messageId ?? null,
    eventId: storeEvent.eventId,
    notificationType,
    productId,
    status: result.status,
    purchaseId: result.purchaseId ?? null,
  });
}

// ---------- exports ----------
exports.applyDewPurchase = onCall(
  {
    region: "asia-northeast3",
    enforceAppCheck: true,
    secrets: [
      APP_STORE_ISSUER_ID_SECRET,
      APP_STORE_KEY_ID_SECRET,
      APP_STORE_PRIVATE_KEY_SECRET,
    ],
  },
  withFunctionLogging("applyDewPurchase", async (request) => {
    if (!request.auth?.uid) {
      throw new HttpsError("unauthenticated", "Authentication required.");
    }

    const uid = request.auth.uid;
    const productId = `${request.data?.productId ?? ""}`.trim();
    const purchaseId = `${request.data?.purchaseId ?? ""}`.trim();
    const useDebugCollections = request.data?.useDebugCollections === true;
    const environment = `${request.data?.environment ?? (useDebugCollections ? "sandbox" : "production")}`
      .trim()
      .toLowerCase();
    const transactionDate = request.data?.transactionDate ?? null;
    const verificationData = request.data?.verificationData ?? null;
    const verificationSource = `${request.data?.verificationSource ?? ""}`.trim();
    const store = `${request.data?.store ?? ""}`.trim().toLowerCase() ||
      (verificationSource.includes("google") ? "google_play" : "app_store");
    const collections = appCollections(useDebugCollections);
    const dewAmount = DEW_PRODUCTS[productId];

    if (!productId || !purchaseId || !dewAmount) {
      throw new HttpsError("invalid-argument", "Missing purchase arguments.", {
        code: "invalid_purchase_arguments",
        terminal: true,
      });
    }

    const purchaseRef = db.collection(collections.iapPurchases).doc(purchaseId);
    let normalizedPurchase = null;
    let purchaseAction = "current_purchase_applied";

    if (store === "google_play") {
      const config = googlePlayConfig();
      if (!isGooglePlayConfigReady(config)) {
        throw new HttpsError("failed-precondition", "Google Play verification is not configured.", {
          code: "google_play_iap_not_configured",
          terminal: false,
        });
      }
      const purchaseToken = `${verificationData ?? purchaseId}`.trim();
      if (!purchaseToken) {
        throw new HttpsError("invalid-argument", "Missing Google Play purchase token.", {
          code: "missing_purchase_token",
          terminal: true,
        });
      }
      const productPurchase = await fetchProductPurchaseFromGooglePlay({
        packageName: config.packageName,
        productId,
        purchaseToken,
      });
      if (`${productPurchase.productId ?? productId}` !== productId) {
        throw new HttpsError("failed-precondition", "Product mismatch.", {
          code: "product_id_mismatch",
          terminal: true,
        });
      }
      if (`${productPurchase.purchaseToken ?? ""}` !== purchaseToken) {
        throw new HttpsError("failed-precondition", "Purchase token mismatch.", {
          code: "purchase_token_mismatch",
          terminal: true,
        });
      }
      if (Number(productPurchase.purchaseState ?? 1) !== 0) {
        throw new HttpsError("failed-precondition", "Purchase is not completed.", {
          code: "google_play_purchase_not_completed",
          purchaseState: productPurchase.purchaseState,
          terminal: true,
        });
      }
      normalizedPurchase = {
        store,
        appId: config.packageName,
        transactionId: `${productPurchase.orderId ?? purchaseId}`,
        originalTransactionId: null,
        appTransactionId: null,
        environment,
        purchaseDate: productPurchase.purchaseTimeMillis
          ? admin.firestore.Timestamp.fromMillis(Number(productPurchase.purchaseTimeMillis))
          : transactionDate == null
            ? null
            : admin.firestore.Timestamp.fromMillis(Number(transactionDate)),
        rawReceipt: null,
        extraData: {
          orderId: productPurchase.orderId ?? null,
          purchaseToken,
          purchaseState: Number(productPurchase.purchaseState ?? 0),
          consumptionState: Number(productPurchase.consumptionState ?? 0),
          acknowledgementState: Number(productPurchase.acknowledgementState ?? 0),
          purchaseType: productPurchase.purchaseType ?? null,
          quantity: productPurchase.quantity ?? null,
          refundableQuantity: productPurchase.refundableQuantity ?? null,
          regionCode: productPurchase.regionCode ?? null,
        },
      };
    } else {
      const config = appStoreConfig();
      if (!isAppStoreConfigReady(config)) {
        throw new HttpsError("failed-precondition", "App Store verification is not configured.", {
          code: "apple_iap_not_configured",
          terminal: false,
        });
      }
      const transactionInfo = await fetchTransactionInfoFromApple({
        purchaseId,
        environment,
        config,
      });
      const signedTransactionInfo = transactionInfo?.signedTransactionInfo;
      if (!signedTransactionInfo) {
        throw new HttpsError("internal", "Missing signed transaction info.", {
          code: "missing_signed_transaction_info",
          terminal: false,
        });
      }
      const transactionPayload = decodeJwsPayload(signedTransactionInfo);

      if (transactionPayload.bundleId !== config.bundleId) {
        throw new HttpsError("failed-precondition", "Bundle identifier mismatch.", {
          code: "bundle_id_mismatch",
          terminal: true,
        });
      }
      if (transactionPayload.productId !== productId) {
        throw new HttpsError("failed-precondition", "Product mismatch.", {
          code: "product_id_mismatch",
          terminal: true,
        });
      }
      if (`${transactionPayload.transactionId ?? ""}` !== purchaseId) {
        throw new HttpsError("failed-precondition", "Transaction identifier mismatch.", {
          code: "transaction_id_mismatch",
          terminal: true,
        });
      }
      if (transactionPayload.revocationDate) {
        throw new HttpsError("failed-precondition", "Revoked transaction.", {
          code: "revoked_transaction",
          terminal: true,
        });
      }
      normalizedPurchase = {
        store,
        appId: transactionPayload.bundleId ?? config.bundleId,
        transactionId: `${transactionPayload.transactionId ?? purchaseId}`,
        originalTransactionId: transactionPayload.originalTransactionId ?? null,
        appTransactionId: transactionPayload.appTransactionId ?? null,
        environment: transactionPayload.environment ?? environment,
        purchaseDate: transactionPayload.purchaseDate
          ? admin.firestore.Timestamp.fromMillis(Number(transactionPayload.purchaseDate))
          : transactionDate == null
            ? null
            : admin.firestore.Timestamp.fromMillis(Number(transactionDate)),
        rawReceipt: signedTransactionInfo,
        extraData: {},
      };
    }

    const unmatchedRefundEventDoc = await findUnmatchedRefundEventForPurchase({
      collections,
      normalizedPurchase,
    });

    const dewRef = db.collection(collections.userDew).doc(uid);
    let balanceAfter = 0;

    await db.runTransaction(async (transaction) => {
      const reads = [
        transaction.get(dewRef),
        transaction.get(purchaseRef),
      ];
      if (unmatchedRefundEventDoc) {
        reads.push(transaction.get(unmatchedRefundEventDoc.ref));
      }
      const [dewSnapshot, purchaseSnapshot, refundEventSnapshot] =
        await Promise.all(reads);

      if (purchaseSnapshot.exists) {
        purchaseAction = "already_applied";
        balanceAfter = Number(dewSnapshot.data()?.balance ?? 0);
        return;
      }

      const existingRefundEventData = refundEventSnapshot?.exists
        ? refundEventSnapshot.data() || {}
        : null;
      const isAlreadyRefunded = Boolean(existingRefundEventData);
      const now = new Date();
      const currentBalance = Number(dewSnapshot.data()?.balance ?? 0);
      const credit = isAlreadyRefunded ? 0 : dewAmount;
      balanceAfter = currentBalance + credit;

      if (!isAlreadyRefunded) {
        transaction.set(dewRef, {
          uid,
          balance: balanceAfter,
          lastPurchaseProductId: productId,
          lastPurchasedAt: normalizedPurchase.purchaseDate ??
            admin.firestore.Timestamp.fromDate(now),
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        }, { merge: true });

        const ledgerRef = dewRef.collection("ledger").doc(purchaseId);
        transaction.set(ledgerRef, {
          type: "credit",
          amount: dewAmount,
          balanceAfter,
          reason: "purchase",
          sourcePurchaseId: purchaseId,
          createdAt: admin.firestore.FieldValue.serverTimestamp(),
        });
      }

      transaction.set(purchaseRef, {
        purchaseId,
        uid,
        store: normalizedPurchase.store,
        productId,
        dewAmount,
        bundleId: normalizedPurchase.store === "app_store" ? normalizedPurchase.appId : null,
        packageName: normalizedPurchase.store === "google_play" ? normalizedPurchase.appId : null,
        transactionId: normalizedPurchase.transactionId,
        originalTransactionId: normalizedPurchase.originalTransactionId,
        appTransactionId: normalizedPurchase.appTransactionId,
        environment: normalizedPurchase.environment,
        purchaseDate: normalizedPurchase.purchaseDate,
        balanceBefore: currentBalance,
        balanceAfter,
        refundStatus: isAlreadyRefunded ? "refunded" : "none",
        refundedAt: dateFromStoreEventTime(existingRefundEventData?.eventTime) == null
          ? null
          : admin.firestore.Timestamp.fromDate(dateFromStoreEventTime(existingRefundEventData.eventTime)),
        refundStoreEventId: existingRefundEventData?.eventId ?? null,
        refundStoreEventPath: unmatchedRefundEventDoc?.ref.path ?? null,
        refundReason: existingRefundEventData?.notificationType ?? existingRefundEventData?.eventType ?? null,
        verificationSource,
        verificationData,
        signedTransactionInfo: normalizedPurchase.rawReceipt,
        googlePlayOrderId: normalizedPurchase.extraData.orderId ?? null,
        purchaseToken: normalizedPurchase.extraData.purchaseToken ?? null,
        purchaseState: normalizedPurchase.extraData.purchaseState ?? null,
        consumptionState: normalizedPurchase.extraData.consumptionState ?? null,
        acknowledgementState: normalizedPurchase.extraData.acknowledgementState ?? null,
        purchaseType: normalizedPurchase.extraData.purchaseType ?? null,
        quantity: normalizedPurchase.extraData.quantity ?? null,
        refundableQuantity: normalizedPurchase.extraData.refundableQuantity ?? null,
        regionCode: normalizedPurchase.extraData.regionCode ?? null,
        status: "completed",
        createdAt: admin.firestore.Timestamp.fromDate(now),
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });

      if (isAlreadyRefunded && unmatchedRefundEventDoc) {
        transaction.set(unmatchedRefundEventDoc.ref, {
          status: "processed",
          matchedPurchaseId: purchaseRef.id,
          matchedPurchasePath: purchaseRef.path,
          processedAt: admin.firestore.FieldValue.serverTimestamp(),
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        }, { merge: true });
      }
    });

    return {
      ok: true,
      dewAmount,
      balanceAfter,
      purchaseDisposition: purchaseAction,
    };
  }),
);

exports.extendJournalVisibilityWithDew = onCall(
  { region: "asia-northeast3", enforceAppCheck: true },
  withFunctionLogging("extendJournalVisibilityWithDew", async (request) => {
    if (!request.auth?.uid) {
      throw new HttpsError("unauthenticated", "Authentication required.");
    }

    const uid = request.auth.uid;
    const entryId = `${request.data?.entryId ?? ""}`.trim();
    const days = Number(request.data?.days ?? 0);
    const useDebugCollections = request.data?.useDebugCollections === true;
    const collections = appCollections(useDebugCollections);
    const dewCostPerDay = 2;
    const republishPayload = request.data?.republishPayload;
    const isRepublish = republishPayload && typeof republishPayload === "object";

    if (!entryId || !Number.isInteger(days) || days < 1) {
      throw new HttpsError("invalid-argument", "Missing visibility extension arguments.", {
        code: "invalid_extension_arguments",
      });
    }

    // republish payload 검증 — 본문/작성정보 필수.
    let normalizedRepublish = null;
    if (isRepublish) {
      const content = `${republishPayload.content ?? ""}`;
      if (!content.trim()) {
        throw new HttpsError("invalid-argument", "Republish payload missing content.", {
          code: "republish_content_empty",
        });
      }
      if (content.length > 5000) {
        throw new HttpsError("invalid-argument", "Republish payload content too long.", {
          code: "republish_content_too_long",
        });
      }
      const writtenAtMs = Number(republishPayload.writtenAt ?? 0);
      if (!Number.isFinite(writtenAtMs) || writtenAtMs <= 0) {
        throw new HttpsError("invalid-argument", "Republish payload missing writtenAt.", {
          code: "republish_written_at_invalid",
        });
      }
      // writtenAt 범위: 미래 X, 너무 옛것 X, 최근 2일 안 X (재공개 대상은
      // 만료된 옛 일기에 한정).
      const nowMs = Date.now();
      const ageMs = nowMs - writtenAtMs;
      if (ageMs < 0) {
        throw new HttpsError("invalid-argument", "Republish writtenAt in future.", {
          code: "republish_written_at_future",
        });
      }
      const twoDaysMs = 2 * 24 * 60 * 60 * 1000;
      const oneYearMs = 365 * 24 * 60 * 60 * 1000;
      if (ageMs < twoDaysMs) {
        throw new HttpsError("invalid-argument", "Republish writtenAt too recent.", {
          code: "republish_written_at_too_recent",
        });
      }
      if (ageMs > oneYearMs) {
        throw new HttpsError("invalid-argument", "Republish writtenAt too old.", {
          code: "republish_written_at_too_old",
        });
      }
      // id 무결성: id == sha256(authUid + '_' + dateKey).slice(0,32)
      const dateKey = `${republishPayload.writtenAtDateKey ?? ""}`.trim();
      if (!/^\d{8}$/.test(dateKey)) {
        throw new HttpsError("invalid-argument", "Republish dateKey invalid.", {
          code: "republish_date_key_invalid",
        });
      }
      const expectedId = buildJournalEntryIdFromDateKey(uid, dateKey);
      if (expectedId !== entryId) {
        throw new HttpsError("permission-denied", "Republish id-hash mismatch.", {
          code: "republish_id_hash_mismatch",
        });
      }
      normalizedRepublish = {
        content,
        contentStyleRanges: Array.isArray(republishPayload.contentStyleRanges)
          ? republishPayload.contentStyleRanges
          : [],
        contentLength: Number.isInteger(republishPayload.contentLength)
          ? republishPayload.contentLength
          : content.length,
        writtenAt: admin.firestore.Timestamp.fromMillis(writtenAtMs),
      };
    }

    const dewCost = days * dewCostPerDay;
    const now = new Date();
    const publicEntryRef = db.collection(collections.publicJournalEntries).doc(entryId);
    // 콜러블 호출자는 일반 사용자(AI 아님). user_private 하위에서만 찾는다.
    const archiveEntryRef = userArchiveJournalEntriesRef(collections, { uid, isAi: false }).doc(entryId);
    const dewRef = db.collection(collections.userDew).doc(uid);
    const ledgerRef = dewRef.collection("ledger").doc();

    // dew 연장 모든 분기에서 author 정보는 서버 user doc(최신 프로필)으로
    // 갱신. archive 에서 복원하는 경우 옛 스냅샷이 stale 할 수 있고, public
    // 분기도 일관성 위해 같이 갱신.
    // republish 는 일반 사용자 전용 — user.isAI 면 거부.
    const userSnapshot = await db.collection(collections.users).doc(uid).get();
    const userData = userSnapshot.data() || {};
    if (isRepublish && userData.isAI === true) {
      throw new HttpsError("permission-denied", "Republish not allowed for AI accounts.", {
        code: "republish_ai_not_allowed",
      });
    }
    const authorFields = {
      authorNickname: `${userData.nickname ?? ""}`,
      authorProfilePath: userData.photoPath ?? null,
      authorCountryCode: `${userData.countryCode ?? ""}`,
    };

    let balanceAfter = 0;
    let visibleUntil = null;
    let source = isRepublish ? "republish" : "public";

    await db.runTransaction(async (transaction) => {
      const [
        dewSnapshot,
        publicEntrySnapshot,
        archiveEntrySnapshot,
      ] = await Promise.all([
        transaction.get(dewRef),
        transaction.get(publicEntryRef),
        transaction.get(archiveEntryRef),
      ]);

      const currentBalance = Number(dewSnapshot.data()?.balance ?? 0);
      if (currentBalance < dewCost) {
        throw new HttpsError("failed-precondition", "Not enough dew.", {
          code: "insufficient_dew",
          balance: currentBalance,
          required: dewCost,
        });
      }

      // republish 분기: 서버에 public/archive 모두 없어야 함.
      if (isRepublish) {
        if (publicEntrySnapshot.exists || archiveEntrySnapshot.exists) {
          throw new HttpsError("failed-precondition", "Entry already exists on server.", {
            code: "republish_entry_exists",
          });
        }
        visibleUntil = endOfDayUtc(now, days);
        balanceAfter = currentBalance - dewCost;

        transaction.set(dewRef, {
          uid,
          balance: balanceAfter,
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        }, { merge: true });

        transaction.set(ledgerRef, {
          type: "debit",
          amount: -dewCost,
          balanceAfter,
          reason: "journal_visibility_republish",
          entryId,
          days,
          dewCostPerDay,
          sourceCollection: "republish",
          createdAt: admin.firestore.FieldValue.serverTimestamp(),
        });

        // public_journal_entries 새 문서 생성. author 정보는 서버 user doc 기준,
        // authUid 는 caller 강제, score 는 서버 공식으로 계산.
        const score = calculateJournalScore({
          commentCount: 0,
          contentLength: normalizedRepublish.contentLength,
        });
        transaction.set(publicEntryRef, {
          id: entryId,
          authUid: uid,
          authorNickname: authorFields.authorNickname,
          authorProfilePath: authorFields.authorProfilePath,
          authorCountryCode: authorFields.authorCountryCode,
          content: normalizedRepublish.content,
          contentStyleRanges: normalizedRepublish.contentStyleRanges,
          contentLength: normalizedRepublish.contentLength,
          writtenAt: normalizedRepublish.writtenAt,
          visibleUntil: admin.firestore.Timestamp.fromDate(visibleUntil),
          commentCount: 0,
          score,
          isReported: false,
          shouldArchive: true,
          republishedAt: admin.firestore.FieldValue.serverTimestamp(),
          createdAt: admin.firestore.FieldValue.serverTimestamp(),
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        });
        return;
      }

      const entrySnapshot = publicEntrySnapshot.exists
        ? publicEntrySnapshot
        : archiveEntrySnapshot.exists
          ? archiveEntrySnapshot
          : null;
      if (!entrySnapshot) {
        throw new HttpsError("not-found", "Journal entry not found.", {
          code: "journal_entry_not_found",
        });
      }

      const entryData = entrySnapshot.data() || {};
      if (`${entryData.authUid ?? ""}` !== uid) {
        throw new HttpsError("permission-denied", "Only the author can extend visibility.", {
          code: "not_journal_author",
        });
      }

      source = publicEntrySnapshot.exists ? "public" : "archive";
      const currentVisibleUntil = dateFromTimestamp(entryData.visibleUntil);
      const baseVisibleUntil = currentVisibleUntil && currentVisibleUntil > now
        ? currentVisibleUntil
        : now;
      visibleUntil = currentVisibleUntil && currentVisibleUntil > now
        ? new Date(baseVisibleUntil.getTime() + (days * 24 * 60 * 60 * 1000))
        : endOfDayUtc(now, days);
      balanceAfter = currentBalance - dewCost;

      transaction.set(dewRef, {
        uid,
        balance: balanceAfter,
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      }, { merge: true });

      transaction.set(ledgerRef, {
        type: "debit",
        amount: -dewCost,
        balanceAfter,
        reason: "journal_visibility_extension",
        entryId,
        days,
        dewCostPerDay,
        sourceCollection: source,
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
      });

      // author 최신화 + score 재계산은 양쪽 분기에서 공통.
      const refreshedScore = calculateJournalScore({
        commentCount: Number(entryData.commentCount ?? 0),
        contentLength: Number(entryData.contentLength ?? 0),
      });

      if (source === "public") {
        transaction.set(publicEntryRef, {
          visibleUntil: admin.firestore.Timestamp.fromDate(visibleUntil),
          // 이슬을 써서 연장한 일기는 다음 만료 때 삭제하지 않고 보관한다.
          shouldArchive: true,
          authorNickname: authorFields.authorNickname,
          authorProfilePath: authorFields.authorProfilePath,
          authorCountryCode: authorFields.authorCountryCode,
          score: refreshedScore,
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        }, { merge: true });
        return;
      }

      transaction.set(publicEntryRef, {
        ...entryData,
        id: entryData.id ?? entryId,
        authorNickname: authorFields.authorNickname,
        authorProfilePath: authorFields.authorProfilePath,
        authorCountryCode: authorFields.authorCountryCode,
        score: refreshedScore,
        isArchived: admin.firestore.FieldValue.delete(),
        archivedAt: admin.firestore.FieldValue.delete(),
        deletedFromPublicAt: admin.firestore.FieldValue.delete(),
        visibleUntil: admin.firestore.Timestamp.fromDate(visibleUntil),
        // 이슬을 써서 연장한 일기는 다음 만료 때 삭제하지 않고 보관한다.
        shouldArchive: true,
        restoredFromArchiveAt: admin.firestore.FieldValue.serverTimestamp(),
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      }, { merge: true });
      // reactions 는 top-level 컬렉션이라 entry 위치와 무관 — 별도 복원 불필요.
    });

    // 이미 public 으로 있던 entry 연장 → 인덱스에 있으면 visibleUntil + updatedAt
    // 갱신. archive→public 복원은 onCreate 트리거가 인덱스에 새로 추가하므로 skip.
    if (source === "public" && visibleUntil) {
      try {
        const indexDocId = useDebugCollections
          ? DEBUG_PUBLIC_JOURNAL_INDEXES_DOC
          : PUBLIC_JOURNAL_INDEXES_DOC;
        await patchEntryInPublicIndex({
          indexDocId,
          entryId,
          visibleUntil: admin.firestore.Timestamp.fromDate(visibleUntil),
        });
      } catch (err) {
        logger.error("extendJournalVisibilityWithDew: index patch failed", {
          entryId, error: err?.message,
        });
      }
    }

    return {
      ok: true,
      entryId,
      days,
      dewCost,
      balanceAfter,
      source,
      visibleUntil: visibleUntil.toISOString(),
    };
  }),
);

exports.handleAppStoreSandboxNotification = onRequest(
  {
    region: "asia-northeast3",
  },
  withFunctionLogging("handleAppStoreSandboxNotification", async (request, response) => {
    await handleAppStoreNotificationRequest({
      request,
      response,
      expectedEnvironment: "Sandbox",
    });
  }),
);

exports.handleAppStoreProductionNotification = onRequest(
  {
    region: "asia-northeast3",
  },
  withFunctionLogging("handleAppStoreProductionNotification", async (request, response) => {
    await handleAppStoreNotificationRequest({
      request,
      response,
      expectedEnvironment: "Production",
    });
  }),
);

exports.handleGooglePlayRtdn = onMessagePublished(
  {
    topic: GOOGLE_PLAY_RTDN_TOPIC,
    region: "asia-northeast3",
  },
  withFunctionLogging("handleGooglePlayRtdn", handleGooglePlayRtdnEvent),
);
