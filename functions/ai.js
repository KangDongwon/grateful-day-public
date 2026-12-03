const { onCall, onRequest, HttpsError } = require("firebase-functions/v2/https");
const { defineSecret } = require("firebase-functions/params");

const {
  admin,
  db,
  logger,
  appCollections,
  calculateJournalScore,
  endOfDayUtc,
  formatUtcDateKey,
  buildJournalEntryId,
  PUBLIC_JOURNAL_INDEXES_DOC,
  DEBUG_PUBLIC_JOURNAL_INDEXES_DOC,
  withFunctionLogging,
} = require("./common");

const { patchEntryInPublicIndex } = require("./public_journal_index");
const { permanentlyDeleteRequestedAccount } = require("./accounts");

const AI_ACCOUNT_CREATION_TOKEN_SECRET = defineSecret("AI_ACCOUNT_CREATION_TOKEN");

// ---------- request helpers ----------
function sendJson(response, statusCode, body) {
  response.status(statusCode).json(body);
}

function readBearerToken(request) {
  const authorization = request.get("authorization") || "";
  const [scheme, token] = authorization.split(" ");
  if (scheme?.toLowerCase() !== "bearer" || !token?.trim()) {
    return null;
  }
  return token.trim();
}

function readAiAccountCreationToken(request) {
  const bearerToken = readBearerToken(request);
  if (bearerToken) {
    return bearerToken;
  }

  const headerToken = request.get("x-ai-account-token");
  if (typeof headerToken === "string" && headerToken.trim()) {
    return headerToken.trim();
  }

  return null;
}

function normalizeOptionalString(value) {
  if (typeof value !== "string") {
    return null;
  }
  const normalized = value.trim();
  return normalized ? normalized : null;
}

function normalizeAiAccountCreationPayload(body) {
  return {
    nickname: normalizeOptionalString(body?.nickname),
    countryCode: normalizeOptionalString(body?.countryCode),
    photoPath: normalizeOptionalString(body?.photoPath),
    bio: normalizeOptionalString(body?.bio),
    aiStyle: normalizeOptionalString(body?.aiStyle),
    uid: normalizeOptionalString(body?.uid),
    useDebugCollections: body?.useDebugCollections === true,
  };
}

// ---------- AI account ----------
class AiAccountError extends Error {
  constructor(code, httpStatus, extra) {
    super(code);
    this.code = code;
    this.httpStatus = httpStatus;
    if (extra) Object.assign(this, extra);
  }
}

function aiAccountErrorToHttpsCode(err) {
  switch (err.httpStatus) {
    case 400: return "invalid-argument";
    case 409: return "already-exists";
    default: return "internal";
  }
}

// Create an AI user document. Validates nickname, optionally accepts a
// specific uid (otherwise auto-generates). Throws AiAccountError for
// validation/business failures.
async function createAiAccountCore({ nickname, countryCode, photoPath, bio, aiStyle, uid, useDebugCollections }) {
  if (!nickname) {
    throw new AiAccountError("nickname_required", 400);
  }

  const collections = appCollections(useDebugCollections);
  const userRef = uid
    ? db.collection(collections.users).doc(uid)
    : db.collection(collections.users).doc();
  const existingSnapshot = await userRef.get();

  if (existingSnapshot.exists) {
    throw new AiAccountError("uid_already_exists", 409, { uid: userRef.id });
  }

  const docData = {
    uid: userRef.id,
    nickname,
    countryCode: countryCode ?? "",
    // AI 계정은 users 에 journalWrittenCount 유지 (관리자페이지 호환).
    // 일반 계정의 replyWrittenCount/inviteCount 는 user_private 로 이동했으나
    // AI 는 user_private doc 자체가 없음 → 두 필드는 초기화 안 함.
    journalWrittenCount: 0,
    isAI: true,
    version: 0,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  };
  if (photoPath) docData.photoPath = photoPath;
  if (bio) docData.bio = bio;
  if (aiStyle) docData.aiStyle = aiStyle;

  await userRef.set(docData);

  // app_config/runtime 의 aiInfo 동기화 — 클라가 캐시 prune 에 사용.
  await db.collection("app_config").doc("runtime").set({
    aiInfo: { [userRef.id]: { profileUpdatedAt: admin.firestore.FieldValue.serverTimestamp() } },
  }, { merge: true });

  logger.info("Created AI account.", {
    uid: userRef.id,
    collection: collections.users,
    useDebugCollections,
  });

  return {
    uid: userRef.id,
    path: userRef.path,
    nickname,
    countryCode: countryCode ?? "",
    photoPath: photoPath ?? null,
    bio: bio ?? null,
    aiStyle: aiStyle ?? null,
  };
}

async function handleCreateAiAccountRequest(request, response) {
  if (request.method !== "POST") {
    response.set("allow", "POST");
    sendJson(response, 405, { ok: false, error: "method_not_allowed" });
    return;
  }

  const expectedToken = AI_ACCOUNT_CREATION_TOKEN_SECRET.value();
  if (!expectedToken) {
    logger.error("AI account creation token secret is not configured.");
    sendJson(response, 500, { ok: false, error: "server_not_configured" });
    return;
  }

  const providedToken = readAiAccountCreationToken(request);
  if (providedToken !== expectedToken) {
    sendJson(response, 401, { ok: false, error: "unauthorized" });
    return;
  }

  try {
    const payload = normalizeAiAccountCreationPayload(request.body);
    const result = await createAiAccountCore(payload);
    sendJson(response, 200, {
      ok: true,
      uid: result.uid,
      path: result.path,
      user: {
        uid: result.uid,
        nickname: result.nickname,
        countryCode: result.countryCode,
        photoPath: result.photoPath,
        isAI: true,
      },
    });
  } catch (err) {
    if (err instanceof AiAccountError) {
      const body = { ok: false, error: err.code };
      if (err.uid) body.uid = err.uid;
      sendJson(response, err.httpStatus, body);
      return;
    }
    throw err;
  }
}

// ---------- AI journal entry ----------
class AiJournalError extends Error {
  constructor(code, httpStatus) {
    super(code);
    this.code = code;
    this.httpStatus = httpStatus;
  }
}

// Upsert today's public journal entry for an AI account. writtenAt is always
// server-now. If today's entry exists, update content only; otherwise create
// a new entry and bump journalWrittenCount. Always sets lastJournalWrittenAt
// on the user doc. Throws AiJournalError for validation/business failures.
async function upsertAiTodayJournalEntry({ uid, content, useDebugCollections }) {
  if (!uid) {
    throw new AiJournalError("uid_required", 400);
  }
  if (!content) {
    throw new AiJournalError("content_required", 400);
  }

  const writtenAt = new Date();
  const collections = appCollections(useDebugCollections);
  const userRef = db.collection(collections.users).doc(uid);
  const userSnapshot = await userRef.get();

  if (!userSnapshot.exists) {
    throw new AiJournalError("user_not_found", 404);
  }
  const userData = userSnapshot.data() || {};
  if (userData.isAI !== true) {
    throw new AiJournalError("not_an_ai_user", 403);
  }

  const entryId = buildJournalEntryId(uid, writtenAt);
  const entryRef = db.collection(collections.publicJournalEntries).doc(entryId);
  const existingEntry = await entryRef.get();
  const isUpdate = existingEntry.exists;
  const contentLength = Array.from(content).length;
  const score = calculateJournalScore({
    commentCount: isUpdate ? (existingEntry.data()?.commentCount ?? 0) : 0,
    contentLength,
  });
  const aiStyleSnapshot = typeof userData.aiStyle === "string" && userData.aiStyle
    ? userData.aiStyle
    : null;
  const visibleUntil = isUpdate ? null : endOfDayUtc(writtenAt, 1);

  const dateKey = formatUtcDateKey(writtenAt);
  const yearRef = userRef.collection("journal_dates").doc(dateKey.year);
  const runtimeRef = db.collection("app_config").doc("runtime");

  // 일기 entry 의 updatedAt 미러 — 같은 트랜잭션 안의 serverTimestamp() 들은
  // 모두 같은 commit 시각으로 해석됨. nested merge 라 다른 월/일은 보존.
  const yearPayload = {
    year: dateKey.year,
    months: {
      [dateKey.month]: {
        [dateKey.day]: {
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        },
      },
    },
  };
  // profileUpdatedAt: users doc 이 갱신됨 (nickname/bio 등 프로필 데이터 포함).
  // journalDatesUpdatedAt: 이 AI 의 journal_dates 서브컬렉션이 갱신됨 (dates 캐시 무효화 신호).
  const runtimePayload = {
    aiInfo: {
      [userRef.id]: {
        profileUpdatedAt: admin.firestore.FieldValue.serverTimestamp(),
        journalDatesUpdatedAt: admin.firestore.FieldValue.serverTimestamp(),
      },
    },
  };
  const userPayload = {
    lastJournalWrittenAt: admin.firestore.Timestamp.fromDate(writtenAt),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  };
  if (!isUpdate) {
    userPayload.journalWrittenCount = admin.firestore.FieldValue.increment(1);
    // 삭제 시 lastJournalWrittenAt 복원용 백업. 기존 값이 없으면 delete 로
    // "이전에 아무 것도 없었음" 을 명시적으로 표기.
    const prevLast = userData.lastJournalWrittenAt;
    userPayload.previousJournalWrittenAt = prevLast != null
      ? prevLast
      : admin.firestore.FieldValue.delete();
  }

  let entryPayload;
  if (isUpdate) {
    entryPayload = {
      content,
      contentLength,
      score,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    };
    if (aiStyleSnapshot) entryPayload.authorAiStyle = aiStyleSnapshot;
  } else {
    entryPayload = {
      id: entryId,
      authUid: uid,
      authorNickname: userData.nickname ?? "",
      authorProfilePath: userData.photoPath ?? null,
      authorCountryCode: userData.countryCode ?? "",
      content,
      contentStyleRanges: [],
      contentLength,
      writtenAt: admin.firestore.Timestamp.fromDate(writtenAt),
      visibleUntil: admin.firestore.Timestamp.fromDate(visibleUntil),
      commentCount: 0,
      score,
      isReported: false,
      isAI: true,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    };
    if (aiStyleSnapshot) entryPayload.authorAiStyle = aiStyleSnapshot;
  }

  await db.runTransaction(async (tx) => {
    if (isUpdate) tx.set(entryRef, entryPayload, { merge: true });
    else tx.set(entryRef, entryPayload);
    tx.set(userRef, userPayload, { merge: true });
    tx.set(yearRef, yearPayload, { merge: true });
    tx.set(runtimeRef, runtimePayload, { merge: true });
  });

  if (isUpdate) {
    // 인덱스에 entry 있으면 contentLength + updatedAt 갱신 (today AI entry 는
    // 항상 visibleUntil > now 라 currently public). create 분기는
    // syncPublicIndexOnEntryCreated 가 인덱스에 추가하므로 별도 patch 불필요.
    try {
      const indexDocId = useDebugCollections
        ? DEBUG_PUBLIC_JOURNAL_INDEXES_DOC
        : PUBLIC_JOURNAL_INDEXES_DOC;
      await patchEntryInPublicIndex({
        indexDocId,
        entryId,
        contentLength,
      });
    } catch (err) {
      logger.error("upsertAiTodayJournalEntry: index patch failed", {
        entryId, error: err?.message,
      });
    }
  }

  logger.info(
    isUpdate ? "Updated AI journal entry." : "Created AI journal entry.",
    {
      uid, entryId, collection: collections.publicJournalEntries,
      contentLength, useDebugCollections,
    },
  );
  const result = {
    entryId,
    contentLength,
    mode: isUpdate ? "updated" : "created",
    writtenAt,
    entryPath: entryRef.path,
    score,
  };
  if (!isUpdate) result.visibleUntil = visibleUntil;
  return result;
}

function aiJournalErrorToHttpsCode(err) {
  switch (err.httpStatus) {
    case 400: return "invalid-argument";
    case 403: return "failed-precondition";
    case 404: return "not-found";
    default: return "internal";
  }
}

async function handleCreateAiJournalEntryRequest(request, response) {
  if (request.method !== "POST") {
    response.set("allow", "POST");
    sendJson(response, 405, { ok: false, error: "method_not_allowed" });
    return;
  }

  const expectedToken = AI_ACCOUNT_CREATION_TOKEN_SECRET.value();
  if (!expectedToken) {
    logger.error("AI account creation token secret is not configured.");
    sendJson(response, 500, { ok: false, error: "server_not_configured" });
    return;
  }

  const providedToken = readAiAccountCreationToken(request);
  if (providedToken !== expectedToken) {
    sendJson(response, 401, { ok: false, error: "unauthorized" });
    return;
  }

  try {
    const result = await upsertAiTodayJournalEntry({
      uid: normalizeOptionalString(request.body?.uid),
      content: typeof request.body?.content === "string"
        ? request.body.content.trim()
        : "",
      useDebugCollections: request.body?.useDebugCollections === true,
    });
    sendJson(response, 200, {
      ok: true,
      entryId: result.entryId,
      path: result.entryPath,
      mode: result.mode,
      writtenAt: result.writtenAt.toISOString(),
      visibleUntil: result.visibleUntil ? result.visibleUntil.toISOString() : null,
      contentLength: result.contentLength,
      score: result.score,
    });
  } catch (err) {
    if (err instanceof AiJournalError) {
      sendJson(response, err.httpStatus, { ok: false, error: err.code });
      return;
    }
    throw err;
  }
}

// ---------- admin claim ----------
async function resolveAdminTargetUid({ uid, email }) {
  if (uid) {
    return uid;
  }
  if (email) {
    const userRecord = await admin.auth().getUserByEmail(email);
    return userRecord.uid;
  }
  return null;
}

async function handleAdminSetClaimRequest(request, response) {
  if (request.method !== "POST") {
    response.set("allow", "POST");
    sendJson(response, 405, { ok: false, error: "method_not_allowed" });
    return;
  }

  const expectedToken = AI_ACCOUNT_CREATION_TOKEN_SECRET.value();
  if (!expectedToken) {
    logger.error("Admin token secret is not configured.");
    sendJson(response, 500, { ok: false, error: "server_not_configured" });
    return;
  }

  if (readAiAccountCreationToken(request) !== expectedToken) {
    sendJson(response, 401, { ok: false, error: "unauthorized" });
    return;
  }

  const uid = normalizeOptionalString(request.body?.uid);
  const email = normalizeOptionalString(request.body?.email);
  // Defaults to granting admin; pass admin:false to revoke.
  const adminFlag = request.body?.admin !== false;

  if (!uid && !email) {
    sendJson(response, 400, { ok: false, error: "uid_or_email_required" });
    return;
  }

  try {
    const targetUid = await resolveAdminTargetUid({ uid, email });
    if (!targetUid) {
      sendJson(response, 404, { ok: false, error: "user_not_found" });
      return;
    }
    const existing = (await admin.auth().getUser(targetUid)).customClaims ?? {};
    await admin
      .auth()
      .setCustomUserClaims(targetUid, { ...existing, admin: adminFlag });
    logger.info("Admin claim updated.", { uid: targetUid, admin: adminFlag });
    sendJson(response, 200, { ok: true, uid: targetUid, admin: adminFlag });
  } catch (error) {
    logger.error("Admin set claim failed.", error);
    sendJson(response, 500, { ok: false, error: "update_failed" });
  }
}

// ---------- exports ----------
exports.createAiAccount = onRequest(
  {
    region: "asia-northeast3",
    secrets: [AI_ACCOUNT_CREATION_TOKEN_SECRET],
  },
  withFunctionLogging("createAiAccount", handleCreateAiAccountRequest),
);

// AI 계정의 오늘 일기 삭제 — public entry + users doc journalWrittenCount +
// journal_dates 의 오늘 day + public index 를 모두 정리.
async function deleteAiTodayJournalEntry({ uid, useDebugCollections }) {
  if (!uid) {
    throw new AiJournalError("uid_required", 400);
  }
  const collections = appCollections(useDebugCollections);
  const userRef = db.collection(collections.users).doc(uid);
  const userSnap = await userRef.get();
  if (!userSnap.exists) {
    throw new AiJournalError("user_not_found", 404);
  }
  if ((userSnap.data() || {}).isAI !== true) {
    throw new AiJournalError("not_an_ai_user", 403);
  }

  const writtenAt = new Date();
  const entryId = buildJournalEntryId(uid, writtenAt);
  const entryRef = db.collection(collections.publicJournalEntries).doc(entryId);
  const dateKey = formatUtcDateKey(writtenAt);
  const yearRef = userRef.collection("journal_dates").doc(dateKey.year);
  const runtimeRef = db.collection("app_config").doc("runtime");

  await db.runTransaction(async (tx) => {
    const [entrySnap, freshUserSnap, yearSnap] = await Promise.all([
      tx.get(entryRef),
      tx.get(userRef),
      tx.get(yearRef),
    ]);
    if (!entrySnap.exists) {
      throw new AiJournalError("entry_not_found", 404);
    }
    // upsert 가 저장해둔 previousJournalWrittenAt 로 lastJournalWrittenAt 복원.
    // previous 필드 자체는 사용 후 제거 → 다음 create 때 다시 백업됨.
    const prev = (freshUserSnap.data() || {}).previousJournalWrittenAt;
    const userPayload = {
      journalWrittenCount: admin.firestore.FieldValue.increment(-1),
      lastJournalWrittenAt: prev != null
        ? prev
        : admin.firestore.FieldValue.delete(),
      previousJournalWrittenAt: admin.firestore.FieldValue.delete(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    };

    tx.delete(entryRef);
    tx.set(userRef, userPayload, { merge: true });
    if (yearSnap.exists) {
      tx.update(yearRef, {
        [`months.${dateKey.month}.${dateKey.day}`]:
          admin.firestore.FieldValue.delete(),
      });
    }
    tx.set(runtimeRef, {
      aiInfo: {
        [uid]: {
          profileUpdatedAt: admin.firestore.FieldValue.serverTimestamp(),
          journalDatesUpdatedAt: admin.firestore.FieldValue.serverTimestamp(),
        },
      },
    }, { merge: true });
  });

  // Public 인덱스에서 제거. 인덱스 patch 실패는 로그만 (본체는 이미 지워짐).
  try {
    const indexDocId = useDebugCollections
      ? DEBUG_PUBLIC_JOURNAL_INDEXES_DOC
      : PUBLIC_JOURNAL_INDEXES_DOC;
    await removeEntryFromPublicIndex({ indexDocId, entryId });
  } catch (err) {
    logger.error("deleteAiTodayJournalEntry: index remove failed", {
      entryId,
      error: err?.message,
    });
  }

  logger.info("Deleted AI today journal entry.", {
    uid,
    entryId,
    collection: collections.publicJournalEntries,
    useDebugCollections,
  });
  return { entryId };
}

exports.createAiJournalEntryByAdmin = onCall(
  { region: "asia-northeast3", enforceAppCheck: true },
  withFunctionLogging("createAiJournalEntryByAdmin", async (request) => {
    if (!request.auth?.uid) {
      throw new HttpsError("unauthenticated", "Authentication required.");
    }
    if (request.auth.token?.admin !== true) {
      throw new HttpsError("permission-denied", "Admin only.");
    }

    try {
      const result = await upsertAiTodayJournalEntry({
        uid: normalizeOptionalString(request.data?.uid),
        content: typeof request.data?.content === "string"
          ? request.data.content.trim()
          : "",
        useDebugCollections: request.data?.useDebugCollections === true,
      });
      return {
        entryId: result.entryId,
        contentLength: result.contentLength,
        mode: result.mode,
        writtenAt: result.writtenAt.toISOString(),
        visibleUntil: result.visibleUntil
          ? result.visibleUntil.toISOString()
          : null,
      };
    } catch (err) {
      if (err instanceof AiJournalError) {
        throw new HttpsError(aiJournalErrorToHttpsCode(err), err.code);
      }
      throw err;
    }
  }),
);

exports.deleteAiJournalEntryByAdmin = onCall(
  { region: "asia-northeast3", enforceAppCheck: true },
  withFunctionLogging("deleteAiJournalEntryByAdmin", async (request) => {
    if (!request.auth?.uid) {
      throw new HttpsError("unauthenticated", "Authentication required.");
    }
    if (request.auth.token?.admin !== true) {
      throw new HttpsError("permission-denied", "Admin only.");
    }

    try {
      const result = await deleteAiTodayJournalEntry({
        uid: normalizeOptionalString(request.data?.uid),
        useDebugCollections: request.data?.useDebugCollections === true,
      });
      return { entryId: result.entryId };
    } catch (err) {
      if (err instanceof AiJournalError) {
        throw new HttpsError(aiJournalErrorToHttpsCode(err), err.code);
      }
      throw err;
    }
  }),
);

exports.deleteAiAccountByAdmin = onCall(
  { region: "asia-northeast3", enforceAppCheck: true },
  withFunctionLogging("deleteAiAccountByAdmin", async (request) => {
    if (!request.auth?.uid) {
      throw new HttpsError("unauthenticated", "Authentication required.");
    }
    if (request.auth.token?.admin !== true) {
      throw new HttpsError("permission-denied", "Admin only.");
    }
    const uid = normalizeOptionalString(request.data?.uid);
    if (!uid) {
      throw new HttpsError("invalid-argument", "uid is required.");
    }
    const useDebugCollections = request.data?.useDebugCollections === true;
    const collections = appCollections(useDebugCollections);

    // AI 계정만 허용 — 일반 계정 실수 삭제 방지.
    const userSnap = await db.collection(collections.users).doc(uid).get();
    if (!userSnap.exists) {
      throw new HttpsError("not-found", "AI account not found.");
    }
    if (userSnap.data()?.isAI !== true) {
      throw new HttpsError(
        "failed-precondition",
        "Target is not an AI account.",
      );
    }

    // 동일 정리 경로 재사용 — public/archive journal, user_private 하위, users
    // 문서까지 정리. AI 는 auth 계정 없음 → auth().deleteUser 는 not-found 로
    // 무시됨.
    await permanentlyDeleteRequestedAccount({ uid, collections });

    // app_config/runtime 의 aiInfo 에서도 키 제거.
    await db.collection("app_config").doc("runtime").update({
      [`aiInfo.${uid}`]: admin.firestore.FieldValue.delete(),
    }).catch((error) => {
      logger.warn("deleteAiAccountByAdmin: runtime sync delete failed", {
        uid,
        error: error?.message,
      });
    });

    return { ok: true, uid };
  }),
);

exports.createAiAccountByAdmin = onCall(
  { region: "asia-northeast3", enforceAppCheck: true },
  withFunctionLogging("createAiAccountByAdmin", async (request) => {
    if (!request.auth?.uid) {
      throw new HttpsError("unauthenticated", "Authentication required.");
    }
    if (request.auth.token?.admin !== true) {
      throw new HttpsError("permission-denied", "Admin only.");
    }

    try {
      const result = await createAiAccountCore({
        nickname: normalizeOptionalString(request.data?.nickname),
        countryCode: normalizeOptionalString(request.data?.countryCode),
        photoPath: normalizeOptionalString(request.data?.photoPath),
        bio: normalizeOptionalString(request.data?.bio),
        aiStyle: normalizeOptionalString(request.data?.aiStyle),
        // Admin always auto-generates uid.
        useDebugCollections: request.data?.useDebugCollections === true,
      });
      return {
        uid: result.uid,
        nickname: result.nickname,
        countryCode: result.countryCode,
      };
    } catch (err) {
      if (err instanceof AiAccountError) {
        throw new HttpsError(aiAccountErrorToHttpsCode(err), err.code);
      }
      throw err;
    }
  }),
);

exports.createAiJournalEntry = onRequest(
  {
    region: "asia-northeast3",
    secrets: [AI_ACCOUNT_CREATION_TOKEN_SECRET],
  },
  withFunctionLogging("createAiJournalEntry", handleCreateAiJournalEntryRequest),
);

exports.adminSetClaim = onRequest(
  {
    region: "asia-northeast3",
    secrets: [AI_ACCOUNT_CREATION_TOKEN_SECRET],
  },
  withFunctionLogging("adminSetClaim", handleAdminSetClaimRequest),
);
