const { onCall } = require("firebase-functions/v2/https");
const {
  onDocumentCreated,
  onDocumentUpdated,
} = require("firebase-functions/v2/firestore");

const {
  admin,
  db,
  logger,
  HttpsError,
  INVITE_HISTORIES_COLLECTION,
  DEBUG_INVITE_HISTORIES_COLLECTION,
  USERS_COLLECTION,
  DEBUG_USERS_COLLECTION,
  USER_PRIVATE_COLLECTION,
  DEBUG_USER_PRIVATE_COLLECTION,
  dateFromTimestamp,
  sameUtcCalendarDay,
  endOfDayUtc,
  appCollections,
  loadProfileSnapshots,
  inviteError,
  inviteArgumentError,
  withFunctionLogging,
} = require("./common");

function buildInviteCode(uid, createdAt) {
  const crypto = require("node:crypto");
  return crypto.createHash("sha256")
    .update(`${uid}_${createdAt.toISOString()}`)
    .digest("hex")
    .slice(0, 8)
    .toUpperCase();
}

function isInviteHistoryTypeEligible(type) {
  return type === "signup_invited" ||
    type === "reactivation_invited" ||
    type === "privilege_restored";
}

function normalizeInviteCode(code) {
  if (typeof code !== "string") {
    throw inviteArgumentError("empty");
  }
  const normalized = code.trim().toUpperCase();
  if (!normalized) {
    throw inviteArgumentError("empty");
  }
  return normalized;
}

function inviteCodeSnapshotToResponse(snapshot) {
  const data = snapshot.data() || {};
  return {
    inviteCodeId: data.inviteCodeId ?? snapshot.id,
    code: data.code ?? "",
    creatorUid: data.creatorUid ?? "",
    createdAt: dateFromTimestamp(data.createdAt)?.toISOString() ?? null,
    expiresAt: dateFromTimestamp(data.expiresAt)?.toISOString() ?? null,
    status: data.status ?? "invalidated",
    usedByUid: data.usedByUid ?? null,
    usedAt: dateFromTimestamp(data.usedAt)?.toISOString() ?? null,
    usageType: data.usageType ?? null,
  };
}

async function findInviteCodeDocByCode({ code, collections }) {
  const querySnapshot = await db.collection(collections.inviteCodes)
    .where("code", "==", code)
    .limit(1)
    .get();
  if (querySnapshot.empty) {
    throw inviteError("not_found");
  }
  return querySnapshot.docs[0].ref;
}

function ensureInviteCodeIsUsable(snapshot, now) {
  if (!snapshot.exists) {
    throw inviteError("not_found");
  }
  const data = snapshot.data() || {};
  if (data.status !== "active") {
    throw inviteError("inactive");
  }
  if (typeof data.usedByUid === "string" && data.usedByUid.trim()) {
    throw inviteError("used");
  }
  const expiresAt = dateFromTimestamp(data.expiresAt);
  if (!(expiresAt instanceof Date) || expiresAt.getTime() <= now.getTime()) {
    throw inviteError("expired");
  }
  return data;
}

async function fetchUsedInviterUids({ targetUid, collections }) {
  const snapshot = await db.collection(collections.inviteHistories)
    .where("targetUid", "==", targetUid)
    .where("type", "in", [
      "signup_invited",
      "reactivation_invited",
      "privilege_restored",
    ])
    .get();
  return new Set(
    snapshot.docs
      .map((doc) => `${doc.data().sourceUid ?? ""}`.trim())
      .filter((uid) => uid),
  );
}

function assertInviteCreatorCanIssue(profileData) {
  if (!profileData?.emailVerified) {
    throw inviteError("creator_email_unverified");
  }
  if ((profileData.status ?? "active") !== "active") {
    throw inviteError("creator_inactive");
  }
  if (profileData.invitePrivilegeEnabled === false) {
    throw inviteError("locked_invitees");
  }
}

async function validateInviteCodeOrThrow({
  uid,
  code,
  forReactivation,
  useDebugCollections,
}) {
  const collections = appCollections(useDebugCollections);
  const normalizedCode = normalizeInviteCode(code);
  const inviteCodeRef = await findInviteCodeDocByCode({
    code: normalizedCode,
    collections,
  });
  const inviteCodeSnapshot = await inviteCodeRef.get();
  const inviteCodeData = ensureInviteCodeIsUsable(inviteCodeSnapshot, new Date());

  const creatorPrivateSnapshot = await db
    .collection(collections.userPrivate)
    .doc(inviteCodeData.creatorUid)
    .get();
  assertInviteCreatorCanIssue(creatorPrivateSnapshot.data() || {});

  if (forReactivation) {
    const { userSnapshot } = await loadProfileSnapshots({ uid, collections });
    if (!userSnapshot.exists) {
      throw inviteError("missing_profile");
    }
    // 관리자가 생성한 코드는 재사용 제한 예외 — 유저가 예전에 관리자 코드로
    // 가입했더라도 관리자 코드로 재활성 가능.
    const creatorAuth = await admin.auth().getUser(inviteCodeData.creatorUid);
    const isAdminCreator = creatorAuth.customClaims?.admin === true;
    if (!isAdminCreator) {
      const usedInviterUids = await fetchUsedInviterUids({ targetUid: uid, collections });
      if (usedInviterUids.has(inviteCodeData.creatorUid)) {
        throw inviteError("already_used_inviter");
      }
    }
  }

  return {
    collections,
    normalizedCode,
    inviteCodeRef,
    inviteCodeSnapshot,
    inviteCodeData,
  };
}

async function completeInviteCodeConsumption({
  uid,
  code,
  useDebugCollections,
  usageType,
  onApply,
}) {
  const collections = appCollections(useDebugCollections);
  const normalizedCode = normalizeInviteCode(code);
  const inviteCodeRef = await findInviteCodeDocByCode({
    code: normalizedCode,
    collections,
  });
  const now = new Date();

  return db.runTransaction(async (transaction) => {
    const inviteCodeSnapshot = await transaction.get(inviteCodeRef);
    const inviteCodeData = ensureInviteCodeIsUsable(inviteCodeSnapshot, now);
    const creatorPrivateRef = db
      .collection(collections.userPrivate)
      .doc(inviteCodeData.creatorUid);
    const creatorPrivateSnapshot = await transaction.get(creatorPrivateRef);
    assertInviteCreatorCanIssue(creatorPrivateSnapshot.data() || {});

    await onApply({
      transaction,
      now,
      collections,
      inviteCodeRef,
      inviteCodeData,
    });

    transaction.set(inviteCodeRef, {
      status: "used",
      usedByUid: uid,
      usedAt: admin.firestore.Timestamp.fromDate(now),
      usageType,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    }, { merge: true });

    return inviteCodeSnapshotToResponse({
      id: inviteCodeSnapshot.id,
      data: () => ({
        ...inviteCodeData,
        status: "used",
        usedByUid: uid,
        usedAt: admin.firestore.Timestamp.fromDate(now),
        usageType,
      }),
    });
  });
}

// 트리거에서 어느 모드 (debug/prod) 의 user 문서인지 모를 때 양쪽 후보를 조회.
async function resolveUserDocRefs(uid) {
  const publicCandidates = [
    db.collection(DEBUG_USERS_COLLECTION).doc(uid),
    db.collection(USERS_COLLECTION).doc(uid),
  ];
  const privateCandidates = [
    db.collection(DEBUG_USER_PRIVATE_COLLECTION).doc(uid),
    db.collection(USER_PRIVATE_COLLECTION).doc(uid),
  ];

  const [publicSnapshots, privateSnapshots] = await Promise.all([
    Promise.all(publicCandidates.map((ref) => ref.get())),
    Promise.all(privateCandidates.map((ref) => ref.get())),
  ]);

  const publicIndex = publicSnapshots.findIndex((snapshot) => snapshot.exists);
  const privateIndex = privateSnapshots.findIndex((snapshot) => snapshot.exists);

  return {
    publicRef: publicIndex >= 0 ? publicCandidates[publicIndex] : publicCandidates[1],
    privateRef: privateIndex >= 0 ? privateCandidates[privateIndex] : privateCandidates[1],
  };
}

function makeInviteCountIncrementTrigger({
  name,
  historiesCollection,
}) {
  return onDocumentCreated(
    {
      document: `${historiesCollection}/{historyId}`,
      region: "asia-northeast3",
    },
    withFunctionLogging(name, async (event) => {
      const snapshot = event.data;
      if (!snapshot) {
        return;
      }

      const data = snapshot.data() || {};
      if (!isInviteHistoryTypeEligible(data.type)) {
        return;
      }

      const sourceUid = typeof data.sourceUid === "string" ? data.sourceUid.trim() : "";
      if (!sourceUid) {
        logger.warn("Skipping invite count increment because sourceUid is missing.", {
          historyId: snapshot.id,
        });
        return;
      }

      const { privateRef } = await resolveUserDocRefs(sourceUid);
      await privateRef.set({
        inviteCount: admin.firestore.FieldValue.increment(1),
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      }, { merge: true });
    }),
  );
}

function makeHandleInviteHistoryBlockedUpdate({ name, historiesCollection }) {
  return onDocumentUpdated(
    {
      document: `${historiesCollection}/{historyId}`,
      region: "asia-northeast3",
    },
    withFunctionLogging(name, async (event) => {
      const beforeData = event.data?.before.data() || {};
      const afterData = event.data?.after.data() || {};

      if (!isInviteHistoryTypeEligible(afterData.type)) {
        return;
      }

      const beforeStatus = typeof beforeData.targetStatus === "string"
        ? beforeData.targetStatus
        : null;
      const afterStatus = typeof afterData.targetStatus === "string"
        ? afterData.targetStatus
        : null;

      if (beforeStatus === "blocked" || afterStatus !== "blocked") {
        return;
      }

      const sourceUid = typeof afterData.sourceUid === "string"
        ? afterData.sourceUid.trim()
        : "";
      if (!sourceUid) {
        logger.warn("Skipping locked invitee update because sourceUid is missing.", {
          historyId: event.data?.after.id ?? null,
        });
        return;
      }

      const { privateRef } = await resolveUserDocRefs(sourceUid);
      await db.runTransaction(async (transaction) => {
        const privateSnapshot = await transaction.get(privateRef);
        const lockedInviteeCount = Math.max(
          0,
          Number(privateSnapshot.data()?.lockedInviteeCount ?? 0),
        ) + 1;
        const updateData = {
          lockedInviteeCount,
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        };
        if (lockedInviteeCount > 3) {
          updateData.invitePrivilegeEnabled = false;
        }
        transaction.set(privateRef, updateData, { merge: true });
      });
    }),
  );
}

// ---------- exports ----------

exports.validateInviteCode = onCall({ region: "asia-northeast3", enforceAppCheck: true }, withFunctionLogging("validateInviteCode", async (request) => {
  if (!request.auth?.uid) {
    throw new HttpsError("unauthenticated", "Authentication required.");
  }

  const result = await validateInviteCodeOrThrow({
    uid: request.auth.uid,
    code: request.data?.code,
    forReactivation: request.data?.forReactivation === true,
    useDebugCollections: request.data?.useDebugCollections === true,
  });

  return inviteCodeSnapshotToResponse(result.inviteCodeSnapshot);
}));

exports.generateInviteCode = onCall({ region: "asia-northeast3", enforceAppCheck: true }, withFunctionLogging("generateInviteCode", async (request) => {
  if (!request.auth?.uid) {
    throw new HttpsError("unauthenticated", "Authentication required.");
  }

  const uid = request.auth.uid;
  const useDebugCollections = request.data?.useDebugCollections === true;
  const collections = appCollections(useDebugCollections);
  const { userSnapshot, userPrivateSnapshot, userPrivateRef } =
    await loadProfileSnapshots({ uid, collections });

  if (!userSnapshot.exists) {
    throw inviteError("missing_profile");
  }

  const privateData = userPrivateSnapshot.data() || {};
  assertInviteCreatorCanIssue(privateData);

  const now = new Date();
  const existingCodeSnapshot = await db.collection(collections.inviteCodes).doc(uid).get();
  if (existingCodeSnapshot.exists) {
    const createdAt = dateFromTimestamp(existingCodeSnapshot.data()?.createdAt);
    if (createdAt && sameUtcCalendarDay(createdAt, now)) {
      throw inviteError("daily_limit");
    }
  }

  const inviteCodeRef = db.collection(collections.inviteCodes).doc(uid);
  const code = buildInviteCode(uid, now);
  const expiresAt = endOfDayUtc(now, 0);
  await db.runTransaction(async (transaction) => {
    const userPrivateSnapshot = await transaction.get(userPrivateRef);
    const userPrivateData = userPrivateSnapshot.data() || {};
    transaction.set(inviteCodeRef, {
      inviteCodeId: uid,
      creatorUid: uid,
      code,
      createdFromHashSeed: `${uid}_${now.toISOString()}`,
      createdAt: admin.firestore.Timestamp.fromDate(now),
      expiresAt: admin.firestore.Timestamp.fromDate(expiresAt),
      status: "active",
      usedByUid: null,
      usedAt: null,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    transaction.set(userPrivateRef, {
      ...(userPrivateData.firstInviteCodeCreatedAt ? {} : {
        firstInviteCodeCreatedAt: admin.firestore.Timestamp.fromDate(now),
      }),
      lastInviteCodeCreatedAt: admin.firestore.Timestamp.fromDate(now),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    }, { merge: true });
  });

  return inviteCodeSnapshotToResponse({
    id: inviteCodeRef.id,
    data: () => ({
      inviteCodeId: uid,
      creatorUid: uid,
      code,
      createdAt: admin.firestore.Timestamp.fromDate(now),
      expiresAt: admin.firestore.Timestamp.fromDate(expiresAt),
      status: "active",
      usedByUid: null,
      usedAt: null,
    }),
  });
}));

exports.completeSignupWithInviteCode = onCall({ region: "asia-northeast3", enforceAppCheck: true }, withFunctionLogging("completeSignupWithInviteCode", async (request) => {
  if (!request.auth?.uid) {
    throw new HttpsError("unauthenticated", "Authentication required.");
  }

  const uid = request.auth.uid;
  const nickname = `${request.data?.nickname ?? ""}`.trim();
  const countryCode = `${request.data?.countryCode ?? ""}`.trim();
  const photoPathValue = request.data?.photoPath;
  const photoPath = typeof photoPathValue === "string" && photoPathValue.trim()
    ? photoPathValue.trim()
    : null;

  if (!nickname || !countryCode) {
    throw inviteArgumentError("invalid_profile");
  }

  const authUser = await admin.auth().getUser(uid);
  await completeInviteCodeConsumption({
    uid,
    code: request.data?.inviteCode,
    useDebugCollections: request.data?.useDebugCollections === true,
    usageType: "signup",
    onApply: async ({ transaction, now, collections, inviteCodeData }) => {
      const userRef = db.collection(collections.users).doc(uid);
      const userPrivateRef = db.collection(collections.userPrivate).doc(uid);
      const inviteHistoryRef = db.collection(collections.inviteHistories).doc();
      const providerId = authUser.providerData[0]?.providerId ?? null;

      transaction.set(userRef, {
        uid,
        nickname,
        countryCode,
        photoPath,
        version: 0,
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
      }, { merge: true });

      transaction.set(userPrivateRef, {
        uid,
        status: "active",
        role: "user",
        provider: providerId,
        email: authUser.email ?? null,
        isAnonymous: authUser.providerData.length === 0,
        emailVerified: authUser.emailVerified,
        invitePrivilegeEnabled: true,
        currentInviterUid: inviteCodeData.creatorUid,
        lastBalanceEvaluatedAt: null,
        streakBalance: 4,
        lockedInviteeCount: 0,
        journalWrittenCount: 0,
        replyWrittenCount: 0,
        inviteCount: 0,
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
      }, { merge: true });

      transaction.set(inviteHistoryRef, {
        type: "signup_invited",
        inviteCode: inviteCodeData.code,
        sourceUid: inviteCodeData.creatorUid,
        targetUid: uid,
        targetStatus: "active",
        createdAt: admin.firestore.Timestamp.fromDate(now),
      });
    },
  });

  return { ok: true };
}));

exports.reactivateWithInviteCode = onCall({ region: "asia-northeast3", enforceAppCheck: true }, withFunctionLogging("reactivateWithInviteCode", async (request) => {
  if (!request.auth?.uid) {
    throw new HttpsError("unauthenticated", "Authentication required.");
  }

  const uid = request.auth.uid;
  const useDebugCollections = request.data?.useDebugCollections === true;
  const collections = appCollections(useDebugCollections);
  const { userSnapshot } = await loadProfileSnapshots({ uid, collections });
  if (!userSnapshot.exists) {
    throw inviteError("missing_profile");
  }

  await validateInviteCodeOrThrow({
    uid,
    code: request.data?.code,
    forReactivation: true,
    useDebugCollections,
  });

  await completeInviteCodeConsumption({
    uid,
    code: request.data?.code,
    useDebugCollections,
    usageType: "reactivation",
    onApply: async ({ transaction, now, collections, inviteCodeData }) => {
      const userPrivateRef = db.collection(collections.userPrivate).doc(uid);
      const inviteHistoryRef = db.collection(collections.inviteHistories).doc();
      const accountEventRef = db.collection(collections.accountEvents).doc();

      transaction.set(userPrivateRef, {
        status: "active",
        currentInviterUid: inviteCodeData.creatorUid,
        // 재활성 시점까지 balance 평가된 걸로 stamp — 그렇게 안 하면 다음 앱
        // 시작 시 evaluator 가 계정 생성일부터 전체 재계산 하면서 잠긴 기간
        // 미작성일이 다시 차감돼 바로 재잠금됨.
        lastBalanceEvaluatedAt: admin.firestore.Timestamp.fromDate(now),
        streakBalance: 4,
        invitePrivilegeEnabled: true,
        lockedInviteeCount: 0,
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      }, { merge: true });

      transaction.set(inviteHistoryRef, {
        type: "reactivation_invited",
        inviteCode: inviteCodeData.code,
        sourceUid: inviteCodeData.creatorUid,
        targetUid: uid,
        targetStatus: "active",
        createdAt: admin.firestore.Timestamp.fromDate(now),
      });

      transaction.set(accountEventRef, {
        type: "account_reactivated",
        uid,
        reason: "invite_code_reactivated",
        createdAt: admin.firestore.Timestamp.fromDate(now),
        relatedUid: inviteCodeData.creatorUid,
        relatedInviteCode: inviteCodeData.code,
      });
    },
  });

  return { ok: true };
}));

exports.restoreInvitePrivilegeWithInviteCode = onCall({ region: "asia-northeast3", enforceAppCheck: true }, withFunctionLogging("restoreInvitePrivilegeWithInviteCode", async (request) => {
  if (!request.auth?.uid) {
    throw new HttpsError("unauthenticated", "Authentication required.");
  }

  const uid = request.auth.uid;
  const useDebugCollections = request.data?.useDebugCollections === true;
  const collections = appCollections(useDebugCollections);
  const { userSnapshot, userPrivateSnapshot } = await loadProfileSnapshots({ uid, collections });
  if (!userSnapshot.exists) {
    throw inviteError("missing_profile");
  }
  const userPrivateData = userPrivateSnapshot.data() || {};
  if ((userPrivateData.status ?? "active") !== "active") {
    throw inviteError("blocked");
  }

  await validateInviteCodeOrThrow({
    uid,
    code: request.data?.code,
    forReactivation: true,
    useDebugCollections,
  });

  await completeInviteCodeConsumption({
    uid,
    code: request.data?.code,
    useDebugCollections,
    usageType: "privilegeRestore",
    onApply: async ({ transaction, now, collections, inviteCodeData }) => {
      const userPrivateRef = db.collection(collections.userPrivate).doc(uid);
      const inviteHistoryRef = db.collection(collections.inviteHistories).doc();
      const accountEventRef = db.collection(collections.accountEvents).doc();

      transaction.set(userPrivateRef, {
        invitePrivilegeEnabled: true,
        currentInviterUid: inviteCodeData.creatorUid,
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      }, { merge: true });

      transaction.set(inviteHistoryRef, {
        type: "privilege_restored",
        inviteCode: inviteCodeData.code,
        sourceUid: inviteCodeData.creatorUid,
        targetUid: uid,
        targetStatus: "active",
        createdAt: admin.firestore.Timestamp.fromDate(now),
      });

      transaction.set(accountEventRef, {
        type: "invite_privilege_restored",
        uid,
        reason: "invite_code_privilege_restored",
        createdAt: admin.firestore.Timestamp.fromDate(now),
        relatedUid: inviteCodeData.creatorUid,
        relatedInviteCode: inviteCodeData.code,
      });
    },
  });

  return { ok: true };
}));

exports.incrementInviteCountOnInviteHistoryCreated = makeInviteCountIncrementTrigger({
  name: "incrementInviteCountOnInviteHistoryCreated",
  historiesCollection: INVITE_HISTORIES_COLLECTION,
});

exports.incrementInviteCountOnDebugInviteHistoryCreated = makeInviteCountIncrementTrigger({
  name: "incrementInviteCountOnDebugInviteHistoryCreated",
  historiesCollection: DEBUG_INVITE_HISTORIES_COLLECTION,
});

exports.handleInviteHistoryBlockedUpdate = makeHandleInviteHistoryBlockedUpdate({
  name: "handleInviteHistoryBlockedUpdate",
  historiesCollection: INVITE_HISTORIES_COLLECTION,
});

exports.handleDebugInviteHistoryBlockedUpdate = makeHandleInviteHistoryBlockedUpdate({
  name: "handleDebugInviteHistoryBlockedUpdate",
  historiesCollection: DEBUG_INVITE_HISTORIES_COLLECTION,
});
