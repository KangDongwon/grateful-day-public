// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'GratefulDay';

  @override
  String get loginSubtitle => 'One gratitude journal a day';

  @override
  String get loginSubheadline => 'Every day, together, with good people';

  @override
  String get retryButton => 'Try again';

  @override
  String get startButton => 'Get started';

  @override
  String get startFailed =>
      'We couldn\'t start your session. Please try again in a moment.';

  @override
  String get initErrorDeviceTimeMismatchTitle =>
      'Your device date and time are incorrect';

  @override
  String get initErrorGenericTitle =>
      'Something went wrong while preparing the app';

  @override
  String get initErrorDeviceTimeMismatchMessage =>
      'Your device date or time does not match the actual time, so we cannot verify your gratitude status. Please check your device settings and try again.';

  @override
  String get initErrorGenericMessage =>
      'You have not been signed out. We ran into a temporary issue while checking your account state. Try again to continue where you left off.';

  @override
  String get initErrorRetrying => 'Retrying...';

  @override
  String get startIntroPhaseOneTitle => 'Looking back on today';

  @override
  String get startIntroPhaseTwoTitle => 'Sharing gratitude';

  @override
  String get startIntroPhaseThreeTitle => 'Preparing a space for us to share';

  @override
  String get startIntroPhaseFourTitle => 'Almost there';

  @override
  String get startIntroMessageOne =>
      'Writing one gratitude journal each day gives you a quiet moment to look back on how today felt.';

  @override
  String get startIntroMessageTwo =>
      'Share today\'s gratitude with others, then come back and revisit it when time has passed.';

  @override
  String get startIntroMessageThree =>
      'Share in a trusted space with people who came together through invitation.';

  @override
  String startIntroProgressLabel(Object seconds) {
    return '${seconds}s until the next step';
  }

  @override
  String get startIntroWaitingTitle => 'Connecting';

  @override
  String get startIntroWaitingCaption =>
      'Depending on your network, this may take a little longer.';

  @override
  String get startIntroErrorTitle => 'We couldn\'t get started';

  @override
  String get startIntroErrorCaption =>
      'Check your network connection and try again.';

  @override
  String get startIntroBackButton => 'Go back';

  @override
  String get loginWithVerifiedEmailButton => 'I already have an account';

  @override
  String get onboardingStartTitle => 'Start';

  @override
  String get onboardingInviteTitle => 'Invite code';

  @override
  String get onboardingProfileTitle => 'Profile setup';

  @override
  String get onboardingStepOneOfThree => '1/3';

  @override
  String get onboardingStepTwoOfThree => '2/3';

  @override
  String get onboardingStepThreeOfThree => '3/3';

  @override
  String get tabHome => 'Sharing';

  @override
  String get tabWrite => 'Write';

  @override
  String get tabInvite => 'Invite';

  @override
  String get tabProfile => 'Profile';

  @override
  String get homeWriteGuideMessage =>
      'Start your gratitude from the Write tab.';

  @override
  String get homeShareGuideMessage => 'Now share it with others in Sharing.';

  @override
  String get splashTagline =>
      'An invite-only space for sharing one gratitude journal a day';

  @override
  String get inviteEntryIntro =>
      'GratefulDay is a space where people gathered through invitation share the gratitude of their day with mutual respect.';

  @override
  String get inviteEntryTitle => 'Enter invite code';

  @override
  String get inviteEntryInfoTitle => 'What is an invite code?';

  @override
  String get inviteEntryInfoBody =>
      'It is a sign-up code shared by an existing user when they invite someone. Entering it lets you continue to the next step.';

  @override
  String get inviteEntryHowTitle => 'How can I get one?';

  @override
  String get inviteEntryHowBody =>
      'Ask the person who introduced GratefulDay to you, or someone who is already using the app, for an invite code.';

  @override
  String get inviteEntryRequestTitle => 'If you don\'t have an invite code';

  @override
  String get inviteEntryRequestBody =>
      'Leave a short introduction and your email, and we may send you an invite code.';

  @override
  String get inviteEntryRequestButton => 'Request an invite code';

  @override
  String get inviteEntryContinueButton => 'Next';

  @override
  String get inviteCodeHint => 'Enter your invite code';

  @override
  String get inviteCodeCheckingMessage => 'Checking your invite code...';

  @override
  String get inviteCodeErrorInvalid => 'This invite code is not valid.';

  @override
  String get inviteCodeErrorUsed => 'This invite code has already been used.';

  @override
  String get inviteCodeErrorExpired => 'This invite code has expired.';

  @override
  String get inviteCodeErrorUnavailable =>
      'This invite code can\'t be used right now.';

  @override
  String get inviteCodeErrorNetwork =>
      'Couldn\'t reach the server. Please check your network and try again.';

  @override
  String get inviteRequestTitle => 'Request an invite code';

  @override
  String get inviteRequestDescription =>
      'Share a short introduction and why you want to try GratefulDay.';

  @override
  String get inviteRequestIntroductionLabel => 'Introduction';

  @override
  String get inviteRequestIntroductionHint =>
      'Tell us a little about yourself.';

  @override
  String get inviteRequestReasonLabel => 'Why you want to join';

  @override
  String get inviteRequestReasonHint =>
      'Tell us why you want to try GratefulDay.';

  @override
  String get inviteRequestSubmitButton => 'Send invite request';

  @override
  String get inviteRequestSuccessMessage =>
      'Your invite request was sent. We may follow up by email after review.';

  @override
  String get inviteRequestFailureMessage =>
      'We couldn\'t save your invite request. Please try again later.';

  @override
  String get inviteRequestAlreadySubmittedMessage =>
      'You\'ve already submitted a request. Please wait for review.';

  @override
  String get profileSetupGuide =>
      'GratefulDay is an anonymous space, but we use a light profile so people can recognize and respect one another.';

  @override
  String get profilePreviewLabel => 'Profile card preview';

  @override
  String get profileImageCameraOption => 'Camera';

  @override
  String get profileImageGalleryOption => 'Gallery';

  @override
  String get profileImageCancel => 'Cancel';

  @override
  String get profileImageEditTitle => 'Edit image';

  @override
  String get profileImagePickFailed =>
      'We couldn\'t process this image. Please try again with another photo.';

  @override
  String get profileSetupStartButton => 'Start GratefulDay';

  @override
  String get homeTitle => 'Sharing';

  @override
  String get homeEmptyTitle => 'No gratitude entries are being shared yet.';

  @override
  String get homeEmptyMessage =>
      'Write today\'s gratitude and share it with others.';

  @override
  String get homeEmptyHintOne =>
      'A small moment that eased your heart today is enough.';

  @override
  String get homeEmptyHintTwo =>
      'Someone\'s kind words or a warm gesture can become today\'s gratitude.';

  @override
  String get homeEmptyHintThree =>
      'If nothing stood out, a day that passed safely is already something to be grateful for.';

  @override
  String get homeEmptyHintFour =>
      'Gratitude can start with something small — a meal, a walk, a person, a view.';

  @override
  String get homeGuideCardOneTitle =>
      'Gratitude can begin with the smallest moments.';

  @override
  String get homeGuideCardOneMessage => 'An ordinary day is more than enough.';

  @override
  String get homeGuideCardOneBody =>
      'A gratitude journal isn\'t only for extraordinary days. A day that passed safely, a warm meal, or a scene that lingered — even small moments can become gratitude worth sharing.';

  @override
  String get homeGuideCardTwoTitle =>
      'It\'s okay if you don\'t know what to write.';

  @override
  String get homeGuideCardTwoMessage =>
      'Think of a moment today when you felt a little more at ease.';

  @override
  String get homeGuideCardTwoBody =>
      'Gratitude can start with something small — people, everyday life, food, or nature. It can be short, and it doesn\'t need to feel perfectly formed before you write it down.';

  @override
  String get homeGuideCardThreeTitle =>
      'Gratitude can feel clearer when it\'s shared.';

  @override
  String get homeGuideCardThreeMessage =>
      'And the feeling of not being alone can come with it.';

  @override
  String get homeGuideCardThreeBody =>
      'Writing gratitude can make your day feel a little more vivid, and sharing it can bring the sense that you are not alone. This is a quiet space where those moments can continue.';

  @override
  String get homeGuideCardFourTitle =>
      'Sincerity matters more than polished writing.';

  @override
  String get homeGuideCardFourMessage =>
      'Short or imperfect is perfectly fine.';

  @override
  String get homeGuideCardFourBody =>
      'If your feelings from the day are there, that alone can be enough. Reading someone else\'s day and leaving a small reaction can also become the beginning of gratitude.';

  @override
  String homePresenceCompanion(Object nickname) {
    return '🟢 Sharing gratitude with $nickname right now';
  }

  @override
  String get homePresenceCompanionFallback =>
      '🟢 Sharing gratitude with someone right now';

  @override
  String homePresenceGroup(Object nickname) {
    return '🟢 Sharing gratitude with $nickname and others right now';
  }

  @override
  String get homePresenceGroupFallback =>
      '🟢 Sharing gratitude with others right now';

  @override
  String homePresenceSolo(Object nickname) {
    return '🟢 Right now, only $nickname is in this space';
  }

  @override
  String get homePresenceFallbackNickname => 'someone';

  @override
  String get homeEmpathyHint =>
      'Others have already left their feeling on this.';

  @override
  String get homeReactionMindMarquee =>
      'Leave a heart on this entry. It could carry gratitude, empathy, encouragement, shared joy, or comfort.';

  @override
  String get homeReactionFailed =>
      'We couldn\'t save your reaction. Please try again.';

  @override
  String get homeLoadFailed =>
      'We couldn\'t load the sharing feed. Please try again.';

  @override
  String get writeTitle => 'Today\'s Gratitude';

  @override
  String get writeComposerHeadline => 'Close your day with today\'s gratitude';

  @override
  String get writeCompletedHeadline => 'You\'ve written today\'s gratitude';

  @override
  String get writeCompletedBadge => 'Written today';

  @override
  String get writePlaceholder =>
      'Write about something you felt grateful for today.\nEven the smallest moment is enough.\nA single short sentence is enough too.\n\n\"I\'m grateful for today.\"';

  @override
  String get writeVisibilitySharingTitle => 'About sharing today\'s gratitude';

  @override
  String get writeVisibilityIntro =>
      'To share the gratitude of your day with others,\neach entry is public for 1 day by default.';

  @override
  String get writeDefaultVisibilitySubtitle =>
      'Visible until midnight tomorrow.';

  @override
  String writeVisibilityUntilSubtitle(Object dateTime) {
    return 'Visible until $dateTime.';
  }

  @override
  String get writeServerDeleteInfo =>
      'The public copy on the server is deleted automatically after it expires.';

  @override
  String get writeLocalSaveInfo => 'A copy stays saved on your device.';

  @override
  String get writeSubmitButton => 'Save entry';

  @override
  String get writeAlreadySubmittedToday =>
      'You already wrote a gratitude entry today.';

  @override
  String get writePrimaryButton => 'Share today\'s gratitude';

  @override
  String get writeUpdateButton => 'Update';

  @override
  String get writeSubmittingMessage => 'Saving today\'s journal entry.';

  @override
  String get writeUpdatingMessage => 'Saving your revised entry.';

  @override
  String get writeSubmitFailed =>
      'We couldn\'t save today\'s journal entry. Please try again.';

  @override
  String get writeUpdateFailed =>
      'We couldn\'t save your revised entry. Please try again.';

  @override
  String get writeDeleteButton => 'Delete entry';

  @override
  String get writeDeleteAndRewriteButton => 'Write it again';

  @override
  String get writeRewriteGuide =>
      'Entries aren\'t edited so the gratitude of that day can stay as it was. If you want to change it, you can write it again once per day.';

  @override
  String writeMinCharsHint(int min) => 'Write at least $min characters';

  @override
  String get writeRewriteUnavailableGuide =>
      'You\'ve already rewritten today\'s entry. Rewriting is limited to once per day.';

  @override
  String get writeDeleteUnavailableGuide =>
      'You\'ve already deleted today\'s entry. Deletion is limited to once per day.';

  @override
  String get writeDeleteConfirmTitle => 'Do you really want to delete it?';

  @override
  String get writeDeleteCancelButton => 'Cancel';

  @override
  String get writeDeletingMessage => 'Deleting today\'s entry...';

  @override
  String get writeDeleteFailed =>
      'We couldn\'t delete today\'s entry. Please try again.';

  @override
  String get writeTodayEntryLoadFailed =>
      'We couldn\'t load today\'s entry. Please try again.';

  @override
  String get purchaseTitle => 'Extend visibility';

  @override
  String get purchaseDescription =>
      'Entries are public for 1 day by default. Longer visibility can be purchased separately.';

  @override
  String get purchaseSevenDays => '7-day visibility';

  @override
  String get purchaseThirtyDays => '30-day visibility';

  @override
  String get restoreButton => 'Restore';

  @override
  String get purchaseButton => 'Purchase';

  @override
  String get alertsTitle => 'Alerts';

  @override
  String get alertsSubtitle =>
      'We\'ll remind you at the same time each evening so you can write your gratitude journal before bed.';

  @override
  String get alertsReminderSystemOffTitle =>
      'Device notifications are turned off.';

  @override
  String get alertsReminderSystemOffDescription =>
      'Turn notifications back on in your app settings to receive your gratitude journal reminder.';

  @override
  String get alertsOpenSettingsButton => 'Open app settings';

  @override
  String get alertsPermissionDialogTitle => 'Turn device notifications back on';

  @override
  String get alertsPermissionDialogDescription =>
      'This setting needs notification permission first. Open app settings and allow notifications to continue.';

  @override
  String get alertsPermissionDialogCancel => 'Not now';

  @override
  String get alertsServerPushTitle => 'Server push notifications';

  @override
  String get alertsServerPushEnabledDescription =>
      'Receive important updates and app notices as server push notifications.';

  @override
  String get alertsServerPushDisabledDescription =>
      'Server push notifications are turned off in the app.';

  @override
  String get alertsDailyReminderTitle => 'Daily journal reminder';

  @override
  String get alertsDailyReminderEnabledDescription =>
      'Your device will remind you at the selected time to write today\'s gratitude journal.';

  @override
  String get alertsDailyReminderDisabledDescription =>
      'The daily journal reminder is turned off in the app.';

  @override
  String get alertsReminderSystemOffInlineDescription =>
      'Notifications are disabled on this device, so reminders cannot be delivered right now.';

  @override
  String get alertsReminderTimeTitle => 'Reminder time';

  @override
  String get alertsReminderTimeDescription =>
      'Repeats every day based on your device\'s time.';

  @override
  String get alertsReminderTimeDisabledDescription =>
      'Turn on the device reminder to choose your preferred time.';

  @override
  String get alertsReminderPreviewTitle => 'Preview';

  @override
  String alertsReminderPreviewDescription(Object time) {
    return 'Each day at $time, this reminder message will be shown.';
  }

  @override
  String get alertsReminderPreviewMessage =>
      'It\'s time to write today\'s gratitude journal.';

  @override
  String get alertsReminderNotificationTitle => 'GratefulDay';

  @override
  String get alertsReminderNotificationBody =>
      'It\'s time to write today\'s gratitude journal.';

  @override
  String get alertsReminderPreviewDisabledCaption =>
      'It will not be delivered while device notifications or the in-app reminder setting are turned off.';

  @override
  String get profileTitle => 'Profile';

  @override
  String get localJournalExpandCalendarTooltip => 'Expand calendar';

  @override
  String get localJournalCollapseCalendarTooltip => 'Collapse calendar';

  @override
  String get localJournalPreviousMonthButton => 'Previous';

  @override
  String get localJournalNextMonthButton => 'Next';

  @override
  String get viewAllButton => 'View all';

  @override
  String get localJournalEmptyMessage => 'No entries saved yet.';

  @override
  String get localJournalCommentAuthorAnonymous => 'Anonymous user';

  @override
  String get blockedFlowTitle => 'Your account is inactive';

  @override
  String get blockedFlowDescription =>
      'Your gratitude tree dropped once more from Withered level 0, so this account is inactive. Enter an invite code from someone new to reactivate it.';

  @override
  String get blockedFlowButton => 'Enter invite code';

  @override
  String get reactivationInviteAppBarTitle => 'Account reactivation';

  @override
  String get reactivationInviteTitle => 'Activate your account again';

  @override
  String get reactivationInviteDescription =>
      'Enter an invite code from a new inviter. Your account will reactivate, and your gratitude tree will restart at Sprout level 4.';

  @override
  String get inviteCodeRestoreLockedUsersAppBarTitle =>
      'Invite access recovery';

  @override
  String get inviteCodeRestoreLockedUsersTitle => 'Restore your invite access';

  @override
  String get inviteCodeRestoreLockedUsersDescription =>
      'Enter an invite code from someone new, and your invite access will be restored.';

  @override
  String get inviteCodeRestoreLockedUsersHint =>
      'You can\'t reuse an inviter you\'ve already used before.';

  @override
  String get reactivationInviteCodeErrorAlreadyUsedInviter =>
      'You can\'t use an invite code from an inviter you\'ve already used before.';

  @override
  String get inviteCodeLabel => 'Invite code';

  @override
  String get confirmButton => 'Confirm';

  @override
  String get nicknameLabel => 'Nickname';

  @override
  String get countryLabel => 'Country';

  @override
  String get nicknameHint => 'Enter the name you\'d like people to call you.';

  @override
  String get nicknameTooShort => 'Nickname must be at least 2 characters.';

  @override
  String get nicknameTooLong => 'Nickname must be 12 characters or fewer.';

  @override
  String get nicknameInvalidCharacters =>
      'Nicknames cannot include line breaks.';

  @override
  String get countryHint => 'Select your country';

  @override
  String get countryHelperText =>
      'Select your country so people can tell where you\'re joining from.';

  @override
  String get countryPickerTitle => 'Select country';

  @override
  String get countrySearchHint => 'Search for a country';

  @override
  String get profileFieldRequired => 'This field is required.';

  @override
  String get profileSaveFailed =>
      'We couldn\'t save your sign-up info. Please try again.';

  @override
  String get profileImageUploadArea => 'Select profile image';

  @override
  String get profileSavingMessage => 'Saving your profile...';

  @override
  String get profileLoadFailed => 'We couldn\'t load your profile.';

  @override
  String get profileEmptyMessage => 'There isn\'t a saved profile yet.';

  @override
  String get profileBlockedMessage =>
      'This account is blocked. Enter a new invite code to activate it again.';

  @override
  String get profileEditTitle => 'Edit profile';

  @override
  String get profileEditShortButton => 'Edit';

  @override
  String get profileJourneyTitle => 'Time together';

  @override
  String profileJourneyDayCount(Object days) {
    return '$days days';
  }

  @override
  String profileJourneyTogetherSinceMessage(Object date) {
    return 'You\'ve been sharing gratitude together since $date.';
  }

  @override
  String get profileJourneyRulesButton => 'What is the gratitude tree?';

  @override
  String get profileGratitudeTreeTitle => 'Gratitude tree';

  @override
  String profileGratitudeTreeLevel(Object status, Object level) {
    return '$status level $level';
  }

  @override
  String get profileGratitudeTreeWithered => 'Withered';

  @override
  String get profileGratitudeTreeSprout => 'Sprout';

  @override
  String get profileGratitudeTreeYoung => 'Young tree';

  @override
  String get profileGratitudeTreeLush => 'Green tree';

  @override
  String get profileGratitudeTreeWarning =>
      'Your tree has entered the withered stage. Keep writing gratitude journals to help it recover.';

  @override
  String get profileGratitudeTreeCriticalWarning =>
      'Your tree is now at Withered level 0. One more drop will make the account inactive.';

  @override
  String get profileJourneyTreeMessage =>
      'Share gratitude and help your gratitude tree grow.';

  @override
  String get gratitudeRulesTitle => 'How it works';

  @override
  String get gratitudeRuleIntro =>
      'GratefulDay is designed less like a solo journaling app and more like a space where people invite one another and continue writing together. The guidance below supports steady writing and a healthy invite culture.';

  @override
  String get gratitudeRuleItem1Title => 'Gratitude tree';

  @override
  String get gratitudeRuleItem1 =>
      'Every account begins at Sprout level 4. Each gratitude journal lifts the tree by 1 level. If a full day passes without writing, it drops by 1 level.';

  @override
  String get gratitudeRuleItem2Title => 'Withered stage';

  @override
  String get gratitudeRuleItem2 =>
      'Once your gratitude tree reaches Withered level 0, one more drop makes the account inactive. An inactive account cannot use core features such as writing gratitude journals, sharing gratitude, or inviting others.';

  @override
  String get gratitudeRuleItem3Title => 'Starting again';

  @override
  String get gratitudeRuleItem3 =>
      'To bring an inactive account back, you need to enter an invite code from another person. When you begin again, your gratitude tree returns to Sprout level 4.';

  @override
  String get gratitudeRuleItem3Sub =>
      'An invite code from someone you already used before cannot be used again.';

  @override
  String get gratitudeRuleItem4Title => 'Invite privilege';

  @override
  String get gratitudeRuleItem4 =>
      'Invite codes can be shared freely, but responsibility comes with them. If three or more people who joined with your invite code become inactive, your invite privilege is also disabled.';

  @override
  String get gratitudeRuleItem5Title => 'Restoring invite privilege';

  @override
  String get gratitudeRuleItem5 =>
      'A disabled invite privilege can be restored in the same way. Enter an invite code from another user, and you can use invite features again.';

  @override
  String get gratitudeRuleItem5Sub =>
      'An invite code from someone you already used before cannot be used again.';

  @override
  String get gratitudeRuleOutro =>
      'We believe GratefulDay becomes more meaningful the longer a record continues. The app is run to support that kind of continuity for one another.';

  @override
  String get profileJournalSectionTitle =>
      'Recent gratitude journals you\'ve shared';

  @override
  String get profileSettingsTitle => 'Settings';

  @override
  String get profileSettingsPreferencesTitle => 'Notifications';

  @override
  String get profileSettingsInfoTitle => 'About';

  @override
  String get profileSettingsAccountTitle => 'Account';

  @override
  String get profileSettingsAppTitle => 'App';

  @override
  String get profileSettingsAppVersionLabel => 'Version';

  @override
  String get accountHealthAppVersionLabel => 'App version';

  @override
  String get accountInfoTitle => 'Account info';

  @override
  String get accountInfoEmailLabel => 'Email';

  @override
  String get accountInfoLockedInviteesLabel => 'Deactivated invitees';

  @override
  String get accountInfoGuestValue => 'Guest';

  @override
  String get accountInfoGuestNotice =>
      'Guest data is stored only on this device. It cannot be recovered if the app is deleted. '
      'Verify your email to keep your account safe.';

  @override
  String get guestVerifyEmailButton => 'Verify with email';

  @override
  String get profileNotificationSettingsButton => 'Gratitude Reminders';

  @override
  String get profileEditHeadline => 'Update your profile details.';

  @override
  String get profileEditDescription =>
      'Change your profile photo, nickname, introduction, or country, then save your updates.';

  @override
  String get profileEditSaveButton => 'Save';

  @override
  String get profileEditPhotoHint =>
      'You can change your profile photo any time.';

  @override
  String get profileBioLabel => 'Introduction';

  @override
  String get profileViewAiJournalsButton => 'View journals';

  @override
  String aiJournalEntriesTitle(Object nickname) => "$nickname's journals";

  @override
  String get profileBioHint => 'Write introduction about yourself.';

  @override
  String get profileBioEmpty => 'No introduction yet.';

  @override
  String get profileBioTooLong =>
      'Keep your introduction within 80 characters.';

  @override
  String get publicProfileTitle => 'Public profile';

  @override
  String get profileUpdatingMessage => 'Updating your profile...';

  @override
  String get profileUpdateFailed =>
      'We couldn\'t update your profile. Please try again.';

  @override
  String get inviteCodeReadyDescription =>
      'Your email has been verified. You can now create an invite code to share with someone you\'d like to invite.';

  @override
  String get inviteTabTitle => 'Together';

  @override
  String get inviteTabIntroBadge => 'How this space continues';

  @override
  String get inviteTabIntroTitle => 'Invite someone good into this space';

  @override
  String get inviteTabIntroBody =>
      'GratefulDay is a space shared with good people through invitation. Share your invite code with someone who can respect this space and share gratitude with care.';

  @override
  String get inviteTabRequirementTitle => 'Email verification comes first';

  @override
  String get inviteTabRequirementBody =>
      'You need to complete email verification before you can create and share an invite code.';

  @override
  String get inviteTabRequirementMotivation =>
      'An invite is about welcoming someone who can help keep this space what it is.';

  @override
  String get inviteTabVerifyButton => 'Verify email';

  @override
  String get inviteTabCodeSectionTitle =>
      'A code to pass on to someone who\'ll join you';

  @override
  String get inviteTabCodeEmptyRuleDaily =>
      'You can create one invite code per day.';

  @override
  String get inviteTabCodeEmptyRuleShare =>
      'Pass it on to someone you\'d like to share this space with.';

  @override
  String get inviteTabCodeRuleDirect =>
      'Please pass the invite code on directly.';

  @override
  String get inviteTabCodeRuleLeak =>
      'Anyone can use it, so be careful not to share it too widely.';

  @override
  String get inviteTabCodeRuleSingleUse =>
      'Each invite code can be used only once.';

  @override
  String get inviteTabCodeRuleExpiresToday =>
      'It can be used until midnight tonight.';

  @override
  String get inviteTabCodeRuleRegenerateTomorrow =>
      'You can create one new invite code each day.';

  @override
  String get inviteTabShareButton => 'Share';

  @override
  String get inviteTabCodeCopied => 'Invite code copied.';

  @override
  String inviteTabShareMessage(Object code) {
    return '$code\n\nThis is a GratefulDay invite code.\nLet\'s share gratitude together.';
  }

  @override
  String get generateInviteCodeButton => 'Create invite code';

  @override
  String get inviteCodeGeneratingMessage => 'Creating your invite code...';

  @override
  String get inviteCodeEmailVerificationHint =>
      'Complete email verification to create an invite code and pass it on to someone who will share this space with care.';

  @override
  String get inviteBlockedByLockedUsersMessage =>
      'Invite creation is paused because 3 or more of your invitees are currently inactive.';

  @override
  String get inviteBlockedByDailyLimitMessage =>
      'You\'ve already created an invite code today. You can create the next one after midnight.';

  @override
  String inviteTabCodeUsableUntilLabel(Object time) {
    return 'Usable until $time';
  }

  @override
  String get inviteTabCodeExpiredLabel => 'Expired';

  @override
  String get inviteTabCodeUsedLabel => 'Used';

  @override
  String get inviteTabCodeUnavailableLabel => 'Unavailable';

  @override
  String get inviteHistoryTitle => 'Invite history';

  @override
  String get inviteHistoryEmptyMessage => 'No invite history yet.';

  @override
  String get accountHealthTitle => 'Account health';

  @override
  String get accountStatusActive => 'Active';

  @override
  String get accountStatusBlocked => 'Locked';

  @override
  String get commonConfirm => 'OK';

  @override
  String get emailLinkRetryLoginMessage =>
      'We couldn\'t confirm your previous sign-in info, so please enter your email again and request a new link.';

  @override
  String get emailLinkRetryVerificationMessage =>
      'We couldn\'t confirm your previous verification info, so please enter your email again and request a new link.';

  @override
  String get emailLinkRetryCurrentAccountMessage =>
      'The current account is different from the one that started verification. Please enter the email for this account and request a new link.';

  @override
  String get emailLinkErrorAlreadyInUseMessage =>
      'This email is already linked to another account, so it can\'t be verified here. Please try again with a different email.';

  @override
  String get emailLinkErrorMissingProfileTitle =>
      'We couldn\'t find your account';

  @override
  String get emailLinkErrorMissingProfileMessage =>
      'Email verification succeeded, but we couldn\'t find a completed profile for this account. Please check that you\'re using the email from your original sign-up.';

  @override
  String get emailEntryTitle => 'Email verification';

  @override
  String get emailEntrySubmitButton => 'Send verification link';

  @override
  String get emailEntryHeadline => 'Email verification is required.';

  @override
  String get emailEntryDescription =>
      'Enter the email address you want to verify. Once verification is complete, you can create an invite code.';

  @override
  String get emailLoginEntryTitle => 'Sign in with email';

  @override
  String get emailLoginEntrySubmitButton => 'Send sign-in link';

  @override
  String get emailLoginEntryHeadline =>
      'Enter the email for the account you used before.';

  @override
  String get emailLoginEntryDescription => '';

  @override
  String get emailLoginEntryFieldHint =>
      'Note: Open the sign-in link from the email on this device to complete sign-in.';

  @override
  String get emailEntryFieldLabel => 'Email';

  @override
  String get emailEntryLinkHint =>
      'Note: Open the verification link from the email on this device to complete verification.';

  @override
  String get emailEntryFieldHint => 'name@example.com';

  @override
  String get emailEntryFieldError => 'Enter a valid email address.';

  @override
  String get emailEntrySendingMessage => 'Sending your verification link...';

  @override
  String get emailLinkProcessingLoginMessage => 'Checking your sign-in link...';

  @override
  String get emailLinkProcessingVerifyMessage =>
      'Completing your email verification...';

  @override
  String emailEntrySentMessage(Object email) {
    return 'We sent a verification link to $email. Check your inbox for the link.';
  }

  @override
  String get emailEntryInvalidEmailMessage =>
      'Check the email address and enter it again.';

  @override
  String get emailEntryRetryLaterMessage => 'Please try again in a moment.';

  @override
  String get profileAccountInfoButton => 'Account info';

  @override
  String get deleteAccountButton => 'Delete account';

  @override
  String get deleteAccountContinueButton => 'Continue';

  @override
  String get deleteAccountDialogTitle => 'Delete your account?';

  @override
  String get deleteAccountDialogMessage =>
      'If you request account deletion, you will be signed out immediately, and your account information plus usage data stored on the server will be deleted 14 days after the request date. Journals stored only on this device may not be recoverable afterward.';

  @override
  String get deleteAccountDialogMessageWithVisibleEntries =>
      'If you request account deletion, you will be signed out immediately, and your account information plus usage data stored on the server will be deleted 14 days after the request date. Any journals that are still public will be deleted automatically after their public period ends. Journals stored only on this device may not be recoverable afterward.';

  @override
  String get deleteAccountLoadingTitle => 'Deleting your account';

  @override
  String get deleteAccountLoadingMessage => 'Please wait a moment.';

  @override
  String get deleteAccountFailedMessage =>
      'We couldn\'t delete your account. Please try again.';

  @override
  String get deleteAccountRequiresRecentLoginMessage =>
      'For security, sign in again and then try deleting your account.';

  @override
  String get deleteAccountVisibleEntriesTitle =>
      'You still have public journals';

  @override
  String get deleteAccountVisibleEntriesContinueMessage =>
      'You still have journals that are publicly visible. Do you want to continue deleting your account anyway? Those journals will be deleted automatically after their public period ends.';

  @override
  String get deleteAnonymousWarningTitle =>
      'Anonymous accounts cannot be recovered';

  @override
  String get deleteAnonymousWarningMessage =>
      'If you delete this account now, you won\'t be able to recover it. Accounts that completed email verification can be restored within 14 days after a deletion request, but anonymous accounts cannot be recovered. Do you still want to continue?';

  @override
  String get accountRecoveryTitle => 'You can restore this account';

  @override
  String get accountRecoveryDescription =>
      'This account is waiting to be deleted. If fewer than 14 days have passed since the deletion request, you can restore it right now. Restoring it will return the account and its public data to an active state.';

  @override
  String get accountRecoveryButton => 'Restore account';

  @override
  String get accountRecoveryLoadingTitle => 'Restoring your account';

  @override
  String get accountRecoveryLoadingMessage => 'Please wait a moment.';

  @override
  String get accountRecoverySuccessMessage => 'Your account has been restored.';

  @override
  String get accountRecoveryFailedMessage =>
      'We couldn\'t restore your account. Please try again.';

  @override
  String get termsOfServiceButton => 'Terms of Service';

  @override
  String get privacyPolicyButton => 'Privacy Policy';

  @override
  String get legalDocumentLoadFailedMessage =>
      'We couldn\'t load this document.';

  @override
  String get iapProductSubtitle1Day => 'One more day with everyone';

  @override
  String get iapProductSubtitle3Days => 'A little longer than a day';

  @override
  String get expiringEntryScreenTitle => 'A Little More Special Entry';

  @override
  String get expiringEntryScreenMessage =>
      'Something a little deeper came through in this one. Gratitude worth keeping can be shared more — and held on to a little longer.';

  @override
  String get expiringEntryScreenButton => 'Share a little longer';

  @override
  String get localJournalStatusPublic => 'Public';

  @override
  String get localJournalStatusArchived => 'Archived';

  @override
  String get localJournalIapExtendButton => 'Want to share it longer?';

  @override
  String get localJournalIapShareButton => 'Want to share your past gratitude?';

  @override
  String get profileViewLabel => 'View profile';

  @override
  String get reportActionLabel => 'Report';

  @override
  String get reportReasonSheetTitle => 'Choose a reason for reporting';

  @override
  String get reportConfirmTitle => 'Submit this report?';

  @override
  String get reportConfirmMessage =>
      'Report this entry for the selected reason?';

  @override
  String get reportConfirmCancel => 'Cancel';

  @override
  String get reportReasonSpam => 'Spam / advertising';

  @override
  String get reportReasonAbuse => 'Abusive / hateful language';

  @override
  String get reportReasonSexual => 'Sexual / explicit content';

  @override
  String get reportReasonViolence => 'Violence / threats';

  @override
  String get reportReasonFalseInfo => 'False information';

  @override
  String get reportReasonOther => 'Other';

  @override
  String get reportSubmittedMessage => 'Your report has been submitted.';

  @override
  String get reportFailedMessage =>
      'Failed to submit the report. Please try again.';

  @override
  String get reportOwnEntryBlockedMessage =>
      "You can't report your own journal.";

  @override
  String get dewScreenTitle => 'Dew';

  @override
  String get dewBuyButton => 'Buy dew';

  @override
  String get dewBuyGuestNotice => 'Buying dew requires email verification.';

  @override
  String get dewBalanceLabel => 'Your dew';

  @override
  String dewCountValue(Object count) {
    return '$count';
  }

  @override
  String get dewUsageHeading => 'What you can do with dew';

  @override
  String get dewUsageExtendTitle => 'Extend an entry\'s visibility';

  @override
  String get dewUsageExtendBody =>
      'Use dew to keep a cherished entry public for longer.';

  @override
  String get dewUsageFooter => 'More ways to use dew are coming.';

  @override
  String get dewIapProgressDefault => 'Processing…';

  @override
  String get dewIapProgressConfirming => 'Processing payment…';

  @override
  String get dewIapProgressVerifying => 'Verifying purchase…';

  @override
  String get dewIapProgressCharging => 'Adding dew…';

  @override
  String get dewIapPreparingPurchase => 'Preparing purchase..';

  @override
  String get dewIapPurchaseCanceled => 'Purchase was canceled.';

  @override
  String get dewIapPaymentFailedTitle => 'Payment failed';

  @override
  String dewIapPaymentFailedMessage(Object errorCode) {
    return 'The payment did not go through.\n\nError code: $errorCode';
  }

  @override
  String dewIapChargeSuccess(Object amount, Object balance) {
    return 'Added $amount dew. (balance: $balance)';
  }

  @override
  String get dewIapVerificationFailedTitle => 'Verification failed';

  @override
  String get dewIapChargeFailedTitle => 'Charge failed';

  @override
  String dewIapInvalidPurchaseMessage(Object errorCode) {
    return 'The payment was not valid, so it was not processed.\n\nError code: $errorCode';
  }

  @override
  String dewIapChargeRetryMessage(Object errorCode) {
    return 'We could not add your dew. Please try again later.\n\nError code: $errorCode';
  }

  @override
  String get dewIapSheetTitle => 'Add dew';

  @override
  String get dewIapSheetLoadFailed => 'Could not load products.';

  @override
  String get dewIapSheetEmpty => 'No products available.';

  @override
  String get writeDeleteConfirmBody =>
      'Deleting removes today\'s gratitude and what you shared. Please think one more time before doing it.';

  @override
  String get writeDeleteOncePerDay => 'You can delete only once a day.';

  @override
  String get writeTextColorDefault => 'Default color';

  @override
  String get writeTextColorWhite => 'White text';

  @override
  String get extendPublicTitle => 'Extend visibility';

  @override
  String get extendPublicDescription => 'Each extra day uses 2 dew.';

  @override
  String get extendPublicDaysLabel => 'Days to extend';

  @override
  String extendPublicDayCount(Object days) {
    return '$days days';
  }

  @override
  String extendPublicBalance(Object count) {
    return 'You have $count dew';
  }

  @override
  String extendPublicRequired(Object count) {
    return '$count dew needed';
  }

  @override
  String extendPublicSuccess(Object days) {
    return 'Extended by $days days.';
  }

  @override
  String get extendPublicFailed => 'Could not extend visibility.';

  @override
  String get extendPublicLoading => 'Extending...';

  @override
  String extendPublicConfirm(Object days) {
    return 'Extend $days days';
  }

  @override
  String extendPublicBuyAndConfirm(Object days) {
    return 'Buy dew and extend $days days';
  }

  @override
  String get appCheckErrorTitle => 'Security check could not be completed';

  @override
  String get appCheckErrorMessage =>
      'We could not complete the app security check because of a temporary network issue. Please check your connection and try again.';

  @override
  String get appCheckRetryLabel => 'Try again';

  @override
  String get appCheckRetryingLabel => 'Retrying...';

  @override
  String appCheckRetryCountdown(Object seconds) {
    return 'Retry available in $seconds seconds';
  }
}
