const {
  onDocumentCreated,
  onDocumentDeleted,
} = require("firebase-functions/v2/firestore");

const {
  admin,
  db,
  logger,
  PUBLIC_JOURNAL_COMMENTS_COLLECTION,
  DEBUG_JOURNAL_COMMENTS_COLLECTION,
  PUBLIC_JOURNAL_ENTRIES_COLLECTION,
  DEBUG_JOURNAL_ENTRIES_COLLECTION,
  calculateJournalScore,
  withFunctionLogging,
} = require("./common");

async function applyJournalCommentCountDelta(entryRef, delta) {
  await db.runTransaction(async (transaction) => {
    const entrySnapshot = await transaction.get(entryRef);
    if (!entrySnapshot.exists) {
      logger.warn("Skipping journal score update because entry is missing.", {
        path: entryRef.path,
        delta,
      });
      return;
    }

    const entryData = entrySnapshot.data() || {};
    const currentCommentCount = Number(entryData.commentCount ?? 0);
    const nextCommentCount = Math.max(0, currentCommentCount + delta);
    const contentLength = Number(entryData.contentLength ?? 0);
    const score = calculateJournalScore({
      commentCount: nextCommentCount,
      contentLength,
    });

    transaction.set(entryRef, {
      commentCount: nextCommentCount,
      score,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    }, { merge: true });

    logger.info("Applied journal comment stats delta.", {
      path: entryRef.path,
      delta,
      previousCommentCount: currentCommentCount,
      nextCommentCount,
      score,
    });
  });
}

function resolveCommentEntryRef(commentData, entriesCollection) {
  const entryId = typeof commentData?.entryId === "string"
    ? commentData.entryId.trim()
    : "";
  if (!entryId) {
    return null;
  }
  return db.collection(entriesCollection).doc(entryId);
}

// prod / debug 쌍을 한 정의로 — collection 만 다르고 body 동일.
function makeCommentStatsTrigger({
  name,
  commentsCollection,
  entriesCollection,
  delta,
}) {
  const trigger = delta > 0 ? onDocumentCreated : onDocumentDeleted;
  return trigger(
    {
      document: `${commentsCollection}/{commentId}`,
      region: "asia-northeast3",
    },
    withFunctionLogging(name, async (event) => {
      const commentSnapshot = event.data;
      if (!commentSnapshot) return;
      const entryRef = resolveCommentEntryRef(
        commentSnapshot.data(),
        entriesCollection,
      );
      if (!entryRef) return;
      await applyJournalCommentCountDelta(entryRef, delta);
    }),
  );
}

exports.syncJournalEntryStatsOnCommentCreated = makeCommentStatsTrigger({
  name: "syncJournalEntryStatsOnCommentCreated",
  commentsCollection: PUBLIC_JOURNAL_COMMENTS_COLLECTION,
  entriesCollection: PUBLIC_JOURNAL_ENTRIES_COLLECTION,
  delta: 1,
});

exports.syncJournalEntryStatsOnCommentDeleted = makeCommentStatsTrigger({
  name: "syncJournalEntryStatsOnCommentDeleted",
  commentsCollection: PUBLIC_JOURNAL_COMMENTS_COLLECTION,
  entriesCollection: PUBLIC_JOURNAL_ENTRIES_COLLECTION,
  delta: -1,
});

exports.syncDebugJournalEntryStatsOnCommentCreated = makeCommentStatsTrigger({
  name: "syncDebugJournalEntryStatsOnCommentCreated",
  commentsCollection: DEBUG_JOURNAL_COMMENTS_COLLECTION,
  entriesCollection: DEBUG_JOURNAL_ENTRIES_COLLECTION,
  delta: 1,
});

exports.syncDebugJournalEntryStatsOnCommentDeleted = makeCommentStatsTrigger({
  name: "syncDebugJournalEntryStatsOnCommentDeleted",
  commentsCollection: DEBUG_JOURNAL_COMMENTS_COLLECTION,
  entriesCollection: DEBUG_JOURNAL_ENTRIES_COLLECTION,
  delta: -1,
});
