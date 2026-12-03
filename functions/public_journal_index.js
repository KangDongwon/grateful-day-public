const { onDocumentCreated } = require("firebase-functions/v2/firestore");
const { onSchedule } = require("firebase-functions/v2/scheduler");

const {
  admin,
  db,
  appCollections,
  formatUtcDateKey,
  PUBLIC_JOURNAL_INDEXES_DOC,
  DEBUG_PUBLIC_JOURNAL_INDEXES_DOC,
  PUBLIC_JOURNAL_INDEX_ARRAY_FIELD,
  PUBLIC_JOURNAL_ENTRIES_COLLECTION,
  DEBUG_JOURNAL_ENTRIES_COLLECTION,
  withFunctionLogging,
} = require("./common");

function entryIndexItem({ entryId, contentLength, visibleUntil }) {
  return {
    entryId,
    contentLength: Number(contentLength ?? 0),
    visibleUntil,
  };
}

// app_config/{indexDocId} 의 array 필드를 read-modify-write 하는 공통 트랜잭션
// 패턴. mutate 가 다음 list 를 반환하면 tx.set, null/undefined 반환하면 skip.
// list 는 항상 fresh copy 로 넘어가므로 안에서 in-place mutate 후 반환 가능.
async function withPublicIndexArray(indexDocId, mutate) {
  const ref = db.collection("app_config").doc(indexDocId);
  await db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    const current = snap.exists ? (snap.data() ?? {}) : {};
    const list = Array.isArray(current[PUBLIC_JOURNAL_INDEX_ARRAY_FIELD])
      ? [...current[PUBLIC_JOURNAL_INDEX_ARRAY_FIELD]]
      : [];
    const next = mutate(list);
    if (next === null || next === undefined) return;
    tx.set(
      ref,
      { [PUBLIC_JOURNAL_INDEX_ARRAY_FIELD]: next },
      { merge: true },
    );
  });
}

async function upsertEntryInPublicIndex({ indexDocId, entryId, data }) {
  const visibleUntil = data?.visibleUntil;
  if (!visibleUntil) return;
  const item = entryIndexItem({
    entryId,
    contentLength: data?.contentLength,
    visibleUntil,
  });
  await withPublicIndexArray(indexDocId, (list) => {
    const idx = list.findIndex((it) => it && it.entryId === entryId);
    if (idx >= 0) list[idx] = item;
    else list.push(item);
    return list;
  });
}

// 인덱스 entry 삭제 — entryId 매칭 항목 제거. 인덱스에 없으면 no-op.
async function removeEntryFromPublicIndex({ indexDocId, entryId }) {
  await removeEntriesFromPublicIndex({ indexDocId, entryIds: [entryId] });
}

// 인덱스에서 여러 entryId 를 한 트랜잭션으로 제거 — 계정 영구 삭제처럼 대량
// 삭제 시 transaction 한 번에 array 한 번 rewrite.
async function removeEntriesFromPublicIndex({ indexDocId, entryIds }) {
  if (!entryIds || entryIds.length === 0) return;
  const idSet = new Set(entryIds);
  await withPublicIndexArray(indexDocId, (list) => {
    const filtered = list.filter((it) => !it || !idSet.has(it.entryId));
    if (filtered.length === list.length) return null;
    return filtered;
  });
}

// 기존 인덱스 entry 의 필드만 patch + updatedAt stamp. entry 가 인덱스에 없으면
// no-op (상위 1000 밖이라 indexed 안 됐을 수 있음). undefined 필드는 빼고 씀
// — legacy item 이 visibleUntil 같은 필드 없는 채로 들어있어도 안전.
// 반환: 실제 stamp 한 updatedAt Timestamp (없으면 null) — 호출자가 클라
// drift 인덱스 갱신용 server clock 값으로 사용.
async function patchEntryInPublicIndex({
  indexDocId,
  entryId,
  contentLength,
  visibleUntil,
}) {
  let stampedUpdatedAt = null;
  await withPublicIndexArray(indexDocId, (list) => {
    const idx = list.findIndex((it) => it && it.entryId === entryId);
    if (idx < 0) return null;
    const existing = list[idx] ?? {};
    const resolvedContentLength = contentLength !== undefined
      ? Number(contentLength ?? 0)
      : existing.contentLength;
    const resolvedVisibleUntil = visibleUntil !== undefined
      ? visibleUntil
      : existing.visibleUntil;
    // 배열 안에서는 serverTimestamp 사용 불가 — 호출 시점의 server clock 값 사용.
    const updatedAt = admin.firestore.Timestamp.now();
    const patched = {
      ...existing,
      updatedAt,
    };
    if (resolvedContentLength !== undefined) {
      patched.contentLength = resolvedContentLength;
    }
    if (resolvedVisibleUntil !== undefined) {
      patched.visibleUntil = resolvedVisibleUntil;
    }
    // legacy item 의 undefined 필드가 spread 로 묻어들어왔으면 같이 정리.
    for (const key of Object.keys(patched)) {
      if (patched[key] === undefined) delete patched[key];
    }
    list[idx] = patched;
    stampedUpdatedAt = updatedAt;
    return list;
  });
  return { updatedAt: stampedUpdatedAt };
}

function makePublicIndexOnEntryCreatedTrigger({
  name,
  entriesCollection,
  indexDocId,
}) {
  return onDocumentCreated(
    {
      document: `${entriesCollection}/{entryId}`,
      region: "asia-northeast3",
    },
    withFunctionLogging(name, async (event) => {
      const snapshot = event.data;
      if (!snapshot) return;
      await upsertEntryInPublicIndex({
        indexDocId,
        entryId: event.params.entryId,
        data: snapshot.data(),
      });
    }),
  );
}

// ---------- rebuild / reconcile schedulers ----------
// public_journal_entries 의 현재 visibleUntil 살아있는 entry 들을 수집해
// 단일 배열 필드 `current` 에 적재. 최대 1000 개, 초과 시 contentLength
// 내림차순으로 상위 1000 만 채택. doc 전체 set 으로 덮어써 잔존 키 정리.
const PUBLIC_JOURNAL_INDEX_MAX_ITEMS = 1000;

// eslint-disable-next-line no-unused-vars
function utcDateKeyFromTimestamp(ts) {
  if (!ts) return null;
  const date = ts.toDate ? ts.toDate() : ts;
  if (!(date instanceof Date) || Number.isNaN(date.getTime())) return null;
  const k = formatUtcDateKey(date);
  return `${k.year}${k.month}${k.day}`;
}

async function rebuildPublicJournalIndex({ useDebugCollections }) {
  const collections = appCollections(useDebugCollections);
  const indexDocId = useDebugCollections
    ? DEBUG_PUBLIC_JOURNAL_INDEXES_DOC
    : PUBLIC_JOURNAL_INDEXES_DOC;
  const now = new Date();
  const nowTimestamp = admin.firestore.Timestamp.fromDate(now);

  const candidates = [];
  let skippedNoDate = 0;
  let lastDoc = null;

  while (true) {
    let query = db.collection(collections.publicJournalEntries)
      .where("visibleUntil", ">", nowTimestamp)
      .orderBy("visibleUntil")
      .limit(500);
    if (lastDoc) query = query.startAfter(lastDoc);

    const snap = await query.get();
    if (snap.empty) break;

    for (const doc of snap.docs) {
      const data = doc.data() || {};
      if (!data.visibleUntil) {
        skippedNoDate++;
        continue;
      }
      candidates.push(entryIndexItem({
        entryId: doc.id,
        contentLength: data.contentLength,
        visibleUntil: data.visibleUntil,
      }));
    }

    if (snap.size < 500) break;
    lastDoc = snap.docs[snap.docs.length - 1];
  }

  const truncated = candidates.length > PUBLIC_JOURNAL_INDEX_MAX_ITEMS;
  if (truncated) {
    // contentLength desc — 동일값은 안정성 위해 entryId asc 로 tie-break.
    candidates.sort((a, b) => {
      if (b.contentLength !== a.contentLength) {
        return b.contentLength - a.contentLength;
      }
      return a.entryId < b.entryId ? -1 : a.entryId > b.entryId ? 1 : 0;
    });
  }
  const selected = truncated
    ? candidates.slice(0, PUBLIC_JOURNAL_INDEX_MAX_ITEMS)
    : candidates;

  // merge:false — 이전에 남아있던 키 (yyyyMMdd 등) 도 함께 제거.
  await db.collection("app_config").doc(indexDocId).set({
    rebuildStartedAt: nowTimestamp,
    [PUBLIC_JOURNAL_INDEX_ARRAY_FIELD]: selected,
    lastRebuiltAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  console.log("[rebuildPublicJournalIndex] done", {
    useDebugCollections,
    total: candidates.length,
    selected: selected.length,
    skippedNoDate,
    truncated,
  });
}

// rebuild 의 query snapshot ~ .set commit 사이 window 에서 발생한 trigger 가
// rebuild 의 set 으로 덮여 사라질 수 있음. 그 window 안에 updatedAt 인 entry 를
// 재조회해서 현재 인덱스(단일 키 배열) 에 upsert — 트리거와 동일 멱등 로직.
async function reconcilePublicJournalIndex({ useDebugCollections }) {
  const collections = appCollections(useDebugCollections);
  const indexDocId = useDebugCollections
    ? DEBUG_PUBLIC_JOURNAL_INDEXES_DOC
    : PUBLIC_JOURNAL_INDEXES_DOC;
  const indexRef = db.collection("app_config").doc(indexDocId);
  const indexSnap = await indexRef.get();
  const indexData = indexSnap.exists ? (indexSnap.data() ?? {}) : {};
  const rebuildStartedAt = indexData.rebuildStartedAt ?? null;
  const lastRebuiltAt = indexData.lastRebuiltAt ?? null;
  if (!rebuildStartedAt || !lastRebuiltAt) {
    console.log("[reconcilePublicJournalIndex] skip — rebuild stamps missing", {
      useDebugCollections,
    });
    return;
  }

  const now = new Date();
  const nowTimestamp = admin.firestore.Timestamp.fromDate(now);
  let processed = 0;
  let upserted = 0;
  let failed = 0;
  let lastDoc = null;

  while (true) {
    let query = db.collection(collections.publicJournalEntries)
      .where("updatedAt", ">", rebuildStartedAt)
      .where("updatedAt", "<=", lastRebuiltAt)
      .orderBy("updatedAt")
      .limit(200);
    if (lastDoc) query = query.startAfter(lastDoc);

    const snap = await query.get();
    if (snap.empty) break;

    for (const doc of snap.docs) {
      const data = doc.data() || {};
      processed++;
      // 이미 만료된 entry 는 인덱스 적용 의미 없음.
      const visibleUntil = data.visibleUntil;
      if (visibleUntil?.toMillis && visibleUntil.toMillis() <= nowTimestamp.toMillis()) {
        continue;
      }
      try {
        await upsertEntryInPublicIndex({
          indexDocId,
          entryId: doc.id,
          data,
        });
        upserted++;
      } catch (err) {
        failed++;
        console.warn(
          "[reconcilePublicJournalIndex] upsert failed",
          { entryId: doc.id, err: err?.message },
        );
      }
    }

    if (snap.size < 200) break;
    lastDoc = snap.docs[snap.docs.length - 1];
  }

  console.log("[reconcilePublicJournalIndex] done", {
    useDebugCollections,
    rebuildStartedAt: rebuildStartedAt?.toMillis?.() ?? rebuildStartedAt,
    lastRebuiltAt: lastRebuiltAt?.toMillis?.() ?? lastRebuiltAt,
    processed,
    upserted,
    failed,
  });
}

// ---------- helpers — re-required by accounts/journals/ai/iap modules ----------
module.exports = {
  entryIndexItem,
  withPublicIndexArray,
  upsertEntryInPublicIndex,
  patchEntryInPublicIndex,
  removeEntryFromPublicIndex,
  removeEntriesFromPublicIndex,
  // ---------- exports — registered as CF triggers / schedulers ----------
  syncPublicIndexOnEntryCreated: makePublicIndexOnEntryCreatedTrigger({
    name: "syncPublicIndexOnEntryCreated",
    entriesCollection: PUBLIC_JOURNAL_ENTRIES_COLLECTION,
    indexDocId: PUBLIC_JOURNAL_INDEXES_DOC,
  }),
  syncDebugPublicIndexOnEntryCreated: makePublicIndexOnEntryCreatedTrigger({
    name: "syncDebugPublicIndexOnEntryCreated",
    entriesCollection: DEBUG_JOURNAL_ENTRIES_COLLECTION,
    indexDocId: DEBUG_PUBLIC_JOURNAL_INDEXES_DOC,
  }),
  rebuildPublicJournalIndexes: onSchedule(
    {
      schedule: "30 13 * * *",
      timeZone: "Asia/Seoul",
      region: "asia-northeast3",
    },
    withFunctionLogging("rebuildPublicJournalIndexes", async () => {
      await rebuildPublicJournalIndex({ useDebugCollections: false });
      await rebuildPublicJournalIndex({ useDebugCollections: true });
    }),
  ),
  reconcilePublicJournalIndexes: onSchedule(
    {
      schedule: "0 14 * * *",
      timeZone: "Asia/Seoul",
      region: "asia-northeast3",
    },
    withFunctionLogging("reconcilePublicJournalIndexes", async () => {
      await reconcilePublicJournalIndex({ useDebugCollections: false });
      await reconcilePublicJournalIndex({ useDebugCollections: true });
    }),
  ),
};
