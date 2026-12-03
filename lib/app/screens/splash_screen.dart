import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../l10n/l10n.dart';
import '../theme/app_theme.dart';

/// 풍성한 나무 — assets/icons/app_icon_gratitude_tree_transparent.svg 와 같은
/// 구조 (ground / trunk / 4 branches / 17 leaves(3-tier) / 5 fruits / glow).
/// progress 0.0~1.0 동안 단계적으로 그려짐.
class _LushPlusTreePainter extends CustomPainter {
  const _LushPlusTreePainter({required this.progress});

  final double progress;

  double _phase(double start, double end) =>
      ((progress - start) / (end - start)).clamp(0.0, 1.0);

  // SVG 좌표 (1024×1024) 기준 데이터.
  static const _largeLeaves = <List<double>>[
    [512, 278, 144],
    [328, 356, 144],
    [696, 324, 144],
    [236, 480, 144],
    [512, 450, 144],
    [788, 438, 144],
    [388, 578, 144],
    [636, 578, 144],
  ];
  static const _midLeaves = <List<double>>[
    [450, 232, 96],
    [590, 230, 96],
    [284, 436, 96],
    [728, 398, 96],
    [512, 602, 92],
  ];
  static const _darkLeaves = <List<double>>[
    [420, 386, 70],
    [614, 372, 70],
    [494, 500, 70],
    [540, 194, 70],
  ];
  static const _fruits = <List<double>>[
    [336, 340, 36],
    [512, 414, 36],
    [720, 500, 36],
    [310, 594, 36],
    [664, 592, 36],
  ];
  // [x1, y1, x2, y2, strokeWidth].
  static const _branches = <List<double>>[
    [512, 514, 308, 452, 34],
    [512, 474, 716, 402, 34],
    [512, 430, 390, 286, 28],
    [512, 390, 624, 266, 28],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 1024;
    canvas.save();
    canvas.scale(scale);

    // glow (0.0~0.12).
    final glowT = _phase(0.0, 0.12);
    if (glowT > 0) {
      final rect = Rect.fromCircle(center: const Offset(512, 480), radius: 250);
      final glowPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFF6E4B8).withValues(alpha: 0.46 * glowT),
            const Color(0xFFF6E4B8).withValues(alpha: 0.12 * glowT),
            const Color(0x00F6E4B8),
          ],
          stops: const [0.0, 0.58, 1.0],
        ).createShader(rect);
      canvas.drawCircle(const Offset(512, 480), 250, glowPaint);
    }

    // ground (0.08~0.22) — 중앙에서 좌우로 자람.
    final groundT = _phase(0.08, 0.22);
    if (groundT > 0) {
      const start = 306.0;
      const end = 718.0;
      const center = (start + end) / 2;
      final halfWidth = (end - start) / 2 * groundT;
      canvas.drawLine(
        Offset(center - halfWidth, 862),
        Offset(center + halfWidth, 862),
        Paint()
          ..color = const Color(0xFFD9BF95)
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 30,
      );
    }

    // trunk (0.16~0.36) — 바닥에서 위로 자람.
    final trunkT = _phase(0.16, 0.36);
    if (trunkT > 0) {
      final topY = 830 - (830 - 346) * trunkT;
      canvas.drawLine(
        const Offset(512, 830),
        Offset(512, topY),
        Paint()
          ..color = const Color(0xFF8A6547)
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 52,
      );
    }

    // branches (0.30~0.48) — 줄기에서 끝점으로 뻗어나감.
    final branchPhaseStart = 0.30;
    final branchPhaseEnd = 0.48;
    for (var i = 0; i < _branches.length; i++) {
      final perDuration =
          (branchPhaseEnd - branchPhaseStart) / _branches.length;
      final localStart = branchPhaseStart + i * perDuration;
      final t = _phase(localStart, localStart + perDuration * 1.6);
      if (t <= 0) continue;
      final b = _branches[i];
      final dx = (b[2] - b[0]) * t;
      final dy = (b[3] - b[1]) * t;
      canvas.drawLine(
        Offset(b[0], b[1]),
        Offset(b[0] + dx, b[1] + dy),
        Paint()
          ..color = const Color(0xFF8A6547)
          ..strokeCap = StrokeCap.round
          ..strokeWidth = b[4],
      );
    }

    void paintGroup(
      List<List<double>> data,
      Color color,
      double startPhase,
      double endPhase, {
      Curve curve = Curves.easeOutBack,
    }) {
      final perDuration = (endPhase - startPhase) / data.length;
      for (var i = 0; i < data.length; i++) {
        final localStart = startPhase + i * perDuration;
        final rawT = _phase(localStart, localStart + perDuration * 2.5);
        if (rawT <= 0) continue;
        final t = curve.transform(rawT.clamp(0.0, 1.0));
        final c = data[i];
        canvas.drawCircle(
          Offset(c[0], c[1]),
          c[2] * t.clamp(0.0, 1.0),
          Paint()..color = color,
        );
      }
    }

    // 큰 잎 8개 — base green (0.42~0.66).
    paintGroup(_largeLeaves, const Color(0xFF5F8F49), 0.42, 0.66);
    // 중간 잎 5개 — mid green (0.58~0.78).
    paintGroup(_midLeaves, const Color(0xFF7CAF5B), 0.58, 0.78);
    // 어두운 잎 4개 — dark accent (0.7~0.86).
    paintGroup(_darkLeaves, const Color(0xFF3F6E35), 0.70, 0.86);
    // 열매 5개 (0.82~1.0).
    paintGroup(_fruits, const Color(0xFFE8875B), 0.82, 1.0);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LushPlusTreePainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _controller;
  late final AnimationController _treeController;
  late final Animation<double> _titleOpacity;
  late final Animation<double> _titleOffset;
  late final Animation<double> _subtitleOpacity;
  late final Animation<double> _subtitleOffset;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    )..repeat(reverse: true);
    _treeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    )..forward();
    _titleOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.08, 0.42, curve: Curves.easeOut),
    );
    _titleOffset = Tween<double>(begin: 18, end: 0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.08, 0.42, curve: Curves.easeOutCubic),
      ),
    );
    _subtitleOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.22, 0.6, curve: Curves.easeOut),
    );
    _subtitleOffset = Tween<double>(begin: 14, end: 0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.22, 0.6, curve: Curves.easeOutCubic),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _treeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final pulse = Curves.easeInOut.transform(_controller.value);
          final glowScale = lerpDouble(0.92, 1.08, pulse) ?? 1;
          final glowOpacity = lerpDouble(0.2, 0.34, pulse) ?? 0.28;
          final cardOffset = lerpDouble(0, -6, pulse) ?? 0;

          return Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [AppColors.surfaceSoft, AppColors.background],
              ),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Center(
                  child: Transform.scale(
                    scale: glowScale,
                    child: Opacity(
                      opacity: glowOpacity,
                      child: Container(
                        width: 260.w,
                        height: 260.w,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              AppColors.secondaryStrong,
                              Color(0x00AFC8AD),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                SafeArea(
                  child: Center(
                    child: Transform.translate(
                      offset: Offset(0, cardOffset),
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 32.w),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AnimatedBuilder(
                              animation: _treeController,
                              builder: (context, _) {
                                return SizedBox(
                                  width: 200.w,
                                  height: 200.w,
                                  child: CustomPaint(
                                    painter: _LushPlusTreePainter(
                                      progress: _treeController.value,
                                    ),
                                  ),
                                );
                              },
                            ),
                            SizedBox(height: 18.w),
                            Opacity(
                              opacity: _titleOpacity.value.clamp(0, 1),
                              child: Transform.translate(
                                offset: Offset(0, _titleOffset.value),
                                child: Text(
                                  context.l10n.appTitle,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineMedium
                                      ?.copyWith(
                                        fontSize: 36.sp,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.6,
                                        color: AppColors.textPrimary,
                                      ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Opacity(
                              opacity: _subtitleOpacity.value.clamp(0, 1),
                              child: Transform.translate(
                                offset: Offset(0, _subtitleOffset.value),
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(maxWidth: 280.w),
                                  child: Text(
                                    context.l10n.splashTagline,
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context).textTheme.bodyLarge
                                        ?.copyWith(
                                          height: 1.6,
                                          color: AppColors.mutedText,
                                        ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
