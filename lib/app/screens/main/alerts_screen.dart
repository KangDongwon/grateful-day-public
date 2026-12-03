import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../l10n/l10n.dart';
import '../../providers/app_providers.dart';
import '../../services/reminder_settings_service.dart';
import '../../services/user_profile_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_feedback.dart';

class AlertsScreen extends ConsumerStatefulWidget {
  const AlertsScreen({super.key});

  @override
  ConsumerState<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends ConsumerState<AlertsScreen>
    with WidgetsBindingObserver {
  static const bool _showServerPushSetting = false;

  bool _isSaving = false;
  bool _isReminderSettingsLoading = true;
  bool _isPushPreferenceLoading = true;
  bool _isSystemNotificationEnabled = false;
  bool _isServerPushEnabled = true;
  bool _isLocalAlarmEnabled = true;
  TimeOfDay _reminderTime = const TimeOfDay(hour: 21, minute: 0);

  ReminderSettingsService get _reminderSettingsService =>
      ref.read(reminderSettingsServiceProvider);

  UserProfileService get _userProfileService =>
      ref.read(userProfileServiceProvider);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadSettings();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadSettings(silent: true);
    }
  }

  Future<void> _loadSettings({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _isReminderSettingsLoading = true;
        _isPushPreferenceLoading = true;
      });
    }

    _reminderSettingsService.loadSettings().then((reminderSettings) {
      if (!mounted) return;
      setState(() {
        _isSystemNotificationEnabled =
            reminderSettings.isSystemNotificationEnabled;
        _reminderTime = reminderSettings.reminderTime;
        _isLocalAlarmEnabled = reminderSettings.isReminderEnabled;
        _isReminderSettingsLoading = false;
      });
    });

    _userProfileService.getCurrentPushNotificationPreference().then((
      pushEnabled,
    ) {
      if (!mounted) return;
      setState(() {
        _isServerPushEnabled = pushEnabled;
        _isPushPreferenceLoading = false;
      });
    });
  }

  Future<void> _handleServerPushToggle(bool nextValue) async {
    if (_isSaving) return;

    if (nextValue && !_isSystemNotificationEnabled) {
      await _showSystemNotificationDisabledDialog();
      return;
    }

    setState(() => _isSaving = true);
    await _userProfileService.updateCurrentNotificationPreferences(
      pushNotificationsEnabled: nextValue,
    );
    if (!mounted) return;
    setState(() {
      _isServerPushEnabled = nextValue;
      _isSaving = false;
    });
  }

  Future<void> _handleLocalAlarmToggle(bool nextValue) async {
    if (_isSaving) return;

    if (nextValue && !_isSystemNotificationEnabled) {
      await _showSystemNotificationDisabledDialog();
      return;
    }

    setState(() => _isSaving = true);
    await _reminderSettingsService.setReminderEnabled(nextValue);
    if (!mounted) return;
    setState(() {
      _isLocalAlarmEnabled = nextValue;
      _isSaving = false;
    });
  }

  Future<void> _pickReminderTime() async {
    if (_isSaving || !_isLocalAlarmEnabled) return;

    final picked = await showTimePicker(
      context: context,
      initialTime: _reminderTime,
      builder: (context, child) {
        final theme = Theme.of(context);
        return Theme(
          data: theme.copyWith(
            colorScheme: theme.colorScheme.copyWith(
              primary: AppColors.primaryStrong,
              onPrimary: Colors.white,
              surface: AppColors.surface,
              onSurface: AppColors.textPrimary,
            ),
            dialogTheme: const DialogThemeData(
              backgroundColor: AppColors.background,
            ),
            timePickerTheme: TimePickerThemeData(
              backgroundColor: AppColors.background,
              hourMinuteColor: WidgetStateColor.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return AppColors.primaryStrong;
                }
                return AppColors.surfaceSoft;
              }),

              hourMinuteTextColor: WidgetStateColor.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return Colors.white;
                }
                return AppColors.textPrimary;
              }),
              dayPeriodColor: WidgetStateColor.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return AppColors.primaryStrong;
                }
                return AppColors.surfaceSoft;
              }),

              dayPeriodTextColor: WidgetStateColor.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return Colors.white;
                }
                return AppColors.textPrimary;
              }),
              dialBackgroundColor: AppColors.surfaceSoft,
              dialHandColor: AppColors.primaryStrong,
              dialTextColor: AppColors.textPrimary,
              entryModeIconColor: AppColors.primaryStrong,
              helpTextStyle: theme.textTheme.labelLarge?.copyWith(
                color: AppColors.mutedText,
                fontWeight: FontWeight.w600,
              ),
              hourMinuteTextStyle: theme.textTheme.headlineMedium?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28.r),
              ),
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primaryStrong,
              ),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked == null) return;

    setState(() => _isSaving = true);
    await _reminderSettingsService.setReminderTime(picked);
    if (!mounted) return;
    setState(() {
      _reminderTime = picked;
      _isSaving = false;
    });
  }

  Future<void> _showSystemNotificationDisabledDialog() async {
    final l10n = context.l10n;
    final shouldOpenSettings = await showAppConfirmDialog(
      context,
      title: l10n.alertsPermissionDialogTitle,
      content: Text(
        l10n.alertsPermissionDialogDescription,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.6),
      ),
      cancelLabel: l10n.alertsPermissionDialogCancel,
      confirmLabel: l10n.alertsOpenSettingsButton,
    );

    if (shouldOpenSettings == true) {
      await _reminderSettingsService.openSystemNotificationSettings();
    }
  }

  String _formatReminderTime(BuildContext context, TimeOfDay time) {
    return MaterialLocalizations.of(context).formatTimeOfDay(
      time,
      alwaysUse24HourFormat: MediaQuery.of(context).alwaysUse24HourFormat,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final formattedTime = _formatReminderTime(context, _reminderTime);
    final isReminderContentReady = !_isReminderSettingsLoading;
    final isPushContentReady = !_isPushPreferenceLoading;
    final effectiveServerPushEnabled =
        _isSystemNotificationEnabled && _isServerPushEnabled;
    final effectiveLocalAlarmEnabled =
        _isSystemNotificationEnabled && _isLocalAlarmEnabled;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.alertsTitle)),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(20.w, 16, 20.w, 120),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40.w,
                  height: 40.w,
                  decoration: BoxDecoration(
                    color: AppColors.avatarBackground,
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                  child: Icon(Icons.notifications_none_rounded, size: 21.sp),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Text(
                    l10n.alertsSubtitle,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: AppColors.textPrimary,
                      height: 1.6,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (!_isSystemNotificationEnabled && isReminderContentReady) ...[
              _SystemNotificationBanner(
                title: l10n.alertsReminderSystemOffTitle,
                description: l10n.alertsReminderSystemOffDescription,
                buttonLabel: l10n.alertsOpenSettingsButton,
                onPressed: _showSystemNotificationDisabledDialog,
              ),
              const SizedBox(height: 14),
            ],
            _NotificationSettingCard(
              title: l10n.alertsDailyReminderTitle,
              description: !isReminderContentReady
                  ? null
                  : (_isSystemNotificationEnabled
                        ? (_isLocalAlarmEnabled
                              ? l10n.alertsDailyReminderEnabledDescription
                              : l10n.alertsDailyReminderDisabledDescription)
                        : l10n.alertsReminderSystemOffInlineDescription),
              value: effectiveLocalAlarmEnabled,
              icon: Icons.notifications_active_outlined,
              isLoading: !isReminderContentReady,
              onChanged: _handleLocalAlarmToggle,
            ),
            const SizedBox(height: 12),
            _ReminderTimeCard(
              title: l10n.alertsReminderTimeTitle,
              description: !isReminderContentReady
                  ? null
                  : (_isLocalAlarmEnabled
                        ? l10n.alertsReminderTimeDescription
                        : l10n.alertsReminderTimeDisabledDescription),
              timeLabel: formattedTime,
              icon: Icons.schedule_rounded,
              isEnabled:
                  isReminderContentReady &&
                  _isLocalAlarmEnabled &&
                  _isSystemNotificationEnabled &&
                  !_isSaving,
              isLoading: !isReminderContentReady,
              onTap: _pickReminderTime,
            ),
            const SizedBox(height: 18),
            _PreviewCard(
              title: l10n.alertsReminderPreviewTitle,
              timeLabel: formattedTime,
              description: l10n.alertsReminderPreviewDescription(formattedTime),
              previewMessage: l10n.alertsReminderPreviewMessage,
              isEnabled: effectiveLocalAlarmEnabled,
              isLoading: !isReminderContentReady,
            ),
            if (_showServerPushSetting) ...[
              _NotificationSettingCard(
                title: l10n.alertsServerPushTitle,
                description: !isPushContentReady
                    ? null
                    : (_isSystemNotificationEnabled
                          ? (_isServerPushEnabled
                                ? l10n.alertsServerPushEnabledDescription
                                : l10n.alertsServerPushDisabledDescription)
                          : l10n.alertsReminderSystemOffInlineDescription),
                value: effectiveServerPushEnabled,
                icon: Icons.cloud_queue_rounded,
                isLoading: !isPushContentReady,
                onChanged: _handleServerPushToggle,
              ),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    );
  }
}

class _InlineCardLoader extends StatelessWidget {
  const _InlineCardLoader();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 18,
      height: 18,
      child: CircularProgressIndicator(
        strokeWidth: 2,
        valueColor: AlwaysStoppedAnimation<Color>(AppColors.primaryStrong),
      ),
    );
  }
}

class _SystemNotificationBanner extends StatelessWidget {
  const _SystemNotificationBanner({
    required this.title,
    required this.description,
    required this.buttonLabel,
    required this.onPressed,
  });

  final String title;
  final String description;
  final String buttonLabel;
  final Future<void> Function() onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(20.w, 16, 20.w, 16),
      decoration: BoxDecoration(
        color: AppColors.warningSoft,
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.notifications_off_outlined,
                color: AppColors.warningText,
                size: 20.sp,
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.warningText,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: () {
              onPressed();
            },
            child: Text(buttonLabel),
          ),
        ],
      ),
    );
  }
}

class _NotificationSettingCard extends StatelessWidget {
  const _NotificationSettingCard({
    required this.title,
    required this.description,
    required this.value,
    required this.onChanged,
    this.icon = Icons.notifications_none_rounded,
    this.isLoading = false,
  });

  final String title;
  final String? description;
  final bool value;
  final IconData icon;
  final bool isLoading;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(20.w, 16, 12.w, 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: AppColors.outline),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isLoading)
            Text(
              '...',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.mutedText,
                height: 1.5,
              ),
            )
          else
            Expanded(
              child: Text(
                description!,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.mutedText,
                  height: 1.5,
                ),
              ),
            ),
          const SizedBox(width: 12),
          isLoading
              ? const Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: _InlineCardLoader(),
                )
              : Switch.adaptive(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

class _ReminderTimeCard extends StatelessWidget {
  const _ReminderTimeCard({
    required this.title,
    required this.description,
    required this.timeLabel,
    required this.isEnabled,
    required this.onTap,
    this.icon = Icons.schedule_rounded,
    this.isLoading = false,
  });

  final String title;
  final String? description;
  final String timeLabel;
  final bool isEnabled;
  final IconData icon;
  final bool isLoading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: isEnabled ? 1 : 0.48,
      child: InkWell(
        borderRadius: BorderRadius.circular(20.r),
        onTap: isEnabled ? onTap : null,
        child: Container(
          padding: EdgeInsets.fromLTRB(20.w, 16, 8.w, 16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20.r),
            border: Border.all(color: AppColors.outline),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isLoading)
                Text(
                  '...',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.mutedText,
                    height: 1.5,
                  ),
                )
              else
                Expanded(
                  child: Text(
                    description!,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.mutedText,
                      height: 1.5,
                    ),
                  ),
                ),
              const SizedBox(width: 16),
              if (isLoading)
                const _InlineCardLoader()
              else
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        timeLabel,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.keyboard_arrow_right_rounded,
                        color: AppColors.primaryStrong,
                        size: 18.sp,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({
    required this.title,
    required this.timeLabel,
    required this.description,
    required this.previewMessage,
    required this.isEnabled,
    this.isLoading = false,
  });

  final String title;
  final String timeLabel;
  final String description;
  final String previewMessage;
  final bool isEnabled;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: EdgeInsets.fromLTRB(20.w, 16, 20.w, 16),
      decoration: BoxDecoration(
        color: AppColors.textPrimary,
        borderRadius: BorderRadius.circular(24.r),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isLoading ? '...' : description,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: const Color(0xFFE6EEE5),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(14.w, 14, 14.w, 14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(18.r),
              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.notifications_active_outlined,
                  color: isEnabled
                      ? const Color(0xFFFFB780)
                      : const Color(0xFF8FA18E),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isLoading ? '--:--' : timeLabel,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: const Color(0xFFFFB780),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        isLoading ? '...' : previewMessage,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: Colors.white,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (!isEnabled) ...[
            const SizedBox(height: 10),
            Text(
              context.l10n.alertsReminderPreviewDisabledCaption,
              style: theme.textTheme.bodySmall?.copyWith(
                color: const Color(0xFFE6EEE5),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
