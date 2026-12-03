const {
  onDocumentCreated,
  onDocumentDeleted,
  onDocumentUpdated,
} = require("firebase-functions/v2/firestore");

const {
  admin,
  db,
  logger,
  JOURNAL_REACTION_TYPES,
  REACTIONS_COLLECTION,
  DEBUG_REACTIONS_COLLECTION,
  PUBLIC_JOURNAL_ENTRIES_COLLECTION,
  DEBUG_JOURNAL_ENTRIES_COLLECTION,
  withFunctionLogging,
} = require("./common");

function extractReactionTypes(rawData) {
  const rawTypes = rawData?.types;
  if (!Array.isArray(rawTypes)) {
    return new Set();
  }

  const values = rawTypes
    .map((value) => typeof value === "string" ? value.trim() : "")
    .filter((value) => JOURNAL_REACTION_TYPES.includes(value));
  return new Set(values);
}

// Apply per-type count deltas to entry.reactionTypeCounts using atomic
// FieldValue.increment, derived from the before/after types of a single
// reaction doc. No transaction, no subcollection scan — concurrency-safe.
// Clients derive the visible types from reactionTypeCounts (keys with
// count > 0); the old reactionSummaryTypes field is no longer maintained.
async function applyReactionCountDelta({
  beforeData,
  afterData,
  entryId,
  entriesCollection,
}) {
  const beforeTypes = extractReactionTypes(beforeData);
  const afterTypes = extractReactionTypes(afterData);
  const addedTypes = JOURNAL_REACTION_TYPES.filter(
    (value) => afterTypes.has(value) && !beforeTypes.has(value),
  );
  const removedTypes = JOURNAL_REACTION_TYPES.filter(
    (value) => beforeTypes.has(value) && !afterTypes.has(value),
  );
  if (addedTypes.length === 0 && removedTypes.length === 0) return;

  const entryRef = db.collection(entriesCollection).doc(entryId);
  const updates = {
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  };
  for (const type of addedTypes) {
    updates[`reactionTypeCounts.${type}`] = admin.firestore.FieldValue.increment(1);
  }
  for (const type of removedTypes) {
    updates[`reactionTypeCounts.${type}`] = admin.firestore.FieldValue.increment(-1);
  }

  try {
    await entryRef.update(updates);
  } catch (err) {
    if (err && err.code === 5) {
      // Entry doc was deleted before this trigger ran.
      logger.warn("Skipping reaction count delta because entry is missing.", {
        path: entryRef.path,
        addedTypes,
        removedTypes,
      });
      return;
    }
    throw err;
  }
}

// reactions 는 top-level 이라 doc 의 data.entryId 로 entry 를 식별.
function reactionEntryId(...payloads) {
  for (const data of payloads) {
    const value = data?.entryId;
    if (typeof value === "string" && value.length > 0) return value;
  }
  return null;
}

// prod / debug × created / updated / deleted 6 export 를 한 정의로.
// kind = "created" | "updated" | "deleted" 에 따라 trigger 와 before/after
// 추출만 다름.
function makeReactionSummaryTrigger({
  name,
  reactionsCollection,
  entriesCollection,
  kind,
}) {
  const triggerByKind = {
    created: onDocumentCreated,
    updated: onDocumentUpdated,
    deleted: onDocumentDeleted,
  };
  const trigger = triggerByKind[kind];
  return trigger(
    {
      document: `${reactionsCollection}/{reactionId}`,
      region: "asia-northeast3",
    },
    withFunctionLogging(name, async (event) => {
      let beforeData = null;
      let afterData = null;
      if (kind === "updated") {
        beforeData = event.data?.before?.data() ?? null;
        afterData = event.data?.after?.data() ?? null;
      } else {
        const snapshot = event.data;
        if (!snapshot) return;
        const data = snapshot.data();
        if (kind === "created") afterData = data;
        else beforeData = data; // deleted
      }
      const entryId = reactionEntryId(afterData, beforeData);
      if (!entryId) return;
      await applyReactionCountDelta({
        beforeData,
        afterData,
        entryId,
        entriesCollection,
      });
    }),
  );
}

exports.syncJournalReactionSummaryOnReactionCreated = makeReactionSummaryTrigger({
  name: "syncJournalReactionSummaryOnReactionCreated",
  reactionsCollection: REACTIONS_COLLECTION,
  entriesCollection: PUBLIC_JOURNAL_ENTRIES_COLLECTION,
  kind: "created",
});

exports.syncJournalReactionSummaryOnReactionUpdated = makeReactionSummaryTrigger({
  name: "syncJournalReactionSummaryOnReactionUpdated",
  reactionsCollection: REACTIONS_COLLECTION,
  entriesCollection: PUBLIC_JOURNAL_ENTRIES_COLLECTION,
  kind: "updated",
});

exports.syncJournalReactionSummaryOnReactionDeleted = makeReactionSummaryTrigger({
  name: "syncJournalReactionSummaryOnReactionDeleted",
  reactionsCollection: REACTIONS_COLLECTION,
  entriesCollection: PUBLIC_JOURNAL_ENTRIES_COLLECTION,
  kind: "deleted",
});

exports.syncDebugJournalReactionSummaryOnReactionCreated = makeReactionSummaryTrigger({
  name: "syncDebugJournalReactionSummaryOnReactionCreated",
  reactionsCollection: DEBUG_REACTIONS_COLLECTION,
  entriesCollection: DEBUG_JOURNAL_ENTRIES_COLLECTION,
  kind: "created",
});

exports.syncDebugJournalReactionSummaryOnReactionUpdated = makeReactionSummaryTrigger({
  name: "syncDebugJournalReactionSummaryOnReactionUpdated",
  reactionsCollection: DEBUG_REACTIONS_COLLECTION,
  entriesCollection: DEBUG_JOURNAL_ENTRIES_COLLECTION,
  kind: "updated",
});

exports.syncDebugJournalReactionSummaryOnReactionDeleted = makeReactionSummaryTrigger({
  name: "syncDebugJournalReactionSummaryOnReactionDeleted",
  reactionsCollection: DEBUG_REACTIONS_COLLECTION,
  entriesCollection: DEBUG_JOURNAL_ENTRIES_COLLECTION,
  kind: "deleted",
});
