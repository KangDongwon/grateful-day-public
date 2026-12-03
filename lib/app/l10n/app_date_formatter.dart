import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import 'app_supported_locale.dart';

class AppDateFormatter {
  const AppDateFormatter._(this._locale);

  factory AppDateFormatter.of(BuildContext context) {
    return AppDateFormatter.fromLocale(Localizations.localeOf(context));
  }

  factory AppDateFormatter.fromLocale(Locale locale) {
    return AppDateFormatter._(AppSupportedLocale.fromLocale(locale));
  }

  final AppSupportedLocale _locale;

  String get _localeName => switch (_locale) {
    AppSupportedLocale.ko => 'ko',
    AppSupportedLocale.en => 'en',
  };

  bool get isKorean => _locale == AppSupportedLocale.ko;

  String formatMediumDate(DateTime value) {
    return switch (_locale) {
      AppSupportedLocale.ko => DateFormat(
        'yyyy.MM.dd',
        _localeName,
      ).format(value),
      AppSupportedLocale.en => DateFormat(
        'MMM d, yyyy',
        _localeName,
      ).format(value),
    };
  }

  String formatLongDate(DateTime value) {
    return switch (_locale) {
      AppSupportedLocale.ko => DateFormat(
        'yyyy년 M월 d일',
        _localeName,
      ).format(value),
      AppSupportedLocale.en => DateFormat(
        'MMMM d, yyyy',
        _localeName,
      ).format(value),
    };
  }

  String formatLongDateWeekday(DateTime value) {
    return switch (_locale) {
      AppSupportedLocale.ko => DateFormat(
        'yyyy년 M월 d일 EEEE',
        _localeName,
      ).format(value),
      AppSupportedLocale.en => DateFormat(
        'EEEE, MMM d, yyyy',
        _localeName,
      ).format(value),
    };
  }

  String formatMonthDay(DateTime value) {
    return switch (_locale) {
      AppSupportedLocale.ko => DateFormat('M월 d일', _localeName).format(value),
      AppSupportedLocale.en => DateFormat('MMM d', _localeName).format(value),
    };
  }

  String formatMonthDayWeekday(DateTime value) {
    return switch (_locale) {
      AppSupportedLocale.ko => DateFormat(
        'M월 d일 EEEE',
        _localeName,
      ).format(value),
      AppSupportedLocale.en => DateFormat(
        'EEE, MMM d',
        _localeName,
      ).format(value),
    };
  }

  String formatMonthDayWeekday2(DateTime value) {
    return switch (_locale) {
      AppSupportedLocale.ko => DateFormat(
        'M월 d일 (EEE)',
        _localeName,
      ).format(value),
      AppSupportedLocale.en => DateFormat(
        'EEE, MMM d',
        _localeName,
      ).format(value),
    };
  }

  String formatMonthDayWeekdayTime(DateTime value) {
    return switch (_locale) {
      AppSupportedLocale.ko => DateFormat(
        'M월 d일 EEEE a h:mm:ss',
        _localeName,
      ).format(value),
      AppSupportedLocale.en => DateFormat(
        'EEE, MMM d, h:mm:ss a',
        _localeName,
      ).format(value),
    };
  }

  String formatVisibilityUntil(DateTime value) {
    return switch (_locale) {
      AppSupportedLocale.ko => DateFormat(
        'M월 d일 a h:mm:ss',
        _localeName,
      ).format(value),
      AppSupportedLocale.en => DateFormat(
        'MMM d, h:mm:ss a',
        _localeName,
      ).format(value),
    };
  }

  String formatMonthDayTime(DateTime value) {
    return switch (_locale) {
      AppSupportedLocale.ko => DateFormat(
        'M월 d일 HH:mm',
        _localeName,
      ).format(value),
      AppSupportedLocale.en => DateFormat(
        'MMM d, HH:mm',
        _localeName,
      ).format(value),
    };
  }

  String formatMonthDayTimeFull(DateTime value) {
    return switch (_locale) {
      AppSupportedLocale.ko => DateFormat(
        'M월 d일 HH:mm:ss',
        _localeName,
      ).format(value),
      AppSupportedLocale.en => DateFormat(
        'MMM d, HH:mm:ss',
        _localeName,
      ).format(value),
    };
  }

  /// 연/월 라벨 — e.g. "2026년 6월" / "June 2026".
  String formatYearMonth(DateTime value) {
    return switch (_locale) {
      AppSupportedLocale.ko => DateFormat(
        'yyyy년 M월',
        _localeName,
      ).format(value),
      AppSupportedLocale.en => DateFormat(
        'MMMM yyyy',
        _localeName,
      ).format(value),
    };
  }
}

extension AppDateFormatterX on BuildContext {
  AppDateFormatter get dateFormatter => AppDateFormatter.of(this);
}
