const { onCall, HttpsError } = require("firebase-functions/v2/https");
const { onSchedule } = require("firebase-functions/v2/scheduler");
const { onDocumentDeleted } = require("firebase-functions/v2/firestore");

const {
  admin,
  db,
  logger,
  USERS_COLLECTION,
  DEBUG_USERS_COLLECTION,
  DELETED_USER_NICKNAME,
  ACCOUNT_DELETION_GRACE_PERIOD_MS,
  SESSIONS_COLLECTION,
  FCMS_COLLECTION,
  PUBLIC_JOURNAL_INDEXES_DOC,
  DEBUG_PUBLIC_JOURNAL_INDEXES_DOC,
  DEBUG_JOURNAL_ENTRIES_COLLECTION,
  dateFromTimestamp,
  appCollections,
  userArchiveJournalEntriesRef,
  loadProfileSnapshots,
  isDeletionRequestedProfile,
  inviteError,
  withFunctionLogging,
} = require("./common");

const { removeEntriesFromPublicIndex } = require("./public_journal_index");

// ---------- batch delete / update helpers ----------
async function deleteCollectionDocs(collectionRef) {
  while (true) {
    const snapshot = await collectionRef.limit(200).get();
    if (snapshot.empty) {
      return;
    }
    const batch = db.batch();
    for (const doc of snapshot.docs) {
      batch.delete(doc.ref);
    }
    await batch.commit();
  }
}

async function deleteQueryDocs(query) {
  while (true) {
    const snapshot = await query.limit(200).get();
    if (snapshot.empty) {
      return;
    }
    const batch = db.batch();
    for (const doc of snapshot.docs) {
      batch.delete(doc.ref);
    }
    await batch.commit();
  }
}

async function updateQueryDocs(query, applyUpdate) {
  while (true) {
    const snapshot = await query.limit(200).get();
    if (snapshot.empty) {
      return;
    }
    const batch = db.batch();
    for (const doc of snapshot.docs) {
      applyUpdate(batch, doc);
    }
    await batch.commit();
  }
}

// ---------- profile image storage cleanup ----------
function extractStoragePathFromPhotoPath(photoPath) {
  const value = typeof photoPath === "string" ? photoPath.trim() : "";
  if (!value) {
    return null;
  }
  if (value.startsWith("profile_images/")) {
    return value;
  }
  if (value.startsWith("gs://")) {
    const withoutScheme = value.slice("gs://".length);
    const slashIndex = withoutScheme.indexOf("/");
    if (slashIndex < 0) {
      return null;
    }
    return decodeURIComponent(withoutScheme.slice(slashIndex + 1));
  }

  try {
    const url = new URL(value);
    const objectPathMatch = url.pathname.match(/\/o\/([^/]+)/);
    if (objectPathMatch?.[1]) {
      return decodeURIComponent(objectPathMatch[1]);
    }
  } catch (error) {
    return null;
  }

  return null;
}

async function deleteProfileImageForDeletedUser(snapshot, uid) {
  if (!snapshot) {
    return;
  }

  const photoPath = snapshot.data()?.photoPath;
  const storagePath = extractStoragePathFromPhotoPath(photoPath);
  if (!storagePath) {
    if (photoPath) {
      logger.warn("Skipping profile image delete because photoPath could not be parsed.", {
        uid,
      });
    }
    return;
  }

  try {
    await admin.storage().bucket().file(storagePath).delete();
    logger.info("Deleted profile image for deleted user.", {
      uid,
      storagePath,
    });
  } catch (error) {
    if (error?.code === 404 || `${error?.message ?? ""}`.includes("No such object")) {
      logger.info("Profile image already missing for deleted user.", {
        uid,
        storagePath,
      });
      return;
    }
    logger.error("Failed to delete profile image for deleted user.", {
      uid,
      storagePath,
      error,
    });
    throw error;
  }
}

// ---------- permanent deletion (grace 기간 만료 후) ----------
async function deleteAuthoredEntries({ collections, uid }) {
  const [
    publicEntriesSnapshot,
    userArchiveSnapshot,
    privateArchiveSnapshot,
  ] = await Promise.all([
    db.collection(collections.publicJournalEntries)
      .where("authUid", "==", uid)
      .get(),
    userArchiveJournalEntriesRef(collections, { uid, isAi: true }).get(),
    userArchiveJournalEntriesRef(collections, { uid, isAi: false }).get(),
  ]);
  const allEntries = [
    ...publicEntriesSnapshot.docs,
    ...userArchiveSnapshot.docs,
    ...privateArchiveSnapshot.docs,
  ];

  for (let index = 0; index < allEntries.length; index += 400) {
    const batch = db.batch();
    for (const entryDoc of allEntries.slice(index, index + 400)) {
      batch.delete(entryDoc.ref);
    }
    await batch.commit();
  }

  // 공개 entry 들만 인덱스에 들어 있을 수 있음 (archive 는 무관). 한 번에 정리.
  if (publicEntriesSnapshot.size > 0) {
    try {
      const isDebug = collections.publicJournalEntries ===
        DEBUG_JOURNAL_ENTRIES_COLLECTION;
      const indexDocId = isDebug
        ? DEBUG_PUBLIC_JOURNAL_INDEXES_DOC
        : PUBLIC_JOURNAL_INDEXES_DOC;
      const entryIds = publicEntriesSnapshot.docs.map((d) => d.id);
      await removeEntriesFromPublicIndex({ indexDocId, entryIds });
    } catch (err) {
      logger.error("deleteAuthoredEntries: index sync failed", {
        uid, error: err?.message,
      });
    }
  }
}

// eslint-disable-next-line no-unused-vars
async function anonymizeUserComments({ collections, uid }) {
  await updateQueryDocs(
    db.collection(collections.publicJournalComments).where("authUid", "==", uid),
    (batch, doc) => {
      batch.set(doc.ref, {
        authorNickname: DELETED_USER_NICKNAME,
        authorProfilePath: null,
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      }, { merge: true });
    },
  );
}

async function permanentlyDeleteRequestedAccount({ uid, collections }) {
  logger.info("Deleting requested account", { uid, collections });

  await deleteCollectionDocs(db.collection(collections.userPrivate).doc(uid).collection(SESSIONS_COLLECTION));
  await deleteCollectionDocs(db.collection(collections.userPrivate).doc(uid).collection(FCMS_COLLECTION));

  // await deleteQueryDocs(db.collection(collections.reports).where("reporterUid", "==", uid));
  // await deleteQueryDocs(db.collection(collections.accountEvents).where("uid", "==", uid));
  // await deleteQueryDocs(db.collection(collections.inviteHistories).where("sourceUid", "==", uid));
  // await deleteQueryDocs(db.collection(collections.inviteHistories).where("targetUid", "==", uid));

  await deleteAuthoredEntries({ collections, uid });
  // await anonymizeUserComments({ collections, uid });

  // AI 계정의 journal_dates 하위 컬렉션도 정리 (일반 계정엔 없음 — 빈 컬렉션은 no-op).
  await deleteCollectionDocs(db.collection(collections.users).doc(uid).collection("journal_dates"));

  // await db.collection(collections.inviteCodes).doc(uid).delete().catch(() => undefined);
  await db.collection(collections.userPrivate).doc(uid).delete().catch(() => undefined);
  await db.collection(collections.users).doc(uid).delete().catch(() => undefined);

  try {
    await admin.auth().deleteUser(uid);
  } catch (error) {
    if (error?.code !== "auth/user-not-found") {
      throw error;
    }
  }
}

async function processPendingAccountDeletionRequests({ useDebugCollections }) {
  const collections = appCollections(useDebugCollections);
  const dueBefore = Date.now() - ACCOUNT_DELETION_GRACE_PERIOD_MS;
  const snapshot = await db.collection(collections.userPrivate)
    .where("status", "==", "deletionRequested")
    .get();

  for (const doc of snapshot.docs) {
    const deletionRequestedAt = dateFromTimestamp(doc.data()?.deletionRequestedAt);
    if (!(deletionRequestedAt instanceof Date)) {
      continue;
    }
    if (deletionRequestedAt.getTime() > dueBefore) {
      continue;
    }
    await permanentlyDeleteRequestedAccount({
      uid: doc.id,
      collections,
    });
  }
}

// ---------- exports ----------

exports.requestAccountDeletion = onCall({ region: "asia-northeast3", enforceAppCheck: true }, withFunctionLogging("requestAccountDeletion", async (request) => {
  if (!request.auth?.uid) {
    throw new HttpsError("unauthenticated", "Authentication required.");
  }

  const uid = request.auth.uid;
  const useDebugCollections = request.data?.useDebugCollections === true;
  const collections = appCollections(useDebugCollections);
  const now = new Date();
  const nowTimestamp = admin.firestore.Timestamp.fromDate(now);
  const { userSnapshot, userPrivateRef, userPrivateSnapshot } =
    await loadProfileSnapshots({ uid, collections });

  if (!userSnapshot.exists) {
    throw inviteError("missing_profile");
  }

  if (isDeletionRequestedProfile(userPrivateSnapshot.data() || {})) {
    return {
      ok: true,
      deletionRequestedAt: dateFromTimestamp(userPrivateSnapshot.data()?.deletionRequestedAt)?.toISOString() ?? now.toISOString(),
    };
  }

  await db.runTransaction(async (transaction) => {
    const inviteCodeRef = db.collection(collections.inviteCodes).doc(uid);
    const inviteCodeSnapshot = await transaction.get(inviteCodeRef);
    const accountEventRef = db.collection(collections.accountEvents).doc();

    transaction.set(userPrivateRef, {
      status: "deletionRequested",
      deletionRequestedAt: nowTimestamp,
      invitePrivilegeEnabledBeforeDeletion:
        userPrivateSnapshot.data()?.invitePrivilegeEnabled !== false,
      invitePrivilegeEnabled: false,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    }, { merge: true });

    if (inviteCodeSnapshot.exists) {
      transaction.set(inviteCodeRef, {
        status: "invalidated",
        invalidatedAt: nowTimestamp,
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      }, { merge: true });
    }

    transaction.set(accountEventRef, {
      type: "account_deletion_requested",
      uid,
      reason: "user_requested",
      createdAt: nowTimestamp,
      relatedUid: null,
      relatedInviteCode: null,
    });
  });

  return {
    ok: true,
    deletionRequestedAt: now.toISOString(),
  };
}));

exports.restoreRequestedAccount = onCall({ region: "asia-northeast3", enforceAppCheck: true }, withFunctionLogging("restoreRequestedAccount", async (request) => {
  if (!request.auth?.uid) {
    throw new HttpsError("unauthenticated", "Authentication required.");
  }

  const uid = request.auth.uid;
  const useDebugCollections = request.data?.useDebugCollections === true;
  const collections = appCollections(useDebugCollections);
  const now = new Date();
  const nowTimestamp = admin.firestore.Timestamp.fromDate(now);
  const { userSnapshot, userPrivateRef, userPrivateSnapshot } =
    await loadProfileSnapshots({ uid, collections });

  if (!userSnapshot.exists) {
    throw inviteError("missing_profile");
  }

  const userPrivateData = userPrivateSnapshot.data() || {};
  if (!isDeletionRequestedProfile(userPrivateData)) {
    throw new HttpsError("failed-precondition", "Account is not pending deletion.", {
      code: "account_not_pending_deletion",
    });
  }

  if (userPrivateData.isAnonymous === true) {
    throw new HttpsError("failed-precondition", "Anonymous accounts cannot be restored.", {
      code: "anonymous_account_cannot_be_restored",
    });
  }

  const authUser = await admin.auth().getUser(uid);
  const providerId = authUser.providerData[0]?.providerId ?? null;
  if (!authUser.emailVerified || !authUser.email || !providerId) {
    throw new HttpsError("failed-precondition", "Verified email login is required for account recovery.", {
      code: "verified_email_required_for_recovery",
    });
  }

  await db.runTransaction(async (transaction) => {
    const accountEventRef = db.collection(collections.accountEvents).doc();
    const invitePrivilegeEnabledBeforeDeletion =
      userPrivateData.invitePrivilegeEnabledBeforeDeletion !== false;

    transaction.set(userPrivateRef, {
      status: "active",
      deletionRequestedAt: null,
      invitePrivilegeEnabled: invitePrivilegeEnabledBeforeDeletion,
      invitePrivilegeEnabledBeforeDeletion: admin.firestore.FieldValue.delete(),
      provider: providerId,
      email: authUser.email,
      isAnonymous: false,
      emailVerified: true,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    }, { merge: true });

    transaction.set(accountEventRef, {
      type: "account_deletion_restored",
      uid,
      reason: "user_requested_recovery",
      createdAt: nowTimestamp,
      relatedUid: null,
      relatedInviteCode: null,
    });
  });

  return {
    ok: true,
    restoredAt: now.toISOString(),
  };
}));

exports.deleteExpiredRequestedAccounts = onSchedule(
  {
    schedule: "0 4 * * *",
    timeZone: "Asia/Seoul",
    region: "asia-northeast3",
  },
  withFunctionLogging("deleteExpiredRequestedAccounts", async () => {
    await processPendingAccountDeletionRequests({ useDebugCollections: false });
    await processPendingAccountDeletionRequests({ useDebugCollections: true });
  }),
);

exports.deleteProfileImageOnUserDeleted = onDocumentDeleted(
  {
    document: `${USERS_COLLECTION}/{uid}`,
    region: "asia-northeast3",
  },
  withFunctionLogging("deleteProfileImageOnUserDeleted", async (event) => {
    await deleteProfileImageForDeletedUser(event.data, event.params.uid);
  }),
);

exports.deleteDebugProfileImageOnUserDeleted = onDocumentDeleted(
  {
    document: `${DEBUG_USERS_COLLECTION}/{uid}`,
    region: "asia-northeast3",
  },
  withFunctionLogging("deleteDebugProfileImageOnUserDeleted", async (event) => {
    await deleteProfileImageForDeletedUser(event.data, event.params.uid);
  }),
);

// ai.js (deleteAiAccountByAdmin) 가 동일 정리 경로 재사용. CF 트리거가
// 아닌 일반 함수라 Firebase 배포 시 무시됨.
exports.permanentlyDeleteRequestedAccount = permanentlyDeleteRequestedAccount;
