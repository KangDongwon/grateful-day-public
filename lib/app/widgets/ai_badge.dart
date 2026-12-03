import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gratefulday/app/theme/app_theme.dart';

class AiBadge extends StatelessWidget {
  const AiBadge({super.key, required this.fontSize});

  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 6.w),
      padding: EdgeInsets.fromLTRB(4.w, 0, 6.w, 0),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.primary),
        borderRadius: BorderRadius.circular(10.r),
      ),
      child: Text(
        'Virtual',
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
          fontSize: fontSize,
          fontStyle: FontStyle.italic,
          color: AppColors.primary,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
