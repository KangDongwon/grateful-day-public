import 'package:flutter/material.dart';

/// 플랫폼 관습에 맞춘 "더 보기" 아이콘.
/// - iOS: 가로 3점 (`...`)
/// - Android · 기타: 세로 3점 (`⋮`)
///
/// 앱 곳곳의 kebab/meatball 버튼은 이걸 쓰면 플랫폼별 분기 재작성 안 해도 됨.
class PlatformMoreIcon extends StatelessWidget {
  const PlatformMoreIcon({super.key, this.size, this.color});

  final double? size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final isIOS = Theme.of(context).platform == TargetPlatform.iOS;
    return Icon(
      isIOS ? Icons.more_horiz_rounded : Icons.more_vert_rounded,
      size: size,
      color: color,
    );
  }
}
