import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ko.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ko'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'GratefulDay'**
  String get appTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'One gratitude journal a day'**
  String get loginSubtitle;

  /// No description provided for @loginSubheadline.
  ///
  /// In en, this message translates to:
  /// **'Every day, together, with good people'**
  String get loginSubheadline;

  /// No description provided for @retryButton.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retryButton;

  /// No description provided for @startButton.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get startButton;

  /// No description provided for @startFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t start your session. Please try again in a moment.'**
  String get startFailed;

  /// No description provided for @initErrorDeviceTimeMismatchTitle.
  String get initErrorDeviceTimeMismatchTitle;

  /// No description provided for @initErrorGenericTitle.
  String get initErrorGenericTitle;

  /// No description provided for @initErrorDeviceTimeMismatchMessage.
  String get initErrorDeviceTimeMismatchMessage;

  /// No description provided for @initErrorGenericMessage.
  String get initErrorGenericMessage;

  /// No description provided for @initErrorRetrying.
  String get initErrorRetrying;

  /// No description provided for @startIntroPhaseOneTitle.
  ///
  /// In en, this message translates to:
  /// **'Looking back on today'**
  String get startIntroPhaseOneTitle;

  /// No description provided for @startIntroPhaseTwoTitle.
  ///
  /// In en, this message translates to:
  /// **'Getting ready to share gratitude'**
  String get startIntroPhaseTwoTitle;

  /// No description provided for @startIntroPhaseThreeTitle.
  ///
  /// In en, this message translates to:
  /// **'Preparing the space you\'ll join'**
  String get startIntroPhaseThreeTitle;

  /// No description provided for @startIntroPhaseFourTitle.
  ///
  /// In en, this message translates to:
  /// **'Everything is almost ready'**
  String get startIntroPhaseFourTitle;

  /// No description provided for @startIntroMessageOne.
  ///
  /// In en, this message translates to:
  /// **'By writing one gratitude journal each day, you can pause and look back on how today felt.'**
  String get startIntroMessageOne;

  /// No description provided for @startIntroMessageTwo.
  ///
  /// In en, this message translates to:
  /// **'You can share today\'s gratitude, then unfold it again when time has passed.'**
  String get startIntroMessageTwo;

  /// No description provided for @startIntroMessageThree.
  ///
  /// In en, this message translates to:
  /// **'You can share in a space built on invitation, with people gathered there in trust.'**
  String get startIntroMessageThree;

  /// No description provided for @startIntroProgressLabel.
  ///
  /// In en, this message translates to:
  /// **'{seconds}s until the next step'**
  String startIntroProgressLabel(Object seconds);

  /// No description provided for @startIntroWaitingTitle.
  ///
  /// In en, this message translates to:
  /// **'Connecting'**
  String get startIntroWaitingTitle;

  /// No description provided for @startIntroWaitingCaption.
  ///
  /// In en, this message translates to:
  /// **'Depending on your network, this may take a little longer.'**
  String get startIntroWaitingCaption;

  /// No description provided for @startIntroErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t get started'**
  String get startIntroErrorTitle;

  /// No description provided for @startIntroErrorCaption.
  ///
  /// In en, this message translates to:
  /// **'Check your network connection and try again.'**
  String get startIntroErrorCaption;

  /// No description provided for @startIntroBackButton.
  ///
  /// In en, this message translates to:
  /// **'Go back'**
  String get startIntroBackButton;

  /// No description provided for @loginWithVerifiedEmailButton.
  ///
  /// In en, this message translates to:
  /// **'I already have an account'**
  String get loginWithVerifiedEmailButton;

  /// No description provided for @onboardingStartTitle.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get onboardingStartTitle;

  /// No description provided for @onboardingInviteTitle.
  ///
  /// In en, this message translates to:
  /// **'Invite code'**
  String get onboardingInviteTitle;

  /// No description provided for @onboardingProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile setup'**
  String get onboardingProfileTitle;

  /// No description provided for @onboardingStepOneOfThree.
  ///
  /// In en, this message translates to:
  /// **'1/3'**
  String get onboardingStepOneOfThree;

  /// No description provided for @onboardingStepTwoOfThree.
  ///
  /// In en, this message translates to:
  /// **'2/3'**
  String get onboardingStepTwoOfThree;

  /// No description provided for @onboardingStepThreeOfThree.
  ///
  /// In en, this message translates to:
  /// **'3/3'**
  String get onboardingStepThreeOfThree;

  /// No description provided for @tabHome.
  ///
  /// In en, this message translates to:
  /// **'Sharing'**
  String get tabHome;

  /// No description provided for @tabWrite.
  ///
  /// In en, this message translates to:
  /// **'Write'**
  String get tabWrite;

  /// No description provided for @tabInvite.
  ///
  /// In en, this message translates to:
  /// **'Invite'**
  String get tabInvite;

  /// No description provided for @tabProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get tabProfile;

  /// No description provided for @homeWriteGuideMessage.
  ///
  /// In en, this message translates to:
  /// **'Start your gratitude entry from the Write tab.'**
  String get homeWriteGuideMessage;

  /// No description provided for @homeShareGuideMessage.
  ///
  /// In en, this message translates to:
  /// **'Now share it together in Sharing.'**
  String get homeShareGuideMessage;

  /// No description provided for @splashTagline.
  ///
  /// In en, this message translates to:
  /// **'An invite-based community for sharing one gratitude journal each day'**
  String get splashTagline;

  /// No description provided for @inviteEntryIntro.
  ///
  /// In en, this message translates to:
  /// **'GratefulDay is a space where people brought together through invitation share the gratitude of their day with mutual respect.'**
  String get inviteEntryIntro;

  /// No description provided for @inviteEntryTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter invite code'**
  String get inviteEntryTitle;

  /// No description provided for @inviteEntryInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'What is an invite code?'**
  String get inviteEntryInfoTitle;

  /// No description provided for @inviteEntryInfoBody.
  ///
  /// In en, this message translates to:
  /// **'It is a sign-up code shared by an existing user when they invite someone. Entering it lets you continue to the next step.'**
  String get inviteEntryInfoBody;

  /// No description provided for @inviteEntryHowTitle.
  ///
  /// In en, this message translates to:
  /// **'How can I get one?'**
  String get inviteEntryHowTitle;

  /// No description provided for @inviteEntryHowBody.
  ///
  /// In en, this message translates to:
  /// **'Ask the person who introduced GratefulDay to you, or someone who is already using the app, for an invite code.'**
  String get inviteEntryHowBody;

  /// No description provided for @inviteEntryRequestTitle.
  ///
  /// In en, this message translates to:
  /// **'If you don\'t have an invite code'**
  String get inviteEntryRequestTitle;

  /// No description provided for @inviteEntryRequestBody.
  ///
  /// In en, this message translates to:
  /// **'Leave a short introduction and your email, and we may send you an invite code.'**
  String get inviteEntryRequestBody;

  /// No description provided for @inviteEntryRequestButton.
  ///
  /// In en, this message translates to:
  /// **'Request an invite code'**
  String get inviteEntryRequestButton;

  /// No description provided for @inviteEntryContinueButton.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get inviteEntryContinueButton;

  /// No description provided for @inviteCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your invite code'**
  String get inviteCodeHint;

  /// No description provided for @inviteCodeCheckingMessage.
  ///
  /// In en, this message translates to:
  /// **'Checking your invite code...'**
  String get inviteCodeCheckingMessage;

  /// No description provided for @inviteCodeErrorInvalid.
  ///
  /// In en, this message translates to:
  /// **'This invite code is not valid.'**
  String get inviteCodeErrorInvalid;

  /// No description provided for @inviteCodeErrorUsed.
  ///
  /// In en, this message translates to:
  /// **'This invite code has already been used.'**
  String get inviteCodeErrorUsed;

  /// No description provided for @inviteCodeErrorExpired.
  ///
  /// In en, this message translates to:
  /// **'This invite code has expired.'**
  String get inviteCodeErrorExpired;

  /// No description provided for @inviteCodeErrorUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This invite code can\'t be used right now.'**
  String get inviteCodeErrorUnavailable;

  /// No description provided for @inviteCodeErrorNetwork.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach the server. Please check your network and try again.'**
  String get inviteCodeErrorNetwork;

  /// No description provided for @inviteRequestTitle.
  ///
  /// In en, this message translates to:
  /// **'Request an invite code'**
  String get inviteRequestTitle;

  /// No description provided for @inviteRequestDescription.
  ///
  /// In en, this message translates to:
  /// **'Share a short introduction and why you want to try GratefulDay.'**
  String get inviteRequestDescription;

  /// No description provided for @inviteRequestIntroductionLabel.
  ///
  /// In en, this message translates to:
  /// **'Introduction'**
  String get inviteRequestIntroductionLabel;

  /// No description provided for @inviteRequestIntroductionHint.
  ///
  /// In en, this message translates to:
  /// **'Tell us a little about yourself.'**
  String get inviteRequestIntroductionHint;

  /// No description provided for @inviteRequestReasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Why you want to join'**
  String get inviteRequestReasonLabel;

  /// No description provided for @inviteRequestReasonHint.
  ///
  /// In en, this message translates to:
  /// **'Tell us why you want to try GratefulDay.'**
  String get inviteRequestReasonHint;

  /// No description provided for @inviteRequestSubmitButton.
  ///
  /// In en, this message translates to:
  /// **'Send invite request'**
  String get inviteRequestSubmitButton;

  /// No description provided for @inviteRequestSuccessMessage.
  ///
  /// In en, this message translates to:
  /// **'Your invite request was sent. We may follow up by email after review.'**
  String get inviteRequestSuccessMessage;

  /// No description provided for @inviteRequestFailureMessage.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t save your invite request. Please try again later.'**
  String get inviteRequestFailureMessage;

  /// No description provided for @inviteRequestAlreadySubmittedMessage.
  ///
  /// In en, this message translates to:
  /// **'You\'ve already submitted a request. Please wait for review.'**
  String get inviteRequestAlreadySubmittedMessage;

  /// No description provided for @profileSetupGuide.
  ///
  /// In en, this message translates to:
  /// **'GratefulDay is an anonymous space, but we use a light profile so people can recognize and respect one another.'**
  String get profileSetupGuide;

  /// No description provided for @profilePreviewLabel.
  ///
  /// In en, this message translates to:
  /// **'Profile card preview'**
  String get profilePreviewLabel;

  /// No description provided for @profileImageCameraOption.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get profileImageCameraOption;

  /// No description provided for @profileImageGalleryOption.
  ///
  /// In en, this message translates to:
  /// **'Gallery'**
  String get profileImageGalleryOption;

  /// No description provided for @profileImageCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get profileImageCancel;

  /// No description provided for @profileImageEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit image'**
  String get profileImageEditTitle;

  /// No description provided for @profileImagePickFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t process this image. Please try again with another photo.'**
  String get profileImagePickFailed;

  /// No description provided for @profileSetupStartButton.
  ///
  /// In en, this message translates to:
  /// **'Start GratefulDay'**
  String get profileSetupStartButton;

  /// No description provided for @homeTitle.
  ///
  /// In en, this message translates to:
  /// **'Sharing'**
  String get homeTitle;

  /// No description provided for @homeEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'There are no gratitude entries being shared yet.'**
  String get homeEmptyTitle;

  /// No description provided for @homeEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Write today\'s gratitude and start sharing it with others.'**
  String get homeEmptyMessage;

  /// No description provided for @homeEmptyHintOne.
  ///
  /// In en, this message translates to:
  /// **'A small moment that made your heart feel lighter is enough.'**
  String get homeEmptyHintOne;

  /// No description provided for @homeEmptyHintTwo.
  ///
  /// In en, this message translates to:
  /// **'Someone\'s words or a warm expression can become today\'s gratitude.'**
  String get homeEmptyHintTwo;

  /// No description provided for @homeEmptyHintThree.
  ///
  /// In en, this message translates to:
  /// **'If nothing special happened, an ordinary day that passed safely is enough to remember.'**
  String get homeEmptyHintThree;

  /// No description provided for @homeEmptyHintFour.
  ///
  /// In en, this message translates to:
  /// **'Gratitude can begin with small things like nature, daily life, people, or food.'**
  String get homeEmptyHintFour;

  /// No description provided for @homeGuideCardOneTitle.
  ///
  /// In en, this message translates to:
  /// **'Gratitude can begin with small moments.'**
  String get homeGuideCardOneTitle;

  /// No description provided for @homeGuideCardOneMessage.
  ///
  /// In en, this message translates to:
  /// **'It does not have to be a special day.'**
  String get homeGuideCardOneMessage;

  /// No description provided for @homeGuideCardOneBody.
  ///
  /// In en, this message translates to:
  /// **'A gratitude journal is not only for extraordinary days. A day that passed safely, a warm meal, or a scene that stayed with you can all become enough to share as gratitude.'**
  String get homeGuideCardOneBody;

  /// No description provided for @homeGuideCardTwoTitle.
  ///
  /// In en, this message translates to:
  /// **'It is okay if you do not know what to write.'**
  String get homeGuideCardTwoTitle;

  /// No description provided for @homeGuideCardTwoMessage.
  ///
  /// In en, this message translates to:
  /// **'Start with a moment that made you feel a little more at ease today.'**
  String get homeGuideCardTwoMessage;

  /// No description provided for @homeGuideCardTwoBody.
  ///
  /// In en, this message translates to:
  /// **'Gratitude can begin with small things like people, daily life, food, or nature. It can be short, and it does not need to feel perfectly clear before you write it down.'**
  String get homeGuideCardTwoBody;

  /// No description provided for @homeGuideCardThreeTitle.
  ///
  /// In en, this message translates to:
  /// **'Gratitude can feel clearer when it is shared.'**
  String get homeGuideCardThreeTitle;

  /// No description provided for @homeGuideCardThreeMessage.
  ///
  /// In en, this message translates to:
  /// **'The feeling of not being alone can stay with it too.'**
  String get homeGuideCardThreeMessage;

  /// No description provided for @homeGuideCardThreeBody.
  ///
  /// In en, this message translates to:
  /// **'Writing gratitude can make your day feel a little more vivid, and sharing it can bring the sense that you are not alone. This is a quiet space where those moments can continue.'**
  String get homeGuideCardThreeBody;

  /// No description provided for @homeGuideCardFourTitle.
  ///
  /// In en, this message translates to:
  /// **'Sincerity matters more than polished writing.'**
  String get homeGuideCardFourTitle;

  /// No description provided for @homeGuideCardFourMessage.
  ///
  /// In en, this message translates to:
  /// **'It is okay if it is short or imperfect.'**
  String get homeGuideCardFourMessage;

  /// No description provided for @homeGuideCardFourBody.
  ///
  /// In en, this message translates to:
  /// **'If your feelings from the day are there, that alone can be enough for a gratitude entry. Reading someone else\'s day and leaving a small reaction can become the beginning of another gratitude too.'**
  String get homeGuideCardFourBody;

  /// No description provided for @homePresenceCompanion.
  ///
  /// In en, this message translates to:
  /// **'🟢 Sharing gratitude with {nickname} right now'**
  String homePresenceCompanion(Object nickname);

  /// No description provided for @homePresenceCompanionFallback.
  ///
  /// In en, this message translates to:
  /// **'🟢 Sharing gratitude with someone right now'**
  String get homePresenceCompanionFallback;

  /// No description provided for @homePresenceGroup.
  ///
  /// In en, this message translates to:
  /// **'🟢 Sharing gratitude with {nickname} and others right now'**
  String homePresenceGroup(Object nickname);

  /// No description provided for @homePresenceGroupFallback.
  ///
  /// In en, this message translates to:
  /// **'🟢 Sharing gratitude with others right now'**
  String get homePresenceGroupFallback;

  /// No description provided for @homePresenceSolo.
  ///
  /// In en, this message translates to:
  /// **'🟢 Right now, only {nickname} is in this space'**
  String homePresenceSolo(Object nickname);

  /// No description provided for @homePresenceFallbackNickname.
  ///
  /// In en, this message translates to:
  /// **'someone'**
  String get homePresenceFallbackNickname;

  /// No description provided for @homeEmpathyHint.
  ///
  /// In en, this message translates to:
  /// **'Someone has already left their feeling on this entry.'**
  String get homeEmpathyHint;

  /// No description provided for @homeReactionMindMarquee.
  ///
  /// In en, this message translates to:
  /// **'Leave a heart on this entry. It could carry gratitude, empathy, encouragement, shared joy, or comfort.'**
  String get homeReactionMindMarquee;

  /// No description provided for @homeReactionFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t save your reaction. Please try again.'**
  String get homeReactionFailed;

  /// No description provided for @homeLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load the public feed. Please try again.'**
  String get homeLoadFailed;

  /// No description provided for @writeTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Gratitude'**
  String get writeTitle;

  /// No description provided for @writeComposerHeadline.
  ///
  /// In en, this message translates to:
  /// **'Close your day with today\'s gratitude'**
  String get writeComposerHeadline;

  /// No description provided for @writeCompletedHeadline.
  ///
  /// In en, this message translates to:
  /// **'You\'ve shared today\'s gratitude'**
  String get writeCompletedHeadline;

  /// No description provided for @writeCompletedBadge.
  ///
  /// In en, this message translates to:
  /// **'Written today'**
  String get writeCompletedBadge;

  /// No description provided for @writePlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Write about something you felt grateful for today.\nEven the smallest moment is enough.\nA single short sentence is enough too.\n\n\"I\'m grateful for today.\"'**
  String get writePlaceholder;

  /// No description provided for @writeVisibilitySharingTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s gratitude sharing guide'**
  String get writeVisibilitySharingTitle;

  /// No description provided for @writeVisibilityIntro.
  ///
  /// In en, this message translates to:
  /// **'To share the gratitude of your day with others,\neach entry is public for 1 day by default.'**
  String get writeVisibilityIntro;

  /// No description provided for @writeDefaultVisibilitySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Visible until midnight tomorrow.'**
  String get writeDefaultVisibilitySubtitle;

  /// No description provided for @writeVisibilityUntilSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Visible until {dateTime}.'**
  String writeVisibilityUntilSubtitle(Object dateTime);

  /// No description provided for @writeServerDeleteInfo.
  ///
  /// In en, this message translates to:
  /// **'The public copy on the server is deleted automatically after it expires.'**
  String get writeServerDeleteInfo;

  /// No description provided for @writeLocalSaveInfo.
  ///
  /// In en, this message translates to:
  /// **'A copy stays saved on your device.'**
  String get writeLocalSaveInfo;

  /// No description provided for @writeAlreadySubmittedToday.
  ///
  /// In en, this message translates to:
  /// **'You already wrote a gratitude entry today.'**
  String get writeAlreadySubmittedToday;

  /// No description provided for @writeSubmitButton.
  ///
  /// In en, this message translates to:
  /// **'Save entry'**
  String get writeSubmitButton;

  /// No description provided for @writePrimaryButton.
  ///
  /// In en, this message translates to:
  /// **'Share today\'s gratitude'**
  String get writePrimaryButton;

  /// No description provided for @writeUpdateButton.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get writeUpdateButton;

  /// No description provided for @writeSubmittingMessage.
  ///
  /// In en, this message translates to:
  /// **'Saving today\'s journal entry.'**
  String get writeSubmittingMessage;

  /// No description provided for @writeUpdatingMessage.
  ///
  /// In en, this message translates to:
  /// **'Saving your revised entry.'**
  String get writeUpdatingMessage;

  /// No description provided for @writeSubmitFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t save today\'s journal entry. Please try again.'**
  String get writeSubmitFailed;

  /// No description provided for @writeUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t save your revised entry. Please try again.'**
  String get writeUpdateFailed;

  /// No description provided for @writeDeleteButton.
  ///
  /// In en, this message translates to:
  /// **'Delete entry'**
  String get writeDeleteButton;

  /// No description provided for @writeDeleteAndRewriteButton.
  ///
  /// In en, this message translates to:
  /// **'Write it again'**
  String get writeDeleteAndRewriteButton;

  /// No description provided for @writeRewriteGuide.
  ///
  /// In en, this message translates to:
  /// **'Entries aren\'t edited so the gratitude of that day can stay as it was. If you want to change it, you can write it again once per day.'**
  String get writeRewriteGuide;

  /// No description provided for @writeMinCharsHint.
  ///
  /// In en, this message translates to:
  /// **'Write at least {min} characters'**
  String writeMinCharsHint(int min);

  /// No description provided for @writeRewriteUnavailableGuide.
  ///
  /// In en, this message translates to:
  /// **'You\'ve already used today\'s rewrite. Rewriting is limited to once per day.'**
  String get writeRewriteUnavailableGuide;

  /// No description provided for @writeDeleteUnavailableGuide.
  ///
  /// In en, this message translates to:
  /// **'You\'ve already used today\'s deletion. Deletion is limited to once per day.'**
  String get writeDeleteUnavailableGuide;

  /// No description provided for @writeDeleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Do you really want to delete it?'**
  String get writeDeleteConfirmTitle;

  /// No description provided for @writeDeleteCancelButton.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get writeDeleteCancelButton;

  /// No description provided for @writeDeletingMessage.
  ///
  /// In en, this message translates to:
  /// **'Deleting today\'s entry...'**
  String get writeDeletingMessage;

  /// No description provided for @writeDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t delete today\'s entry. Please try again.'**
  String get writeDeleteFailed;

  /// No description provided for @writeTodayEntryLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load today\'s entry. Please try again.'**
  String get writeTodayEntryLoadFailed;

  /// No description provided for @purchaseTitle.
  ///
  /// In en, this message translates to:
  /// **'Extend visibility'**
  String get purchaseTitle;

  /// No description provided for @purchaseDescription.
  ///
  /// In en, this message translates to:
  /// **'Entries are public for 1 day by default, and longer visibility can be purchased separately.'**
  String get purchaseDescription;

  /// No description provided for @purchaseSevenDays.
  ///
  /// In en, this message translates to:
  /// **'7-day visibility'**
  String get purchaseSevenDays;

  /// No description provided for @purchaseThirtyDays.
  ///
  /// In en, this message translates to:
  /// **'30-day visibility'**
  String get purchaseThirtyDays;

  /// No description provided for @restoreButton.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restoreButton;

  /// No description provided for @purchaseButton.
  ///
  /// In en, this message translates to:
  /// **'Purchase'**
  String get purchaseButton;

  /// No description provided for @alertsTitle.
  ///
  /// In en, this message translates to:
  /// **'Alerts'**
  String get alertsTitle;

  /// No description provided for @alertsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'We\'ll remind you at the same time each evening so you can write your gratitude journal before bed.'**
  String get alertsSubtitle;

  /// No description provided for @alertsReminderSystemOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Device notifications are turned off.'**
  String get alertsReminderSystemOffTitle;

  /// No description provided for @alertsReminderSystemOffDescription.
  ///
  /// In en, this message translates to:
  /// **'Turn notifications back on in your app settings to receive your gratitude journal reminder.'**
  String get alertsReminderSystemOffDescription;

  /// No description provided for @alertsOpenSettingsButton.
  ///
  /// In en, this message translates to:
  /// **'Open app settings'**
  String get alertsOpenSettingsButton;

  /// No description provided for @alertsPermissionDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn device notifications back on'**
  String get alertsPermissionDialogTitle;

  /// No description provided for @alertsPermissionDialogDescription.
  ///
  /// In en, this message translates to:
  /// **'This setting needs notification permission first. Open app settings and allow notifications to continue.'**
  String get alertsPermissionDialogDescription;

  /// No description provided for @alertsPermissionDialogCancel.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get alertsPermissionDialogCancel;

  /// No description provided for @alertsServerPushTitle.
  ///
  /// In en, this message translates to:
  /// **'Server push notifications'**
  String get alertsServerPushTitle;

  /// No description provided for @alertsServerPushEnabledDescription.
  ///
  /// In en, this message translates to:
  /// **'Receive important updates and app notices as server push notifications.'**
  String get alertsServerPushEnabledDescription;

  /// No description provided for @alertsServerPushDisabledDescription.
  ///
  /// In en, this message translates to:
  /// **'Server push notifications are turned off in the app.'**
  String get alertsServerPushDisabledDescription;

  /// No description provided for @alertsDailyReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily journal reminder'**
  String get alertsDailyReminderTitle;

  /// No description provided for @alertsDailyReminderEnabledDescription.
  ///
  /// In en, this message translates to:
  /// **'Your device will remind you at the selected time to write today\'s gratitude journal.'**
  String get alertsDailyReminderEnabledDescription;

  /// No description provided for @alertsDailyReminderDisabledDescription.
  ///
  /// In en, this message translates to:
  /// **'The daily journal reminder is turned off in the app.'**
  String get alertsDailyReminderDisabledDescription;

  /// No description provided for @alertsReminderSystemOffInlineDescription.
  ///
  /// In en, this message translates to:
  /// **'Notifications are disabled on this device, so reminders cannot be delivered right now.'**
  String get alertsReminderSystemOffInlineDescription;

  /// No description provided for @alertsReminderTimeTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminder time'**
  String get alertsReminderTimeTitle;

  /// No description provided for @alertsReminderTimeDescription.
  ///
  /// In en, this message translates to:
  /// **'Repeats every day based on your device\'s time.'**
  String get alertsReminderTimeDescription;

  /// No description provided for @alertsReminderTimeDisabledDescription.
  ///
  /// In en, this message translates to:
  /// **'Turn on the device reminder to choose your preferred time.'**
  String get alertsReminderTimeDisabledDescription;

  /// No description provided for @alertsReminderPreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get alertsReminderPreviewTitle;

  /// No description provided for @alertsReminderPreviewDescription.
  ///
  /// In en, this message translates to:
  /// **'Each day at {time}, this reminder message will be shown.'**
  String alertsReminderPreviewDescription(Object time);

  /// No description provided for @alertsReminderPreviewMessage.
  ///
  /// In en, this message translates to:
  /// **'It\'s time to write today\'s gratitude journal.'**
  String get alertsReminderPreviewMessage;

  /// No description provided for @alertsReminderNotificationTitle.
  ///
  /// In en, this message translates to:
  /// **'GratefulDay'**
  String get alertsReminderNotificationTitle;

  /// No description provided for @alertsReminderNotificationBody.
  ///
  /// In en, this message translates to:
  /// **'It\'s time to write today\'s gratitude journal.'**
  String get alertsReminderNotificationBody;

  /// No description provided for @alertsReminderPreviewDisabledCaption.
  ///
  /// In en, this message translates to:
  /// **'It will not be delivered while device notifications or the in-app reminder setting are turned off.'**
  String get alertsReminderPreviewDisabledCaption;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTitle;

  /// No description provided for @localJournalExpandCalendarTooltip.
  ///
  /// In en, this message translates to:
  /// **'Expand calendar'**
  String get localJournalExpandCalendarTooltip;

  /// No description provided for @localJournalCollapseCalendarTooltip.
  ///
  /// In en, this message translates to:
  /// **'Collapse calendar'**
  String get localJournalCollapseCalendarTooltip;

  /// No description provided for @localJournalPreviousMonthButton.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get localJournalPreviousMonthButton;

  /// No description provided for @localJournalNextMonthButton.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get localJournalNextMonthButton;

  /// No description provided for @viewAllButton.
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get viewAllButton;

  /// No description provided for @localJournalEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'There are no saved local entries yet.'**
  String get localJournalEmptyMessage;

  /// No description provided for @localJournalCommentAuthorAnonymous.
  ///
  /// In en, this message translates to:
  /// **'Anonymous user'**
  String get localJournalCommentAuthorAnonymous;

  /// No description provided for @blockedFlowTitle.
  ///
  /// In en, this message translates to:
  /// **'Your account is inactive'**
  String get blockedFlowTitle;

  /// No description provided for @blockedFlowDescription.
  ///
  /// In en, this message translates to:
  /// **'Your gratitude tree dropped once more from Withered level 0, so this account is inactive. Enter an invite code from someone new to reactivate it.'**
  String get blockedFlowDescription;

  /// No description provided for @blockedFlowButton.
  ///
  /// In en, this message translates to:
  /// **'Enter invite code'**
  String get blockedFlowButton;

  /// No description provided for @reactivationInviteAppBarTitle.
  ///
  /// In en, this message translates to:
  /// **'Account reactivation'**
  String get reactivationInviteAppBarTitle;

  /// No description provided for @reactivationInviteTitle.
  ///
  /// In en, this message translates to:
  /// **'Activate your account again'**
  String get reactivationInviteTitle;

  /// No description provided for @reactivationInviteDescription.
  ///
  /// In en, this message translates to:
  /// **'Enter an invite code from a new inviter. Your account will reactivate, and your gratitude tree will restart at Sprout level 4.'**
  String get reactivationInviteDescription;

  /// No description provided for @inviteCodeRestoreLockedUsersAppBarTitle.
  ///
  /// In en, this message translates to:
  /// **'Invite access recovery'**
  String get inviteCodeRestoreLockedUsersAppBarTitle;

  /// No description provided for @inviteCodeRestoreLockedUsersTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore your invite access'**
  String get inviteCodeRestoreLockedUsersTitle;

  /// No description provided for @inviteCodeRestoreLockedUsersDescription.
  ///
  /// In en, this message translates to:
  /// **'Enter an invite code from someone new, and your invite access will be restored.'**
  String get inviteCodeRestoreLockedUsersDescription;

  /// No description provided for @inviteCodeRestoreLockedUsersHint.
  ///
  /// In en, this message translates to:
  /// **'You can\'t reuse an inviter you\'ve already used before.'**
  String get inviteCodeRestoreLockedUsersHint;

  /// No description provided for @reactivationInviteCodeErrorAlreadyUsedInviter.
  ///
  /// In en, this message translates to:
  /// **'You can\'t use an invite code from an inviter you\'ve already used before.'**
  String get reactivationInviteCodeErrorAlreadyUsedInviter;

  /// No description provided for @inviteCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Invite code'**
  String get inviteCodeLabel;

  /// No description provided for @confirmButton.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirmButton;

  /// No description provided for @nicknameLabel.
  ///
  /// In en, this message translates to:
  /// **'Nickname'**
  String get nicknameLabel;

  /// No description provided for @countryLabel.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get countryLabel;

  /// No description provided for @nicknameHint.
  ///
  /// In en, this message translates to:
  /// **'Enter the name you\'d like people to call you.'**
  String get nicknameHint;

  /// No description provided for @nicknameTooShort.
  ///
  /// In en, this message translates to:
  /// **'Nickname must be at least 2 characters.'**
  String get nicknameTooShort;

  /// No description provided for @nicknameTooLong.
  ///
  /// In en, this message translates to:
  /// **'Nickname must be 12 characters or fewer.'**
  String get nicknameTooLong;

  /// No description provided for @nicknameInvalidCharacters.
  ///
  /// In en, this message translates to:
  /// **'Nicknames cannot include line breaks.'**
  String get nicknameInvalidCharacters;

  /// No description provided for @countryHint.
  ///
  /// In en, this message translates to:
  /// **'Select your country'**
  String get countryHint;

  /// No description provided for @countryHelperText.
  ///
  /// In en, this message translates to:
  /// **'Select your country so people can tell where you\'re joining from.'**
  String get countryHelperText;

  /// No description provided for @countryPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Select country'**
  String get countryPickerTitle;

  /// No description provided for @countrySearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search for a country'**
  String get countrySearchHint;

  /// No description provided for @profileFieldRequired.
  ///
  /// In en, this message translates to:
  /// **'This field is required.'**
  String get profileFieldRequired;

  /// No description provided for @profileSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t save your sign-up info. Please try again.'**
  String get profileSaveFailed;

  /// No description provided for @profileImageUploadArea.
  ///
  /// In en, this message translates to:
  /// **'Select profile image'**
  String get profileImageUploadArea;

  /// No description provided for @profileSavingMessage.
  ///
  /// In en, this message translates to:
  /// **'Saving your profile...'**
  String get profileSavingMessage;

  /// No description provided for @profileLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load your profile.'**
  String get profileLoadFailed;

  /// No description provided for @profileEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'There isn\'t a saved profile yet.'**
  String get profileEmptyMessage;

  /// No description provided for @profileBlockedMessage.
  ///
  /// In en, this message translates to:
  /// **'This account is blocked. Enter a new invite code to activate it again.'**
  String get profileBlockedMessage;

  /// No description provided for @profileEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get profileEditTitle;

  /// No description provided for @profileEditShortButton.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get profileEditShortButton;

  /// No description provided for @profileJourneyTitle.
  ///
  /// In en, this message translates to:
  /// **'Time together'**
  String get profileJourneyTitle;

  /// No description provided for @profileJourneyDayCount.
  ///
  /// In en, this message translates to:
  /// **'{days} days'**
  String profileJourneyDayCount(Object days);

  /// No description provided for @profileJourneyTogetherSinceMessage.
  ///
  /// In en, this message translates to:
  /// **'You\'ve been sharing gratitude together since {date}.'**
  String profileJourneyTogetherSinceMessage(Object date);

  /// No description provided for @profileJourneyRulesButton.
  ///
  /// In en, this message translates to:
  /// **'What is the gratitude tree?'**
  String get profileJourneyRulesButton;

  /// No description provided for @profileGratitudeTreeTitle.
  ///
  /// In en, this message translates to:
  /// **'Gratitude tree'**
  String get profileGratitudeTreeTitle;

  /// No description provided for @profileGratitudeTreeLevel.
  ///
  /// In en, this message translates to:
  /// **'{status} level {level}'**
  String profileGratitudeTreeLevel(Object status, Object level);

  /// No description provided for @profileGratitudeTreeWithered.
  ///
  /// In en, this message translates to:
  /// **'Withered'**
  String get profileGratitudeTreeWithered;

  /// No description provided for @profileGratitudeTreeSprout.
  ///
  /// In en, this message translates to:
  /// **'Sprout'**
  String get profileGratitudeTreeSprout;

  /// No description provided for @profileGratitudeTreeYoung.
  ///
  /// In en, this message translates to:
  /// **'Young tree'**
  String get profileGratitudeTreeYoung;

  /// No description provided for @profileGratitudeTreeLush.
  ///
  /// In en, this message translates to:
  /// **'Green tree'**
  String get profileGratitudeTreeLush;

  /// No description provided for @profileGratitudeTreeWarning.
  ///
  /// In en, this message translates to:
  /// **'Your tree has entered the withered stage. Share more gratitude journals and help it recover.'**
  String get profileGratitudeTreeWarning;

  /// No description provided for @profileGratitudeTreeCriticalWarning.
  ///
  /// In en, this message translates to:
  /// **'Your tree is now at Withered level 0. One more drop will make the account inactive.'**
  String get profileGratitudeTreeCriticalWarning;

  /// No description provided for @profileJourneyTreeMessage.
  ///
  /// In en, this message translates to:
  /// **'Share gratitude and help your gratitude tree grow.'**
  String get profileJourneyTreeMessage;

  /// No description provided for @gratitudeRulesTitle.
  ///
  /// In en, this message translates to:
  /// **'How to use it'**
  String get gratitudeRulesTitle;

  /// No description provided for @gratitudeRuleIntro.
  ///
  /// In en, this message translates to:
  /// **'GratefulDay is designed less like a solo journaling app and more like a space where people invite one another and continue writing together. The guidance below exists to support steady writing and a healthy invite culture.'**
  String get gratitudeRuleIntro;

  /// No description provided for @gratitudeRuleItem1Title.
  ///
  /// In en, this message translates to:
  /// **'Gratitude tree'**
  String get gratitudeRuleItem1Title;

  /// No description provided for @gratitudeRuleItem1.
  ///
  /// In en, this message translates to:
  /// **'Every account begins at Sprout level 4. Each gratitude journal lifts the tree by 1 level. If a full day passes without writing, it drops by 1 level.'**
  String get gratitudeRuleItem1;

  /// No description provided for @gratitudeRuleItem2Title.
  ///
  /// In en, this message translates to:
  /// **'Withered stage'**
  String get gratitudeRuleItem2Title;

  /// No description provided for @gratitudeRuleItem2.
  ///
  /// In en, this message translates to:
  /// **'Once your gratitude tree reaches Withered level 0, one more drop makes the account inactive. An inactive account cannot use core features such as writing gratitude journals, sharing gratitude, or inviting others.'**
  String get gratitudeRuleItem2;

  /// No description provided for @gratitudeRuleItem3Title.
  ///
  /// In en, this message translates to:
  /// **'Starting again'**
  String get gratitudeRuleItem3Title;

  /// No description provided for @gratitudeRuleItem3.
  ///
  /// In en, this message translates to:
  /// **'To bring an inactive account back, you need to enter an invite code from another person. When you begin again, your gratitude tree returns to Sprout level 4.'**
  String get gratitudeRuleItem3;

  /// No description provided for @gratitudeRuleItem3Sub.
  ///
  /// In en, this message translates to:
  /// **'An invite code from someone you already used before cannot be used again.'**
  String get gratitudeRuleItem3Sub;

  /// No description provided for @gratitudeRuleItem4Title.
  ///
  /// In en, this message translates to:
  /// **'Invite privilege'**
  String get gratitudeRuleItem4Title;

  /// No description provided for @gratitudeRuleItem4.
  ///
  /// In en, this message translates to:
  /// **'Invite codes can be shared freely, but responsibility comes with them. If three or more people who joined with your invite code become inactive, your invite privilege is also disabled.'**
  String get gratitudeRuleItem4;

  /// No description provided for @gratitudeRuleItem5Title.
  ///
  /// In en, this message translates to:
  /// **'Restoring invite privilege'**
  String get gratitudeRuleItem5Title;

  /// No description provided for @gratitudeRuleItem5.
  ///
  /// In en, this message translates to:
  /// **'A disabled invite privilege can be restored in the same way. If you enter an invite code from another user, you can use invite features again.'**
  String get gratitudeRuleItem5;

  /// No description provided for @gratitudeRuleItem5Sub.
  ///
  /// In en, this message translates to:
  /// **'An invite code from someone you already used before cannot be used again.'**
  String get gratitudeRuleItem5Sub;

  /// No description provided for @gratitudeRuleOutro.
  ///
  /// In en, this message translates to:
  /// **'We believe GratefulDay becomes more meaningful the longer a record continues. The app is run to support that kind of continuity for one another.'**
  String get gratitudeRuleOutro;

  /// No description provided for @profileJournalSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Recent gratitude journals you\'ve shared'**
  String get profileJournalSectionTitle;

  /// No description provided for @profileSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get profileSettingsTitle;

  /// No description provided for @profileSettingsPreferencesTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get profileSettingsPreferencesTitle;

  /// No description provided for @profileSettingsInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get profileSettingsInfoTitle;

  /// No description provided for @profileSettingsAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get profileSettingsAccountTitle;

  /// No description provided for @profileSettingsAppTitle.
  ///
  /// In en, this message translates to:
  /// **'App'**
  String get profileSettingsAppTitle;

  /// No description provided for @profileSettingsAppVersionLabel.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get profileSettingsAppVersionLabel;

  /// No description provided for @accountHealthAppVersionLabel.
  ///
  /// In en, this message translates to:
  /// **'App version'**
  String get accountHealthAppVersionLabel;

  /// No description provided for @accountInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'Account info'**
  String get accountInfoTitle;

  /// No description provided for @accountInfoEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get accountInfoEmailLabel;

  /// No description provided for @accountInfoLockedInviteesLabel.
  ///
  /// In en, this message translates to:
  /// **'Deactivated invitees'**
  String get accountInfoLockedInviteesLabel;

  /// No description provided for @accountInfoGuestValue.
  ///
  /// In en, this message translates to:
  /// **'Guest'**
  String get accountInfoGuestValue;

  /// No description provided for @accountInfoGuestNotice.
  ///
  /// In en, this message translates to:
  /// **'Guest data is stored only on this device. It cannot be recovered if the app is deleted.'**
  String get accountInfoGuestNotice;

  /// No description provided for @guestVerifyEmailButton.
  ///
  /// In en, this message translates to:
  /// **'Verify with email'**
  String get guestVerifyEmailButton;

  /// No description provided for @profileNotificationSettingsButton.
  ///
  /// In en, this message translates to:
  /// **'Gratitude Reminders'**
  String get profileNotificationSettingsButton;

  /// No description provided for @profileEditHeadline.
  ///
  /// In en, this message translates to:
  /// **'Update your profile details.'**
  String get profileEditHeadline;

  /// No description provided for @profileEditDescription.
  ///
  /// In en, this message translates to:
  /// **'Change your profile photo, nickname, introduction, or country, then save your updates.'**
  String get profileEditDescription;

  /// No description provided for @profileEditSaveButton.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get profileEditSaveButton;

  /// No description provided for @profileEditPhotoHint.
  ///
  /// In en, this message translates to:
  /// **'You can change your profile photo any time.'**
  String get profileEditPhotoHint;

  /// No description provided for @profileBioLabel.
  ///
  /// In en, this message translates to:
  /// **'Introduction'**
  String get profileBioLabel;

  /// AI 공개 프로필 화면에서 캐시된 AI 일지 목록으로 이동하는 버튼.
  ///
  /// In en, this message translates to:
  /// **'View journals'**
  String get profileViewAiJournalsButton;

  /// AI 일지 목록 화면 AppBar 제목 — '<nickname>의 일지'.
  ///
  /// In en, this message translates to:
  /// **'{nickname}\'s journals'**
  String aiJournalEntriesTitle(Object nickname);

  /// No description provided for @profileBioHint.
  ///
  /// In en, this message translates to:
  /// **'Write a short introduction about yourself.'**
  String get profileBioHint;

  /// No description provided for @profileBioEmpty.
  ///
  /// In en, this message translates to:
  /// **'No introduction yet.'**
  String get profileBioEmpty;

  /// No description provided for @profileBioTooLong.
  ///
  /// In en, this message translates to:
  /// **'Keep your introduction within 80 characters.'**
  String get profileBioTooLong;

  /// No description provided for @publicProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Public profile'**
  String get publicProfileTitle;

  /// No description provided for @profileUpdatingMessage.
  ///
  /// In en, this message translates to:
  /// **'Updating your profile...'**
  String get profileUpdatingMessage;

  /// No description provided for @profileUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t update your profile. Please try again.'**
  String get profileUpdateFailed;

  /// No description provided for @inviteCodeReadyDescription.
  ///
  /// In en, this message translates to:
  /// **'Your email has been verified. You can now create an invite code to share with family or friends.'**
  String get inviteCodeReadyDescription;

  /// No description provided for @inviteTabTitle.
  ///
  /// In en, this message translates to:
  /// **'Together'**
  String get inviteTabTitle;

  /// No description provided for @inviteTabIntroBadge.
  ///
  /// In en, this message translates to:
  /// **'How this space continues'**
  String get inviteTabIntroBadge;

  /// No description provided for @inviteTabIntroTitle.
  ///
  /// In en, this message translates to:
  /// **'Invite someone good into this space'**
  String get inviteTabIntroTitle;

  /// No description provided for @inviteTabIntroBody.
  ///
  /// In en, this message translates to:
  /// **'GratefulDay is a space shared with good people through invitation. Share your invite code with someone who can respect this space and share gratitude with care.'**
  String get inviteTabIntroBody;

  /// No description provided for @inviteTabRequirementTitle.
  ///
  /// In en, this message translates to:
  /// **'Email verification comes first'**
  String get inviteTabRequirementTitle;

  /// No description provided for @inviteTabRequirementBody.
  ///
  /// In en, this message translates to:
  /// **'You need to complete email verification before you can create and share an invite code.'**
  String get inviteTabRequirementBody;

  /// No description provided for @inviteTabRequirementMotivation.
  ///
  /// In en, this message translates to:
  /// **'An invite is about welcoming someone who can help preserve the tone of this space.'**
  String get inviteTabRequirementMotivation;

  /// No description provided for @inviteTabVerifyButton.
  ///
  /// In en, this message translates to:
  /// **'Verify email'**
  String get inviteTabVerifyButton;

  /// No description provided for @inviteTabCodeSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'A code to pass on to someone who\'ll join you'**
  String get inviteTabCodeSectionTitle;

  /// No description provided for @inviteTabCodeEmptyRuleDaily.
  ///
  /// In en, this message translates to:
  /// **'You can create one invite code per day.'**
  String get inviteTabCodeEmptyRuleDaily;

  /// No description provided for @inviteTabCodeEmptyRuleShare.
  ///
  /// In en, this message translates to:
  /// **'Pass it on to someone you\'d like to share this space with.'**
  String get inviteTabCodeEmptyRuleShare;

  /// No description provided for @inviteTabCodeRuleDirect.
  ///
  /// In en, this message translates to:
  /// **'Please pass the invite code on directly.'**
  String get inviteTabCodeRuleDirect;

  /// No description provided for @inviteTabCodeRuleLeak.
  ///
  /// In en, this message translates to:
  /// **'Anyone can use it, so be careful not to expose it widely.'**
  String get inviteTabCodeRuleLeak;

  /// No description provided for @inviteTabCodeRuleSingleUse.
  ///
  /// In en, this message translates to:
  /// **'Each invite code can be used only once.'**
  String get inviteTabCodeRuleSingleUse;

  /// No description provided for @inviteTabCodeRuleExpiresToday.
  ///
  /// In en, this message translates to:
  /// **'It can be used until midnight tonight.'**
  String get inviteTabCodeRuleExpiresToday;

  /// No description provided for @inviteTabCodeRuleRegenerateTomorrow.
  ///
  /// In en, this message translates to:
  /// **'You can create one invite code each day, once per day.'**
  String get inviteTabCodeRuleRegenerateTomorrow;

  /// No description provided for @inviteTabShareButton.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get inviteTabShareButton;

  /// No description provided for @inviteTabCodeCopied.
  ///
  /// In en, this message translates to:
  /// **'Invite code copied.'**
  String get inviteTabCodeCopied;

  /// No description provided for @inviteTabShareMessage.
  ///
  /// In en, this message translates to:
  /// **'{code}\n\nThis is a GratefulDay invite code.\nLet\'s begin a day of gratitude together.'**
  String inviteTabShareMessage(Object code);

  /// No description provided for @generateInviteCodeButton.
  ///
  /// In en, this message translates to:
  /// **'Create invite code'**
  String get generateInviteCodeButton;

  /// No description provided for @inviteCodeGeneratingMessage.
  ///
  /// In en, this message translates to:
  /// **'Creating your invite code...'**
  String get inviteCodeGeneratingMessage;

  /// No description provided for @inviteCodeEmailVerificationHint.
  ///
  /// In en, this message translates to:
  /// **'Complete email verification to create an invite code and pass it on to someone who will share this space with care.'**
  String get inviteCodeEmailVerificationHint;

  /// No description provided for @inviteBlockedByLockedUsersMessage.
  ///
  /// In en, this message translates to:
  /// **'Invite creation is blocked because 3 or more of your invitees are currently locked.'**
  String get inviteBlockedByLockedUsersMessage;

  /// No description provided for @inviteBlockedByDailyLimitMessage.
  ///
  /// In en, this message translates to:
  /// **'You\'ve already created an invite code today. You can create the next one after midnight.'**
  String get inviteBlockedByDailyLimitMessage;

  /// No description provided for @inviteTabCodeUsableUntilLabel.
  ///
  /// In en, this message translates to:
  /// **'Usable until {time}'**
  String inviteTabCodeUsableUntilLabel(Object time);

  /// No description provided for @inviteTabCodeExpiredLabel.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get inviteTabCodeExpiredLabel;

  /// No description provided for @inviteTabCodeUsedLabel.
  ///
  /// In en, this message translates to:
  /// **'Used'**
  String get inviteTabCodeUsedLabel;

  /// No description provided for @inviteTabCodeUnavailableLabel.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get inviteTabCodeUnavailableLabel;

  /// No description provided for @inviteHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Invite history'**
  String get inviteHistoryTitle;

  /// No description provided for @inviteHistoryEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'No invite history yet.'**
  String get inviteHistoryEmptyMessage;

  /// No description provided for @accountHealthTitle.
  ///
  /// In en, this message translates to:
  /// **'Account health'**
  String get accountHealthTitle;

  /// No description provided for @accountStatusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get accountStatusActive;

  /// No description provided for @accountStatusBlocked.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get accountStatusBlocked;

  /// No description provided for @commonConfirm.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get commonConfirm;

  /// No description provided for @emailLinkRetryLoginMessage.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t confirm your previous sign-in info, so please enter your email again and request a new link.'**
  String get emailLinkRetryLoginMessage;

  /// No description provided for @emailLinkRetryVerificationMessage.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t confirm your previous verification info, so please enter your email again and request a new link.'**
  String get emailLinkRetryVerificationMessage;

  /// No description provided for @emailLinkRetryCurrentAccountMessage.
  ///
  /// In en, this message translates to:
  /// **'The current account is different from the one that started verification. Please enter the email for this account and request a new link.'**
  String get emailLinkRetryCurrentAccountMessage;

  /// No description provided for @emailLinkErrorAlreadyInUseMessage.
  ///
  /// In en, this message translates to:
  /// **'This email is already linked to another account, so it can\'t be verified on the current account. Please try again with a different email.'**
  String get emailLinkErrorAlreadyInUseMessage;

  /// No description provided for @emailLinkErrorMissingProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t find your account'**
  String get emailLinkErrorMissingProfileTitle;

  /// No description provided for @emailLinkErrorMissingProfileMessage.
  ///
  /// In en, this message translates to:
  /// **'Email verification succeeded, but we couldn\'t find a completed user profile for this account. Please check that you\'re using the email from your original sign-up.'**
  String get emailLinkErrorMissingProfileMessage;

  /// No description provided for @emailEntryTitle.
  ///
  /// In en, this message translates to:
  /// **'Email verification'**
  String get emailEntryTitle;

  /// No description provided for @emailEntrySubmitButton.
  ///
  /// In en, this message translates to:
  /// **'Send verification link'**
  String get emailEntrySubmitButton;

  /// No description provided for @emailEntryHeadline.
  ///
  /// In en, this message translates to:
  /// **'Email verification is required.'**
  String get emailEntryHeadline;

  /// No description provided for @emailEntryDescription.
  ///
  /// In en, this message translates to:
  /// **'Enter the email address you want to verify. Once verification is complete, you can create an invite code.'**
  String get emailEntryDescription;

  /// No description provided for @emailLoginEntryTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in with email'**
  String get emailLoginEntryTitle;

  /// No description provided for @emailLoginEntrySubmitButton.
  ///
  /// In en, this message translates to:
  /// **'Send sign-in link'**
  String get emailLoginEntrySubmitButton;

  /// No description provided for @emailLoginEntryHeadline.
  ///
  /// In en, this message translates to:
  /// **'Enter the email for the account you used before.'**
  String get emailLoginEntryHeadline;

  /// No description provided for @emailLoginEntryDescription.
  ///
  /// In en, this message translates to:
  /// **''**
  String get emailLoginEntryDescription;

  /// No description provided for @emailLoginEntryFieldHint.
  ///
  /// In en, this message translates to:
  /// **'Note: Open the sign-in link from the email on this device to complete sign-in.'**
  String get emailLoginEntryFieldHint;

  /// No description provided for @emailEntryFieldLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get emailEntryFieldLabel;

  /// No description provided for @emailEntryLinkHint.
  ///
  /// In en, this message translates to:
  /// **'Note: Open the verification link from the email on this device to complete verification.'**
  String get emailEntryLinkHint;

  /// No description provided for @emailEntryFieldHint.
  ///
  /// In en, this message translates to:
  /// **'name@example.com'**
  String get emailEntryFieldHint;

  /// No description provided for @emailEntryFieldError.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get emailEntryFieldError;

  /// No description provided for @emailEntrySendingMessage.
  ///
  /// In en, this message translates to:
  /// **'Sending your verification link...'**
  String get emailEntrySendingMessage;

  /// No description provided for @emailLinkProcessingLoginMessage.
  ///
  /// In en, this message translates to:
  /// **'Checking your sign-in link...'**
  String get emailLinkProcessingLoginMessage;

  /// No description provided for @emailLinkProcessingVerifyMessage.
  ///
  /// In en, this message translates to:
  /// **'Completing your email verification...'**
  String get emailLinkProcessingVerifyMessage;

  /// No description provided for @emailEntrySentMessage.
  ///
  /// In en, this message translates to:
  /// **'We sent a verification link to {email}. Check your inbox for the link.'**
  String emailEntrySentMessage(Object email);

  /// No description provided for @emailEntryInvalidEmailMessage.
  ///
  /// In en, this message translates to:
  /// **'Check the email address and enter it again.'**
  String get emailEntryInvalidEmailMessage;

  /// No description provided for @emailEntryRetryLaterMessage.
  ///
  /// In en, this message translates to:
  /// **'Please try again in a moment.'**
  String get emailEntryRetryLaterMessage;

  /// No description provided for @profileSignOutButton.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get profileAccountInfoButton;

  /// No description provided for @deleteAccountButton.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteAccountButton;

  /// No description provided for @deleteAccountContinueButton.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get deleteAccountContinueButton;

  /// No description provided for @deleteAccountDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete your account?'**
  String get deleteAccountDialogTitle;

  /// No description provided for @deleteAccountDialogMessage.
  ///
  /// In en, this message translates to:
  /// **'If you request account deletion, you will be signed out immediately, and your account information plus usage data stored on the server will be deleted 14 days after the request date. Journals stored only on this device may not be recoverable afterward.'**
  String get deleteAccountDialogMessage;

  /// No description provided for @deleteAccountDialogMessageWithVisibleEntries.
  ///
  /// In en, this message translates to:
  /// **'If you request account deletion, you will be signed out immediately, and your account information plus usage data stored on the server will be deleted 14 days after the request date. Any journals that are still public will be deleted automatically after their public period ends. Journals stored only on this device may not be recoverable afterward.'**
  String get deleteAccountDialogMessageWithVisibleEntries;

  /// No description provided for @deleteAccountLoadingTitle.
  ///
  /// In en, this message translates to:
  /// **'Deleting your account'**
  String get deleteAccountLoadingTitle;

  /// No description provided for @deleteAccountLoadingMessage.
  ///
  /// In en, this message translates to:
  /// **'Please wait a moment.'**
  String get deleteAccountLoadingMessage;

  /// No description provided for @deleteAccountFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t delete your account. Please try again.'**
  String get deleteAccountFailedMessage;

  /// No description provided for @deleteAccountRequiresRecentLoginMessage.
  ///
  /// In en, this message translates to:
  /// **'For security, sign in again and then try deleting your account.'**
  String get deleteAccountRequiresRecentLoginMessage;

  /// No description provided for @deleteAccountVisibleEntriesTitle.
  ///
  /// In en, this message translates to:
  /// **'You still have public journals'**
  String get deleteAccountVisibleEntriesTitle;

  /// No description provided for @deleteAccountVisibleEntriesContinueMessage.
  ///
  /// In en, this message translates to:
  /// **'You still have journals that are publicly visible. Do you want to continue deleting your account anyway? Those journals will be deleted automatically after their public period ends.'**
  String get deleteAccountVisibleEntriesContinueMessage;

  /// No description provided for @deleteAnonymousWarningTitle.
  ///
  /// In en, this message translates to:
  /// **'Anonymous accounts cannot be recovered'**
  String get deleteAnonymousWarningTitle;

  /// No description provided for @deleteAnonymousWarningMessage.
  ///
  /// In en, this message translates to:
  /// **'If you delete this account now, you won\'t be able to recover this anonymous account. Accounts that completed email verification can be restored within 14 days after a deletion request, but anonymous accounts cannot be recovered. Do you still want to continue?'**
  String get deleteAnonymousWarningMessage;

  /// No description provided for @accountRecoveryTitle.
  ///
  /// In en, this message translates to:
  /// **'You can restore this account'**
  String get accountRecoveryTitle;

  /// No description provided for @accountRecoveryDescription.
  ///
  /// In en, this message translates to:
  /// **'This account is waiting to be deleted. If fewer than 14 days have passed since the deletion request, you can restore it right now. Restoring it will return the account and its public data to an active state.'**
  String get accountRecoveryDescription;

  /// No description provided for @accountRecoveryButton.
  ///
  /// In en, this message translates to:
  /// **'Restore account'**
  String get accountRecoveryButton;

  /// No description provided for @accountRecoveryLoadingTitle.
  ///
  /// In en, this message translates to:
  /// **'Restoring your account'**
  String get accountRecoveryLoadingTitle;

  /// No description provided for @accountRecoveryLoadingMessage.
  ///
  /// In en, this message translates to:
  /// **'Please wait a moment.'**
  String get accountRecoveryLoadingMessage;

  /// No description provided for @accountRecoverySuccessMessage.
  ///
  /// In en, this message translates to:
  /// **'Your account has been restored.'**
  String get accountRecoverySuccessMessage;

  /// No description provided for @accountRecoveryFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t restore your account. Please try again.'**
  String get accountRecoveryFailedMessage;

  /// No description provided for @termsOfServiceButton.
  ///
  /// In en, this message translates to:
  /// **'Terms of Service'**
  String get termsOfServiceButton;

  /// No description provided for @privacyPolicyButton.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicyButton;

  /// No description provided for @legalDocumentLoadFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load this document.'**
  String get legalDocumentLoadFailedMessage;

  /// Subtitle for 1-day extension product.
  String get iapProductSubtitle1Day;

  /// Subtitle for 3-day extension product.
  String get iapProductSubtitle3Days;

  /// Expiring entry screen: app bar title.
  String get expiringEntryScreenTitle;

  /// Expiring entry screen: body message below title.
  String get expiringEntryScreenMessage;

  /// Expiring entry screen: bottom button.
  String get expiringEntryScreenButton;

  /// Local journal card: status label when entry is currently public.
  String get localJournalStatusPublic;

  /// Local journal card: status label when entry is archived on server.
  String get localJournalStatusArchived;

  /// Local journal card: IAP button when entry is public or archived.
  String get localJournalIapExtendButton;

  /// Local journal card: IAP button when entry has no purchase history.
  String get localJournalIapShareButton;

  /// Card overflow menu: view author profile action label.
  String get profileViewLabel;

  /// Card overflow menu: report action label.
  String get reportActionLabel;

  /// Report reason sheet: title.
  String get reportReasonSheetTitle;

  /// Report confirm dialog: title.
  String get reportConfirmTitle;

  /// Report confirm dialog: message.
  String get reportConfirmMessage;

  /// Report confirm dialog: cancel button.
  String get reportConfirmCancel;

  /// Report reason: spam or advertising.
  String get reportReasonSpam;

  /// Report reason: abusive or hateful language.
  String get reportReasonAbuse;

  /// Report reason: sexual or explicit content.
  String get reportReasonSexual;

  /// Report reason: violence or threats.
  String get reportReasonViolence;

  /// Report reason: false information.
  String get reportReasonFalseInfo;

  /// Report reason: other.
  String get reportReasonOther;

  /// Toast shown after a report is submitted.
  String get reportSubmittedMessage;

  /// Toast shown when a report fails.
  String get reportFailedMessage;

  /// Toast shown when the user taps report on their own entry.
  String get reportOwnEntryBlockedMessage;

  /// Dew screen: AppBar title.
  String get dewScreenTitle;

  /// Dew screen: buy button.
  String get dewBuyButton;

  /// Dew screen: guest-only notice below the buy button.
  String get dewBuyGuestNotice;

  /// Dew screen: balance label.
  String get dewBalanceLabel;

  /// Dew screen: count value with unit (e.g. "5개" / "5").
  String dewCountValue(Object count);

  /// Dew screen: usage section heading.
  String get dewUsageHeading;

  /// Dew screen: usage card — extend visibility title.
  String get dewUsageExtendTitle;

  /// Dew screen: usage card — extend visibility body.
  String get dewUsageExtendBody;

  /// Dew screen: usage section footer.
  String get dewUsageFooter;

  /// Dew IAP: progress overlay message (default).
  String get dewIapProgressDefault;

  /// Dew IAP: progress overlay message (payment in progress).
  String get dewIapProgressConfirming;

  /// Dew IAP: progress overlay message (verification in progress).
  String get dewIapProgressVerifying;

  /// Dew IAP: progress overlay message (charging dew).
  String get dewIapProgressCharging;

  /// Dew IAP: progress overlay message (preparing purchase).
  String get dewIapPreparingPurchase;

  /// Dew IAP: snack message when purchase canceled.
  String get dewIapPurchaseCanceled;

  /// Dew IAP: payment failed dialog title.
  String get dewIapPaymentFailedTitle;

  /// Dew IAP: payment failed dialog body.
  String dewIapPaymentFailedMessage(Object errorCode);

  /// Dew IAP: charge success snack message.
  String dewIapChargeSuccess(Object amount, Object balance);

  /// Dew IAP: verification failed dialog title.
  String get dewIapVerificationFailedTitle;

  /// Dew IAP: charge failed dialog title.
  String get dewIapChargeFailedTitle;

  /// Dew IAP: invalid purchase dialog body.
  String dewIapInvalidPurchaseMessage(Object errorCode);

  /// Dew IAP: charge retry dialog body.
  String dewIapChargeRetryMessage(Object errorCode);

  /// Dew IAP bottom sheet: title.
  String get dewIapSheetTitle;

  /// Dew IAP bottom sheet: load failed message.
  String get dewIapSheetLoadFailed;

  /// Dew IAP bottom sheet: empty products message.
  String get dewIapSheetEmpty;

  /// Write screen: delete confirm body.
  String get writeDeleteConfirmBody;

  /// Write screen: delete blocked because already deleted today.
  String get writeDeleteOncePerDay;

  /// Write screen: text color picker — default color label.
  String get writeTextColorDefault;

  /// Write screen: text color picker — white label.
  String get writeTextColorWhite;

  /// Extend public period: title.
  String get extendPublicTitle;

  /// Extend public period: description.
  String get extendPublicDescription;

  /// Extend public period: days-label.
  String get extendPublicDaysLabel;

  /// Extend public period: days count value (e.g. "3일" / "3 days").
  String extendPublicDayCount(Object days);

  /// Extend public period: current dew balance line.
  String extendPublicBalance(Object count);

  /// Extend public period: required dew line.
  String extendPublicRequired(Object count);

  /// Extend public period: success snackbar.
  String extendPublicSuccess(Object days);

  /// Extend public period: failure snackbar.
  String get extendPublicFailed;

  /// Extend public period: loading button label.
  String get extendPublicLoading;

  /// Extend public period: primary button when balance sufficient.
  String extendPublicConfirm(Object days);

  /// Extend public period: primary button when need to buy first.
  String extendPublicBuyAndConfirm(Object days);

  /// App Check error screen: title.
  String get appCheckErrorTitle;

  /// App Check error screen: body message.
  String get appCheckErrorMessage;

  /// App Check error screen: retry button label (idle state).
  String get appCheckRetryLabel;

  /// App Check error screen: retry button label (currently retrying).
  String get appCheckRetryingLabel;

  /// App Check error screen: countdown caption shown until retry is available.
  String appCheckRetryCountdown(Object seconds);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ko'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ko':
      return AppLocalizationsKo();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
