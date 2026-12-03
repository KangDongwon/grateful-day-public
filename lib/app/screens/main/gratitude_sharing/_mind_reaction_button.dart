part of '../gratitude_sharing_screen.dart';

/// 하트 버튼. 3가지 상태를 표현:
///  1-1) isMine → 빨강 채워진 하트 (`Icons.favorite_rounded`, red)
///  1-2) !isMine && mindCount > 0 → 빨강 테두리 빈 하트 (`favorite_border`, red)
///  1-3) !isMine && mindCount == 0 → 회색 테두리 빈 하트 (`favorite_border`, grey)
class _MindReactionButton extends StatelessWidget {
  const _MindReactionButton({
    required this.mindCount,
    required this.isMine,
    this.onTap,
  });

  final int mindCount;
  final bool isMine;
  final VoidCallback? onTap;

  static const Color _activeColor = Color(0xFFE05959);
  static const Color _inactiveColor = Color(0xFFB5B5B5);

  @override
  Widget build(BuildContext context) {
    final hasAny = mindCount > 0;
    final color = (isMine || hasAny) ? _activeColor : _inactiveColor;
    final icon = isMine
        ? Icons.favorite_rounded
        : Icons.favorite_border_rounded;

    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Padding(
          padding: EdgeInsets.all(6.w),
          child: Icon(icon, size: 22.sp, color: color),
        ),
      ),
    );
  }
}
