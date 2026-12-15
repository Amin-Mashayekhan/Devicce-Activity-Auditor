// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Ayna';

  @override
  String get homeLockNow => 'Lock the app';

  @override
  String get navHome => 'Home';

  @override
  String get navCaptures => 'Pictures';

  @override
  String get navUsage => 'App use';

  @override
  String get navSettings => 'Settings';

  @override
  String get actionContinue => 'Continue';

  @override
  String get actionCancel => 'Cancel';

  @override
  String get actionDelete => 'Delete';

  @override
  String get actionRetry => 'Try again';

  @override
  String get actionClose => 'Close';

  @override
  String get actionDismiss => 'Dismiss';

  @override
  String get actionSave => 'Save';

  @override
  String get actionBack => 'Back';

  @override
  String get onboardingTitle => 'Before you start';

  @override
  String get onboardingIntro =>
      'This app keeps a record of what happens on this device, for the person who owns it.';

  @override
  String get onboardingRecordsTitle => 'What it records';

  @override
  String get onboardingRecordsScreens =>
      'A picture of the screen at the interval you choose, only while you have switched capture on.';

  @override
  String get onboardingRecordsUsage =>
      'Which apps were open and for how long, read from the system\'s own record.';

  @override
  String get onboardingStaysTitle => 'Where it stays';

  @override
  String get onboardingStaysLocal =>
      'Everything stays on this device. There is no account, and the app sends nothing anywhere.';

  @override
  String get onboardingStaysDeleted =>
      'Pictures are deleted by themselves after the number of days you choose.';

  @override
  String get onboardingVisibleTitle => 'It is never hidden';

  @override
  String get onboardingVisibleAndroid =>
      'While capture is on, Android shows its screen-capture sign in the status bar and this app shows a permanent notification. Neither can be switched off.';

  @override
  String get onboardingVisibleBrowser =>
      'While capture is on, the browser shows its own sharing sign. Capture runs only while this tab is open.';

  @override
  String get onboardingVisibleDesktop =>
      'While capture is on, this window says so. Capture runs only while this window is open.';

  @override
  String titleCapturing(String app) {
    return '● Capturing · $app';
  }

  @override
  String get onboardingConsent =>
      'Everyone who uses this device knows that it is being recorded.';

  @override
  String get onboardingConsentNote =>
      'Recording people without their knowledge is against the law in many places, and it is not what this app is for.';

  @override
  String get pinCreateTitle => 'Choose a PIN';

  @override
  String pinCreateBody(int min, int max) {
    final intl.NumberFormat minNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String minString = minNumberFormat.format(min);
    final intl.NumberFormat maxNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String maxString = maxNumberFormat.format(max);

    return 'The PIN opens this app. Use $minString to $maxString digits. A longer PIN protects better.';
  }

  @override
  String get pinConfirmTitle => 'Enter the PIN again';

  @override
  String get pinMismatch => 'The two PINs are not the same. Start again.';

  @override
  String pinTooShort(int min) {
    final intl.NumberFormat minNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String minString = minNumberFormat.format(min);

    return 'Use at least $minString digits.';
  }

  @override
  String get pinNoRecovery =>
      'A forgotten PIN cannot be recovered. The app can then only be reset, which deletes every picture.';

  @override
  String get pinSaveFailed =>
      'The PIN could not be saved. Check that the device has free storage, then try again.';

  @override
  String pinDigitsEntered(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString digits entered',
      one: '1 digit entered',
      zero: 'No digits entered',
    );
    return '$_temp0';
  }

  @override
  String get pinBackspace => 'Delete the last digit';

  @override
  String get pinSubmit => 'Confirm';

  @override
  String get pinWorking => 'Checking…';

  @override
  String get lockTitlePin => 'Enter your PIN';

  @override
  String get lockTitlePattern => 'Draw your pattern';

  @override
  String get lockWrongPin => 'Wrong PIN.';

  @override
  String get lockWrongPattern => 'Wrong pattern.';

  @override
  String lockAttemptsLeft(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString more tries before a waiting time.',
      one: '1 more try before a waiting time.',
    );
    return '$_temp0';
  }

  @override
  String lockWait(String time) {
    return 'Too many wrong tries. Try again in $time.';
  }

  @override
  String get lockUsePin => 'Use PIN';

  @override
  String get lockUsePattern => 'Use pattern';

  @override
  String get lockUseFingerprint => 'Use fingerprint';

  @override
  String get lockFingerprintFailed =>
      'The fingerprint was not accepted. Use your PIN.';

  @override
  String get lockBiometricReason => 'Open Ayna';

  @override
  String get lockForgot => 'Forgot your PIN?';

  @override
  String get resetTitle => 'Reset the app?';

  @override
  String get resetBody =>
      'A forgotten PIN cannot be recovered. Resetting deletes every stored picture and the PIN. This cannot be undone.';

  @override
  String get resetConfirm => 'Delete everything and reset';

  @override
  String get resetFailed =>
      'The reset could not be completed. Nothing was unlocked. Try again.';

  @override
  String patternPadLabel(int min) {
    final intl.NumberFormat minNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String minString = minNumberFormat.format(min);

    return 'Pattern grid. Drag across at least $minString dots.';
  }

  @override
  String get homeCaptureOn => 'Capture is on';

  @override
  String get homeCaptureOff => 'Capture is off';

  @override
  String get homeCaptureStarting => 'Starting…';

  @override
  String get homeStart => 'Start capturing';

  @override
  String get homeStop => 'Stop capturing';

  @override
  String homeSessionLine(String time) {
    return 'Since $time';
  }

  @override
  String homeSessionCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString pictures in this session',
      one: '1 picture in this session',
      zero: 'No pictures yet in this session',
    );
    return '$_temp0';
  }

  @override
  String get homeExplainAndroid =>
      'Android will ask for permission to capture the whole screen. A sign in the status bar and a notification stay visible for as long as capture is on. When the screen is locked, Android may end the capture; it never restarts by itself.';

  @override
  String get homeExplainBrowser =>
      'The browser will ask which screen, window or tab to share and shows a sharing sign while it lasts. Capture runs only while this tab is open.';

  @override
  String get homeExplainDesktop =>
      'A picture of the main screen is taken while this window is open, and this window shows that capture is on. Closing the window stops it.';

  @override
  String get homeNoCapture => 'Screen capture is not available on this device.';

  @override
  String homeEvery(String interval) {
    return 'A picture every $interval';
  }

  @override
  String stopReasonSystem(String time) {
    return 'Capture was ended by the system at $time, for example because the screen was locked or sharing was stopped. It does not restart by itself.';
  }

  @override
  String stopReasonStorage(String time) {
    return 'Capture stopped at $time because there is no free storage left. Free some space or lower the storage limit, then start again.';
  }

  @override
  String stopReasonError(String time) {
    return 'Capture stopped at $time because pictures could not be taken or saved. Start it again; if it keeps happening, copy the diagnostics from Settings.';
  }

  @override
  String get startDenied =>
      'Permission was not given, so nothing is being captured.';

  @override
  String get startDeniedAndroid =>
      'Permission was not given, so nothing is being captured. Capture needs screen sharing and its notification: check that notifications for this app are allowed.';

  @override
  String get startUnsupported => 'Screen capture is not available here.';

  @override
  String get startUnsupportedDesktop =>
      'No screenshot tool was found on this computer, so nothing can be captured.';

  @override
  String get startFailed => 'Capture could not be started. Try again.';

  @override
  String get statStored => 'Stored pictures';

  @override
  String get statStorage => 'Storage used';

  @override
  String statStorageOf(String used, String cap) {
    return '$used of $cap';
  }

  @override
  String get statOldest => 'Oldest picture';

  @override
  String get statNone => 'None';

  @override
  String homeRetentionLine(int days) {
    final intl.NumberFormat daysNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String daysString = daysNumberFormat.format(days);

    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Pictures are deleted after $daysString days.',
      one: 'Pictures are deleted after 1 day.',
    );
    return '$_temp0';
  }

  @override
  String get homeRetentionClosedNote => 'Deletion runs while this app is open.';

  @override
  String get noticeSettingsDamaged =>
      'The settings file could not be read, so the app is running on default settings. So that no picture is deleted by mistake, old pictures are not deleted until you dismiss this message. Check the settings first.';

  @override
  String get noticeSettingsNotSaved =>
      'Your last change could not be saved and will be lost when the app closes. Check that there is free storage.';

  @override
  String get noticePasscodeDamaged =>
      'The PIN file could not be read. It was kept aside, and a new PIN is needed.';

  @override
  String get passcodeProblemTitle => 'The PIN file cannot be read';

  @override
  String get passcodeProblemBody =>
      'The app keeps its PIN in a file that cannot be read right now, or that is missing while pictures are still stored. Without it the pictures stay closed. If the device was busy or was just restored from a backup, try again. Otherwise the only way on is to delete every picture and start over.';

  @override
  String get passcodeProblemReset => 'Delete everything and start over';

  @override
  String get passcodeProblemResetBody =>
      'This deletes every stored picture and sets the app up again with a new PIN. It cannot be undone.';

  @override
  String get passcodeProblemStill => 'The PIN file still cannot be read.';

  @override
  String get galleryEmptyTitle => 'No pictures yet';

  @override
  String get galleryEmptyBody => 'Pictures appear here once capture is on.';

  @override
  String get galleryToday => 'Today';

  @override
  String get galleryYesterday => 'Yesterday';

  @override
  String galleryCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString pictures',
      one: '1 picture',
    );
    return '$_temp0';
  }

  @override
  String get galleryDeleteAll => 'Delete all pictures';

  @override
  String galleryDeleteAllConfirm(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delete all $countString stored pictures? This cannot be undone.',
      one: 'Delete the 1 stored picture? This cannot be undone.',
    );
    return '$_temp0';
  }

  @override
  String get galleryLoadError => 'The pictures could not be listed.';

  @override
  String get galleryRefresh => 'Refresh';

  @override
  String get viewerTitle => 'Picture';

  @override
  String get viewerDeleteConfirm =>
      'Delete this picture? This cannot be undone.';

  @override
  String viewerInfo(String width, String height, String size) {
    return '$width × $height · $size';
  }

  @override
  String get viewerPrevious => 'Newer picture';

  @override
  String get viewerNext => 'Older picture';

  @override
  String get imageLocked => 'Enter your PIN to see pictures.';

  @override
  String get imageDamaged => 'This picture cannot be opened.';

  @override
  String get imageMissing => 'This picture has been deleted.';

  @override
  String captureSemantics(String time) {
    return 'Picture taken at $time';
  }

  @override
  String get usageWindowDay => 'Last 24 hours';

  @override
  String get usageWindowTwoDays => 'Last 48 hours';

  @override
  String get usageAccessTitle => 'Usage access is off';

  @override
  String get usageAccessBody =>
      'To list which apps were used, Android needs you to allow “usage access” for this app in the system settings. Only the times apps were opened are read, nothing inside them.';

  @override
  String get usageOpenSettings => 'Open usage access settings';

  @override
  String get usageEmptyTitle => 'No app use recorded';

  @override
  String get usageEmptyBody =>
      'The system has no record of apps for this period.';

  @override
  String usageTotal(String duration) {
    return 'Total time in apps: $duration';
  }

  @override
  String usageSessions(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'opened $countString times',
      one: 'opened once',
    );
    return '$_temp0';
  }

  @override
  String get usageOngoing => 'in use now';

  @override
  String get usageLoadError => 'The usage record could not be read.';

  @override
  String get usageNote => 'The system keeps this record for a few days only.';

  @override
  String get usageSessionsTitle => 'Timeline';

  @override
  String get usageTotalsTitle => 'By app';

  @override
  String get settingsCapture => 'Capture';

  @override
  String get settingsInterval => 'Take a picture every';

  @override
  String get settingsIntervalOther => 'Other…';

  @override
  String get settingsIntervalDialogTitle => 'Seconds between pictures';

  @override
  String settingsIntervalDialogHint(String min, String max) {
    return '$min to $max';
  }

  @override
  String get settingsQuality => 'Picture quality';

  @override
  String get settingsScale => 'Picture size';

  @override
  String percentValue(String value) {
    return '$value%';
  }

  @override
  String get settingsStorage => 'Storage';

  @override
  String get settingsRetention => 'Keep pictures for';

  @override
  String daysValue(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get settingsCap => 'Storage limit';

  @override
  String get settingsCapHelp =>
      'When pictures take more room than this, the oldest are deleted first.';

  @override
  String get settingsActiveHours => 'Screen time per day, for the estimate';

  @override
  String hoursValue(String hours) {
    return '$hours h';
  }

  @override
  String get estimateTitle => 'Estimated storage';

  @override
  String get estimatePerPicture => 'Per picture';

  @override
  String get estimatePerDay => 'Per day';

  @override
  String get estimatePerWeek => 'Per week';

  @override
  String estimateSteady(int days) {
    final intl.NumberFormat daysNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String daysString = daysNumberFormat.format(days);

    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'With $daysString days kept',
      one: 'With 1 day kept',
    );
    return '$_temp0';
  }

  @override
  String estimateBasisMeasured(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Based on the last $countString pictures taken on this device.',
      one: 'Based on the last picture taken on this device.',
    );
    return '$_temp0';
  }

  @override
  String get estimateBasisAssumed =>
      'A rough guess until the first pictures are taken. Real sizes depend on what is on the screen.';

  @override
  String estimateOverCap(String cap, String days) {
    return 'This is more than the storage limit of $cap. Pictures will be deleted after about $days days to stay within it.';
  }

  @override
  String get settingsSecurity => 'Security';

  @override
  String get settingsChangePin => 'Change PIN';

  @override
  String get settingsPattern => 'Unlock with a pattern';

  @override
  String get settingsPatternHelp => 'A second way in. The PIN keeps working.';

  @override
  String get settingsFingerprint => 'Unlock with fingerprint';

  @override
  String get settingsFingerprintHelp => 'The PIN keeps working.';

  @override
  String get settingsFingerprintUnavailable =>
      'No fingerprint is set up on this device.';

  @override
  String get settingsAutoLock => 'Lock when left for';

  @override
  String get autoLockImmediately => 'At once';

  @override
  String get enterCurrentPin => 'Enter your current PIN';

  @override
  String get newPinTitle => 'Choose a new PIN';

  @override
  String get pinChanged => 'PIN changed.';

  @override
  String patternDraw(int min) {
    final intl.NumberFormat minNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String minString = minNumberFormat.format(min);

    return 'Draw a pattern across at least $minString dots';
  }

  @override
  String get patternConfirm => 'Draw the pattern again';

  @override
  String get patternMismatch =>
      'The two patterns are not the same. Start again.';

  @override
  String patternTooShort(int min) {
    final intl.NumberFormat minNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String minString = minNumberFormat.format(min);

    return 'Connect at least $minString dots.';
  }

  @override
  String get patternSaved => 'Pattern saved.';

  @override
  String get patternRemoved => 'Pattern removed.';

  @override
  String get changeFailed =>
      'The change could not be saved. Check that there is free storage.';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get languageSystem => 'System language';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get settingsAbout => 'About';

  @override
  String aboutVersion(String version) {
    return 'Version $version';
  }

  @override
  String get aboutPrivacy =>
      'Everything this app records stays on this device. The app makes no network connection of its own.';

  @override
  String get aboutDiagnostics => 'Copy diagnostics';

  @override
  String get aboutDiagnosticsHelp =>
      'A short technical log for reporting a problem. It contains no pictures and no app names.';

  @override
  String get diagnosticsCopied => 'Diagnostics copied.';

  @override
  String get settingsData => 'Stored data';

  @override
  String get settingsDeleteAll => 'Delete all pictures';

  @override
  String get settingsReset => 'Reset the app';

  @override
  String get settingsResetHelp => 'Deletes every picture and the PIN.';

  @override
  String get deletedAll => 'All pictures were deleted.';

  @override
  String get deleteFailed => 'The pictures could not be deleted. Try again.';

  @override
  String durationHoursMinutes(String hours, String minutes) {
    return '$hours h $minutes min';
  }

  @override
  String durationMinutes(String minutes) {
    return '$minutes min';
  }

  @override
  String durationMinutesSeconds(String minutes, String seconds) {
    return '$minutes min $seconds s';
  }

  @override
  String durationSeconds(String seconds) {
    return '$seconds s';
  }

  @override
  String sizeBytes(String value) {
    return '$value B';
  }

  @override
  String sizeKb(String value) {
    return '$value KB';
  }

  @override
  String sizeMb(String value) {
    return '$value MB';
  }

  @override
  String sizeGb(String value) {
    return '$value GB';
  }

  @override
  String get projectOpenTitle => 'Developer, contact and support';

  @override
  String get projectOpenHelp =>
      'Who makes Ayna, how to reach them, and how to support it.';

  @override
  String get projectScreenTitle => 'Developer and support';

  @override
  String get projectAuthorTitle => 'About the developer';

  @override
  String get projectAuthorIntro =>
      'Ayna is made and maintained by an independent developer. Get in touch to report a problem, suggest something or work together.';

  @override
  String get projectContactName => 'Name';

  @override
  String get projectContactGithub => 'GitHub';

  @override
  String get projectContactTelegram => 'Telegram';

  @override
  String get projectContactEmail => 'Email';

  @override
  String get projectContactPhone => 'Mobile';

  @override
  String get projectPhoneNote =>
      'Calls and text messages only from Iran. From outside Iran, please use Telegram.';

  @override
  String get projectCopy => 'Copy';

  @override
  String get projectCopied => 'Copied.';

  @override
  String get projectCopyFailed => 'Could not copy.';

  @override
  String get supportTitle => 'Support the project';

  @override
  String get supportIntro =>
      'If Ayna is useful to you and you would like to help it keep growing, you can use one of the ways below. Support is entirely optional and any amount is appreciated.';

  @override
  String get supportAvailableIn => 'Can be used in:';

  @override
  String get supportCardTitle => 'Iranian bank card';

  @override
  String get supportCardCountries =>
      'Iran only: Iranian bank cards on the Shetab network. It cannot be paid from outside Iran; use the cryptocurrency option instead.';

  @override
  String get supportCardNumberLabel => 'Card number';

  @override
  String get supportCryptoTitle => 'USDT (Tether) cryptocurrency';

  @override
  String get supportCryptoCountries =>
      'All countries: from anywhere a crypto wallet or exchange is available, with no bank card needed.';

  @override
  String get supportCryptoNetworkLabel => 'Network';

  @override
  String get supportCryptoNetworkValue =>
      'BEP20 (BNB Smart Chain, also called BSC)';

  @override
  String get supportCryptoAddressLabel => 'Wallet address';

  @override
  String get supportCryptoWarning =>
      'Send only USDT over the BEP20 network. Sending another coin, or using another network, to this address loses the money.';

  @override
  String get supportCheckNote =>
      'Before paying, compare the number or address with the project\'s official page on GitHub. Thank you for your support.';

  @override
  String get projectLicenceNote =>
      'This app is released under the MIT licence: you may use, change and share it freely.';
}
