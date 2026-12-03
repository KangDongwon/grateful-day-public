part of '../gratitude_sharing_screen.dart';

class _PresenceBanner extends StatelessWidget {
  const _PresenceBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        message,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: AppColors.primaryStrong,
          fontWeight: FontWeight.w600,
          height: 1.45,
        ),
      ),
    );
  }
}
