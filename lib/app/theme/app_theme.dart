import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

abstract final class AppColors {
  static const primary = Color(0xFF88AB8E);
  static const primaryStrong = Color(0xFF6B8A7A);
  static const background = Color(0xFFF8F7F2);
  static const textPrimary = Color(0xFF2D3250);
  static const secondary = Color(0xFF6B8A7A);
  static const secondaryStrong = Color(0xFFAFC8AD);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceMuted = Color(0xFFF7F8F4);
  static const surfaceSoft = Color(0xFFF7F8F4);
  static const outline = Color(0xFFD7DDD2);
  static const mutedText = Color(0xFF707789);
  static const indicator = Color(0xFFE2EBE0);
  static const avatarBackground = Color(0xFFE6EEE5);
  static const shimmerBase = Color(0xFFE8EFE6);
  static const shimmerHighlight = Color(0xFFF8FBF7);
  static const warningSoft = Color(0xFFF6E9E0);
  static const warningText = Color(0xFF9B5B3A);
  static const overlay = Color(0xB22D3250);
  static const error = Color(0xFFD05C5C);
}

ThemeData buildAppTheme({TargetPlatform? platform}) {
  final colorScheme =
      ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        brightness: Brightness.light,
      ).copyWith(
        primary: AppColors.primary,
        onPrimary: Colors.white,
        secondary: AppColors.secondary,
        onSecondary: Colors.white,
        surface: AppColors.surface,
        onSurface: AppColors.textPrimary,
        error: AppColors.error,
        onError: Colors.white,
      );

  return ThemeData(
    platform: platform,
    fontFamily: 'Pretendard',
    primaryColor: AppColors.primary,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: AppColors.background,
    canvasColor: AppColors.background,
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: AppColors.background,
      titleTextStyle: TextStyle(
        fontFamily: 'Pretendard',
        fontSize: 20.sp,
        height: 1.3,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
      ),
      toolbarTextStyle: TextStyle(
        fontFamily: 'Pretendard',
        fontSize: 20.sp,
        height: 1.3,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
      ),
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 0.5,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12.r),
        side: const BorderSide(color: AppColors.outline),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.outline,
      thickness: 1,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return AppColors.secondaryStrong;
          }
          return AppColors.primary;
        }),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return const Color(0xFFF7F8F4);
          }
          return Colors.white;
        }),
        textStyle: WidgetStatePropertyAll(
          TextStyle(
            inherit: false,
            fontFamily: 'Pretendard',
            fontSize: 18.sp,
            height: 1.2,
            fontWeight: FontWeight.w700,
          ),
        ),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        ),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(18.r)),
        ),
        elevation: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return 0;
          }
          return 6;
        }),
        shadowColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return Colors.transparent;
          }
          return AppColors.primaryStrong.withValues(alpha: 0.24);
        }),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primaryStrong,
        side: const BorderSide(color: AppColors.outline),
        textStyle: TextStyle(
          inherit: false,
          fontFamily: 'Pretendard',
          fontSize: 17.sp,
          height: 1.2,
          fontWeight: FontWeight.w600,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18.r),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: AppColors.primaryStrong),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20.r),
        borderSide: const BorderSide(color: AppColors.outline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20.r),
        borderSide: const BorderSide(color: AppColors.outline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20.r),
        borderSide: const BorderSide(
          color: AppColors.primaryStrong,
          width: 1.4,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20.r),
        borderSide: const BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20.r),
        borderSide: const BorderSide(color: AppColors.error, width: 1.4),
      ),
    ),
    textTheme: TextTheme(
      headlineMedium: TextStyle(
        fontSize: 32.sp,
        height: 1.2,
        color: AppColors.textPrimary,
      ),
      headlineSmall: TextStyle(
        fontSize: 26.sp,
        height: 1.25,
        color: AppColors.textPrimary,
      ),
      titleLarge: TextStyle(
        fontSize: 22.sp,
        height: 1.3,
        color: AppColors.textPrimary,
      ),
      titleMedium: TextStyle(
        fontSize: 20.sp,
        height: 1.3,
        color: AppColors.textPrimary,
      ),
      titleSmall: TextStyle(
        fontSize: 18.sp,
        height: 1.35,
        color: AppColors.textPrimary,
      ),
      bodyLarge: TextStyle(
        fontSize: 18.sp,
        height: 1.45,
        color: AppColors.textPrimary,
      ),
      bodyMedium: TextStyle(
        fontSize: 16.sp,
        height: 1.45,
        color: AppColors.textPrimary,
      ),
      bodySmall: TextStyle(
        fontSize: 14.sp,
        height: 1.4,
        color: AppColors.mutedText,
      ),
      labelLarge: TextStyle(
        fontSize: 14.sp,
        height: 1.3,
        color: AppColors.mutedText,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.background,
      surfaceTintColor: AppColors.background,
      shadowColor: Colors.transparent,
      indicatorColor: AppColors.indicator,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 14.sp,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? AppColors.primaryStrong : AppColors.mutedText,
        );
      }),
    ),
  );
}
