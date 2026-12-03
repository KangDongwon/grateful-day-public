import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../models/dew_iap_product.dart';
import '../models/journal_entry.dart';
import 'cf_callable.dart';

class DewIapException implements Exception {
  const DewIapException(this.code);
  final String code;
  @override
  String toString() => 'DewIapException(code: $code)';
}

class DewIapApplyResult {
  const DewIapApplyResult({
    required this.dewAmount,
    required this.balanceAfter,
  });

  final int dewAmount;
  final int balanceAfter;

  factory DewIapApplyResult.fromData(Map<Object?, Object?>? data) {
    final mapped = data?.map((key, value) => MapEntry('$key', value));
    return DewIapApplyResult(
      dewAmount: (mapped?['dewAmount'] as num?)?.toInt() ?? 0,
      balanceAfter: (mapped?['balanceAfter'] as num?)?.toInt() ?? 0,
    );
  }
}

class DewVisibilityExtensionResult {
  const DewVisibilityExtensionResult({
    required this.days,
    required this.dewCost,
    required this.balanceAfter,
    required this.visibleUntil,
  });

  final int days;
  final int dewCost;
  final int balanceAfter;
  final DateTime? visibleUntil;

  factory DewVisibilityExtensionResult.fromData(Map<Object?, Object?>? data) {
    final mapped = data?.map((key, value) => MapEntry('$key', value));
    return DewVisibilityExtensionResult(
      days: (mapped?['days'] as num?)?.toInt() ?? 0,
      dewCost: (mapped?['dewCost'] as num?)?.toInt() ?? 0,
      balanceAfter: (mapped?['balanceAfter'] as num?)?.toInt() ?? 0,
      visibleUntil: DateTime.tryParse(mapped?['visibleUntil'] as String? ?? ''),
    );
  }
}

class DewIapService {
  DewIapService({InAppPurchase? iap, FirebaseFunctions? functions})
    : _iap = iap ?? InAppPurchase.instance,
      _functions =
          functions ?? FirebaseFunctions.instanceFor(region: 'asia-northeast3');

  final InAppPurchase _iap;
  final FirebaseFunctions _functions;

  /// Stream of purchase status changes from the underlying store.
  Stream<List<PurchaseDetails>> get purchaseStream => _iap.purchaseStream;

  /// Whether the device's store can fulfill purchases.
  Future<bool> isAvailable() => _iap.isAvailable();

  /// Fetch dew product details from the store. Returns only products defined
  /// in [DewIapProduct].
  Future<List<ProductDetails>> queryProducts() async {
    final ids = DewIapProduct.values.map((p) => p.productId).toSet();
    final response = await _iap.queryProductDetails(ids);
    return response.productDetails;
  }

  /// Initiate a consumable purchase. [uid] is sent as `applicationUserName`
  /// so the receipt/webhook can identify the buyer.
  Future<bool> buy({required ProductDetails product, required String uid}) {
    final param = PurchaseParam(
      productDetails: product,
      applicationUserName: uid,
    );
    return _iap.buyConsumable(purchaseParam: param);
  }

  /// Mark a purchase as complete with the underlying store.
  Future<void> completePurchase(PurchaseDetails purchase) {
    return _iap.completePurchase(purchase);
  }

  /// Verify the purchase server-side and credit dew to the user's balance.
  /// Server validates the receipt and writes to `user_dew/{uid}`.
  Future<DewIapApplyResult> applyPurchase({
    required PurchaseDetails purchase,
  }) async {
    final callable = _functions.callableWithDebugFlag('applyDewPurchase');
    final response = await callable.call<Object?>({
      'productId': purchase.productID,
      'purchaseId': purchase.purchaseID,
      'transactionDate': purchase.transactionDate,
      'verificationData': purchase.verificationData.serverVerificationData,
      'verificationSource': purchase.verificationData.source,
      'store': purchase.verificationData.source.toLowerCase().contains('google')
          ? 'google_play'
          : 'app_store',
    });
    return DewIapApplyResult.fromData(
      response.data is Map
          ? Map<Object?, Object?>.from(response.data as Map)
          : null,
    );
  }

  Future<DewVisibilityExtensionResult> extendJournalVisibility({
    required String entryId,
    required int days,
    JournalEntry? republishEntry,
  }) async {
    // 콜러블 호출 전 클라 사이드 파라미터 검증.
    final trimmedEntryId = entryId.trim();
    if (trimmedEntryId.isEmpty) {
      debugPrint(
        'DewIapService.extendJournalVisibility: rejected — empty entryId',
      );
      throw const DewIapException('invalid_entry_id');
    }
    if (days < 1) {
      debugPrint(
        'DewIapService.extendJournalVisibility: rejected — invalid days=$days',
      );
      throw const DewIapException('invalid_days');
    }
    // republish 모드: 기기에만 남은 일지를 다시 공개하려는 경우.
    // entryId 가 payload 와 일치하고, 본문/작성정보 페이로드를 함께 전송.
    // 본 흐름은 일반 사용자 전용 — AI 계정은 사용 불가.
    Map<String, dynamic>? republishPayload;
    if (republishEntry != null) {
      if (republishEntry.isAI) {
        debugPrint(
          'DewIapService.extendJournalVisibility: rejected — republish '
          'not allowed for AI entries entryId=$trimmedEntryId',
        );
        throw const DewIapException('republish_ai_not_allowed');
      }
      if (republishEntry.id != trimmedEntryId) {
        debugPrint(
          'DewIapService.extendJournalVisibility: rejected — republish '
          'entryId mismatch (entry=${republishEntry.id} arg=$trimmedEntryId)',
        );
        throw const DewIapException('republish_id_mismatch');
      }
      // id = sha256(authUid + writtenAt) 무결성 자체 검증. 누가 writtenAt 만
      // 위변조했으면 여기서 mismatch. authUid 는 fromLocalMap 이 storage 키
      // 에서 가져와서 채워줌 (빈 값이면 캐시 로드 경로 외부에서 만든 entry).
      if (republishEntry.authUid.isEmpty ||
          JournalEntry.buildId(
                uid: republishEntry.authUid,
                writtenAt: republishEntry.writtenAt,
              ) !=
              trimmedEntryId) {
        debugPrint(
          'DewIapService.extendJournalVisibility: rejected — republish '
          'id-hash mismatch entryId=$trimmedEntryId',
        );
        throw const DewIapException('republish_id_hash_mismatch');
      }
      // writtenAt 범위: 미래 X, 너무 옛 글 X. 또 만료 안 됐을 가능성 있는
      // 최근 2일 안엔 republish 의도 없음 (재공개 대상은 만료된 옛 일지).
      final now = DateTime.now();
      final writtenAt = republishEntry.writtenAt;
      if (writtenAt.isAfter(now)) {
        debugPrint(
          'DewIapService.extendJournalVisibility: rejected — republish '
          'writtenAt in future ($writtenAt)',
        );
        throw const DewIapException('republish_written_at_future');
      }
      if (now.difference(writtenAt).inDays < 2) {
        debugPrint(
          'DewIapService.extendJournalVisibility: rejected — republish '
          'writtenAt too recent ($writtenAt)',
        );
        throw const DewIapException('republish_written_at_too_recent');
      }
      if (now.difference(writtenAt).inDays > 365) {
        debugPrint(
          'DewIapService.extendJournalVisibility: rejected — republish '
          'writtenAt too old ($writtenAt)',
        );
        throw const DewIapException('republish_written_at_too_old');
      }
      if (republishEntry.content.trim().isEmpty) {
        debugPrint(
          'DewIapService.extendJournalVisibility: rejected — republish '
          'content empty entryId=$trimmedEntryId',
        );
        throw const DewIapException('republish_content_empty');
      }
      if (republishEntry.content.length > 5000) {
        debugPrint(
          'DewIapService.extendJournalVisibility: rejected — republish '
          'content too long len=${republishEntry.content.length}',
        );
        throw const DewIapException('republish_content_too_long');
      }
      // writtenAt 로컬 날짜 키 (id 해시 검증용). 서버가 ms 만으로 reconstruct
      // 하면 timezone 차이로 자정 근처 일지 날짜가 어긋남.
      final writtenAtDateKey =
          '${republishEntry.writtenAt.year.toString().padLeft(4, '0')}'
          '${republishEntry.writtenAt.month.toString().padLeft(2, '0')}'
          '${republishEntry.writtenAt.day.toString().padLeft(2, '0')}';
      // author 정보(nickname/photo/country)와 isAI/aiStyle 은 서버가
      // user doc 에서 직접 채우므로 payload 에 포함하지 않음.
      republishPayload = {
        'content': republishEntry.content,
        'contentStyleRanges': republishEntry.contentStyleRanges
            .map((range) => range.toMap())
            .toList(growable: false),
        'contentLength': republishEntry.contentLength,
        'writtenAt': republishEntry.writtenAt.millisecondsSinceEpoch,
        'writtenAtDateKey': writtenAtDateKey,
      };
    }
    debugPrint(
      'DewIapService.extendJournalVisibility: call entryId=$trimmedEntryId days=$days '
      'mode=${republishPayload == null ? 'extend' : 'republish'} '
      'useDebugCollections=$kDebugMode',
    );
    final callable = _functions.callableWithDebugFlag(
      'extendJournalVisibilityWithDew',
    );
    try {
      final response = await callable.call<Object?>({
        'entryId': trimmedEntryId,
        'days': days,
        'republishPayload': ?republishPayload,
      });
      final result = DewVisibilityExtensionResult.fromData(
        response.data is Map
            ? Map<Object?, Object?>.from(response.data as Map)
            : null,
      );
      debugPrint(
        'DewIapService.extendJournalVisibility: success entryId=$entryId '
        'days=${result.days} cost=${result.dewCost} '
        'balanceAfter=${result.balanceAfter} '
        'visibleUntil=${result.visibleUntil}',
      );
      return result;
    } catch (error, stackTrace) {
      if (error is FirebaseFunctionsException) {
        debugPrint(
          'DewIapService.extendJournalVisibility: failed entryId=$entryId '
          'days=$days code=${error.code} message=${error.message} '
          'details=${error.details}',
        );
      } else {
        debugPrint(
          'DewIapService.extendJournalVisibility: failed entryId=$entryId '
          'days=$days error=$error',
        );
      }
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }
}
