const { logger } = require("firebase-functions");
const { HttpsError } = require("firebase-functions/v2/https");
const admin = require("firebase-admin");

admin.initializeApp();

const db = admin.firestore();

// ---------- Collection name constants ----------
const USERS_COLLECTION = "users";
const USER_DEW_COLLECTION = "user_dew";
const DEBUG_USER_DEW_COLLECTION = "zDebug_user_dew";
const INVITE_CODES_COLLECTION = "invite_codes";
const ACCOUNT_EVENTS_COLLECTION = "account_events";
const PUBLIC_JOURNAL_ENTRIES_COLLECTION = "public_journal_entries";
// archive_journal_entries 는 이제 사용자별 하위 컬렉션.
// - AI 계정: users/{uid}/archive_journal_entries/{entryId}
// - 일반 계정: user_private/{uid}/archive_journal_entries/{entryId}
// 디버그/프로덕션 구분은 상위 컬렉션에서 처리되므로 별도 디버그 상수가 필요 없다.
const ARCHIVE_JOURNAL_ENTRIES_SUBCOLLECTION = "archive_journal_entries";
const PUBLIC_JOURNAL_COMMENTS_COLLECTION = "public_journal_comments";
// 최상위 컬렉션. doc id = `${entryId}_${uid}`.
const REACTIONS_COLLECTION = "reactions";
const DEBUG_REACTIONS_COLLECTION = "zDebug_reactions";
const DEBUG_USERS_COLLECTION = "zDebug_users";
const DEBUG_USER_PRIVATE_COLLECTION = "zDebug_user_private";
const DEBUG_JOURNAL_ENTRIES_COLLECTION = "zDebug_public_journal_entries";
const DEBUG_JOURNAL_COMMENTS_COLLECTION = "zDebug_public_journal_comments";
const DEBUG_INVITE_CODES_COLLECTION = "zDebug_invite_codes";
const DEBUG_INVITE_HISTORIES_COLLECTION = "zDebug_invite_histories";
const DEBUG_ACCOUNT_EVENTS_COLLECTION = "zDebug_account_events";
const DEBUG_REPORTS_COLLECTION = "zDebug_reports";
const DEBUG_IAP_PURCHASES_COLLECTION = "zDebug_iap_purchases";
const DEBUG_IAP_STORE_EVENTS_COLLECTION = "zDebug_iap_store_events";
const USER_PRIVATE_COLLECTION = "user_private";
const FCMS_COLLECTION = "fcms";
const SESSIONS_COLLECTION = "sessions";
const CURRENT_FCM_DOC_ID = "current";
const INVITE_HISTORIES_COLLECTION = "invite_histories";
const REPORTS_COLLECTION = "reports";
const IAP_PURCHASES_COLLECTION = "iap_purchases";
const IAP_STORE_EVENTS_COLLECTION = "iap_store_events";
const DELETED_USER_NICKNAME = "탈퇴한 사용자";
const ACCOUNT_DELETION_GRACE_PERIOD_MS = 14 * 24 * 60 * 60 * 1000;
const JOURNAL_REACTION_TYPES = ["cheer", "celebrate", "joy", "comfort", "calm", "mind"];

// 공개 일기 인덱스 (app_config doc) 식별자 + array field 이름.
const PUBLIC_JOURNAL_INDEXES_DOC = "public_journal_indexes";
const DEBUG_PUBLIC_JOURNAL_INDEXES_DOC = "zDebug_public_journal_indexes";
const PUBLIC_JOURNAL_INDEX_ARRAY_FIELD = "current";

// ---------- Journal scoring ----------
function calculateJournalScore({ commentCount, contentLength }) {
  const safeCommentCount = Number.isFinite(commentCount) ? Math.max(0, commentCount) : 0;
  const safeContentLength = Number.isFinite(contentLength) ? Math.max(0, contentLength) : 0;
  return (safeCommentCount * 20) + (Math.min(safeContentLength, 300) * 0.1);
}

// ---------- Date helpers ----------
function toUtcDateParts(date) {
  return {
    year: date.getUTCFullYear(),
    month: date.getUTCMonth(),
    day: date.getUTCDate(),
  };
}

// UTC 기준 그날의 23:59:59 (또는 [dayOffset] 일 후의) Date 인스턴스 반환.
function endOfDayUtc(date, dayOffset) {
  const parts = toUtcDateParts(date);
  return new Date(
    Date.UTC(parts.year, parts.month, parts.day + dayOffset, 23, 59, 59, 0),
  );
}

// UTC 기준 날짜 컴포넌트 — journal_dates 의 yyyy doc id, MM/DD 키, yyyymmdd 형식.
function formatUtcDateKey(date) {
  const parts = toUtcDateParts(date);
  const year = String(parts.year).padStart(4, "0");
  const month = String(parts.month + 1).padStart(2, "0");
  const day = String(parts.day).padStart(2, "0");
  return {
    year,           // "2026" — doc id
    month,          // "06"   — months map key
    day,            // "17"   — days map key
  };
}

// 클라(JournalEntry._buildId) 와 동일 알고리즘으로 entry id 재계산.
function buildJournalEntryId(uid, writtenAt) {
  const k = formatUtcDateKey(writtenAt);
  const seed = `${uid}_${k.year}${k.month}${k.day}`;
  const crypto = require("node:crypto");
  return crypto.createHash("sha256")
    .update(seed)
    .digest("hex")
    .substring(0, 32);
}

function dateFromTimestamp(value) {
  if (value?.toDate instanceof Function) {
    return value.toDate();
  }
  return null;
}

function dateFromStoreEventTime(value) {
  if (value instanceof Date) {
    return value;
  }
  if (value?.toDate instanceof Function) {
    return value.toDate();
  }
  const timestamp = Number(value);
  if (Number.isFinite(timestamp) && timestamp > 0) {
    return new Date(timestamp);
  }
  return null;
}

function sameUtcCalendarDay(left, right) {
  const leftParts = toUtcDateParts(left);
  const rightParts = toUtcDateParts(right);
  return leftParts.year === rightParts.year &&
    leftParts.month === rightParts.month &&
    leftParts.day === rightParts.day;
}

// ---------- HttpsError factories ----------
// invite-flow 에서 시작된 helper 였지만 account 흐름에서도 동일 패턴으로 throw
// 하므로 공용. code 는 client 가 details.code 로 분기.
function inviteError(code) {
  return new HttpsError("failed-precondition", code, { code });
}

function inviteArgumentError(code) {
  return new HttpsError("invalid-argument", code, { code });
}

// ---------- Profile helpers ----------
async function loadProfileSnapshots({ uid, collections }) {
  const userRef = db.collection(collections.users).doc(uid);
  const userPrivateRef = db.collection(collections.userPrivate).doc(uid);
  const [userSnapshot, userPrivateSnapshot] = await Promise.all([
    userRef.get(),
    userPrivateRef.get(),
  ]);
  return {
    userRef,
    userPrivateRef,
    userSnapshot,
    userPrivateSnapshot,
  };
}

function isDeletionRequestedProfile(profileData) {
  return (profileData?.status ?? "active") === "deletionRequested" &&
    !!dateFromTimestamp(profileData?.deletionRequestedAt);
}

// ---------- Misc helpers ----------
function countCharacters(value) {
  return Array.from(value || "").length;
}

// AI 계정 일기는 users 하위(누구나 읽기 가능), 일반 계정은 user_private 하위(본인만).
function userArchiveJournalEntriesRef(collections, { uid, isAi }) {
  const parent = isAi ? collections.users : collections.userPrivate;
  return db.collection(parent).doc(uid).collection(collections.archiveJournalEntries);
}

// useDebugCollections=true 일 때 debug prefix collection 으로 매핑된 이름 묶음.
function appCollections(useDebugCollections) {
  return {
    users: useDebugCollections ? DEBUG_USERS_COLLECTION : USERS_COLLECTION,
    userDew: useDebugCollections ? DEBUG_USER_DEW_COLLECTION : USER_DEW_COLLECTION,
    userPrivate: useDebugCollections ? DEBUG_USER_PRIVATE_COLLECTION : USER_PRIVATE_COLLECTION,
    inviteCodes: useDebugCollections ? DEBUG_INVITE_CODES_COLLECTION : INVITE_CODES_COLLECTION,
    inviteHistories: useDebugCollections ? DEBUG_INVITE_HISTORIES_COLLECTION : INVITE_HISTORIES_COLLECTION,
    accountEvents: useDebugCollections ? DEBUG_ACCOUNT_EVENTS_COLLECTION : ACCOUNT_EVENTS_COLLECTION,
    publicJournalEntries: useDebugCollections ? DEBUG_JOURNAL_ENTRIES_COLLECTION : PUBLIC_JOURNAL_ENTRIES_COLLECTION,
    // 사용자별 하위 컬렉션. userArchiveJournalEntriesRef() 헬퍼로 접근.
    archiveJournalEntries: ARCHIVE_JOURNAL_ENTRIES_SUBCOLLECTION,
    publicJournalComments: useDebugCollections ? DEBUG_JOURNAL_COMMENTS_COLLECTION : PUBLIC_JOURNAL_COMMENTS_COLLECTION,
    reports: useDebugCollections ? DEBUG_REPORTS_COLLECTION : REPORTS_COLLECTION,
    iapPurchases: useDebugCollections ? DEBUG_IAP_PURCHASES_COLLECTION : IAP_PURCHASES_COLLECTION,
    iapStoreEvents: useDebugCollections ? DEBUG_IAP_STORE_EVENTS_COLLECTION : IAP_STORE_EVENTS_COLLECTION,
  };
}

// ---------- Logging helpers ----------
function functionLogContext(firstArg, secondArg) {
  const context = {};

  if (firstArg?.auth?.uid) {
    context.uid = firstArg.auth.uid;
  }
  if (firstArg?.params && Object.keys(firstArg.params).length > 0) {
    context.params = firstArg.params;
  }
  if (firstArg?.data?.message?.messageId) {
    context.messageId = firstArg.data.message.messageId;
  }
  if (firstArg?.method) {
    context.method = firstArg.method;
  }
  if (secondArg && typeof secondArg.statusCode === "number") {
    context.httpStatus = secondArg.statusCode;
  }

  return context;
}

function errorLogContext(error) {
  return {
    errorName: error?.name ?? "Error",
    errorMessage: error?.message ?? String(error),
    errorCode: error?.code ?? null,
    errorDetails: error instanceof HttpsError ? error.details ?? null : null,
  };
}

function withFunctionLogging(functionName, handler) {
  return async (...args) => {
    const startContext = functionLogContext(args[0], args[1]);
    logger.info("Function started.", {
      functionName,
      ...startContext,
    });

    try {
      const result = await handler(...args);
      const endContext = functionLogContext(args[0], args[1]);
      const httpStatus = endContext.httpStatus;
      const status = typeof httpStatus === "number" && httpStatus >= 400
        ? "failure"
        : "success";
      const payload = {
        functionName,
        status,
        ...endContext,
      };

      if (status === "success") {
        logger.info("Function finished.", payload);
      } else {
        logger.warn("Function finished.", payload);
      }

      return result;
    } catch (error) {
      logger.error("Function finished.", {
        functionName,
        status: "failure",
        ...functionLogContext(args[0], args[1]),
        ...errorLogContext(error),
      });
      throw error;
    }
  };
}

module.exports = {
  admin,
  db,
  logger,
  HttpsError,
  // collections
  USERS_COLLECTION,
  USER_DEW_COLLECTION,
  DEBUG_USER_DEW_COLLECTION,
  INVITE_CODES_COLLECTION,
  ACCOUNT_EVENTS_COLLECTION,
  PUBLIC_JOURNAL_ENTRIES_COLLECTION,
  ARCHIVE_JOURNAL_ENTRIES_SUBCOLLECTION,
  PUBLIC_JOURNAL_COMMENTS_COLLECTION,
  REACTIONS_COLLECTION,
  DEBUG_REACTIONS_COLLECTION,
  DEBUG_USERS_COLLECTION,
  DEBUG_USER_PRIVATE_COLLECTION,
  DEBUG_JOURNAL_ENTRIES_COLLECTION,
  DEBUG_JOURNAL_COMMENTS_COLLECTION,
  DEBUG_INVITE_CODES_COLLECTION,
  DEBUG_INVITE_HISTORIES_COLLECTION,
  DEBUG_ACCOUNT_EVENTS_COLLECTION,
  DEBUG_REPORTS_COLLECTION,
  DEBUG_IAP_PURCHASES_COLLECTION,
  DEBUG_IAP_STORE_EVENTS_COLLECTION,
  USER_PRIVATE_COLLECTION,
  FCMS_COLLECTION,
  SESSIONS_COLLECTION,
  CURRENT_FCM_DOC_ID,
  INVITE_HISTORIES_COLLECTION,
  REPORTS_COLLECTION,
  IAP_PURCHASES_COLLECTION,
  IAP_STORE_EVENTS_COLLECTION,
  DELETED_USER_NICKNAME,
  ACCOUNT_DELETION_GRACE_PERIOD_MS,
  JOURNAL_REACTION_TYPES,
  PUBLIC_JOURNAL_INDEXES_DOC,
  DEBUG_PUBLIC_JOURNAL_INDEXES_DOC,
  PUBLIC_JOURNAL_INDEX_ARRAY_FIELD,
  // scoring
  calculateJournalScore,
  // date helpers
  toUtcDateParts,
  endOfDayUtc,
  formatUtcDateKey,
  buildJournalEntryId,
  dateFromTimestamp,
  dateFromStoreEventTime,
  sameUtcCalendarDay,
  // https error factories
  inviteError,
  inviteArgumentError,
  // profile
  loadProfileSnapshots,
  isDeletionRequestedProfile,
  // misc
  countCharacters,
  appCollections,
  userArchiveJournalEntriesRef,
  // logging
  functionLogContext,
  errorLogContext,
  withFunctionLogging,
};
