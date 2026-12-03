import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';

/// 모든 CF 호출 payload 에 `useDebugCollections: kDebugMode` 가 들어가야 하므로
/// httpsCallable wrapper 로 자동 주입. caller 가 같은 키를 명시하면 그 값을 우선.
extension FirebaseFunctionsDebugFlag on FirebaseFunctions {
  DebugFlagCallable callableWithDebugFlag(String name) =>
      DebugFlagCallable._(httpsCallable(name));
}

class DebugFlagCallable {
  DebugFlagCallable._(this._callable);

  final HttpsCallable _callable;

  Future<HttpsCallableResult<T>> call<T>([Map<String, dynamic>? data]) {
    final merged = <String, dynamic>{
      'useDebugCollections': kDebugMode,
      ...?data,
    };
    return _callable.call<T>(merged);
  }
}
