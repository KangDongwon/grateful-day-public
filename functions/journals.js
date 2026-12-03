const { onCall, HttpsError } = require("firebase-functions/v2/https");
const { onSchedule } = require("firebase-functions/v2/scheduler");

const {
  admin,
  db,
  logger,
  appCollections,
  userArchiveJournalEntriesRef,
  buildJournalEntryId,
  calculateJournalScore,
  dateFromTimestamp,
  sameUtcCalendarDay,
  toUtcDateParts,
  PUBLIC_JOURNAL_INDEXES_DOC,
  DEBUG_PUBLIC_JOURNAL_INDEXES_DOC,
  withFunctionLogging,
} = require("./common");

const {
  patchEntryInPublicIndex,
  removeEntryFromPublicIndex,
} = require("./public_journal_index");

// ---------- 만료 entry 보관/삭제 ----------
async function processExpiredPublicJournalEntries({ useDebugCollections }) {
  const collections = appCollections(useDebugCollections);
  const now = new Date();
  const nowTimestamp = admin.firestore.Timestamp.fromDate(now);
  const writer = db.bulkWriter();
  const stats = {
    archived: 0,
    archiveFailed: 0,
    deleted: 0,
    deleteFailed: 0,
    skippedNoAuthor: 0,
  };
  let aborted = false;

  try {
    while (true) {
      const snapshot = await db.collection(collections.publicJournalEntries)
        .where("visibleUntil", "<=", nowTimestamp)
        .limit(500)
        .get();
      if (snapshot.empty) break;

      // bulkWriter 의 flush 시멘틱 (`flush()` 는 호출 시점 이전 큐만 await)
      // 때문에 set→.then→delete 체인은 hang. 2-phase 로 분리:
      //   Phase 1: archive set + direct delete 모두 queue → flush
      //   Phase 2: 성공한 archive 의 source delete queue → flush
      // 이로써 archive 안전성 (set 성공해야만 source delete) 유지하면서
      // bulkWriter 와 호환.
      let batchProgress = 0;
      const archiveCandidates = []; // {entryDoc, setPromise}
      const directDeletePromises = [];

      for (const entryDoc of snapshot.docs) {
        const entryData = entryDoc.data() || {};
        const isAiEntry = entryData.isAI === true;
        // AI 일기는 항상 users 하위로 보관. 일반 계정은 일기의 shouldArchive
        // 플래그가 true 일 때만 user_private 하위로 보관. reactions 는 top-level
        // 이라 이관 대상 아님.
        const shouldArchive = isAiEntry || entryData.shouldArchive === true;
        const authorUid = `${entryData.authUid ?? ""}`.trim();

        if (shouldArchive && authorUid) {
          const destRef = userArchiveJournalEntriesRef(collections, {
            uid: authorUid,
            isAi: isAiEntry,
          }).doc(entryDoc.id);
          archiveCandidates.push({
            entryDoc,
            setPromise: writer.set(destRef, {
              ...entryData,
              id: entryData.id ?? entryDoc.id,
              isArchived: true,
              archivedAt: entryData.archivedAt ?? admin.firestore.Timestamp.fromDate(now),
              deletedFromPublicAt: admin.firestore.Timestamp.fromDate(now),
              updatedAt: admin.firestore.FieldValue.serverTimestamp(),
            }, { merge: true }),
          });
        } else {
          if (shouldArchive) stats.skippedNoAuthor++;
          // shouldArchive 인데 authUid 없는 케이스도 그대로 삭제 (원본 동작 유지).
          directDeletePromises.push(
            writer.delete(entryDoc.ref).then(
              () => {
                stats.deleted++;
                batchProgress++;
              },
              () => {
                stats.deleteFailed++;
              },
            ),
          );
        }
      }

      await writer.flush();
      await Promise.allSettled(directDeletePromises);

      // Phase 2: archive set 결과 settle 후 성공한 것만 source delete queue.
      const archiveDeletePromises = [];
      for (const { entryDoc, setPromise } of archiveCandidates) {
        try {
          await setPromise;
          stats.archived++;
          archiveDeletePromises.push(
            writer.delete(entryDoc.ref).then(
              () => {
                stats.deleted++;
                batchProgress++;
              },
              () => {
                stats.deleteFailed++;
              },
            ),
          );
        } catch (_) {
          stats.archiveFailed++;
        }
      }

      if (archiveDeletePromises.length > 0) {
        await writer.flush();
        await Promise.allSettled(archiveDeletePromises);
      }

      if (batchProgress === 0) {
        // 한 건도 진전 없음 — 같은 doc 들을 무한히 재 처리하지 않도록 중단.
        aborted = true;
        break;
      }
    }
  } finally {
    await writer.close();
  }

  // 남은 만료 entry 개수 — count() aggregation 으로 1 회만 조회.
  let remaining = null;
  try {
    const remainingSnapshot = await db.collection(collections.publicJournalEntries)
      .where("visibleUntil", "<=", nowTimestamp)
      .count()
      .get();
    remaining = remainingSnapshot.data().count;
  } catch (err) {
    console.warn(
      "[processExpiredPublicJournalEntries] failed to count remaining",
      err,
    );
  }

  console.log("[processExpiredPublicJournalEntries] done", {
    useDebugCollections,
    aborted,
    remaining,
    ...stats,
  });
}

// ---------- exports ----------

exports.deleteExpiredJournalEntries = onSchedule(
  {
    schedule: "0 13 * * *",
    timeZone: "Asia/Seoul",
    region: "asia-northeast3",
  },
  withFunctionLogging("deleteExpiredJournalEntries", async () => {
    await processExpiredPublicJournalEntries({ useDebugCollections: false });
    await processExpiredPublicJournalEntries({ useDebugCollections: true });
  }),
);

// 본인 오늘 공개 일기 1 일 1 회 수정 — entry 본문 + user_private + 공개 인덱스
// 까지 한 곳에서 처리. trigger 빈도를 줄이려고 client 직접 write 대신 CF 로 통합.
exports.updateOwnTodayJournalEntry = onCall(
  { region: "asia-northeast3", enforceAppCheck: true },
  withFunctionLogging("updateOwnTodayJournalEntry", async (request) => {
    if (!request.auth?.uid) {
      throw new HttpsError("unauthenticated", "Authentication required.");
    }
    const uid = request.auth.uid;
    const rawContent = `${request.data?.content ?? ""}`;
    const content = rawContent.trim();
    const contentStyleRanges = Array.isArray(request.data?.contentStyleRanges)
      ? request.data.contentStyleRanges
      : [];
    const useDebugCollections = request.data?.useDebugCollections === true;
    if (!content) {
      throw new HttpsError("invalid-argument", "Journal content must not be empty.", {
        code: "content_required",
      });
    }

    const collections = appCollections(useDebugCollections);
    const now = new Date();
    const entryId = buildJournalEntryId(uid, now);
    const entryRef = db.collection(collections.publicJournalEntries).doc(entryId);
    const userPrivateRef = db.collection(collections.userPrivate).doc(uid);

    let contentLength = 0;
    let score = 0;
    await db.runTransaction(async (tx) => {
      const [entrySnap, privSnap] = await Promise.all([
        tx.get(entryRef),
        tx.get(userPrivateRef),
      ]);
      if (!entrySnap.exists) {
        throw new HttpsError("not-found", "Today journal entry does not exist.", {
          code: "entry_not_found",
        });
      }
      const entryData = entrySnap.data() || {};
      if (`${entryData.authUid ?? ""}` !== uid) {
        throw new HttpsError("permission-denied", "Only the author can edit.", {
          code: "not_journal_author",
        });
      }
      const lastRewrittenAt = dateFromTimestamp(
        privSnap.exists ? privSnap.data()?.lastJournalRewrittenAt : null,
      );
      if (lastRewrittenAt && sameUtcCalendarDay(lastRewrittenAt, now)) {
        throw new HttpsError("failed-precondition", "Already rewritten today.", {
          code: "already_rewritten_today",
        });
      }
      contentLength = Array.from(content).length;
      score = calculateJournalScore({
        commentCount: Number(entryData.commentCount ?? 0),
        contentLength,
      });
      // 수정 이력 시각화 (previousContent) 는 서버 · 타인 캐시에 저장하지 않음.
      // 작성자 본인 로컬 drift 에서만 관리 (privacy).
      tx.set(entryRef, {
        content,
        contentStyleRanges,
        contentLength,
        score,
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      }, { merge: true });
      tx.set(userPrivateRef, {
        lastJournalRewrittenAt: admin.firestore.Timestamp.fromDate(now),
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      }, { merge: true });
    });

    let indexUpdatedAtMs = null;
    try {
      const indexDocId = useDebugCollections
        ? DEBUG_PUBLIC_JOURNAL_INDEXES_DOC
        : PUBLIC_JOURNAL_INDEXES_DOC;
      const patchResult = await patchEntryInPublicIndex({
        indexDocId,
        entryId,
        contentLength,
      });
      const stampedAt = patchResult?.updatedAt ?? null;
      indexUpdatedAtMs = stampedAt ? stampedAt.toMillis() : null;
    } catch (err) {
      logger.error("updateOwnTodayJournalEntry: index patch failed", {
        entryId, error: err?.message,
      });
    }

    return { entryId, contentLength, score, indexUpdatedAtMs };
  }),
);

// 본인 오늘 공개 일기 1 일 1 회 삭제 — entry 본문 + user_private + 공개 인덱스
// 모두 한 CF 에서 atomic 하게 처리.
exports.deleteOwnTodayJournalEntry = onCall(
  { region: "asia-northeast3", enforceAppCheck: true },
  withFunctionLogging("deleteOwnTodayJournalEntry", async (request) => {
    if (!request.auth?.uid) {
      throw new HttpsError("unauthenticated", "Authentication required.");
    }
    const uid = request.auth.uid;
    const useDebugCollections = request.data?.useDebugCollections === true;
    const collections = appCollections(useDebugCollections);

    const today = new Date();
    const todayParts = toUtcDateParts(today);
    const todayDayMs = Date.UTC(
      todayParts.year, todayParts.month, todayParts.day,
    );
    const yesterdayDayMs = todayDayMs - 24 * 60 * 60 * 1000;
    const yesterdayDay = new Date(yesterdayDayMs);
    const entryId = buildJournalEntryId(uid, today);
    const entryRef = db.collection(collections.publicJournalEntries).doc(entryId);
    const userPrivateRef = db.collection(collections.userPrivate).doc(uid);

    await db.runTransaction(async (tx) => {
      const [entrySnap, privSnap] = await Promise.all([
        tx.get(entryRef),
        tx.get(userPrivateRef),
      ]);
      if (!entrySnap.exists) {
        throw new HttpsError("not-found", "Today journal entry does not exist.", {
          code: "entry_not_found",
        });
      }
      const entryData = entrySnap.data() || {};
      if (`${entryData.authUid ?? ""}` !== uid) {
        throw new HttpsError("permission-denied", "Only the author can delete.", {
          code: "not_journal_author",
        });
      }
      const privData = privSnap.exists ? (privSnap.data() || {}) : {};
      const lastDeletedAt = dateFromTimestamp(privData.lastJournalDeletedAt);
      if (lastDeletedAt && sameUtcCalendarDay(lastDeletedAt, today)) {
        throw new HttpsError("failed-precondition", "Already deleted today.", {
          code: "already_deleted_today",
        });
      }
      const previousJournalWrittenAt = dateFromTimestamp(
        privData.previousJournalWrittenAt,
      );
      tx.delete(entryRef);
      tx.set(userPrivateRef, {
        lastJournalWrittenAt: previousJournalWrittenAt == null
          ? admin.firestore.FieldValue.delete()
          : admin.firestore.Timestamp.fromDate(previousJournalWrittenAt),
        previousJournalWrittenAt: admin.firestore.FieldValue.delete(),
        lastJournalDeletedAt: admin.firestore.Timestamp.fromDate(today),
        lastBalanceEvaluatedAt: admin.firestore.Timestamp.fromDate(yesterdayDay),
        streakBalance: admin.firestore.FieldValue.increment(-1),
        journalWrittenCount: admin.firestore.FieldValue.increment(-1),
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      }, { merge: true });
    });

    try {
      const indexDocId = useDebugCollections
        ? DEBUG_PUBLIC_JOURNAL_INDEXES_DOC
        : PUBLIC_JOURNAL_INDEXES_DOC;
      await removeEntryFromPublicIndex({ indexDocId, entryId });
    } catch (err) {
      logger.error("deleteOwnTodayJournalEntry: index remove failed", {
        entryId, error: err?.message,
      });
    }

    return { entryId };
  }),
);
