import 'dart:async';
import 'dart:io';

import 'package:country_picker/country_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';

import '../../l10n/l10n.dart';
import '../../models/auth_flow_state.dart';
import '../../providers/app_providers.dart';
import '../../services/app_flow_service.dart';
import '../../services/signup_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_loading_overlay.dart';
import '../../widgets/app_feedback.dart';
import '../../widgets/onboarding_progress_header.dart';

class ProfileSetupScreen extends ConsumerStatefulWidget {
  const ProfileSetupScreen({
    super.key,
    required this.signupService,
    required this.appFlowService,
    required this.inviteCode,
  });

  final SignupService signupService;
  final AppFlowService appFlowService;
  final String inviteCode;

  @override
  ConsumerState<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends ConsumerState<ProfileSetupScreen> {
  late final TextEditingController _nicknameController;
  late final FocusNode _nicknameFocusNode;
  late final FocusNode _inactiveFocusNode;
  final _formKey = GlobalKey<FormState>();
  final _imagePicker = ImagePicker();
  bool _isSubmitting = false;
  double _uploadProgress = 0;
  String? _countryErrorMessage;
  File? _selectedProfileImage;
  Country? _selectedCountry;

  bool get _canSubmit =>
      !_isSubmitting &&
      _selectedCountry != null &&
      _isNicknameValid(_nicknameController.text);

  void _dismissLoadingDialog() {
    if (!mounted) return;
    Navigator.of(
      context,
      rootNavigator: true,
    ).popUntil((route) => route is! RawDialogRoute);
  }

  @override
  void initState() {
    super.initState();
    _nicknameController = TextEditingController();
    _nicknameFocusNode = FocusNode();
    _inactiveFocusNode = FocusNode(skipTraversal: true);
    final locale = WidgetsBinding.instance.platformDispatcher.locale;
    final locales = WidgetsBinding.instance.platformDispatcher.locales;
    final fallbackLocale = locales.isNotEmpty ? locales.first : null;
    final countryCode = locale.countryCode ?? fallbackLocale?.countryCode;
    if (countryCode != null && countryCode.isNotEmpty) {
      _selectedCountry = CountryParser.tryParseCountryCode(countryCode);
      debugPrint(
        'Profile country pick: initial device country=$countryCode selected=${_selectedCountry?.countryCode}',
      );
    }
  }

  @override
  void dispose() {
    _nicknameController.dispose();
    _nicknameFocusNode.dispose();
    _inactiveFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final trimmedNickname = _nicknameController.text.trim();
    final hasPreviewIdentity = trimmedNickname.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${context.l10n.onboardingProfileTitle} ${context.l10n.onboardingStepThreeOfThree}',
        ),
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_ios_new),
        ),
        bottom: OnboardingProgressHeader(progress: 1),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            20.w,
            12,
            20.w,
            24 + MediaQuery.of(context).viewInsets.bottom,
          ),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _canSubmit ? _submit : null,
              child: _isSubmitting
                  ? Text(
                      '${context.l10n.profileSetupStartButton} ${(_uploadProgress * 100).round()}%',
                    )
                  : Text(context.l10n.profileSetupStartButton),
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.fromLTRB(20.w, 8, 20.w, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 24),
                Text(
                  context.l10n.profileSetupGuide,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppColors.primaryStrong,
                    fontWeight: FontWeight.w700,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 24),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8.w),
                  child: Text(
                    context.l10n.profilePreviewLabel,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                InkWell(
                  onTap: _pickProfileImage,
                  borderRadius: BorderRadius.circular(20.r),
                  child: Container(
                    width: double.infinity,
                    height: 120,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(20.r),
                      border: Border.all(color: AppColors.outline),
                    ),
                    clipBehavior: Clip.antiAlias,
                    alignment: Alignment.center,
                    child: _selectedProfileImage == null
                        ? Text(context.l10n.profileImageUploadArea)
                        : Row(
                            children: [
                              SizedBox(width: 14.w),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(14.r),
                                child: Image.file(
                                  _selectedProfileImage!,
                                  width: 88,
                                  height: 88,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              SizedBox(width: 14.w),
                              Expanded(
                                child: hasPreviewIdentity
                                    ? Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            trimmedNickname,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleSmall
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w700,
                                                ),
                                          ),
                                          if (_selectedCountry != null) ...[
                                            const SizedBox(height: 4),
                                            Text(
                                              '${_selectedCountry!.flagEmoji} ${_countryDisplayName(_selectedCountry!)}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodyLarge
                                                  ?.copyWith(
                                                    color: AppColors.mutedText,
                                                  ),
                                            ),
                                          ],
                                        ],
                                      )
                                    : const SizedBox.shrink(),
                              ),
                              Padding(
                                padding: EdgeInsets.only(right: 14.w),
                                child: Icon(Icons.edit_outlined, size: 22.sp),
                              ),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 28),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8.w),
                  child: Text(
                    context.l10n.nicknameLabel,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _nicknameController,
                  focusNode: _nicknameFocusNode,
                  onChanged: (_) => setState(() {}),
                  textInputAction: TextInputAction.next,
                  keyboardType: TextInputType.name,
                  maxLines: 1,
                  minLines: 1,
                  maxLength: 12,
                  onTapOutside: (_) => FocusScope.of(context).unfocus(),
                  decoration: InputDecoration(
                    hintText: context.l10n.nicknameHint,
                    counterText: '',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return context.l10n.profileFieldRequired;
                    }
                    final trimmed = value.trim();
                    if (trimmed.contains('\n') || trimmed.contains('\r')) {
                      return context.l10n.nicknameInvalidCharacters;
                    }
                    if (trimmed.characters.length < 2) {
                      return context.l10n.nicknameTooShort;
                    }
                    if (trimmed.characters.length > 12) {
                      return context.l10n.nicknameTooLong;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8.w),
                  child: Text(
                    context.l10n.countryLabel,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                const SizedBox(height: 8),
                InkWell(
                  onTap: _pickCountry,
                  borderRadius: BorderRadius.circular(18.r),
                  child: Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(
                      horizontal: 20.w,
                      vertical: 16,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(18.r),
                      border: Border.all(color: AppColors.outline),
                    ),
                    child: Row(
                      children: [
                        if (_selectedCountry != null) ...[
                          Text(
                            _selectedCountry!.flagEmoji,
                            style: TextStyle(fontSize: 22.sp),
                          ),
                          SizedBox(width: 12.w),
                        ],
                        Expanded(
                          child: Text(
                            _selectedCountry != null
                                ? _countryDisplayName(_selectedCountry!)
                                : context.l10n.countryHint,
                            style: Theme.of(context).textTheme.bodyLarge
                                ?.copyWith(
                                  color: _selectedCountry == null
                                      ? AppColors.secondaryStrong
                                      : AppColors.textPrimary,
                                ),
                          ),
                        ),
                        SizedBox(width: 12.w),
                        Icon(Icons.keyboard_arrow_down_rounded, size: 24.sp),
                      ],
                    ),
                  ),
                ),
                if (_countryErrorMessage != null) ...[
                  const SizedBox(height: 8),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8.w),
                    child: Text(
                      _countryErrorMessage!,
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: AppColors.error),
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8.w),
                  child: Text(
                    context.l10n.countryHelperText,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.mutedText,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    final isValid = _formKey.currentState?.validate() ?? false;
    final hasCountry = _selectedCountry != null;

    setState(() {
      _countryErrorMessage = hasCountry
          ? null
          : context.l10n.profileFieldRequired;
    });

    if (!isValid || !hasCountry) return;

    setState(() {
      _isSubmitting = true;
      _uploadProgress = 0;
    });
    unawaited(
      showAppLoadingDialog(
        context: context,
        title: context.l10n.profileSavingMessage,
        message: context.l10n.profileSavingMessage,
        showProgressLabel: false,
      ),
    );

    try {
      await widget.signupService.completeProfile(
        inviteCode: widget.inviteCode,
        nickname: _nicknameController.text.trim(),
        countryCode: _selectedCountry?.countryCode ?? '',
        profileImage: _selectedProfileImage,
        onImageUploadProgress: (progress) {
          if (!mounted) return;
          setState(() => _uploadProgress = progress.clamp(0, 1));
        },
      );
      final currentUser = ref.read(authServiceProvider).currentUser;
      if (currentUser != null) {
        await ref
            .read(userSessionServiceProvider)
            .ensureCurrentSession(uid: currentUser.uid);
      }
      debugPrint('ProfileSetupScreen: requesting notification permission');
      final isGranted = await ref
          .read(reminderSettingsServiceProvider)
          .requestNotificationPermission();
      await ref
          .read(userProfileServiceProvider)
          .updateCurrentNotificationPreferences(
            pushNotificationsEnabled: isGranted,
          );
      await ref.read(fcmServiceProvider).syncCurrentToken();
      _dismissLoadingDialog();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        PageRouteBuilder<void>(
          pageBuilder: (context, animation, secondaryAnimation) =>
              widget.appFlowService.buildDestination(AuthFlowState.signedIn),
          transitionDuration: Duration.zero,
          reverseTransitionDuration: Duration.zero,
        ),
        (route) => false,
      );
    } catch (error, stackTrace) {
      _dismissLoadingDialog();
      debugPrint('Profile save failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      await showAppMessageDialog(
        context,
        message: context.l10n.profileSaveFailed,
        confirmLabel: context.l10n.confirmButton,
      );
    } finally {
      _dismissLoadingDialog();
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _uploadProgress = 0;
        });
      }
    }
  }

  Future<void> _pickProfileImage() async {
    debugPrint('Profile image pick: opening source chooser');
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(context.l10n.profileImageCameraOption),
              onTap: () => Navigator.of(context).pop(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(context.l10n.profileImageGalleryOption),
              onTap: () => Navigator.of(context).pop(ImageSource.gallery),
            ),
            ListTile(
              title: Text(
                context.l10n.profileImageCancel,
                textAlign: TextAlign.center,
              ),
              onTap: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );

    if (source == null) {
      debugPrint('Profile image pick: source selection cancelled');
      return;
    }

    debugPrint('Profile image pick: source selected=$source');

    try {
      final image = await _imagePicker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 768,
      );

      if (image == null || !mounted) {
        debugPrint('Profile image pick: image selection cancelled');
        return;
      }

      debugPrint('Profile image pick: image selected path=${image.path}');
      if (source == ImageSource.camera) {
        debugPrint(
          'Profile image pick: waiting for camera dismissal before opening cropper',
        );
        await Future<void>.delayed(const Duration(milliseconds: 350));
        if (!mounted) return;
      }
      debugPrint('Profile image pick: opening cropper');

      final croppedImage = await ImageCropper().cropImage(
        sourcePath: image.path,
        compressQuality: 80,
        aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: context.l10n.profileImageEditTitle,
            toolbarColor: const Color(0xFFFFFFFF),
            toolbarWidgetColor: const Color(0xFF2D3250),
            activeControlsWidgetColor: const Color(0xFF6B8A7A),
            lockAspectRatio: true,
            hideBottomControls: false,
          ),
          IOSUiSettings(
            title: context.l10n.profileImageEditTitle,
            aspectRatioLockEnabled: true,
            aspectRatioPickerButtonHidden: true,
            resetAspectRatioEnabled: false,
            rotateClockwiseButtonHidden: true,
            rotateButtonsHidden: false,
          ),
        ],
      );

      if (croppedImage == null || !mounted) {
        debugPrint('Profile image pick: crop cancelled');
        return;
      }

      debugPrint('Profile image pick: crop success path=${croppedImage.path}');

      setState(() {
        _selectedProfileImage = File(croppedImage.path);
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        FocusScope.of(context).requestFocus(_nicknameFocusNode);
      });
      debugPrint('Profile image pick: preview updated');
    } catch (error, stackTrace) {
      debugPrint('Profile image pick failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  void _pickCountry() {
    _clearInputFocus();

    showCountryPicker(
      context: context,
      showPhoneCode: false,
      moveAlongWithKeyboard: true,
      searchAutofocus: false,
      countryListTheme: CountryListThemeData(
        bottomSheetHeight: MediaQuery.of(context).size.height * 0.5,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        inputDecoration: InputDecoration(
          labelText: context.l10n.countryPickerTitle,
          hintText: context.l10n.countrySearchHint,
          prefixIcon: const Icon(Icons.search),
        ),
      ),
      onSelect: (country) {
        debugPrint(
          'Profile country pick: selected ${country.countryCode} ${_countryDisplayName(country)}',
        );
        setState(() {
          _selectedCountry = country;
          _countryErrorMessage = null;
        });
      },
    );

    Future<void>.delayed(const Duration(milliseconds: 1), () {
      if (!mounted) return;
      _clearInputFocus();
    });
  }

  void _clearInputFocus() {
    _nicknameFocusNode.unfocus();
    FocusScope.of(context).requestFocus(_inactiveFocusNode);
    FocusManager.instance.primaryFocus?.unfocus();
  }

  String _countryDisplayName(Country country) {
    final localized = CountryLocalizations.of(
      context,
    )?.countryName(countryCode: country.countryCode);
    if (localized != null && localized.trim().isNotEmpty) {
      return localized.trim();
    }
    return country.name;
  }

  bool _isNicknameValid(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return false;
    if (trimmed.contains('\n') || trimmed.contains('\r')) return false;
    final length = trimmed.characters.length;
    return length >= 2 && length <= 12;
  }
}
