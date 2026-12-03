import 'package:flutter/widgets.dart';

/// 앱이 지원하는 언어 enum. `MaterialApp.supportedLocales` 와 동기화 유지.
/// 새 언어 추가 시: 여기 enum 에 값 추가 → 모든 `pickByLocale` 호출과
/// `AppDateFormatter` 등 enum 매핑 switch 가 컴파일 단계에서 non-exhaustive
/// 로 잡혀 누락 없이 채우게 됨.
enum AppSupportedLocale {
  en,
  ko;

  static AppSupportedLocale fromContext(BuildContext context) {
    return fromLocale(Localizations.localeOf(context));
  }

  static AppSupportedLocale fromLocale(Locale locale) {
    return switch (locale.languageCode.toLowerCase()) {
      'ko' => ko,
      _ => en,
    };
  }
}

/// locale 별 값 선택 헬퍼. 새 언어 추가 시 시그니처에 required 인자 추가하면
/// 모든 호출 지점이 컴파일 에러 → 누락 없이 채우게 됨.
T pickByLocale<T>(BuildContext context, {required T en, required T ko}) {
  return switch (AppSupportedLocale.fromContext(context)) {
    AppSupportedLocale.en => en,
    AppSupportedLocale.ko => ko,
  };
}

/// 각 지원 언어에 대해 "이 언어를 주 언어로 쓰는 국가" (ISO 3166-1 alpha-2).
/// 앱 목적상 실용적으로 정의 — 다언어 병용국은 주 언어 아닌 걸로 취급.
/// switch 로 두면 enum 값 추가 시 non-exhaustive 컴파일 에러로 누락 방지.
Set<String> _localePrimaryCountries(AppSupportedLocale locale) {
  return switch (locale) {
    AppSupportedLocale.en => const {'US', 'GB', 'CA', 'AU', 'NZ', 'IE'},
    AppSupportedLocale.ko => const {'KR'},
  };
}

/// 각 지원 언어의 대표 국가 — 매칭되는 국가가 없을 때 폴백 기본값.
/// switch 로 두면 enum 값 추가 시 non-exhaustive 컴파일 에러로 누락 방지.
String _localeCanonicalCountry(AppSupportedLocale locale) {
  return switch (locale) {
    AppSupportedLocale.en => 'US',
    AppSupportedLocale.ko => 'KR',
  };
}

/// [countryCode] 가 어떤 지원 언어의 주 언어 국가 중 하나이면 true.
bool isCountryPrimaryLanguageSupported(String countryCode) {
  final code = countryCode.trim().toUpperCase();
  if (code.isEmpty) return false;
  return AppSupportedLocale.values.any(
    (locale) => _localePrimaryCountries(locale).contains(code),
  );
}

/// 현재 활성 앱 로케일의 대표 국가.
String canonicalCountryForActiveLocale(BuildContext context) {
  return _localeCanonicalCountry(AppSupportedLocale.fromContext(context));
}
