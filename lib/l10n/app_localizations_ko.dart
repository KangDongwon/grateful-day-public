// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get appTitle => '하루감사';

  @override
  String get loginSubtitle => '하루 한 편의 감사일지';

  @override
  String get loginSubheadline => '매일, 함께, 좋은 사람들과';

  @override
  String get retryButton => '다시 시도';

  @override
  String get startButton => '시작하기';

  @override
  String get startFailed => '시작하지 못했어요. 잠시 후 다시 시도해주세요.';

  @override
  String get initErrorDeviceTimeMismatchTitle => '기기 날짜와 시간이 맞지 않아요';

  @override
  String get initErrorGenericTitle => '앱을 준비하는 중 문제가 생겼어요';

  @override
  String get initErrorDeviceTimeMismatchMessage =>
      '기기의 날짜 또는 시간이 실제 시간과 달라 감사를 확인할 수 없어요. 기기 설정에서 날짜와 시간을 확인한 뒤 다시 시도해 주세요.';

  @override
  String get initErrorGenericMessage =>
      '로그아웃된 것은 아니에요. 계정 상태를 확인하는 중 잠시 문제가 생겼어요. 다시 시도하면 이어서 들어갈 수 있어요.';

  @override
  String get initErrorRetrying => '다시 시도 중...';

  @override
  String get startIntroPhaseOneTitle => '오늘을 돌아보는 중';

  @override
  String get startIntroPhaseTwoTitle => '감사를 나누는 중';

  @override
  String get startIntroPhaseThreeTitle => '함께할 공간을 준비하는 중';

  @override
  String get startIntroPhaseFourTitle => '이제 시작할 준비가 됐어요';

  @override
  String get startIntroMessageOne => '하루 한 편의 감사일지를 남기며, 오늘의 마음을 돌아볼 수 있어요.';

  @override
  String get startIntroMessageTwo => '오늘의 감사를 함께 나누고, 시간이 지나면 다시 펼쳐볼 수 있어요.';

  @override
  String get startIntroMessageThree => '초대를 통해 모인 사람들과 믿을 수 있는 공간에서 함께 나눠요.';

  @override
  String startIntroProgressLabel(Object seconds) {
    return '다음 단계까지 $seconds초';
  }

  @override
  String get startIntroWaitingTitle => '연결하는 중';

  @override
  String get startIntroWaitingCaption => '네트워크 상태에 따라 조금 더 걸릴 수 있어요.';

  @override
  String get startIntroErrorTitle => '시작하지 못했어요';

  @override
  String get startIntroErrorCaption => '네트워크 상태를 확인한 뒤 다시 시도해주세요.';

  @override
  String get startIntroBackButton => '이전으로';

  @override
  String get loginWithVerifiedEmailButton => '이미 가입한 계정이 있어요';

  @override
  String get onboardingStartTitle => '시작';

  @override
  String get onboardingInviteTitle => '초대코드';

  @override
  String get onboardingProfileTitle => '프로필 설정';

  @override
  String get onboardingStepOneOfThree => '1/3';

  @override
  String get onboardingStepTwoOfThree => '2/3';

  @override
  String get onboardingStepThreeOfThree => '3/3';

  @override
  String get tabHome => '나눔';

  @override
  String get tabWrite => '작성';

  @override
  String get tabInvite => '초대';

  @override
  String get tabProfile => '프로필';

  @override
  String get homeWriteGuideMessage => '작성 탭에서 하루감사를 시작해 보세요.';

  @override
  String get homeShareGuideMessage => '이제 감사나눔에서 함께 나눠보세요.';

  @override
  String get splashTagline => '하루 한 편의 감사일지를 함께 나누는 초대 기반 커뮤니티';

  @override
  String get inviteEntryIntro =>
      '하루감사는 초대를 통해 모인 사람들과 서로를 존중하며 하루의 감사를 나누는 공간이에요.';

  @override
  String get inviteEntryTitle => '초대코드를 입력해주세요';

  @override
  String get inviteEntryInfoTitle => '초대코드는 무엇인가요?';

  @override
  String get inviteEntryInfoBody =>
      '기존 사용자가 초대할 때 전달하는 가입 코드예요. 코드를 입력하면 다음 단계로 넘어갈 수 있어요.';

  @override
  String get inviteEntryHowTitle => '어떻게 받을 수 있나요?';

  @override
  String get inviteEntryHowBody =>
      '하루감사를 소개해준 사람이나 이미 사용 중인 사람에게 초대코드를 받아 입력해주세요.';

  @override
  String get inviteEntryRequestTitle => '초대코드가 없다면';

  @override
  String get inviteEntryRequestBody => '간단한 소개와 이메일을 남겨주시면 초대코드를 보내드릴 수 있어요.';

  @override
  String get inviteEntryRequestButton => '초대코드 요청하기';

  @override
  String get inviteEntryContinueButton => '다음으로';

  @override
  String get inviteCodeHint => '초대코드를 입력해주세요';

  @override
  String get inviteCodeCheckingMessage => '초대코드를 확인하는 중이에요.';

  @override
  String get inviteCodeErrorInvalid => '유효하지 않은 초대코드예요.';

  @override
  String get inviteCodeErrorUsed => '이미 사용된 초대코드예요.';

  @override
  String get inviteCodeErrorExpired => '만료된 초대코드예요.';

  @override
  String get inviteCodeErrorUnavailable => '사용할 수 없는 초대코드예요.';

  @override
  String get inviteCodeErrorNetwork => '서버에 연결하지 못했어요. 네트워크 상태를 확인한 뒤 다시 시도해주세요.';

  @override
  String get inviteRequestTitle => '초대코드 요청하기';

  @override
  String get inviteRequestDescription => '간단한 소개와 하루감사를 사용해보고 싶은 이유를 남겨주세요.';

  @override
  String get inviteRequestIntroductionLabel => '자기소개';

  @override
  String get inviteRequestIntroductionHint => '어떤 분인지 간단히 소개해주세요.';

  @override
  String get inviteRequestReasonLabel => '신청 사유';

  @override
  String get inviteRequestReasonHint => '왜 하루감사를 사용해보고 싶은지 적어주세요.';

  @override
  String get inviteRequestSubmitButton => '초대 요청 보내기';

  @override
  String get inviteRequestSuccessMessage =>
      '초대 요청을 남겼어요. 확인 후 이메일로 안내드릴 수 있어요.';

  @override
  String get inviteRequestFailureMessage => '초대 요청을 저장하지 못했어요. 잠시 후 다시 시도해주세요.';

  @override
  String get inviteRequestAlreadySubmittedMessage => '이미 요청을 보냈어요. 검토를 기다려주세요.';

  @override
  String get profileSetupGuide =>
      '하루감사는 익명 공간이지만, 서로를 구별하고 존중할 수 있도록 가벼운 프로필을 사용해요.';

  @override
  String get profilePreviewLabel => '프로필 카드 미리보기';

  @override
  String get profileImageCameraOption => '카메라';

  @override
  String get profileImageGalleryOption => '갤러리';

  @override
  String get profileImageCancel => '취소';

  @override
  String get profileImageEditTitle => '이미지 편집';

  @override
  String get profileImagePickFailed => '이미지를 처리하지 못했어요. 다른 사진으로 다시 시도해주세요.';

  @override
  String get profileSetupStartButton => '하루감사 시작하기';

  @override
  String get homeTitle => '감사 나눔';

  @override
  String get homeEmptyTitle => '아직 나눔 중인 감사일지가 없어요.';

  @override
  String get homeEmptyMessage => '오늘의 감사일지를 작성하고, 감사를 함께 나눠보세요.';

  @override
  String get homeEmptyHintOne =>
      '감사일지는 특별한 하루만을 위한 기록이 아니에요. 오늘 나를 조금 편안하게 해준 순간, 누군가의 말 한마디, 오래 남는 풍경, 무사히 지나간 하루처럼 아주 사소한 것에서도 충분히 시작할 수 있어요. 무엇을 써야 할지 막막하다면 오늘 잠깐 멈춰 서서 마음이 고요해졌던 장면을 떠올려보세요. 맛있었던 한 끼, 햇살이 좋았던 길, 반갑게 인사를 건넨 사람, 별일 없이 지나간 하루도 모두 감사가 될 수 있어요. 거창한 기쁨이 아니어도 괜찮고, 문장이 길지 않아도 괜찮아요. 오늘의 마음을 있는 그대로 남기는 것만으로도 이곳에 함께 나눌 감사가 됩니다.';

  @override
  String get homeEmptyHintTwo =>
      '감사일지는 특별한 하루만을 위한 기록이 아니에요. 오늘 나를 조금 편안하게 해준 순간, 누군가의 말 한마디, 오래 남는 풍경, 무사히 지나간 하루처럼 아주 사소한 것에서도 충분히 시작할 수 있어요. 무엇을 써야 할지 막막하다면 오늘 잠깐 멈춰 서서 마음이 고요해졌던 장면을 떠올려보세요. 맛있었던 한 끼, 햇살이 좋았던 길, 반갑게 인사를 건넨 사람, 별일 없이 지나간 하루도 모두 감사가 될 수 있어요. 거창한 기쁨이 아니어도 괜찮고, 문장이 길지 않아도 괜찮아요. 오늘의 마음을 있는 그대로 남기는 것만으로도 이곳에 함께 나눌 감사가 됩니다.';

  @override
  String get homeEmptyHintThree =>
      '감사일지는 특별한 하루만을 위한 기록이 아니에요. 오늘 나를 조금 편안하게 해준 순간, 누군가의 말 한마디, 오래 남는 풍경, 무사히 지나간 하루처럼 아주 사소한 것에서도 충분히 시작할 수 있어요. 무엇을 써야 할지 막막하다면 오늘 잠깐 멈춰 서서 마음이 고요해졌던 장면을 떠올려보세요. 맛있었던 한 끼, 햇살이 좋았던 길, 반갑게 인사를 건넨 사람, 별일 없이 지나간 하루도 모두 감사가 될 수 있어요. 거창한 기쁨이 아니어도 괜찮고, 문장이 길지 않아도 괜찮아요. 오늘의 마음을 있는 그대로 남기는 것만으로도 이곳에 함께 나눌 감사가 됩니다.';

  @override
  String get homeEmptyHintFour =>
      '감사일지는 특별한 하루만을 위한 기록이 아니에요. 오늘 나를 조금 편안하게 해준 순간, 누군가의 말 한마디, 오래 남는 풍경, 무사히 지나간 하루처럼 아주 사소한 것에서도 충분히 시작할 수 있어요. 무엇을 써야 할지 막막하다면 오늘 잠깐 멈춰 서서 마음이 고요해졌던 장면을 떠올려보세요. 맛있었던 한 끼, 햇살이 좋았던 길, 반갑게 인사를 건넨 사람, 별일 없이 지나간 하루도 모두 감사가 될 수 있어요. 거창한 기쁨이 아니어도 괜찮고, 문장이 길지 않아도 괜찮아요. 오늘의 마음을 있는 그대로 남기는 것만으로도 이곳에 함께 나눌 감사가 됩니다.';

  @override
  String get homeGuideCardOneTitle => '감사는 사소한 순간에서도 시작돼요.';

  @override
  String get homeGuideCardOneMessage => '특별한 하루가 아니어도 충분해요.';

  @override
  String get homeGuideCardOneBody =>
      '감사일지는 거창한 하루만을 위한 기록이 아니에요. 무사히 지나간 하루, 따뜻했던 한 끼, 오래 남은 풍경처럼 사소한 순간도 충분히 감사가 될 수 있어요.';

  @override
  String get homeGuideCardTwoTitle => '무엇을 써야 할지 막막해도 괜찮아요.';

  @override
  String get homeGuideCardTwoMessage => '오늘 마음이 조금 편안해졌던 순간을 떠올려보세요.';

  @override
  String get homeGuideCardTwoBody =>
      '사람, 일상, 음식, 자연처럼 작은 것에서도 감사는 시작될 수 있어요. 짧게 남겨도 괜찮고, 또렷하지 않은 마음이어도 천천히 적어보면 충분해요.';

  @override
  String get homeGuideCardThreeTitle => '감사는 나눌수록 더 또렷해지기도 해요.';

  @override
  String get homeGuideCardThreeMessage => '혼자가 아니라는 마음도 함께 남아요.';

  @override
  String get homeGuideCardThreeBody =>
      '감사를 글로 남기면 지나간 하루가 조금 더 또렷해지고, 함께 나누면 혼자가 아니라는 마음도 생겨나요. 감사나눔은 그런 순간들이 조용히 이어지는 공간이에요.';

  @override
  String get homeGuideCardFourTitle => '잘 쓴 글보다 진심이 더 중요해요.';

  @override
  String get homeGuideCardFourMessage => '짧아도, 서툴러도 괜찮아요.';

  @override
  String get homeGuideCardFourBody =>
      '그날의 마음이 담겨 있다면 그것만으로도 충분한 감사일지가 될 수 있어요. 누군가의 하루를 읽고 마음을 남기는 일도, 또 다른 감사의 시작이 될 수 있어요.';

  @override
  String homePresenceCompanion(Object nickname) {
    return '🟢 $nickname님과 감사를 나누고 있어요';
  }

  @override
  String get homePresenceCompanionFallback => '🟢 누군가와 감사를 나누고 있어요';

  @override
  String homePresenceGroup(Object nickname) {
    return '🟢 $nickname님 외 여러 사람과 함께 감사를 나누고 있어요';
  }

  @override
  String get homePresenceGroupFallback => '🟢 여러 사람과 함께 감사를 나누고 있어요';

  @override
  String homePresenceSolo(Object nickname) {
    return '🟢 지금은 $nickname님만 이 공간에 머물고 있어요';
  }

  @override
  String get homePresenceFallbackNickname => '누군가';

  @override
  String get homeEmpathyHint => '이 글에 마음을 남긴 사람들이 있어요';

  @override
  String get homeReactionMindMarquee =>
      '일지에 대한 마음을 남겨보세요. 고마운 마음이 전달될 수도, 공감이 될 수도, 응원이 될 수도, 함께 기뻐할 수도, 또는 위로가 될 수도 있어요.';

  @override
  String get homeReactionFailed => '공감을 남기지 못했어요. 다시 시도해주세요.';

  @override
  String get homeLoadFailed => '공개 피드를 불러오지 못했어요. 다시 시도해주세요.';

  @override
  String get writeTitle => '오늘의 감사';

  @override
  String get writeComposerHeadline => '오늘의 감사로 하루를 마무리해보세요';

  @override
  String get writeCompletedHeadline => '오늘의 감사를 남겼어요';

  @override
  String get writeCompletedBadge => '오늘 작성 완료';

  @override
  String get writePlaceholder =>
      '오늘 감사한 일을 적어보세요.\n아주 작고 사소한 순간이어도 괜찮아요.\n짧은 한 문장만으로도 충분해요.\n\n\"오늘 하루도 감사합니다.\"';

  @override
  String get writeVisibilitySharingTitle => '오늘의 감사 나눔 안내';

  @override
  String get writeVisibilityIntro =>
      '하루의 감사를 함께 나누기 위해\n작성한 일지는 기본 1일 동안 공개돼요.';

  @override
  String get writeDefaultVisibilitySubtitle => '다음날 자정까지 공개됩니다.';

  @override
  String writeVisibilityUntilSubtitle(Object dateTime) {
    return '$dateTime까지 공개됩니다.';
  }

  @override
  String get writeServerDeleteInfo => '서버에 저장된 일지는 공개가 끝나면 삭제돼요.';

  @override
  String get writeLocalSaveInfo => '내 기기에는 계속 저장돼요.';

  @override
  String get writeSubmitButton => '작성 완료';

  @override
  String get writeAlreadySubmittedToday => '오늘의 감사일지는 이미 남겼어요.';

  @override
  String get writePrimaryButton => '오늘의 감사 남기기';

  @override
  String get writeUpdateButton => '수정하기';

  @override
  String get writeSubmittingMessage => '오늘의 감사일지를 저장하는 중이에요.';

  @override
  String get writeUpdatingMessage => '다시 작성한 내용을 저장하는 중이에요.';

  @override
  String get writeSubmitFailed => '오늘의 감사일지를 저장하지 못했어요. 다시 시도해주세요.';

  @override
  String get writeUpdateFailed => '다시 작성한 내용을 저장하지 못했어요. 다시 시도해주세요.';

  @override
  String get writeDeleteButton => '삭제하기';

  @override
  String get writeDeleteAndRewriteButton => '다시 작성하기';

  @override
  String get writeRewriteGuide =>
      '그날의 감사를 그대로 남기기 위해 일지는 수정되지 않아요. 내용을 바꾸고 싶다면 하루에 한 번, 다시 작성할 수 있어요.';

  @override
  String writeMinCharsHint(int min) => '최소 $min자 이상 작성해주세요';

  @override
  String get writeRewriteUnavailableGuide =>
      '오늘은 이미 다시 작성했어요. 다시 작성은 하루에 한 번만 가능해요.';

  @override
  String get writeDeleteUnavailableGuide =>
      '오늘은 이미 일지를 삭제했어요. 삭제는 하루에 한 번만 가능해요.';

  @override
  String get writeDeleteConfirmTitle => '정말 삭제할까요?';

  @override
  String get writeDeleteCancelButton => '취소하기';

  @override
  String get writeDeletingMessage => '오늘 작성한 일지를 삭제하는 중이에요.';

  @override
  String get writeDeleteFailed => '오늘 작성한 일지를 삭제하지 못했어요. 다시 시도해주세요.';

  @override
  String get writeTodayEntryLoadFailed => '오늘 작성한 일지를 불러오지 못했어요. 다시 시도해주세요.';

  @override
  String get purchaseTitle => '공개 기간 연장';

  @override
  String get purchaseDescription =>
      '작성은 기본 1일 공개로 진행되고, 인앱구매로 더 길게 공개하는 흐름을 별도 카드로 보여줍니다.';

  @override
  String get purchaseSevenDays => '7일';

  @override
  String get purchaseThirtyDays => '30일';

  @override
  String get restoreButton => '복원';

  @override
  String get purchaseButton => '구매';

  @override
  String get alertsTitle => '알림';

  @override
  String get alertsSubtitle => '잠들기 전 오늘의 감사일지를 남길 수 있도록 매일 같은 시간에 알려드려요.';

  @override
  String get alertsReminderSystemOffTitle => '기기 알림이 꺼져 있어요.';

  @override
  String get alertsReminderSystemOffDescription =>
      '앱 설정에서 알림을 켜야 감사일지 리마인더를 받을 수 있어요.';

  @override
  String get alertsOpenSettingsButton => '앱 설정 열기';

  @override
  String get alertsPermissionDialogTitle => '기기 알림을 먼저 켜주세요';

  @override
  String get alertsPermissionDialogDescription =>
      '이 설정을 켜려면 기기 알림 권한이 필요해요. 앱 설정으로 이동해서 알림을 다시 켜주세요.';

  @override
  String get alertsPermissionDialogCancel => '나중에';

  @override
  String get alertsServerPushTitle => '서버 푸시 알림';

  @override
  String get alertsServerPushEnabledDescription =>
      '새로운 공지나 필요한 안내가 있을 때 서버 푸시로 받아볼 수 있어요.';

  @override
  String get alertsServerPushDisabledDescription => '앱 안에서 서버 푸시 알림이 꺼져 있어요.';

  @override
  String get alertsDailyReminderTitle => '감사일지 리마인더';

  @override
  String get alertsDailyReminderEnabledDescription =>
      '선택한 시간에 오늘의 감사일지를 쓰도록 기기 알림으로 알려드려요.';

  @override
  String get alertsDailyReminderDisabledDescription =>
      '앱 안에서 감사일지 리마인더가 꺼져 있어요.';

  @override
  String get alertsReminderSystemOffInlineDescription =>
      '기기 알림이 꺼져 있어서 현재는 알림을 보낼 수 없어요.';

  @override
  String get alertsReminderTimeTitle => '알림 시간';

  @override
  String get alertsReminderTimeDescription => '기기 시간 기준으로 매일 반복돼요.';

  @override
  String get alertsReminderTimeDisabledDescription =>
      '기기 알람을 켜면 원하는 시간으로 바꿀 수 있어요.';

  @override
  String get alertsReminderPreviewTitle => '미리보기';

  @override
  String alertsReminderPreviewDescription(Object time) {
    return '매일 $time에 아래 문구로 알림이 울려요.';
  }

  @override
  String get alertsReminderPreviewMessage => '오늘의 감사일지를 남길 시간이에요.';

  @override
  String get alertsReminderNotificationTitle => '하루감사';

  @override
  String get alertsReminderNotificationBody => '오늘의 감사일지를 남길 시간이에요.';

  @override
  String get alertsReminderPreviewDisabledCaption =>
      '기기 알림 또는 앱 내 설정이 꺼져 있으면 실제로 울리지 않아요.';

  @override
  String get profileTitle => '프로필';

  @override
  String get localJournalExpandCalendarTooltip => '달력 펼치기';

  @override
  String get localJournalCollapseCalendarTooltip => '달력 접기';

  @override
  String get localJournalPreviousMonthButton => '이전달';

  @override
  String get localJournalNextMonthButton => '다음달';

  @override
  String get viewAllButton => '전체보기';

  @override
  String get localJournalEmptyMessage => '아직 저장된 일지가 없어요.';

  @override
  String get localJournalCommentAuthorAnonymous => '익명 사용자';

  @override
  String get blockedFlowTitle => '계정이 비활성화되었어요';

  @override
  String get blockedFlowDescription =>
      '감사나무가 메마름 0단계에서 한 번 더 내려가 계정이 비활성화되었어요. 새로운 사람에게서 받은 초대코드를 입력하면 다시 활성화할 수 있습니다.';

  @override
  String get blockedFlowButton => '초대코드 입력하기';

  @override
  String get reactivationInviteAppBarTitle => '계정 재활성화';

  @override
  String get reactivationInviteTitle => '계정을 다시 활성화해주세요';

  @override
  String get reactivationInviteDescription =>
      '새로운 초대자의 코드를 입력하면 계정이 다시 활성화되고 감사나무가 새싹 4단계로 다시 시작돼요.';

  @override
  String get inviteCodeRestoreLockedUsersAppBarTitle => '초대 기능 복원';

  @override
  String get inviteCodeRestoreLockedUsersTitle => '초대 기능을 다시 복원해주세요';

  @override
  String get inviteCodeRestoreLockedUsersDescription =>
      '새로운 사람에게서 받은 초대코드를 입력하면 비활성화된 초대 기능을 다시 사용할 수 있어요.';

  @override
  String get inviteCodeRestoreLockedUsersHint =>
      '이전에 사용했던 초대자의 코드는 다시 사용할 수 없어요.';

  @override
  String get reactivationInviteCodeErrorAlreadyUsedInviter =>
      '이전에 한 번이라도 사용한 초대자의 코드는 사용할 수 없어요.';

  @override
  String get inviteCodeLabel => '초대코드';

  @override
  String get confirmButton => '확인';

  @override
  String get nicknameLabel => '닉네임';

  @override
  String get countryLabel => '국가';

  @override
  String get nicknameHint => '편하게 불리고 싶은 이름을 남겨주세요.';

  @override
  String get nicknameTooShort => '닉네임은 2자 이상 입력해주세요.';

  @override
  String get nicknameTooLong => '닉네임은 12자 이하로 입력해주세요.';

  @override
  String get nicknameInvalidCharacters => '닉네임에는 줄바꿈을 넣을 수 없어요.';

  @override
  String get countryHint => '국가를 선택해주세요';

  @override
  String get countryHelperText => '어느 나라에서 함께하고 있는지 알 수 있도록 국가를 선택해주세요.';

  @override
  String get countryPickerTitle => '국가 선택';

  @override
  String get countrySearchHint => '국가를 검색해주세요';

  @override
  String get profileFieldRequired => '이 항목은 꼭 입력해야 해요.';

  @override
  String get profileSaveFailed => '가입 정보를 저장하지 못했어요. 다시 시도해주세요.';

  @override
  String get profileImageUploadArea => '프로필 이미지 선택';

  @override
  String get profileSavingMessage => '프로필을 저장하는 중이에요.';

  @override
  String get profileLoadFailed => '프로필 정보를 불러오지 못했어요.';

  @override
  String get profileEmptyMessage => '아직 저장된 프로필이 없어요.';

  @override
  String get profileBlockedMessage =>
      '차단된 계정이에요. 새로운 초대코드를 입력해서 다시 활성화할 수 있어요.';

  @override
  String get profileEditTitle => '프로필 편집';

  @override
  String get profileEditShortButton => '수정';

  @override
  String get profileJourneyTitle => '함께한 시간';

  @override
  String profileJourneyDayCount(Object days) {
    return '$days일';
  }

  @override
  String profileJourneyTogetherSinceMessage(Object date) {
    return '$date부터 함께 감사를 나누고 있어요.';
  }

  @override
  String get profileJourneyRulesButton => '감사나무란?';

  @override
  String get profileGratitudeTreeTitle => '감사나무';

  @override
  String profileGratitudeTreeLevel(Object status, Object level) {
    return '$status $level단계';
  }

  @override
  String get profileGratitudeTreeWithered => '메마름';

  @override
  String get profileGratitudeTreeSprout => '새싹';

  @override
  String get profileGratitudeTreeYoung => '어린 나무';

  @override
  String get profileGratitudeTreeLush => '푸른 나무';

  @override
  String get profileGratitudeTreeWarning =>
      '메마름 단계에 들어왔어요. 감사일지를 더 나누어 감사나무를 회복해보세요.';

  @override
  String get profileGratitudeTreeCriticalWarning =>
      '감사나무가 메마름 0단계에 있어요. 한 번 더 내려가면 계정이 비활성화돼요.';

  @override
  String get profileJourneyTreeMessage => '감사를 나누어 감사나무를 키워보세요.';

  @override
  String get gratitudeRulesTitle => '이용 방법';

  @override
  String get gratitudeRuleIntro =>
      '하루감사는 혼자 기록을 남기기보다는, 서로를 초대하고 함께 기록을 이어가는 구조를 지향해요. 아래 방법은 꾸준한 기록과 건강한 초대 문화를 위해 운영됩니다.';

  @override
  String get gratitudeRuleItem1Title => '감사나무';

  @override
  String get gratitudeRuleItem1 =>
      '모든 계정은 새싹 4단계에서 시작해요. 감사일지를 작성하면 1단계 올라가고, 하루 동안 작성하지 않으면 1단계 내려갑니다.';

  @override
  String get gratitudeRuleItem2Title => '메마름 단계';

  @override
  String get gratitudeRuleItem2 =>
      '감사나무가 메마름 0단계에 도달한 뒤 한 번 더 내려가면 계정이 비활성화됩니다. 비활성화된 계정은 감사일지 작성, 감사 나눔, 초대 기능 등 주요 기능을 이용할 수 없어요.';

  @override
  String get gratitudeRuleItem3Title => '다시 시작하기';

  @override
  String get gratitudeRuleItem3 =>
      '비활성화된 계정을 다시 활성화하려면 새로운 사람에게서 초대코드를 받아 입력해야 해요. 다시 시작하면 감사나무는 새싹 4단계로 돌아갑니다.';

  @override
  String get gratitudeRuleItem3Sub =>
      '이전에 초대해 주었던 사람으로부터 받은 초대코드로는 다시 활성화할 수 없어요.';

  @override
  String get gratitudeRuleItem4Title => '초대 기능';

  @override
  String get gratitudeRuleItem4 =>
      '초대코드는 자유롭게 공유할 수 있지만, 책임도 함께 따라와요. 내 초대코드로 가입한 사람 중 3명 이상이 비활성화되면 내 초대 기능도 함께 비활성화됩니다.';

  @override
  String get gratitudeRuleItem5Title => '초대 기능 복구';

  @override
  String get gratitudeRuleItem5 =>
      '비활성화된 초대 기능도 같은 방식으로 다시 활성화할 수 있어요. 새로운 사람에게서 초대코드를 받아 입력하면 초대 기능을 다시 사용할 수 있습니다.';

  @override
  String get gratitudeRuleItem5Sub =>
      '이전에 초대해 주었던 사람으로부터 받은 초대코드로는 다시 활성화할 수 없어요.';

  @override
  String get gratitudeRuleOutro =>
      '하루감사는 기록이 오래 이어질수록 더 의미 있다고 믿어요. 서로의 지속을 응원하는 방향으로 운영됩니다.';

  @override
  String get profileJournalSectionTitle => '최근에 나눈 감사일지';

  @override
  String get profileSettingsTitle => '설정';

  @override
  String get profileSettingsPreferencesTitle => '알림';

  @override
  String get profileSettingsInfoTitle => '안내';

  @override
  String get profileSettingsAccountTitle => '계정';

  @override
  String get profileSettingsAppTitle => '앱';

  @override
  String get profileSettingsAppVersionLabel => '버전';

  @override
  String get accountHealthAppVersionLabel => '앱 버전';

  @override
  String get accountInfoTitle => '계정 정보';

  @override
  String get accountInfoEmailLabel => '이메일';

  @override
  String get accountInfoLockedInviteesLabel => '비활성화된 초대 계정';

  @override
  String get accountInfoGuestValue => 'Guest';

  @override
  String get accountInfoGuestNotice =>
      '게스트 계정은 이 기기에만 저장돼요. 앱을 삭제하면 되돌릴 수 없어요. '
      '이메일 인증을 통해 계정을 안전하게 보관하세요.';

  @override
  String get guestVerifyEmailButton => '이메일 인증하기';

  @override
  String get profileNotificationSettingsButton => '감사 리마인드';

  @override
  String get profileEditHeadline => '프로필 정보를 수정할 수 있어요.';

  @override
  String get profileEditDescription => '프로필 사진, 닉네임, 자기소개, 국가를 바꾸고 저장해보세요.';

  @override
  String get profileEditSaveButton => '저장';

  @override
  String get profileEditPhotoHint => '프로필 사진은 언제든 다시 바꿀 수 있어요.';

  @override
  String get profileBioLabel => '자기소개';

  @override
  String get profileViewAiJournalsButton => '일지 보기';

  @override
  String aiJournalEntriesTitle(Object nickname) => '$nickname의 일지';

  @override
  String get profileBioHint => '나를 소개해보세요.';

  @override
  String get profileBioEmpty => '아직 자기소개가 없어요.';

  @override
  String get profileBioTooLong => '자기소개는 80자 이하로 입력해주세요.';

  @override
  String get publicProfileTitle => '공개 프로필';

  @override
  String get profileUpdatingMessage => '프로필을 업데이트하는 중이에요.';

  @override
  String get profileUpdateFailed => '프로필을 업데이트하지 못했어요. 다시 시도해주세요.';

  @override
  String get inviteCodeReadyDescription =>
      '이메일 인증이 완료되었어요. 초대코드를 만들어 가족이나 친구에게 공유해보세요.';

  @override
  String get inviteTabTitle => '함께하기';

  @override
  String get inviteTabIntroBadge => '좋은 사람과 함께하는 방식';

  @override
  String get inviteTabIntroTitle => '좋은 사람과 이 공간을 이어가요';

  @override
  String get inviteTabIntroBody =>
      '하루감사는 초대를 통해 좋은 사람들과 함께하는 공간이에요. 서로를 존중하며 감사일지를 나눌 수 있는 사람에게 초대코드를 건네보세요.';

  @override
  String get inviteTabRequirementTitle => '이메일 인증이 먼저 필요해요';

  @override
  String get inviteTabRequirementBody => '초대코드를 만들고 공유하려면 먼저 이메일 인증을 완료해야 해요.';

  @override
  String get inviteTabRequirementMotivation =>
      '초대는 이 공간의 분위기를 함께 지켜갈 사람을 맞이하는 일이에요.';

  @override
  String get inviteTabVerifyButton => '이메일 인증하기';

  @override
  String get inviteTabCodeSectionTitle => '함께할 사람에게 건네는 코드';

  @override
  String get inviteTabCodeEmptyRuleDaily => '하루에 한 번만 생성할 수 있어요.';

  @override
  String get inviteTabCodeEmptyRuleShare => '함께하고 싶은 사람에게 코드를 건네 이곳으로 초대해보세요.';

  @override
  String get inviteTabCodeRuleDirect => '초대코드는 직접 전달해 주세요.';

  @override
  String get inviteTabCodeRuleLeak => '누구나 사용할 수 있으니 유출에 주의해 주세요.';

  @override
  String get inviteTabCodeRuleSingleUse => '초대코드는 한 번만 사용할 수 있어요.';

  @override
  String get inviteTabCodeRuleExpiresToday => '오늘 자정까지 사용 가능해요.';

  @override
  String get inviteTabCodeRuleRegenerateTomorrow =>
      '초대코드는 하루 한 번, 매일 다시 생성 가능해요.';

  @override
  String get inviteTabShareButton => '공유';

  @override
  String get inviteTabCodeCopied => '초대코드를 복사했어요.';

  @override
  String inviteTabShareMessage(Object code) {
    return '$code\n\n하루감사 초대코드예요.\n함께 감사하는 하루를 시작해요.';
  }

  @override
  String get generateInviteCodeButton => '초대 코드 생성하기';

  @override
  String get inviteCodeGeneratingMessage => '초대코드를 생성하는 중이에요.';

  @override
  String get inviteCodeEmailVerificationHint =>
      '이메일 인증을 완료하면 초대코드를 만들어 이 공간을 함께할 사람에게 건넬 수 있어요.';

  @override
  String get inviteBlockedByLockedUsersMessage =>
      '내가 초대한 사용자 중 잠금 계정이 3명 이상이라 초대코드를 생성할 수 없어요.';

  @override
  String get inviteBlockedByDailyLimitMessage =>
      '오늘은 이미 초대코드를 생성했어요. 자정 이후에 다시 만들 수 있어요.';

  @override
  String inviteTabCodeUsableUntilLabel(Object time) {
    return '$time까지 사용 가능';
  }

  @override
  String get inviteTabCodeExpiredLabel => '만료됨';

  @override
  String get inviteTabCodeUsedLabel => '사용됨';

  @override
  String get inviteTabCodeUnavailableLabel => '사용 불가';

  @override
  String get inviteHistoryTitle => '초대 이력';

  @override
  String get inviteHistoryEmptyMessage => '아직 초대 이력이 없어요.';

  @override
  String get accountHealthTitle => '계정 상태';

  @override
  String get accountStatusActive => '활성';

  @override
  String get accountStatusBlocked => '잠금';

  @override
  String get commonConfirm => '확인';

  @override
  String get emailLinkRetryLoginMessage =>
      '이전 로그인 정보를 확인할 수 없어 이메일 주소를 다시 입력하고 링크를 다시 받아야 해요.';

  @override
  String get emailLinkRetryVerificationMessage =>
      '이전 인증 정보를 확인할 수 없어 이메일 주소를 다시 입력하고 링크를 다시 받아야 해요.';

  @override
  String get emailLinkRetryCurrentAccountMessage =>
      '현재 계정이 인증을 시작했던 계정과 달라요. 지금 계정에서 사용할 이메일 주소를 다시 입력하고 링크를 다시 받아주세요.';

  @override
  String get emailLinkErrorAlreadyInUseMessage =>
      '이 이메일은 이미 다른 계정에 연결되어 있어 현재 계정에는 인증할 수 없어요. 다른 이메일로 다시 시도해 주세요.';

  @override
  String get emailLinkErrorMissingProfileTitle => '가입 정보를 찾을 수 없어요';

  @override
  String get emailLinkErrorMissingProfileMessage =>
      '이메일 인증은 완료됐지만 가입된 사용자 정보를 찾지 못했어요. 처음 가입할 때 사용한 이메일인지 확인해 주세요.';

  @override
  String get emailEntryTitle => '이메일 인증';

  @override
  String get emailEntrySubmitButton => '인증 링크 받기';

  @override
  String get emailEntryHeadline => '이메일 인증이 필요해요.';

  @override
  String get emailEntryDescription =>
      '인증에 사용할 이메일 주소를 입력해주세요. 인증이 완료되면 초대코드를 만들 수 있어요.';

  @override
  String get emailLoginEntryTitle => '이메일로 로그인';

  @override
  String get emailLoginEntrySubmitButton => '로그인 링크 받기';

  @override
  String get emailLoginEntryHeadline => '이전에 사용했던 계정의 인증 이메일을 입력해주세요.';

  @override
  String get emailLoginEntryDescription => '';

  @override
  String get emailLoginEntryFieldHint =>
      '※ 이메일로 받은 로그인 링크는 이 기기에서 열어야 로그인할 수 있어요.';

  @override
  String get emailEntryFieldLabel => '이메일';

  @override
  String get emailEntryLinkHint => '※ 이메일로 받은 인증 링크는 이 기기에서 열어야 인증이 완료돼요.';

  @override
  String get emailEntryFieldHint => 'name@example.com';

  @override
  String get emailEntryFieldError => '올바른 이메일 주소를 입력해주세요.';

  @override
  String get emailEntrySendingMessage => '인증 링크를 보내는 중이에요.';

  @override
  String get emailLinkProcessingLoginMessage => '로그인 링크를 확인하는 중이에요.';

  @override
  String get emailLinkProcessingVerifyMessage => '이메일 인증을 완료하는 중이에요.';

  @override
  String emailEntrySentMessage(Object email) {
    return '$email 주소로 인증 링크를 보냈어요. 메일함에서 링크를 확인해주세요.';
  }

  @override
  String get emailEntryInvalidEmailMessage => '이메일 주소를 다시 확인하고 입력해주세요.';

  @override
  String get emailEntryRetryLaterMessage => '잠시 후 다시 시도해주세요.';

  @override
  String get profileAccountInfoButton => '계정 정보';

  @override
  String get deleteAccountButton => '계정 삭제';

  @override
  String get deleteAccountContinueButton => '계속 진행';

  @override
  String get deleteAccountDialogTitle => '계정을 삭제할까요?';

  @override
  String get deleteAccountDialogMessage =>
      '계정 삭제를 요청하면 즉시 로그아웃되며, 삭제 요청일로부터 14일 뒤 서버에 저장된 내 계정 정보와 이용 데이터가 삭제돼요. 기기에만 저장된 일지는 이후 복구되지 않을 수 있어요.';

  @override
  String get deleteAccountDialogMessageWithVisibleEntries =>
      '계정 삭제를 요청하면 즉시 로그아웃되며, 삭제 요청일로부터 14일 뒤 서버에 저장된 내 계정 정보와 이용 데이터가 삭제돼요. 현재 공개 중인 일지는 공개 기간이 끝나면 자동으로 삭제돼요. 기기에만 저장된 일지는 이후 복구되지 않을 수 있어요.';

  @override
  String get deleteAccountLoadingTitle => '계정을 삭제하는 중이에요.';

  @override
  String get deleteAccountLoadingMessage => '잠시만 기다려주세요.';

  @override
  String get deleteAccountFailedMessage => '계정을 삭제하지 못했어요. 다시 시도해주세요.';

  @override
  String get deleteAccountRequiresRecentLoginMessage =>
      '보안을 위해 다시 로그인한 뒤 계정 삭제를 시도해주세요.';

  @override
  String get deleteAccountVisibleEntriesTitle => '공개 중인 일지가 있어요';

  @override
  String get deleteAccountVisibleEntriesContinueMessage =>
      '지금 공개 중인 일지가 있어요. 그래도 계정 삭제를 계속 진행할까요? 공개 중인 일지는 공개 기간이 끝나면 자동으로 삭제돼요.';

  @override
  String get deleteAnonymousWarningTitle => '익명 계정은 복구할 수 없어요';

  @override
  String get deleteAnonymousWarningMessage =>
      '지금 계정 삭제를 진행하면 이 익명 계정은 다시 찾을 수 없어요. 이메일 인증을 완료한 계정은 삭제 요청 후 14일 안에 복구할 수 있지만, 익명 계정은 복구가 불가능해요. 그래도 계속 진행할까요?';

  @override
  String get accountRecoveryTitle => '계정을 다시 복구할 수 있어요';

  @override
  String get accountRecoveryDescription =>
      '이 계정은 삭제 대기 상태예요. 삭제 요청 후 14일이 지나기 전이라면 지금 바로 복구할 수 있어요. 복구하면 계정과 공개 중인 데이터가 다시 활성 상태로 돌아가요.';

  @override
  String get accountRecoveryButton => '계정 복구하기';

  @override
  String get accountRecoveryLoadingTitle => '계정을 복구하는 중이에요.';

  @override
  String get accountRecoveryLoadingMessage => '잠시만 기다려주세요.';

  @override
  String get accountRecoverySuccessMessage => '계정을 다시 복구했어요.';

  @override
  String get accountRecoveryFailedMessage => '계정을 복구하지 못했어요. 다시 시도해주세요.';

  @override
  String get termsOfServiceButton => '이용약관';

  @override
  String get privacyPolicyButton => '개인정보처리방침';

  @override
  String get legalDocumentLoadFailedMessage => '문서를 불러오지 못했어요.';

  @override
  String get iapProductSubtitle1Day => '하루만 더 나눌게요.';

  @override
  String get iapProductSubtitle3Days => '하루보단 더 오래 나누고 싶어요.';

  @override
  String get expiringEntryScreenTitle => '조금 더 특별한 기록';

  @override
  String get expiringEntryScreenMessage =>
      '조금 더 깊은 마음이 남겨졌네요. 간직하고 싶은 감사는 더 많이 나누고, 더 오래 이어갈 수 있어요.';

  @override
  String get expiringEntryScreenButton => '더 오래 나누기';

  @override
  String get localJournalStatusPublic => '공개중';

  @override
  String get localJournalStatusArchived => '보관중';

  @override
  String get localJournalIapExtendButton => '더 오래 나누고 싶으신가요?';

  @override
  String get localJournalIapShareButton => '지난 감사를 다시 나누어 보시겠어요?';

  @override
  String get profileViewLabel => '프로필 보기';

  @override
  String get reportActionLabel => '신고하기';

  @override
  String get reportReasonSheetTitle => '신고 사유를 선택해주세요';

  @override
  String get reportConfirmTitle => '신고하시겠어요?';

  @override
  String get reportConfirmMessage => '선택하신 사유로 신고를 접수할까요?';

  @override
  String get reportConfirmCancel => '취소';

  @override
  String get reportReasonSpam => '스팸 / 광고';

  @override
  String get reportReasonAbuse => '욕설 / 혐오 발언';

  @override
  String get reportReasonSexual => '음란물 / 선정성';

  @override
  String get reportReasonViolence => '폭력 / 위협';

  @override
  String get reportReasonFalseInfo => '허위 정보';

  @override
  String get reportReasonOther => '기타';

  @override
  String get reportSubmittedMessage => '신고가 접수되었어요.';

  @override
  String get reportFailedMessage => '신고 접수에 실패했어요. 다시 시도해주세요.';

  @override
  String get reportOwnEntryBlockedMessage => '내 일지는 신고할 수 없어요.';

  @override
  String get dewScreenTitle => '이슬';

  @override
  String get dewBuyButton => '이슬 구매하기';

  @override
  String get dewBuyGuestNotice => '이슬 구매는 이메일 인증 후 이용할 수 있어요.';

  @override
  String get dewBalanceLabel => '보유 이슬';

  @override
  String dewCountValue(Object count) {
    return '$count개';
  }

  @override
  String get dewUsageHeading => '이슬로 할 수 있는 일';

  @override
  String get dewUsageExtendTitle => '일지 공개기간을 연장해요';

  @override
  String get dewUsageExtendBody => '소중한 일지가 더 오래 공개되도록 이슬을 사용할 수 있어요.';

  @override
  String get dewUsageFooter => '이슬로 할 수 있는 일은 조금씩 늘어날 예정이에요.';

  @override
  String get dewIapProgressDefault => '처리 중…';

  @override
  String get dewIapProgressConfirming => '결제 진행 중…';

  @override
  String get dewIapProgressVerifying => '구매 검증 중…';

  @override
  String get dewIapProgressCharging => '이슬 충전 중…';

  @override
  String get dewIapPreparingPurchase => '구매 준비 중..';

  @override
  String get dewIapPurchaseCanceled => '구매가 취소되었어요.';

  @override
  String get dewIapPaymentFailedTitle => '결제 실패';

  @override
  String dewIapPaymentFailedMessage(Object errorCode) {
    return '결제가 처리되지 않았어요.\n\n오류 코드: $errorCode';
  }

  @override
  String dewIapChargeSuccess(Object amount, Object balance) {
    return '이슬 $amount개가 충전되었어요. (보유 $balance개)';
  }

  @override
  String get dewIapVerificationFailedTitle => '구매 검증 실패';

  @override
  String get dewIapChargeFailedTitle => '이슬 충전 실패';

  @override
  String dewIapInvalidPurchaseMessage(Object errorCode) {
    return '결제가 유효하지 않아 처리되지 않았어요.\n\n오류 코드: $errorCode';
  }

  @override
  String dewIapChargeRetryMessage(Object errorCode) {
    return '이슬 충전 처리에 실패했어요. 잠시 후 다시 시도해주세요.\n\n오류 코드: $errorCode';
  }

  @override
  String get dewIapSheetTitle => '이슬 충전';

  @override
  String get dewIapSheetLoadFailed => '상품 정보를 불러오지 못했어요.';

  @override
  String get dewIapSheetEmpty => '판매 가능한 상품이 없어요.';

  @override
  String get writeDeleteConfirmBody =>
      '삭제하면 오늘 남긴 감사와 나눔이 사라져요. 잠시 더 남겨둘지 한 번 더 생각해보세요.';

  @override
  String get writeDeleteOncePerDay => '삭제는 하루에 한 번만 가능해요.';

  @override
  String get writeTextColorDefault => '기본 글자색';

  @override
  String get writeTextColorWhite => '하얀 글자';

  @override
  String get extendPublicTitle => '공개기간 연장';

  @override
  String get extendPublicDescription => '1일 연장할 때마다 이슬 2개가 사용돼요.';

  @override
  String get extendPublicDaysLabel => '연장일수';

  @override
  String extendPublicDayCount(Object days) {
    return '$days일';
  }

  @override
  String extendPublicBalance(Object count) {
    return '보유 이슬 $count개';
  }

  @override
  String extendPublicRequired(Object count) {
    return '필요 이슬 $count개';
  }

  @override
  String extendPublicSuccess(Object days) {
    return '$days일 연장했어요.';
  }

  @override
  String get extendPublicFailed => '공개기간을 연장하지 못했어요.';

  @override
  String get extendPublicLoading => '연장하는 중...';

  @override
  String extendPublicConfirm(Object days) {
    return '$days일 연장하기';
  }

  @override
  String extendPublicBuyAndConfirm(Object days) {
    return '이슬 구매 후 $days일 연장하기';
  }

  @override
  String get appCheckErrorTitle => '보안 확인을 완료하지 못했어요';

  @override
  String get appCheckErrorMessage =>
      '일시적인 네트워크 문제로 앱 보안 확인을 완료하지 못했습니다. 연결 상태를 확인한 뒤 다시 시도해 주세요.';

  @override
  String get appCheckRetryLabel => '다시 시도';

  @override
  String get appCheckRetryingLabel => '다시 시도 중...';

  @override
  String appCheckRetryCountdown(Object seconds) {
    return '$seconds초 후 다시 시도 가능';
  }
}
