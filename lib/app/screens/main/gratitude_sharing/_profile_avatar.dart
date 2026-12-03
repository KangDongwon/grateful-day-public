part of '../gratitude_sharing_screen.dart';

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({
    required this.profilePath,
    required this.nickname,
    required this.isAI,
    required this.aiStyle,
  });

  final String? profilePath;
  final String nickname;
  final bool isAI;
  final String? aiStyle;

  @override
  Widget build(BuildContext context) {
    if (isAI) {
      final style = parseAiStyle(aiStyle);
      if (style != null) {
        return AiFaceAvatar(size: 42.r, style: style);
      }
      return _fallbackAvatar();
    }
    if (profilePath != null && profilePath!.isNotEmpty) {
      return AppNetworkImage(
        imagePath: profilePath!,
        width: 42.r,
        height: 42.r,
        isCircular: true,
        errorChild: _fallbackAvatar(),
      );
    }
    return _fallbackAvatar();
  }

  Widget _fallbackAvatar() {
    return CircleAvatar(
      radius: 21.r,
      backgroundColor: const Color(0xFFEAF2E3),
      child: Text(nickname.isEmpty ? '?' : nickname.characters.first),
    );
  }
}
