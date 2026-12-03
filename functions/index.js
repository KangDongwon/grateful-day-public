const { onCall, HttpsError } = require("firebase-functions/v2/https");

// 공통 인프라 (admin init / db / 로깅 helper) 는 common.js 에서.
const {
  admin,
  db,
  USER_PRIVATE_COLLECTION,
  FCMS_COLLECTION,
  CURRENT_FCM_DOC_ID,
  withFunctionLogging,
} = require("./common");


exports.healthCheck = onCall({ region: "asia-northeast3", enforceAppCheck: true }, withFunctionLogging("healthCheck", async () => {
  return {
    ok: true,
    projectId: process.env.GCLOUD_PROJECT ?? null,
    timestamp: new Date().toISOString(),
  };
}));


// comment stats triggers (prod + debug × created/deleted) 는 ./comments 에서.
// reaction summary triggers (prod + debug × created/updated/deleted) 는
// ./reactions 에서.
// account deletion / restore / 만료 처리 / profile image 삭제 트리거 는
// ./accounts 에서. helper (permanentlyDeleteRequestedAccount) 도 같이
// export 되지만 ai.js 만 require — 여기서는 CF 트리거 5개만 명시적으로 노출.
// AI 관련 6 트리거 (createAi*, deleteAi*, createAiJournalEntry, adminSetClaim) 는 ./ai 에서.
// IAP 관련 5 export (applyDewPurchase, extendJournalVisibilityWithDew, AppStore
// notifications x2, GooglePlayRtdn) 는 ./iap 에서.
// CF 이름은 동일하게 유지되므로 배포 시 함수 신규 생성 X.
Object.assign(exports, require("./comments"));
Object.assign(exports, require("./reactions"));
Object.assign(exports, require("./ai"));
Object.assign(exports, require("./iap"));
const accountsModule = require("./accounts");
for (const name of [
  "requestAccountDeletion",
  "restoreRequestedAccount",
  "deleteExpiredRequestedAccounts",
  "deleteProfileImageOnUserDeleted",
  "deleteDebugProfileImageOnUserDeleted",
]) {
  exports[name] = accountsModule[name];
}

// 공개 인덱스 helpers 는 다른 도메인 (accounts/journals/ai/iap) 에서 require
// 해서 직접 사용. 여기서는 onCreate 트리거 2개 + rebuild/reconcile 스케줄러 노출.
const publicIndexModule = require("./public_journal_index");
for (const name of [
  "syncPublicIndexOnEntryCreated",
  "syncDebugPublicIndexOnEntryCreated",
  "rebuildPublicJournalIndexes",
  "reconcilePublicJournalIndexes",
]) {
  exports[name] = publicIndexModule[name];
}

// invite onCall (validate/generate/complete/reactivate/restore) +
// invite history 트리거 (incrementInviteCountOn... × prod/debug,
// handleInviteHistoryBlockedUpdate × prod/debug) 는 ./invites 에서.
Object.assign(exports, require("./invites"));

// journals (updateOwn/deleteOwn/deleteExpired) 는 ./journals 에서.
Object.assign(exports, require("./journals"));

/*
exports.sendCommentNotification = onDocumentCreated(
  {
    document: "journal_entries/{entryId}/comments/{commentId}",
    region: "asia-northeast3",
  },
  async (event) => {
    const snapshot = event.data;
    if (!snapshot) {
      logger.warn("Comment trigger received without document snapshot.");
      return;
    }

    const comment = snapshot.data();
    const entryId = event.params.entryId;
    const commentAuthorUid = comment.authUid;
    const commentContent = typeof comment.content === "string"
      ? comment.content.trim()
      : "";

    if (!commentAuthorUid) {
      logger.warn("Skipping comment notification because authUid is missing.", {
        entryId,
        commentId: snapshot.id,
      });
      return;
    }

    const entrySnapshot = await db.collection("journal_entries").doc(entryId).get();
    if (!entrySnapshot.exists) {
      logger.warn("Skipping comment notification because journal entry is missing.", {
        entryId,
        commentId: snapshot.id,
      });
      return;
    }

    const entry = entrySnapshot.data() || {};
    const entryAuthorUid = entry.authUid;
    if (!entryAuthorUid || entryAuthorUid === commentAuthorUid) {
      return;
    }

    const userSnapshot = await db.collection("users").doc(entryAuthorUid).get();
    if (!userSnapshot.exists) {
      logger.warn("Skipping comment notification because entry author document is missing.", {
        entryId,
        targetUid: entryAuthorUid,
      });
      return;
    }

    const user = userSnapshot.data() || {};
    if (user.pushNotificationsEnabled === false) {
      return;
    }

    const tokens = Array.from(new Set(Array.isArray(user.fcmTokens) ? user.fcmTokens : []))
      .filter((token) => typeof token === "string" && token.trim().length > 0);

    if (tokens.length === 0) {
      logger.info("Skipping comment notification because the target has no tokens.", {
        entryId,
        targetUid: entryAuthorUid,
      });
      return;
    }

    const authorNickname = typeof comment.authorNickname === "string" &&
        comment.authorNickname.trim().length > 0
      ? comment.authorNickname.trim()
      : "Someone";
    const body = commentContent.length > 80
      ? `${commentContent.slice(0, 77)}...`
      : commentContent;

    const message = {
      tokens,
      notification: {
        title: `${authorNickname} left a comment`,
        body: body || "Open GratefulDay to read the new comment.",
      },
      data: {
        type: "journal_comment",
        entryId,
        commentId: snapshot.id,
        authorUid: commentAuthorUid,
      },
      apns: {
        payload: {
          aps: {
            sound: "default",
          },
        },
      },
      android: {
        priority: "high",
      },
    };

    const response = await admin.messaging().sendEachForMulticast(message);
    logger.info("Comment notification processed.", {
      entryId,
      commentId: snapshot.id,
      successCount: response.successCount,
      failureCount: response.failureCount,
    });

    const invalidTokens = [];
    response.responses.forEach((result, index) => {
      const code = result.error?.code;
      if (
        code === "messaging/invalid-registration-token" ||
        code === "messaging/registration-token-not-registered"
      ) {
        invalidTokens.push(tokens[index]);
      }
    });

    if (invalidTokens.length > 0) {
      await db.collection("users").doc(entryAuthorUid).set(
        {
          fcmTokens: admin.firestore.FieldValue.arrayRemove(...invalidTokens),
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        },
        {merge: true},
      );
    }
  },
);
*/

exports.sendTestNotification = onCall({ region: "asia-northeast3", enforceAppCheck: true }, withFunctionLogging("sendTestNotification", async (request) => {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Authentication is required.");
  }

  const uid = request.auth.uid;
  const userSnapshot = await db.collection("users").doc(uid).get();
  if (!userSnapshot.exists) {
    throw new HttpsError("not-found", "User profile not found.");
  }

  const fcmDoc = await db
    .collection(USER_PRIVATE_COLLECTION)
    .doc(uid)
    .collection(FCMS_COLLECTION)
    .doc(CURRENT_FCM_DOC_ID)
    .get();

  const fcmData = fcmDoc.data() || {};
  const token = fcmData.pushEnabled === true &&
    typeof fcmData.token === "string"
    ? fcmData.token.trim()
    : "";
  const tokens = token ? [token] : [];

  if (tokens.length === 0) {
    throw new HttpsError("failed-precondition", "No FCM tokens are registered.");
  }

  const response = await admin.messaging().sendEachForMulticast({
    tokens,
    notification: {
      title: "GratefulDay test notification",
      body: "Cloud Functions push delivery is working.",
    },
    data: {
      type: "test_notification",
    },
    apns: {
      payload: {
        aps: {
          sound: "default",
        },
      },
    },
    android: {
      priority: "high",
    },
  });

  const invalidTokens = [];
  response.responses.forEach((result, index) => {
    const code = result.error?.code;
    if (
      code === "messaging/invalid-registration-token" ||
      code === "messaging/registration-token-not-registered"
    ) {
      invalidTokens.push(tokens[index]);
    }
  });

  if (invalidTokens.length > 0) {
    await fcmDoc.ref.delete();
  }

  return {
    successCount: response.successCount,
    failureCount: response.failureCount,
    tokenCount: tokens.length,
  };
}));
