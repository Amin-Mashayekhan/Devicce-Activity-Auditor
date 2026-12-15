// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Persian (`fa`).
class AppLocalizationsFa extends AppLocalizations {
  AppLocalizationsFa([String locale = 'fa']) : super(locale);

  @override
  String get appTitle => 'آینا';

  @override
  String get homeLockNow => 'قفل کردن برنامه';

  @override
  String get navHome => 'خانه';

  @override
  String get navCaptures => 'تصویرها';

  @override
  String get navUsage => 'استفاده از برنامه‌ها';

  @override
  String get navSettings => 'تنظیمات';

  @override
  String get actionContinue => 'ادامه';

  @override
  String get actionCancel => 'انصراف';

  @override
  String get actionDelete => 'حذف';

  @override
  String get actionRetry => 'تلاش دوباره';

  @override
  String get actionClose => 'بستن';

  @override
  String get actionDismiss => 'باشه';

  @override
  String get actionSave => 'ذخیره';

  @override
  String get actionBack => 'بازگشت';

  @override
  String get onboardingTitle => 'پیش از شروع';

  @override
  String get onboardingIntro =>
      'این برنامه برای مالک این دستگاه، از آنچه روی دستگاه می‌گذرد گزارش نگه می‌دارد.';

  @override
  String get onboardingRecordsTitle => 'چه چیزی ثبت می‌شود';

  @override
  String get onboardingRecordsScreens =>
      'تصویری از صفحه، با فاصله‌ای که خودتان تعیین می‌کنید و فقط وقتی ثبت را روشن کرده باشید.';

  @override
  String get onboardingRecordsUsage =>
      'اینکه کدام برنامه‌ها و چه مدت باز بوده‌اند؛ از گزارش خودِ سیستم خوانده می‌شود.';

  @override
  String get onboardingStaysTitle => 'کجا می‌ماند';

  @override
  String get onboardingStaysLocal =>
      'همه‌چیز روی همین دستگاه می‌ماند. حساب کاربری وجود ندارد و برنامه چیزی به جایی نمی‌فرستد.';

  @override
  String get onboardingStaysDeleted =>
      'تصویرها پس از تعداد روزی که تعیین می‌کنید خودبه‌خود حذف می‌شوند.';

  @override
  String get onboardingVisibleTitle => 'هیچ‌وقت پنهان نیست';

  @override
  String get onboardingVisibleAndroid =>
      'تا وقتی ثبت روشن است، اندروید نشانهٔ ضبط صفحه را در نوار وضعیت نشان می‌دهد و این برنامه یک اعلان ثابت دارد. هیچ‌کدام را نمی‌شود خاموش کرد.';

  @override
  String get onboardingVisibleBrowser =>
      'تا وقتی ثبت روشن است، مرورگر نشانهٔ هم‌رسانی خودش را نشان می‌دهد. ثبت فقط تا وقتی این برگه باز است ادامه دارد.';

  @override
  String get onboardingVisibleDesktop =>
      'تا وقتی ثبت روشن است، همین پنجره آن را نشان می‌دهد. ثبت فقط تا وقتی این پنجره باز است ادامه دارد.';

  @override
  String titleCapturing(String app) {
    return '● در حال ثبت · $app';
  }

  @override
  String get onboardingConsent =>
      'هر کسی که از این دستگاه استفاده می‌کند می‌داند که فعالیت آن ثبت می‌شود.';

  @override
  String get onboardingConsentNote =>
      'ثبت فعالیت دیگران بدون اطلاع آن‌ها در بسیاری از جاها خلاف قانون است و این برنامه برای چنین کاری ساخته نشده است.';

  @override
  String get pinCreateTitle => 'یک رمز عددی انتخاب کنید';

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

    return 'این رمز برنامه را باز می‌کند. بین $minString تا $maxString رقم باشد. رمز بلندتر امن‌تر است.';
  }

  @override
  String get pinConfirmTitle => 'رمز را دوباره وارد کنید';

  @override
  String get pinMismatch => 'دو رمز یکسان نیستند. از اول شروع کنید.';

  @override
  String pinTooShort(int min) {
    final intl.NumberFormat minNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String minString = minNumberFormat.format(min);

    return 'دست‌کم $minString رقم وارد کنید.';
  }

  @override
  String get pinNoRecovery =>
      'رمز فراموش‌شده قابل بازیابی نیست. در آن صورت فقط می‌توان برنامه را بازنشانی کرد که همهٔ تصویرها را حذف می‌کند.';

  @override
  String get pinSaveFailed =>
      'رمز ذخیره نشد. مطمئن شوید دستگاه فضای خالی دارد و دوباره تلاش کنید.';

  @override
  String pinDigitsEntered(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString رقم وارد شده',
      zero: 'رقمی وارد نشده',
    );
    return '$_temp0';
  }

  @override
  String get pinBackspace => 'حذف آخرین رقم';

  @override
  String get pinSubmit => 'تأیید';

  @override
  String get pinWorking => 'در حال بررسی…';

  @override
  String get lockTitlePin => 'رمز عددی را وارد کنید';

  @override
  String get lockTitlePattern => 'الگو را بکشید';

  @override
  String get lockWrongPin => 'رمز نادرست است.';

  @override
  String get lockWrongPattern => 'الگو نادرست است.';

  @override
  String lockAttemptsLeft(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString تلاش دیگر تا زمان انتظار.',
    );
    return '$_temp0';
  }

  @override
  String lockWait(String time) {
    return 'تلاش نادرست زیاد بود. $time دیگر دوباره تلاش کنید.';
  }

  @override
  String get lockUsePin => 'با رمز عددی';

  @override
  String get lockUsePattern => 'با الگو';

  @override
  String get lockUseFingerprint => 'با اثر انگشت';

  @override
  String get lockFingerprintFailed =>
      'اثر انگشت پذیرفته نشد. از رمز عددی استفاده کنید.';

  @override
  String get lockBiometricReason => 'باز کردن آینا';

  @override
  String get lockForgot => 'رمز را فراموش کرده‌اید؟';

  @override
  String get resetTitle => 'برنامه بازنشانی شود؟';

  @override
  String get resetBody =>
      'رمز فراموش‌شده قابل بازیابی نیست. بازنشانی، همهٔ تصویرهای ذخیره‌شده و رمز را حذف می‌کند. این کار برگشت‌پذیر نیست.';

  @override
  String get resetConfirm => 'حذف همه‌چیز و بازنشانی';

  @override
  String get resetFailed =>
      'بازنشانی کامل نشد. چیزی باز نشده است. دوباره تلاش کنید.';

  @override
  String patternPadLabel(int min) {
    final intl.NumberFormat minNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String minString = minNumberFormat.format(min);

    return 'صفحهٔ الگو. انگشت را روی دست‌کم $minString نقطه بکشید.';
  }

  @override
  String get homeCaptureOn => 'ثبت روشن است';

  @override
  String get homeCaptureOff => 'ثبت خاموش است';

  @override
  String get homeCaptureStarting => 'در حال شروع…';

  @override
  String get homeStart => 'شروع ثبت';

  @override
  String get homeStop => 'توقف ثبت';

  @override
  String homeSessionLine(String time) {
    return 'از $time';
  }

  @override
  String homeSessionCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString تصویر در این نوبت',
      zero: 'هنوز تصویری در این نوبت گرفته نشده',
    );
    return '$_temp0';
  }

  @override
  String get homeExplainAndroid =>
      'اندروید برای ضبط کل صفحه اجازه می‌خواهد. تا وقتی ثبت روشن است، یک نشانه در نوار وضعیت و یک اعلان دیده می‌شود. با قفل شدن صفحه ممکن است اندروید ثبت را پایان دهد؛ ثبت هیچ‌وقت خودبه‌خود دوباره شروع نمی‌شود.';

  @override
  String get homeExplainBrowser =>
      'مرورگر می‌پرسد کدام صفحه، پنجره یا برگه هم‌رسانی شود و تا پایان آن، نشانهٔ هم‌رسانی را نشان می‌دهد. ثبت فقط تا وقتی این برگه باز است ادامه دارد.';

  @override
  String get homeExplainDesktop =>
      'تا وقتی این پنجره باز است از صفحهٔ اصلی تصویر گرفته می‌شود و همین پنجره روشن بودن ثبت را نشان می‌دهد. بستن پنجره ثبت را متوقف می‌کند.';

  @override
  String get homeNoCapture => 'ثبت صفحه روی این دستگاه در دسترس نیست.';

  @override
  String homeEvery(String interval) {
    return 'هر $interval یک تصویر';
  }

  @override
  String stopReasonSystem(String time) {
    return 'ثبت در ساعت $time به‌دست سیستم پایان یافت؛ مثلاً چون صفحه قفل شد یا هم‌رسانی متوقف شد. ثبت خودبه‌خود دوباره شروع نمی‌شود.';
  }

  @override
  String stopReasonStorage(String time) {
    return 'ثبت در ساعت $time متوقف شد چون فضای خالی نمانده است. کمی فضا آزاد کنید یا سقف حافظه را کم کنید و دوباره شروع کنید.';
  }

  @override
  String stopReasonError(String time) {
    return 'ثبت در ساعت $time متوقف شد چون گرفتن یا ذخیرهٔ تصویر ممکن نبود. دوباره شروع کنید؛ اگر تکرار شد، گزارش فنی را از تنظیمات کپی کنید.';
  }

  @override
  String get startDenied => 'اجازه داده نشد؛ بنابراین چیزی ثبت نمی‌شود.';

  @override
  String get startDeniedAndroid =>
      'اجازه داده نشد؛ بنابراین چیزی ثبت نمی‌شود. ثبت به اشتراک‌گذاری صفحه و اعلان خودش نیاز دارد: بررسی کنید که اعلان‌های این برنامه مجاز باشند.';

  @override
  String get startUnsupported => 'ثبت صفحه اینجا در دسترس نیست.';

  @override
  String get startUnsupportedDesktop =>
      'هیچ ابزار عکس‌برداری از صفحه روی این رایانه پیدا نشد؛ بنابراین چیزی ثبت نمی‌شود.';

  @override
  String get startFailed => 'ثبت شروع نشد. دوباره تلاش کنید.';

  @override
  String get statStored => 'تصویرهای ذخیره‌شده';

  @override
  String get statStorage => 'حافظهٔ مصرف‌شده';

  @override
  String statStorageOf(String used, String cap) {
    return '$used از $cap';
  }

  @override
  String get statOldest => 'قدیمی‌ترین تصویر';

  @override
  String get statNone => 'ندارد';

  @override
  String homeRetentionLine(int days) {
    final intl.NumberFormat daysNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String daysString = daysNumberFormat.format(days);

    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'تصویرها پس از $daysString روز حذف می‌شوند.',
    );
    return '$_temp0';
  }

  @override
  String get homeRetentionClosedNote =>
      'حذف خودکار تا وقتی این برنامه باز است انجام می‌شود.';

  @override
  String get noticeSettingsDamaged =>
      'پروندهٔ تنظیمات خوانده نشد و برنامه با تنظیمات پیش‌فرض کار می‌کند. برای اینکه تصویری به اشتباه پاک نشود، تا این پیام را نبندید هیچ تصویر قدیمی پاک نمی‌شود. اول تنظیمات را بررسی کنید.';

  @override
  String get noticeSettingsNotSaved =>
      'آخرین تغییر شما ذخیره نشد و با بستن برنامه از دست می‌رود. فضای خالی دستگاه را بررسی کنید.';

  @override
  String get noticePasscodeDamaged =>
      'پروندهٔ رمز خوانده نشد. آن پرونده کنار گذاشته شد و باید رمز تازه‌ای بسازید.';

  @override
  String get passcodeProblemTitle => 'پروندهٔ رمز خوانده نمی‌شود';

  @override
  String get passcodeProblemBody =>
      'برنامه رمز را در پرونده‌ای نگه می‌دارد که الان خوانده نمی‌شود، یا با اینکه هنوز تصویری ذخیره است پیدا نمی‌شود. بدون آن تصاویر باز نمی‌شوند. اگر دستگاه مشغول بود یا تازه از پشتیبان بازگردانده شده، دوباره امتحان کنید. وگرنه تنها راه، پاک کردن همهٔ تصاویر و شروع دوباره است.';

  @override
  String get passcodeProblemReset => 'پاک کردن همه‌چیز و شروع دوباره';

  @override
  String get passcodeProblemResetBody =>
      'این کار همهٔ تصاویر ذخیره‌شده را پاک می‌کند و برنامه را با رمزی تازه از نو راه می‌اندازد. برگشت‌پذیر نیست.';

  @override
  String get passcodeProblemStill => 'پروندهٔ رمز هنوز خوانده نمی‌شود.';

  @override
  String get galleryEmptyTitle => 'هنوز تصویری نیست';

  @override
  String get galleryEmptyBody => 'با روشن شدن ثبت، تصویرها اینجا دیده می‌شوند.';

  @override
  String get galleryToday => 'امروز';

  @override
  String get galleryYesterday => 'دیروز';

  @override
  String galleryCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString تصویر',
    );
    return '$_temp0';
  }

  @override
  String get galleryDeleteAll => 'حذف همهٔ تصویرها';

  @override
  String galleryDeleteAllConfirm(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'هر $countString تصویر ذخیره‌شده حذف شود؟ این کار برگشت‌پذیر نیست.',
    );
    return '$_temp0';
  }

  @override
  String get galleryLoadError => 'فهرست تصویرها خوانده نشد.';

  @override
  String get galleryRefresh => 'تازه‌سازی';

  @override
  String get viewerTitle => 'تصویر';

  @override
  String get viewerDeleteConfirm =>
      'این تصویر حذف شود؟ این کار برگشت‌پذیر نیست.';

  @override
  String viewerInfo(String width, String height, String size) {
    return '$width × $height · $size';
  }

  @override
  String get viewerPrevious => 'تصویر تازه‌تر';

  @override
  String get viewerNext => 'تصویر قدیمی‌تر';

  @override
  String get imageLocked => 'برای دیدن تصویرها رمز عددی را وارد کنید.';

  @override
  String get imageDamaged => 'این تصویر باز نمی‌شود.';

  @override
  String get imageMissing => 'این تصویر حذف شده است.';

  @override
  String captureSemantics(String time) {
    return 'تصویر گرفته‌شده در $time';
  }

  @override
  String get usageWindowDay => '۲۴ ساعت گذشته';

  @override
  String get usageWindowTwoDays => '۴۸ ساعت گذشته';

  @override
  String get usageAccessTitle => 'دسترسی به آمار استفاده خاموش است';

  @override
  String get usageAccessBody =>
      'برای فهرست کردن برنامه‌های استفاده‌شده، باید در تنظیمات اندروید «دسترسی به میزان استفاده» را برای این برنامه روشن کنید. فقط زمان باز شدن برنامه‌ها خوانده می‌شود، نه چیزی از درون آن‌ها.';

  @override
  String get usageOpenSettings => 'باز کردن تنظیمات دسترسی';

  @override
  String get usageEmptyTitle => 'استفاده‌ای ثبت نشده';

  @override
  String get usageEmptyBody => 'سیستم برای این بازه گزارشی از برنامه‌ها ندارد.';

  @override
  String usageTotal(String duration) {
    return 'کل زمان در برنامه‌ها: $duration';
  }

  @override
  String usageSessions(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString بار باز شده',
    );
    return '$_temp0';
  }

  @override
  String get usageOngoing => 'هم‌اکنون باز است';

  @override
  String get usageLoadError => 'گزارش استفاده خوانده نشد.';

  @override
  String get usageNote => 'سیستم این گزارش را فقط چند روز نگه می‌دارد.';

  @override
  String get usageSessionsTitle => 'به ترتیب زمان';

  @override
  String get usageTotalsTitle => 'به تفکیک برنامه';

  @override
  String get settingsCapture => 'ثبت';

  @override
  String get settingsInterval => 'فاصلهٔ تصویرها';

  @override
  String get settingsIntervalOther => 'مقدار دیگر…';

  @override
  String get settingsIntervalDialogTitle => 'فاصلهٔ تصویرها به ثانیه';

  @override
  String settingsIntervalDialogHint(String min, String max) {
    return '$min تا $max';
  }

  @override
  String get settingsQuality => 'کیفیت تصویر';

  @override
  String get settingsScale => 'اندازهٔ تصویر';

  @override
  String percentValue(String value) {
    return '$value٪';
  }

  @override
  String get settingsStorage => 'حافظه';

  @override
  String get settingsRetention => 'مدت نگه‌داری تصویرها';

  @override
  String daysValue(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString روز',
    );
    return '$_temp0';
  }

  @override
  String get settingsCap => 'سقف حافظه';

  @override
  String get settingsCapHelp =>
      'وقتی تصویرها بیش از این جا بگیرند، قدیمی‌ترها زودتر حذف می‌شوند.';

  @override
  String get settingsActiveHours => 'زمان روشن بودن صفحه در روز (برای تخمین)';

  @override
  String hoursValue(String hours) {
    return '$hours ساعت';
  }

  @override
  String get estimateTitle => 'تخمین مصرف حافظه';

  @override
  String get estimatePerPicture => 'هر تصویر';

  @override
  String get estimatePerDay => 'در روز';

  @override
  String get estimatePerWeek => 'در هفته';

  @override
  String estimateSteady(int days) {
    final intl.NumberFormat daysNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String daysString = daysNumberFormat.format(days);

    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'با نگه‌داری $daysString روز',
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
      other: 'بر پایهٔ $countString تصویر آخرِ گرفته‌شده روی این دستگاه.',
      one: 'بر پایهٔ آخرین تصویر گرفته‌شده روی این دستگاه.',
    );
    return '$_temp0';
  }

  @override
  String get estimateBasisAssumed =>
      'تا گرفته شدن اولین تصویرها این فقط یک برآورد تقریبی است. اندازهٔ واقعی به محتوای صفحه بستگی دارد.';

  @override
  String estimateOverCap(String cap, String days) {
    return 'این مقدار از سقف حافظه ($cap) بیشتر است. برای ماندن زیر سقف، تصویرها پس از حدود $days روز حذف می‌شوند.';
  }

  @override
  String get settingsSecurity => 'امنیت';

  @override
  String get settingsChangePin => 'تغییر رمز عددی';

  @override
  String get settingsPattern => 'باز کردن با الگو';

  @override
  String get settingsPatternHelp =>
      'راه دوم برای ورود. رمز عددی همچنان کار می‌کند.';

  @override
  String get settingsFingerprint => 'باز کردن با اثر انگشت';

  @override
  String get settingsFingerprintHelp => 'رمز عددی همچنان کار می‌کند.';

  @override
  String get settingsFingerprintUnavailable =>
      'روی این دستگاه اثر انگشتی تعریف نشده است.';

  @override
  String get settingsAutoLock => 'قفل شدن پس از ترک برنامه';

  @override
  String get autoLockImmediately => 'بلافاصله';

  @override
  String get enterCurrentPin => 'رمز عددی فعلی را وارد کنید';

  @override
  String get newPinTitle => 'رمز عددی تازه را انتخاب کنید';

  @override
  String get pinChanged => 'رمز عددی تغییر کرد.';

  @override
  String patternDraw(int min) {
    final intl.NumberFormat minNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String minString = minNumberFormat.format(min);

    return 'الگویی روی دست‌کم $minString نقطه بکشید';
  }

  @override
  String get patternConfirm => 'الگو را دوباره بکشید';

  @override
  String get patternMismatch => 'دو الگو یکسان نیستند. از اول شروع کنید.';

  @override
  String patternTooShort(int min) {
    final intl.NumberFormat minNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String minString = minNumberFormat.format(min);

    return 'دست‌کم $minString نقطه را به هم وصل کنید.';
  }

  @override
  String get patternSaved => 'الگو ذخیره شد.';

  @override
  String get patternRemoved => 'الگو حذف شد.';

  @override
  String get changeFailed => 'تغییر ذخیره نشد. فضای خالی دستگاه را بررسی کنید.';

  @override
  String get settingsAppearance => 'ظاهر';

  @override
  String get settingsLanguage => 'زبان';

  @override
  String get languageSystem => 'زبان سیستم';

  @override
  String get settingsTheme => 'پوسته';

  @override
  String get themeSystem => 'مطابق سیستم';

  @override
  String get themeLight => 'روشن';

  @override
  String get themeDark => 'تیره';

  @override
  String get settingsAbout => 'درباره';

  @override
  String aboutVersion(String version) {
    return 'نسخهٔ $version';
  }

  @override
  String get aboutPrivacy =>
      'هر چه این برنامه ثبت می‌کند روی همین دستگاه می‌ماند. برنامه خودش هیچ اتصال شبکه‌ای برقرار نمی‌کند.';

  @override
  String get aboutDiagnostics => 'کپی گزارش فنی';

  @override
  String get aboutDiagnosticsHelp =>
      'گزارشی کوتاه برای اعلام مشکل. هیچ تصویری و نام هیچ برنامه‌ای در آن نیست.';

  @override
  String get diagnosticsCopied => 'گزارش فنی کپی شد.';

  @override
  String get settingsData => 'داده‌های ذخیره‌شده';

  @override
  String get settingsDeleteAll => 'حذف همهٔ تصویرها';

  @override
  String get settingsReset => 'بازنشانی برنامه';

  @override
  String get settingsResetHelp => 'همهٔ تصویرها و رمز را حذف می‌کند.';

  @override
  String get deletedAll => 'همهٔ تصویرها حذف شدند.';

  @override
  String get deleteFailed => 'تصویرها حذف نشدند. دوباره تلاش کنید.';

  @override
  String durationHoursMinutes(String hours, String minutes) {
    return '$hours ساعت و $minutes دقیقه';
  }

  @override
  String durationMinutes(String minutes) {
    return '$minutes دقیقه';
  }

  @override
  String durationMinutesSeconds(String minutes, String seconds) {
    return '$minutes دقیقه و $seconds ثانیه';
  }

  @override
  String durationSeconds(String seconds) {
    return '$seconds ثانیه';
  }

  @override
  String sizeBytes(String value) {
    return '$value بایت';
  }

  @override
  String sizeKb(String value) {
    return '$value کیلوبایت';
  }

  @override
  String sizeMb(String value) {
    return '$value مگابایت';
  }

  @override
  String sizeGb(String value) {
    return '$value گیگابایت';
  }

  @override
  String get projectOpenTitle => 'سازنده، راه تماس و حمایت';

  @override
  String get projectOpenHelp =>
      'چه کسی آینا را می‌سازد، چطور با او تماس بگیرید و چطور از آن حمایت کنید.';

  @override
  String get projectScreenTitle => 'سازنده و حمایت';

  @override
  String get projectAuthorTitle => 'درباره‌ی سازنده';

  @override
  String get projectAuthorIntro =>
      'آینا را یک توسعه‌دهنده‌ی مستقل می‌سازد و نگهداری می‌کند. برای گزارش مشکل، پیشنهاد یا همکاری با من در تماس باشید.';

  @override
  String get projectContactName => 'نام';

  @override
  String get projectContactGithub => 'GitHub';

  @override
  String get projectContactTelegram => 'تلگرام';

  @override
  String get projectContactEmail => 'ایمیل';

  @override
  String get projectContactPhone => 'موبایل';

  @override
  String get projectPhoneNote =>
      'تماس و پیامک فقط از داخل ایران. از خارج از ایران فقط تلگرام.';

  @override
  String get projectCopy => 'کپی';

  @override
  String get projectCopied => 'کپی شد.';

  @override
  String get projectCopyFailed => 'رونوشت انجام نشد.';

  @override
  String get supportTitle => 'حمایت مالی';

  @override
  String get supportIntro =>
      'اگر آینا برایتان مفید است و خواستید از ادامه‌ی توسعه‌ی آن حمایت کنید، از یکی از راه‌های زیر استفاده کنید. حمایت کاملاً اختیاری است و از هر مبلغی سپاسگزارم.';

  @override
  String get supportAvailableIn => 'قابل استفاده در:';

  @override
  String get supportCardTitle => 'کارت بانکی ایران';

  @override
  String get supportCardCountries =>
      'فقط ایران: کارت‌های بانکی ایرانی عضو شبکه‌ی شتاب. از خارج از ایران با این کارت نمی‌شود پرداخت کرد؛ از رمزارز استفاده کنید.';

  @override
  String get supportCardNumberLabel => 'شماره‌ی کارت';

  @override
  String get supportCryptoTitle => 'رمزارز USDT (تتر)';

  @override
  String get supportCryptoCountries =>
      'همه‌ی کشورها: از هر جا که کیف پول یا صرافی رمزارز در دسترس باشد، بدون نیاز به کارت بانکی.';

  @override
  String get supportCryptoNetworkLabel => 'شبکه';

  @override
  String get supportCryptoNetworkValue => 'BEP20 (BNB Smart Chain یا BSC)';

  @override
  String get supportCryptoAddressLabel => 'آدرس کیف پول';

  @override
  String get supportCryptoWarning =>
      'فقط USDT را از طریق شبکه‌ی BEP20 بفرستید. ارسال رمزارز دیگر یا ارسال از شبکه‌ی دیگر به این آدرس باعث از دست رفتن مبلغ می‌شود.';

  @override
  String get supportCheckNote =>
      'پیش از پرداخت، شماره یا آدرس را با نشانی رسمی پروژه در GitHub هم تطبیق دهید. ممنون از حمایت شما.';

  @override
  String get projectLicenceNote =>
      'این برنامه با مجوز MIT منتشر شده است: می‌توانید آزادانه از آن استفاده کنید، آن را تغییر دهید و پخش کنید.';
}
