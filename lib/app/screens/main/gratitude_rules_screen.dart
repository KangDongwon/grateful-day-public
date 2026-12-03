import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../l10n/l10n.dart';

class GratitudeRulesScreen extends StatefulWidget {
  const GratitudeRulesScreen({super.key});

  @override
  State<GratitudeRulesScreen> createState() => _GratitudeRulesScreenState();
}

class _GratitudeRulesScreenState extends State<GratitudeRulesScreen> {
  static const _romanNumbers = <String>['I', 'II', 'III', 'IV', 'V'];
  static const _bgColor = Color(0xFFF7F1E8);
  static const _fadeHeight = 72.0;

  final ScrollController _scrollController = ScrollController();
  bool _atBottom = true;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_handleScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _handleScroll());
  }

  @override
  void dispose() {
    _scrollController.removeListener(_handleScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _handleScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    final atBottom =
        position.maxScrollExtent <= 0 ||
        position.pixels >= position.maxScrollExtent - 1;
    if (atBottom != _atBottom) {
      setState(() => _atBottom = atBottom);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sections = <_RuleSection>[
      _RuleSection(
        title: context.l10n.gratitudeRuleItem1Title,
        body: context.l10n.gratitudeRuleItem1,
      ),
      _RuleSection(
        title: context.l10n.gratitudeRuleItem2Title,
        body: context.l10n.gratitudeRuleItem2,
      ),
      _RuleSection(
        title: context.l10n.gratitudeRuleItem3Title,
        body: context.l10n.gratitudeRuleItem3,
        sub: context.l10n.gratitudeRuleItem3Sub,
      ),
      _RuleSection(
        title: context.l10n.gratitudeRuleItem4Title,
        body: context.l10n.gratitudeRuleItem4,
      ),
      _RuleSection(
        title: context.l10n.gratitudeRuleItem5Title,
        body: context.l10n.gratitudeRuleItem5,
        sub: context.l10n.gratitudeRuleItem5Sub,
      ),
    ];

    return Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        centerTitle: true,
        backgroundColor: _bgColor,
        title: Text(context.l10n.gratitudeRulesTitle),
      ),
      body: SafeArea(
        child: Stack(
          children: [
            ListView(
              controller: _scrollController,
              padding: EdgeInsets.fromLTRB(20.w, 16, 20.w, 120),
              children: [
                Text(
                  '  ${context.l10n.gratitudeRuleIntro}',
                  textAlign: TextAlign.left,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: const Color(0xFF4B3B2F),
                    height: 1.85,
                  ),
                ),
                const SizedBox(height: 28),
                for (var index = 0; index < sections.length; index++) ...[
                  _RuleTile(
                    numberLabel: _romanNumbers[index],
                    title: sections[index].title,
                    text: sections[index].body,
                    subText: sections[index].sub,
                  ),
                  if (index != sections.length - 1) const SizedBox(height: 28),
                ],
                const SizedBox(height: 32),
                Text(
                  '  ${context.l10n.gratitudeRuleOutro}',
                  textAlign: TextAlign.left,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: const Color(0xFF5B4A3D),
                    height: 1.8,
                  ),
                ),
              ],
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: IgnorePointer(
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 180),
                  opacity: _atBottom ? 0 : 1,
                  child: Container(
                    height: _fadeHeight,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x00F7F1E8), _bgColor],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RuleSection {
  const _RuleSection({required this.title, required this.body, this.sub});

  final String title;
  final String body;
  final String? sub;
}

class _RuleTile extends StatelessWidget {
  const _RuleTile({
    required this.numberLabel,
    required this.title,
    required this.text,
    this.subText,
  });

  final String numberLabel;
  final String title;
  final String text;
  final String? subText;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10.w,
            children: [
              Text(
                numberLabel,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: const Color(0xFF6E4D34),
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.4,
                ),
              ),
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: const Color(0xFF2F261F),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(
          '  $text',
          textAlign: TextAlign.left,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: const Color(0xFF2F261F),
            fontWeight: FontWeight.w600,
            height: 1.8,
          ),
        ),
        if (subText != null) ...[
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(10.w, 12, 10.w, 12),
            decoration: BoxDecoration(
              color: const Color(0xFFEFE2D4),
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Text(
              subText!,
              textAlign: TextAlign.left,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: const Color(0xFF7A4531),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
