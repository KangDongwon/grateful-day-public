import 'dart:async';
import 'dart:io';

import 'package:country_picker/country_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';

import '../../l10n/l10n.dart';
import '../../models/user_profile.dart';
import '../../services/image_upload_service.dart';
import '../../services/journal_service.dart';
import '../../services/user_profile_service.dart';
import '../../widgets/app_feedback.dart';
import '../../widgets/app_loading_overlay.dart';
import '../../widgets/app_network_image.dart';

class ProfileEditScreen extends StatefulWidget {
  ProfileEditScreen({
    super.key,
    required this.profile,
    required this.userProfileService,
    required this.journalService,
    ImageUploadService? imageUploadService,
  }) : imageUploadService = imageUploadService ?? FirebaseImageUploadService();

  final UserProfile profile;
  final UserProfileService userProfileService;
  final JournalService journalService;
  final ImageUploadService imageUploadService;

  @override
  State<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends State<ProfileEditScreen> {
  late final TextEditingController _nicknameController;
  late final TextEditingController _bioController;
  late final FocusNode _nicknameFocusNode;
  late final FocusNode _bioFocusNode;
  late final FocusNode _inactiveFocusNode;
  final _formKey = GlobalKey<FormState>();
  final _imagePicker = ImagePicker();
  final ValueNotifier<double?> _uploadProgressNotifier = ValueNotifier<double?>(
    null,
  );
  bool _isSaving = false;
  String? _countryErrorMessage;
  File? _selectedProfileImage;
  Country? _selectedCountry;

  bool get _hasChanges {
    final nicknameChanged =
        _nicknameController.text.trim() != widget.profile.nickname;
    final bioChanged = _bioController.text.trim() != (widget.profile.bio ?? '');
    final countryChanged =
        (_selectedCountry?.countryCode ?? '') != widget.profile.countryCode;
    final imageChanged = _selectedProfileImage != null;
    return nicknameChanged || bioChanged || countryChanged || imageChanged;
  }

  bool get _canSave =>
      !_isSaving &&
      _selectedCountry != null &&
      _isNicknameValid(_nicknameController.text) &&
      _hasChanges;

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
    _nicknameController = TextEditingController(text: widget.profile.nickname);
    _bioController = TextEditingController(text: widget.profile.bio ?? '');
    _nicknameFocusNode = FocusNode();
    _bioFocusNode = FocusNode();
    _inactiveFocusNode = FocusNode(skipTraversal: true);
    if (widget.profile.countryCode.isNotEmpty) {
      _selectedCountry = CountryParser.tryParseCountryCode(
        widget.profile.countryCode,
      );
    }
  }

  @override
  void dispose() {
    _nicknameController.dispose();
    _bioController.dispose();
    _nicknameFocusNode.dispose();
    _bioFocusNode.dispose();
    _inactiveFocusNode.dispose();
    _uploadProgressNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final displayInitial = widget.profile.nickname.isNotEmpty
        ? widget.profile.nickname.characters.first
        : '?';
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(context.l10n.profileEditTitle),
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
              onPressed: _canSave ? _save : null,
              child: Text(context.l10n.profileEditSaveButton),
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
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10.w),
                  child: Text(
                    context.l10n.profileEditHeadline,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      height: 1.35,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10.w),
                  child: Text(
                    context.l10n.profileEditDescription,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: const Color(0xFF707789),
                      height: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Center(
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        padding: EdgeInsets.all(10.r),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFFFFF),
                          borderRadius: BorderRadius.circular(28.r),
                          border: Border.all(color: const Color(0xFFD7DDD2)),
                        ),
                        child: ClipOval(
                          child: _buildPreviewImage(displayInitial),
                        ),
                      ),
                      Positioned(
                        top: -8,
                        right: -8,
                        child: Material(
                          color: Colors.white,
                          shape: const CircleBorder(),
                          elevation: 2,
                          child: IconButton(
                            onPressed: _pickProfileImage,
                            icon: const Icon(Icons.photo_camera_outlined),
                            visualDensity: VisualDensity.compact,
                            tooltip: context.l10n.profileImageEditTitle,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Center(
                  child: Text(
                    context.l10n.profileEditPhotoHint,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: const Color(0xFF707789),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10.w),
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
                  padding: EdgeInsets.symmetric(horizontal: 10.w),
                  child: Text(
                    context.l10n.profileBioLabel,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _bioController,
                  focusNode: _bioFocusNode,
                  onChanged: (_) => setState(() {}),
                  textInputAction: TextInputAction.newline,
                  keyboardType: TextInputType.multiline,
                  minLines: 3,
                  maxLines: 5,
                  maxLength: 80,
                  onTapOutside: (_) => FocusScope.of(context).unfocus(),
                  decoration: InputDecoration(
                    hintText: context.l10n.profileBioHint,
                    counterText: '',
                  ),
                  validator: (value) {
                    if (value == null) return null;
                    if (value.trim().characters.length > 80) {
                      return context.l10n.profileBioTooLong;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10.w),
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
                      color: const Color(0xFFFFFFFF),
                      borderRadius: BorderRadius.circular(18.r),
                      border: Border.all(color: const Color(0xFFD7DDD2)),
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
                                      ? const Color(0xFFAFC8AD)
                                      : const Color(0xFF2D3250),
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
                  Text(
                    _countryErrorMessage!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: const Color(0xFFD05C5C),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPreviewImage(String displayInitial) {
    if (_selectedProfileImage != null) {
      return Image.file(
        _selectedProfileImage!,
        width: 120.r,
        height: 120.r,
        fit: BoxFit.cover,
      );
    }

    final photoPath = widget.profile.photoPath;
    if (photoPath != null && photoPath.isNotEmpty) {
      return AppNetworkImage(
        imagePath: photoPath,
        width: 120.r,
        height: 120.r,
        isCircular: true,
        errorChild: Container(
          width: 120.r,
          height: 120.r,
          color: const Color(0xFFE6EEE5),
          alignment: Alignment.center,
          child: Text(
            displayInitial,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              color: const Color(0xFF2D3250),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
    }

    return Container(
      width: 120.r,
      height: 120.r,
      color: const Color(0xFFE6EEE5),
      alignment: Alignment.center,
      child: Text(
        displayInitial,
        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
          color: const Color(0xFF2D3250),
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_canSave) return;
    final isValid = _formKey.currentState?.validate() ?? false;
    final hasCountry = _selectedCountry != null;

    setState(() {
      _countryErrorMessage = hasCountry
          ? null
          : context.l10n.profileFieldRequired;
    });

    if (!isValid || !hasCountry) return;

    FocusScope.of(context).unfocus();
    setState(() => _isSaving = true);
    _uploadProgressNotifier.value = _selectedProfileImage != null ? 0 : null;
    unawaited(
      showAppLoadingDialog(
        context: context,
        title: context.l10n.profileEditSaveButton,
        message: context.l10n.profileUpdatingMessage,
        progressListenable: _uploadProgressNotifier,
        showProgressLabel: true,
      ),
    );

    try {
      var photoPath = widget.profile.photoPath;
      if (_selectedProfileImage != null) {
        photoPath = await widget.imageUploadService.uploadProfileImage(
          userId: widget.profile.uid,
          imageFile: _selectedProfileImage!,
          onProgress: (progress) {
            _uploadProgressNotifier.value = progress.clamp(0, 1);
          },
        );
        _uploadProgressNotifier.value = 1;
      }

      final trimmedNickname = _nicknameController.text.trim();
      final resolvedCountryCode = _selectedCountry?.countryCode ?? '';
      final nicknameChanged = trimmedNickname != widget.profile.nickname;
      final countryChanged = resolvedCountryCode != widget.profile.countryCode;
      final photoChanged = photoPath != widget.profile.photoPath;
      await widget.userProfileService.updateCurrentUserProfile(
        nickname: trimmedNickname,
        bio: _bioController.text.trim(),
        countryCode: resolvedCountryCode,
        photoPath: photoPath,
      );
      if (nicknameChanged || countryChanged || photoChanged) {
        await widget.journalService
            .syncCurrentUserAuthorSnapshotOnVisibleEntries(
              nickname: trimmedNickname,
              countryCode: resolvedCountryCode,
              photoPath: photoPath,
            );
      }

      _dismissLoadingDialog();
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (error, stackTrace) {
      _dismissLoadingDialog();
      debugPrint('Profile edit save failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      await showAppMessageDialog(
        context,
        message: context.l10n.profileUpdateFailed,
        confirmLabel: context.l10n.confirmButton,
      );
    } finally {
      _dismissLoadingDialog();
      _uploadProgressNotifier.value = null;
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _pickProfileImage() async {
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

    if (source == null) return;

    try {
      final image = await _imagePicker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 768,
      );

      if (image == null || !mounted) return;

      if (source == ImageSource.camera) {
        await Future<void>.delayed(const Duration(milliseconds: 350));
        if (!mounted) return;
      }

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

      if (croppedImage == null || !mounted) return;

      setState(() {
        _selectedProfileImage = File(croppedImage.path);
      });
    } catch (error, stackTrace) {
      debugPrint('Profile edit image pick failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      await showAppMessageDialog(
        context,
        message: context.l10n.profileImagePickFailed,
        confirmLabel: context.l10n.confirmButton,
      );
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
