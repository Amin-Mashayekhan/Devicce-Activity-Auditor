import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';
import 'app_localizations_fa.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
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

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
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
    Locale('ar'),
    Locale('en'),
    Locale('fa'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Ayna'**
  String get appTitle;

  /// No description provided for @homeLockNow.
  ///
  /// In en, this message translates to:
  /// **'Lock the app'**
  String get homeLockNow;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navCaptures.
  ///
  /// In en, this message translates to:
  /// **'Pictures'**
  String get navCaptures;

  /// No description provided for @navUsage.
  ///
  /// In en, this message translates to:
  /// **'App use'**
  String get navUsage;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @actionContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get actionContinue;

  /// No description provided for @actionCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get actionCancel;

  /// No description provided for @actionDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get actionDelete;

  /// No description provided for @actionRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get actionRetry;

  /// No description provided for @actionClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get actionClose;

  /// No description provided for @actionDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get actionDismiss;

  /// No description provided for @actionSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get actionSave;

  /// No description provided for @actionBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get actionBack;

  /// No description provided for @onboardingTitle.
  ///
  /// In en, this message translates to:
  /// **'Before you start'**
  String get onboardingTitle;

  /// No description provided for @onboardingIntro.
  ///
  /// In en, this message translates to:
  /// **'This app keeps a record of what happens on this device, for the person who owns it.'**
  String get onboardingIntro;

  /// No description provided for @onboardingRecordsTitle.
  ///
  /// In en, this message translates to:
  /// **'What it records'**
  String get onboardingRecordsTitle;

  /// No description provided for @onboardingRecordsScreens.
  ///
  /// In en, this message translates to:
  /// **'A picture of the screen at the interval you choose, only while you have switched capture on.'**
  String get onboardingRecordsScreens;

  /// No description provided for @onboardingRecordsUsage.
  ///
  /// In en, this message translates to:
  /// **'Which apps were open and for how long, read from the system\'s own record.'**
  String get onboardingRecordsUsage;

  /// No description provided for @onboardingStaysTitle.
  ///
  /// In en, this message translates to:
  /// **'Where it stays'**
  String get onboardingStaysTitle;

  /// No description provided for @onboardingStaysLocal.
  ///
  /// In en, this message translates to:
  /// **'Everything stays on this device. There is no account, and the app sends nothing anywhere.'**
  String get onboardingStaysLocal;

  /// No description provided for @onboardingStaysDeleted.
  ///
  /// In en, this message translates to:
  /// **'Pictures are deleted by themselves after the number of days you choose.'**
  String get onboardingStaysDeleted;

  /// No description provided for @onboardingVisibleTitle.
  ///
  /// In en, this message translates to:
  /// **'It is never hidden'**
  String get onboardingVisibleTitle;

  /// No description provided for @onboardingVisibleAndroid.
  ///
  /// In en, this message translates to:
  /// **'While capture is on, Android shows its screen-capture sign in the status bar and this app shows a permanent notification. Neither can be switched off.'**
  String get onboardingVisibleAndroid;

  /// No description provided for @onboardingVisibleBrowser.
  ///
  /// In en, this message translates to:
  /// **'While capture is on, the browser shows its own sharing sign. Capture runs only while this tab is open.'**
  String get onboardingVisibleBrowser;

  /// No description provided for @onboardingVisibleDesktop.
  ///
  /// In en, this message translates to:
  /// **'While capture is on, this window says so. Capture runs only while this window is open.'**
  String get onboardingVisibleDesktop;

  /// No description provided for @titleCapturing.
  ///
  /// In en, this message translates to:
  /// **'● Capturing · {app}'**
  String titleCapturing(String app);

  /// No description provided for @onboardingConsent.
  ///
  /// In en, this message translates to:
  /// **'Everyone who uses this device knows that it is being recorded.'**
  String get onboardingConsent;

  /// No description provided for @onboardingConsentNote.
  ///
  /// In en, this message translates to:
  /// **'Recording people without their knowledge is against the law in many places, and it is not what this app is for.'**
  String get onboardingConsentNote;

  /// No description provided for @pinCreateTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a PIN'**
  String get pinCreateTitle;

  /// No description provided for @pinCreateBody.
  ///
  /// In en, this message translates to:
  /// **'The PIN opens this app. Use {min} to {max} digits. A longer PIN protects better.'**
  String pinCreateBody(int min, int max);

  /// No description provided for @pinConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the PIN again'**
  String get pinConfirmTitle;

  /// No description provided for @pinMismatch.
  ///
  /// In en, this message translates to:
  /// **'The two PINs are not the same. Start again.'**
  String get pinMismatch;

  /// No description provided for @pinTooShort.
  ///
  /// In en, this message translates to:
  /// **'Use at least {min} digits.'**
  String pinTooShort(int min);

  /// No description provided for @pinNoRecovery.
  ///
  /// In en, this message translates to:
  /// **'A forgotten PIN cannot be recovered. The app can then only be reset, which deletes every picture.'**
  String get pinNoRecovery;

  /// No description provided for @pinSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'The PIN could not be saved. Check that the device has free storage, then try again.'**
  String get pinSaveFailed;

  /// No description provided for @pinDigitsEntered.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No digits entered} one{1 digit entered} other{{count} digits entered}}'**
  String pinDigitsEntered(int count);

  /// No description provided for @pinBackspace.
  ///
  /// In en, this message translates to:
  /// **'Delete the last digit'**
  String get pinBackspace;

  /// No description provided for @pinSubmit.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get pinSubmit;

  /// No description provided for @pinWorking.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get pinWorking;

  /// No description provided for @lockTitlePin.
  ///
  /// In en, this message translates to:
  /// **'Enter your PIN'**
  String get lockTitlePin;

  /// No description provided for @lockTitlePattern.
  ///
  /// In en, this message translates to:
  /// **'Draw your pattern'**
  String get lockTitlePattern;

  /// No description provided for @lockWrongPin.
  ///
  /// In en, this message translates to:
  /// **'Wrong PIN.'**
  String get lockWrongPin;

  /// No description provided for @lockWrongPattern.
  ///
  /// In en, this message translates to:
  /// **'Wrong pattern.'**
  String get lockWrongPattern;

  /// No description provided for @lockAttemptsLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 more try before a waiting time.} other{{count} more tries before a waiting time.}}'**
  String lockAttemptsLeft(int count);

  /// No description provided for @lockWait.
  ///
  /// In en, this message translates to:
  /// **'Too many wrong tries. Try again in {time}.'**
  String lockWait(String time);

  /// No description provided for @lockUsePin.
  ///
  /// In en, this message translates to:
  /// **'Use PIN'**
  String get lockUsePin;

  /// No description provided for @lockUsePattern.
  ///
  /// In en, this message translates to:
  /// **'Use pattern'**
  String get lockUsePattern;

  /// No description provided for @lockUseFingerprint.
  ///
  /// In en, this message translates to:
  /// **'Use fingerprint'**
  String get lockUseFingerprint;

  /// No description provided for @lockFingerprintFailed.
  ///
  /// In en, this message translates to:
  /// **'The fingerprint was not accepted. Use your PIN.'**
  String get lockFingerprintFailed;

  /// No description provided for @lockBiometricReason.
  ///
  /// In en, this message translates to:
  /// **'Open Ayna'**
  String get lockBiometricReason;

  /// No description provided for @lockForgot.
  ///
  /// In en, this message translates to:
  /// **'Forgot your PIN?'**
  String get lockForgot;

  /// No description provided for @resetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset the app?'**
  String get resetTitle;

  /// No description provided for @resetBody.
  ///
  /// In en, this message translates to:
  /// **'A forgotten PIN cannot be recovered. Resetting deletes every stored picture and the PIN. This cannot be undone.'**
  String get resetBody;

  /// No description provided for @resetConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete everything and reset'**
  String get resetConfirm;

  /// No description provided for @resetFailed.
  ///
  /// In en, this message translates to:
  /// **'The reset could not be completed. Nothing was unlocked. Try again.'**
  String get resetFailed;

  /// No description provided for @patternPadLabel.
  ///
  /// In en, this message translates to:
  /// **'Pattern grid. Drag across at least {min} dots.'**
  String patternPadLabel(int min);

  /// No description provided for @homeCaptureOn.
  ///
  /// In en, this message translates to:
  /// **'Capture is on'**
  String get homeCaptureOn;

  /// No description provided for @homeCaptureOff.
  ///
  /// In en, this message translates to:
  /// **'Capture is off'**
  String get homeCaptureOff;

  /// No description provided for @homeCaptureStarting.
  ///
  /// In en, this message translates to:
  /// **'Starting…'**
  String get homeCaptureStarting;

  /// No description provided for @homeStart.
  ///
  /// In en, this message translates to:
  /// **'Start capturing'**
  String get homeStart;

  /// No description provided for @homeStop.
  ///
  /// In en, this message translates to:
  /// **'Stop capturing'**
  String get homeStop;

  /// No description provided for @homeSessionLine.
  ///
  /// In en, this message translates to:
  /// **'Since {time}'**
  String homeSessionLine(String time);

  /// No description provided for @homeSessionCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No pictures yet in this session} one{1 picture in this session} other{{count} pictures in this session}}'**
  String homeSessionCount(int count);

  /// No description provided for @homeExplainAndroid.
  ///
  /// In en, this message translates to:
  /// **'Android will ask for permission to capture the whole screen. A sign in the status bar and a notification stay visible for as long as capture is on. When the screen is locked, Android may end the capture; it never restarts by itself.'**
  String get homeExplainAndroid;

  /// No description provided for @homeExplainBrowser.
  ///
  /// In en, this message translates to:
  /// **'The browser will ask which screen, window or tab to share and shows a sharing sign while it lasts. Capture runs only while this tab is open.'**
  String get homeExplainBrowser;

  /// No description provided for @homeExplainDesktop.
  ///
  /// In en, this message translates to:
  /// **'A picture of the main screen is taken while this window is open, and this window shows that capture is on. Closing the window stops it.'**
  String get homeExplainDesktop;

  /// No description provided for @homeNoCapture.
  ///
  /// In en, this message translates to:
  /// **'Screen capture is not available on this device.'**
  String get homeNoCapture;

  /// No description provided for @homeEvery.
  ///
  /// In en, this message translates to:
  /// **'A picture every {interval}'**
  String homeEvery(String interval);

  /// No description provided for @stopReasonSystem.
  ///
  /// In en, this message translates to:
  /// **'Capture was ended by the system at {time}, for example because the screen was locked or sharing was stopped. It does not restart by itself.'**
  String stopReasonSystem(String time);

  /// No description provided for @stopReasonStorage.
  ///
  /// In en, this message translates to:
  /// **'Capture stopped at {time} because there is no free storage left. Free some space or lower the storage limit, then start again.'**
  String stopReasonStorage(String time);

  /// No description provided for @stopReasonError.
  ///
  /// In en, this message translates to:
  /// **'Capture stopped at {time} because pictures could not be taken or saved. Start it again; if it keeps happening, copy the diagnostics from Settings.'**
  String stopReasonError(String time);

  /// No description provided for @startDenied.
  ///
  /// In en, this message translates to:
  /// **'Permission was not given, so nothing is being captured.'**
  String get startDenied;

  /// No description provided for @startDeniedAndroid.
  ///
  /// In en, this message translates to:
  /// **'Permission was not given, so nothing is being captured. Capture needs screen sharing and its notification: check that notifications for this app are allowed.'**
  String get startDeniedAndroid;

  /// No description provided for @startUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Screen capture is not available here.'**
  String get startUnsupported;

  /// No description provided for @startUnsupportedDesktop.
  ///
  /// In en, this message translates to:
  /// **'No screenshot tool was found on this computer, so nothing can be captured.'**
  String get startUnsupportedDesktop;

  /// No description provided for @startFailed.
  ///
  /// In en, this message translates to:
  /// **'Capture could not be started. Try again.'**
  String get startFailed;

  /// No description provided for @statStored.
  ///
  /// In en, this message translates to:
  /// **'Stored pictures'**
  String get statStored;

  /// No description provided for @statStorage.
  ///
  /// In en, this message translates to:
  /// **'Storage used'**
  String get statStorage;

  /// No description provided for @statStorageOf.
  ///
  /// In en, this message translates to:
  /// **'{used} of {cap}'**
  String statStorageOf(String used, String cap);

  /// No description provided for @statOldest.
  ///
  /// In en, this message translates to:
  /// **'Oldest picture'**
  String get statOldest;

  /// No description provided for @statNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get statNone;

  /// No description provided for @homeRetentionLine.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, one{Pictures are deleted after 1 day.} other{Pictures are deleted after {days} days.}}'**
  String homeRetentionLine(int days);

  /// No description provided for @homeRetentionClosedNote.
  ///
  /// In en, this message translates to:
  /// **'Deletion runs while this app is open.'**
  String get homeRetentionClosedNote;

  /// No description provided for @noticeSettingsDamaged.
  ///
  /// In en, this message translates to:
  /// **'The settings file could not be read, so the app is running on default settings. So that no picture is deleted by mistake, old pictures are not deleted until you dismiss this message. Check the settings first.'**
  String get noticeSettingsDamaged;

  /// No description provided for @noticeSettingsNotSaved.
  ///
  /// In en, this message translates to:
  /// **'Your last change could not be saved and will be lost when the app closes. Check that there is free storage.'**
  String get noticeSettingsNotSaved;

  /// No description provided for @noticePasscodeDamaged.
  ///
  /// In en, this message translates to:
  /// **'The PIN file could not be read. It was kept aside, and a new PIN is needed.'**
  String get noticePasscodeDamaged;

  /// No description provided for @passcodeProblemTitle.
  ///
  /// In en, this message translates to:
  /// **'The PIN file cannot be read'**
  String get passcodeProblemTitle;

  /// No description provided for @passcodeProblemBody.
  ///
  /// In en, this message translates to:
  /// **'The app keeps its PIN in a file that cannot be read right now, or that is missing while pictures are still stored. Without it the pictures stay closed. If the device was busy or was just restored from a backup, try again. Otherwise the only way on is to delete every picture and start over.'**
  String get passcodeProblemBody;

  /// No description provided for @passcodeProblemReset.
  ///
  /// In en, this message translates to:
  /// **'Delete everything and start over'**
  String get passcodeProblemReset;

  /// No description provided for @passcodeProblemResetBody.
  ///
  /// In en, this message translates to:
  /// **'This deletes every stored picture and sets the app up again with a new PIN. It cannot be undone.'**
  String get passcodeProblemResetBody;

  /// No description provided for @passcodeProblemStill.
  ///
  /// In en, this message translates to:
  /// **'The PIN file still cannot be read.'**
  String get passcodeProblemStill;

  /// No description provided for @galleryEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No pictures yet'**
  String get galleryEmptyTitle;

  /// No description provided for @galleryEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Pictures appear here once capture is on.'**
  String get galleryEmptyBody;

  /// No description provided for @galleryToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get galleryToday;

  /// No description provided for @galleryYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get galleryYesterday;

  /// No description provided for @galleryCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 picture} other{{count} pictures}}'**
  String galleryCount(int count);

  /// No description provided for @galleryDeleteAll.
  ///
  /// In en, this message translates to:
  /// **'Delete all pictures'**
  String get galleryDeleteAll;

  /// No description provided for @galleryDeleteAllConfirm.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Delete the 1 stored picture? This cannot be undone.} other{Delete all {count} stored pictures? This cannot be undone.}}'**
  String galleryDeleteAllConfirm(int count);

  /// No description provided for @galleryLoadError.
  ///
  /// In en, this message translates to:
  /// **'The pictures could not be listed.'**
  String get galleryLoadError;

  /// No description provided for @galleryRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get galleryRefresh;

  /// No description provided for @viewerTitle.
  ///
  /// In en, this message translates to:
  /// **'Picture'**
  String get viewerTitle;

  /// No description provided for @viewerDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this picture? This cannot be undone.'**
  String get viewerDeleteConfirm;

  /// No description provided for @viewerInfo.
  ///
  /// In en, this message translates to:
  /// **'{width} × {height} · {size}'**
  String viewerInfo(String width, String height, String size);

  /// No description provided for @viewerPrevious.
  ///
  /// In en, this message translates to:
  /// **'Newer picture'**
  String get viewerPrevious;

  /// No description provided for @viewerNext.
  ///
  /// In en, this message translates to:
  /// **'Older picture'**
  String get viewerNext;

  /// No description provided for @imageLocked.
  ///
  /// In en, this message translates to:
  /// **'Enter your PIN to see pictures.'**
  String get imageLocked;

  /// No description provided for @imageDamaged.
  ///
  /// In en, this message translates to:
  /// **'This picture cannot be opened.'**
  String get imageDamaged;

  /// No description provided for @imageMissing.
  ///
  /// In en, this message translates to:
  /// **'This picture has been deleted.'**
  String get imageMissing;

  /// No description provided for @captureSemantics.
  ///
  /// In en, this message translates to:
  /// **'Picture taken at {time}'**
  String captureSemantics(String time);

  /// No description provided for @usageWindowDay.
  ///
  /// In en, this message translates to:
  /// **'Last 24 hours'**
  String get usageWindowDay;

  /// No description provided for @usageWindowTwoDays.
  ///
  /// In en, this message translates to:
  /// **'Last 48 hours'**
  String get usageWindowTwoDays;

  /// No description provided for @usageAccessTitle.
  ///
  /// In en, this message translates to:
  /// **'Usage access is off'**
  String get usageAccessTitle;

  /// No description provided for @usageAccessBody.
  ///
  /// In en, this message translates to:
  /// **'To list which apps were used, Android needs you to allow “usage access” for this app in the system settings. Only the times apps were opened are read, nothing inside them.'**
  String get usageAccessBody;

  /// No description provided for @usageOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open usage access settings'**
  String get usageOpenSettings;

  /// No description provided for @usageEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No app use recorded'**
  String get usageEmptyTitle;

  /// No description provided for @usageEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'The system has no record of apps for this period.'**
  String get usageEmptyBody;

  /// No description provided for @usageTotal.
  ///
  /// In en, this message translates to:
  /// **'Total time in apps: {duration}'**
  String usageTotal(String duration);

  /// No description provided for @usageSessions.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{opened once} other{opened {count} times}}'**
  String usageSessions(int count);

  /// No description provided for @usageOngoing.
  ///
  /// In en, this message translates to:
  /// **'in use now'**
  String get usageOngoing;

  /// No description provided for @usageLoadError.
  ///
  /// In en, this message translates to:
  /// **'The usage record could not be read.'**
  String get usageLoadError;

  /// No description provided for @usageNote.
  ///
  /// In en, this message translates to:
  /// **'The system keeps this record for a few days only.'**
  String get usageNote;

  /// No description provided for @usageSessionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Timeline'**
  String get usageSessionsTitle;

  /// No description provided for @usageTotalsTitle.
  ///
  /// In en, this message translates to:
  /// **'By app'**
  String get usageTotalsTitle;

  /// No description provided for @settingsCapture.
  ///
  /// In en, this message translates to:
  /// **'Capture'**
  String get settingsCapture;

  /// No description provided for @settingsInterval.
  ///
  /// In en, this message translates to:
  /// **'Take a picture every'**
  String get settingsInterval;

  /// No description provided for @settingsIntervalOther.
  ///
  /// In en, this message translates to:
  /// **'Other…'**
  String get settingsIntervalOther;

  /// No description provided for @settingsIntervalDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Seconds between pictures'**
  String get settingsIntervalDialogTitle;

  /// No description provided for @settingsIntervalDialogHint.
  ///
  /// In en, this message translates to:
  /// **'{min} to {max}'**
  String settingsIntervalDialogHint(String min, String max);

  /// No description provided for @settingsQuality.
  ///
  /// In en, this message translates to:
  /// **'Picture quality'**
  String get settingsQuality;

  /// No description provided for @settingsScale.
  ///
  /// In en, this message translates to:
  /// **'Picture size'**
  String get settingsScale;

  /// No description provided for @percentValue.
  ///
  /// In en, this message translates to:
  /// **'{value}%'**
  String percentValue(String value);

  /// No description provided for @settingsStorage.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get settingsStorage;

  /// No description provided for @settingsRetention.
  ///
  /// In en, this message translates to:
  /// **'Keep pictures for'**
  String get settingsRetention;

  /// No description provided for @daysValue.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 day} other{{count} days}}'**
  String daysValue(int count);

  /// No description provided for @settingsCap.
  ///
  /// In en, this message translates to:
  /// **'Storage limit'**
  String get settingsCap;

  /// No description provided for @settingsCapHelp.
  ///
  /// In en, this message translates to:
  /// **'When pictures take more room than this, the oldest are deleted first.'**
  String get settingsCapHelp;

  /// No description provided for @settingsActiveHours.
  ///
  /// In en, this message translates to:
  /// **'Screen time per day, for the estimate'**
  String get settingsActiveHours;

  /// No description provided for @hoursValue.
  ///
  /// In en, this message translates to:
  /// **'{hours} h'**
  String hoursValue(String hours);

  /// No description provided for @estimateTitle.
  ///
  /// In en, this message translates to:
  /// **'Estimated storage'**
  String get estimateTitle;

  /// No description provided for @estimatePerPicture.
  ///
  /// In en, this message translates to:
  /// **'Per picture'**
  String get estimatePerPicture;

  /// No description provided for @estimatePerDay.
  ///
  /// In en, this message translates to:
  /// **'Per day'**
  String get estimatePerDay;

  /// No description provided for @estimatePerWeek.
  ///
  /// In en, this message translates to:
  /// **'Per week'**
  String get estimatePerWeek;

  /// No description provided for @estimateSteady.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, one{With 1 day kept} other{With {days} days kept}}'**
  String estimateSteady(int days);

  /// No description provided for @estimateBasisMeasured.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Based on the last picture taken on this device.} other{Based on the last {count} pictures taken on this device.}}'**
  String estimateBasisMeasured(int count);

  /// No description provided for @estimateBasisAssumed.
  ///
  /// In en, this message translates to:
  /// **'A rough guess until the first pictures are taken. Real sizes depend on what is on the screen.'**
  String get estimateBasisAssumed;

  /// No description provided for @estimateOverCap.
  ///
  /// In en, this message translates to:
  /// **'This is more than the storage limit of {cap}. Pictures will be deleted after about {days} days to stay within it.'**
  String estimateOverCap(String cap, String days);

  /// No description provided for @settingsSecurity.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get settingsSecurity;

  /// No description provided for @settingsChangePin.
  ///
  /// In en, this message translates to:
  /// **'Change PIN'**
  String get settingsChangePin;

  /// No description provided for @settingsPattern.
  ///
  /// In en, this message translates to:
  /// **'Unlock with a pattern'**
  String get settingsPattern;

  /// No description provided for @settingsPatternHelp.
  ///
  /// In en, this message translates to:
  /// **'A second way in. The PIN keeps working.'**
  String get settingsPatternHelp;

  /// No description provided for @settingsFingerprint.
  ///
  /// In en, this message translates to:
  /// **'Unlock with fingerprint'**
  String get settingsFingerprint;

  /// No description provided for @settingsFingerprintHelp.
  ///
  /// In en, this message translates to:
  /// **'The PIN keeps working.'**
  String get settingsFingerprintHelp;

  /// No description provided for @settingsFingerprintUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No fingerprint is set up on this device.'**
  String get settingsFingerprintUnavailable;

  /// No description provided for @settingsAutoLock.
  ///
  /// In en, this message translates to:
  /// **'Lock when left for'**
  String get settingsAutoLock;

  /// No description provided for @autoLockImmediately.
  ///
  /// In en, this message translates to:
  /// **'At once'**
  String get autoLockImmediately;

  /// No description provided for @enterCurrentPin.
  ///
  /// In en, this message translates to:
  /// **'Enter your current PIN'**
  String get enterCurrentPin;

  /// No description provided for @newPinTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a new PIN'**
  String get newPinTitle;

  /// No description provided for @pinChanged.
  ///
  /// In en, this message translates to:
  /// **'PIN changed.'**
  String get pinChanged;

  /// No description provided for @patternDraw.
  ///
  /// In en, this message translates to:
  /// **'Draw a pattern across at least {min} dots'**
  String patternDraw(int min);

  /// No description provided for @patternConfirm.
  ///
  /// In en, this message translates to:
  /// **'Draw the pattern again'**
  String get patternConfirm;

  /// No description provided for @patternMismatch.
  ///
  /// In en, this message translates to:
  /// **'The two patterns are not the same. Start again.'**
  String get patternMismatch;

  /// No description provided for @patternTooShort.
  ///
  /// In en, this message translates to:
  /// **'Connect at least {min} dots.'**
  String patternTooShort(int min);

  /// No description provided for @patternSaved.
  ///
  /// In en, this message translates to:
  /// **'Pattern saved.'**
  String get patternSaved;

  /// No description provided for @patternRemoved.
  ///
  /// In en, this message translates to:
  /// **'Pattern removed.'**
  String get patternRemoved;

  /// No description provided for @changeFailed.
  ///
  /// In en, this message translates to:
  /// **'The change could not be saved. Check that there is free storage.'**
  String get changeFailed;

  /// No description provided for @settingsAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearance;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'System language'**
  String get languageSystem;

  /// No description provided for @settingsTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsTheme;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @settingsAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsAbout;

  /// No description provided for @aboutVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String aboutVersion(String version);

  /// No description provided for @aboutPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Everything this app records stays on this device. The app makes no network connection of its own.'**
  String get aboutPrivacy;

  /// No description provided for @aboutDiagnostics.
  ///
  /// In en, this message translates to:
  /// **'Copy diagnostics'**
  String get aboutDiagnostics;

  /// No description provided for @aboutDiagnosticsHelp.
  ///
  /// In en, this message translates to:
  /// **'A short technical log for reporting a problem. It contains no pictures and no app names.'**
  String get aboutDiagnosticsHelp;

  /// No description provided for @diagnosticsCopied.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics copied.'**
  String get diagnosticsCopied;

  /// No description provided for @settingsData.
  ///
  /// In en, this message translates to:
  /// **'Stored data'**
  String get settingsData;

  /// No description provided for @settingsDeleteAll.
  ///
  /// In en, this message translates to:
  /// **'Delete all pictures'**
  String get settingsDeleteAll;

  /// No description provided for @settingsReset.
  ///
  /// In en, this message translates to:
  /// **'Reset the app'**
  String get settingsReset;

  /// No description provided for @settingsResetHelp.
  ///
  /// In en, this message translates to:
  /// **'Deletes every picture and the PIN.'**
  String get settingsResetHelp;

  /// No description provided for @deletedAll.
  ///
  /// In en, this message translates to:
  /// **'All pictures were deleted.'**
  String get deletedAll;

  /// No description provided for @deleteFailed.
  ///
  /// In en, this message translates to:
  /// **'The pictures could not be deleted. Try again.'**
  String get deleteFailed;

  /// No description provided for @durationHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String durationHoursMinutes(String hours, String minutes);

  /// No description provided for @durationMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String durationMinutes(String minutes);

  /// No description provided for @durationMinutesSeconds.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min {seconds} s'**
  String durationMinutesSeconds(String minutes, String seconds);

  /// No description provided for @durationSeconds.
  ///
  /// In en, this message translates to:
  /// **'{seconds} s'**
  String durationSeconds(String seconds);

  /// No description provided for @sizeBytes.
  ///
  /// In en, this message translates to:
  /// **'{value} B'**
  String sizeBytes(String value);

  /// No description provided for @sizeKb.
  ///
  /// In en, this message translates to:
  /// **'{value} KB'**
  String sizeKb(String value);

  /// No description provided for @sizeMb.
  ///
  /// In en, this message translates to:
  /// **'{value} MB'**
  String sizeMb(String value);

  /// No description provided for @sizeGb.
  ///
  /// In en, this message translates to:
  /// **'{value} GB'**
  String sizeGb(String value);

  /// No description provided for @projectOpenTitle.
  ///
  /// In en, this message translates to:
  /// **'Developer, contact and support'**
  String get projectOpenTitle;

  /// No description provided for @projectOpenHelp.
  ///
  /// In en, this message translates to:
  /// **'Who makes Ayna, how to reach them, and how to support it.'**
  String get projectOpenHelp;

  /// No description provided for @projectScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Developer and support'**
  String get projectScreenTitle;

  /// No description provided for @projectAuthorTitle.
  ///
  /// In en, this message translates to:
  /// **'About the developer'**
  String get projectAuthorTitle;

  /// No description provided for @projectAuthorIntro.
  ///
  /// In en, this message translates to:
  /// **'Ayna is made and maintained by an independent developer. Get in touch to report a problem, suggest something or work together.'**
  String get projectAuthorIntro;

  /// No description provided for @projectContactName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get projectContactName;

  /// No description provided for @projectContactGithub.
  ///
  /// In en, this message translates to:
  /// **'GitHub'**
  String get projectContactGithub;

  /// No description provided for @projectContactTelegram.
  ///
  /// In en, this message translates to:
  /// **'Telegram'**
  String get projectContactTelegram;

  /// No description provided for @projectContactEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get projectContactEmail;

  /// No description provided for @projectContactPhone.
  ///
  /// In en, this message translates to:
  /// **'Mobile'**
  String get projectContactPhone;

  /// No description provided for @projectPhoneNote.
  ///
  /// In en, this message translates to:
  /// **'Calls and text messages only from Iran. From outside Iran, please use Telegram.'**
  String get projectPhoneNote;

  /// No description provided for @projectCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get projectCopy;

  /// No description provided for @projectCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied.'**
  String get projectCopied;

  /// No description provided for @projectCopyFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not copy.'**
  String get projectCopyFailed;

  /// No description provided for @supportTitle.
  ///
  /// In en, this message translates to:
  /// **'Support the project'**
  String get supportTitle;

  /// No description provided for @supportIntro.
  ///
  /// In en, this message translates to:
  /// **'If Ayna is useful to you and you would like to help it keep growing, you can use one of the ways below. Support is entirely optional and any amount is appreciated.'**
  String get supportIntro;

  /// No description provided for @supportAvailableIn.
  ///
  /// In en, this message translates to:
  /// **'Can be used in:'**
  String get supportAvailableIn;

  /// No description provided for @supportCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Iranian bank card'**
  String get supportCardTitle;

  /// No description provided for @supportCardCountries.
  ///
  /// In en, this message translates to:
  /// **'Iran only: Iranian bank cards on the Shetab network. It cannot be paid from outside Iran; use the cryptocurrency option instead.'**
  String get supportCardCountries;

  /// No description provided for @supportCardNumberLabel.
  ///
  /// In en, this message translates to:
  /// **'Card number'**
  String get supportCardNumberLabel;

  /// No description provided for @supportCryptoTitle.
  ///
  /// In en, this message translates to:
  /// **'USDT (Tether) cryptocurrency'**
  String get supportCryptoTitle;

  /// No description provided for @supportCryptoCountries.
  ///
  /// In en, this message translates to:
  /// **'All countries: from anywhere a crypto wallet or exchange is available, with no bank card needed.'**
  String get supportCryptoCountries;

  /// No description provided for @supportCryptoNetworkLabel.
  ///
  /// In en, this message translates to:
  /// **'Network'**
  String get supportCryptoNetworkLabel;

  /// No description provided for @supportCryptoNetworkValue.
  ///
  /// In en, this message translates to:
  /// **'BEP20 (BNB Smart Chain, also called BSC)'**
  String get supportCryptoNetworkValue;

  /// No description provided for @supportCryptoAddressLabel.
  ///
  /// In en, this message translates to:
  /// **'Wallet address'**
  String get supportCryptoAddressLabel;

  /// No description provided for @supportCryptoWarning.
  ///
  /// In en, this message translates to:
  /// **'Send only USDT over the BEP20 network. Sending another coin, or using another network, to this address loses the money.'**
  String get supportCryptoWarning;

  /// No description provided for @supportCheckNote.
  ///
  /// In en, this message translates to:
  /// **'Before paying, compare the number or address with the project\'s official page on GitHub. Thank you for your support.'**
  String get supportCheckNote;

  /// No description provided for @projectLicenceNote.
  ///
  /// In en, this message translates to:
  /// **'This app is released under the MIT licence: you may use, change and share it freely.'**
  String get projectLicenceNote;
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
      <String>['ar', 'en', 'fa'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
    case 'fa':
      return AppLocalizationsFa();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
