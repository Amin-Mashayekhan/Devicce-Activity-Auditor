// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'آينا';

  @override
  String get homeLockNow => 'قفل التطبيق';

  @override
  String get navHome => 'الرئيسية';

  @override
  String get navCaptures => 'الصور';

  @override
  String get navUsage => 'استخدام التطبيقات';

  @override
  String get navSettings => 'الإعدادات';

  @override
  String get actionContinue => 'متابعة';

  @override
  String get actionCancel => 'إلغاء';

  @override
  String get actionDelete => 'حذف';

  @override
  String get actionRetry => 'إعادة المحاولة';

  @override
  String get actionClose => 'إغلاق';

  @override
  String get actionDismiss => 'تجاهل';

  @override
  String get actionSave => 'حفظ';

  @override
  String get actionBack => 'رجوع';

  @override
  String get onboardingTitle => 'قبل أن تبدأ';

  @override
  String get onboardingIntro =>
      'يحتفظ هذا التطبيق بسجلّ لما يحدث على هذا الجهاز، لصاحب الجهاز.';

  @override
  String get onboardingRecordsTitle => 'ما الذي يسجّله';

  @override
  String get onboardingRecordsScreens =>
      'صورة للشاشة كل فترة تختارها، فقط ما دمت قد شغّلت التسجيل.';

  @override
  String get onboardingRecordsUsage =>
      'التطبيقات التي فُتحت ومدة استخدامها، من سجلّ النظام نفسه.';

  @override
  String get onboardingStaysTitle => 'أين يبقى';

  @override
  String get onboardingStaysLocal =>
      'يبقى كل شيء على هذا الجهاز. لا يوجد حساب، ولا يرسل التطبيق أي شيء إلى أي مكان.';

  @override
  String get onboardingStaysDeleted =>
      'تُحذف الصور تلقائيًا بعد عدد الأيام الذي تختاره.';

  @override
  String get onboardingVisibleTitle => 'لا يختفي أبدًا';

  @override
  String get onboardingVisibleAndroid =>
      'ما دام التسجيل يعمل، يعرض أندرويد علامة تسجيل الشاشة في شريط الحالة، ويعرض هذا التطبيق إشعارًا دائمًا. لا يمكن إخفاء أيٍّ منهما.';

  @override
  String get onboardingVisibleBrowser =>
      'ما دام التسجيل يعمل، يعرض المتصفح علامة المشاركة الخاصة به. يعمل التسجيل فقط ما دامت علامة التبويب هذه مفتوحة.';

  @override
  String get onboardingVisibleDesktop =>
      'ما دام التسجيل يعمل، تُظهر هذه النافذة ذلك. يعمل التسجيل فقط ما دامت هذه النافذة مفتوحة.';

  @override
  String titleCapturing(String app) {
    return '● جارٍ التسجيل · $app';
  }

  @override
  String get onboardingConsent => 'كل من يستخدم هذا الجهاز يعلم أنه يُسجَّل.';

  @override
  String get onboardingConsentNote =>
      'تسجيل الأشخاص دون علمهم مخالف للقانون في أماكن كثيرة، وليس هذا ما صُمّم التطبيق من أجله.';

  @override
  String get pinCreateTitle => 'اختر رمزًا سريًا';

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

    return 'الرمز السري يفتح هذا التطبيق. استخدم من $minString إلى $maxString أرقام. كلما طال الرمز كانت الحماية أفضل.';
  }

  @override
  String get pinConfirmTitle => 'أدخل الرمز السري مرة أخرى';

  @override
  String get pinMismatch => 'الرمزان غير متطابقين. ابدأ من جديد.';

  @override
  String pinTooShort(int min) {
    final intl.NumberFormat minNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String minString = minNumberFormat.format(min);

    return 'استخدم $minString أرقام على الأقل.';
  }

  @override
  String get pinNoRecovery =>
      'لا يمكن استعادة رمز سري منسيّ. عندها لا يبقى إلا إعادة ضبط التطبيق، وهذا يحذف كل الصور.';

  @override
  String get pinSaveFailed =>
      'تعذّر حفظ الرمز السري. تأكّد من وجود مساحة تخزين فارغة على الجهاز، ثم حاول مرة أخرى.';

  @override
  String pinDigitsEntered(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'أُدخل $countString رقم',
      many: 'أُدخل $countString رقمًا',
      few: 'أُدخلت $countString أرقام',
      two: 'أُدخل رقمان',
      one: 'أُدخل رقم واحد',
      zero: 'لم يُدخَل أي رقم',
    );
    return '$_temp0';
  }

  @override
  String get pinBackspace => 'حذف آخر رقم';

  @override
  String get pinSubmit => 'تأكيد';

  @override
  String get pinWorking => 'جارٍ التحقق…';

  @override
  String get lockTitlePin => 'أدخل رمزك السري';

  @override
  String get lockTitlePattern => 'ارسم النقش';

  @override
  String get lockWrongPin => 'رمز سري خاطئ.';

  @override
  String get lockWrongPattern => 'نقش خاطئ.';

  @override
  String lockAttemptsLeft(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'بقيت $countString محاولة قبل فترة انتظار.',
      many: 'بقيت $countString محاولة قبل فترة انتظار.',
      few: 'بقيت $countString محاولات قبل فترة انتظار.',
      two: 'بقيت محاولتان قبل فترة انتظار.',
      one: 'بقيت محاولة واحدة قبل فترة انتظار.',
    );
    return '$_temp0';
  }

  @override
  String lockWait(String time) {
    return 'محاولات خاطئة كثيرة. حاول مرة أخرى بعد $time.';
  }

  @override
  String get lockUsePin => 'استخدام الرمز السري';

  @override
  String get lockUsePattern => 'استخدام النقش';

  @override
  String get lockUseFingerprint => 'استخدام بصمة الإصبع';

  @override
  String get lockFingerprintFailed => 'لم تُقبل البصمة. استخدم رمزك السري.';

  @override
  String get lockBiometricReason => 'فتح آينا';

  @override
  String get lockForgot => 'نسيت رمزك السري؟';

  @override
  String get resetTitle => 'إعادة ضبط التطبيق؟';

  @override
  String get resetBody =>
      'لا يمكن استعادة رمز سري منسيّ. إعادة الضبط تحذف كل الصور المحفوظة والرمز السري. لا يمكن التراجع عن ذلك.';

  @override
  String get resetConfirm => 'حذف كل شيء وإعادة الضبط';

  @override
  String get resetFailed =>
      'تعذّر إكمال إعادة الضبط. لم يُفتح أي شيء. حاول مرة أخرى.';

  @override
  String patternPadLabel(int min) {
    final intl.NumberFormat minNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String minString = minNumberFormat.format(min);

    return 'شبكة النقش. اسحب عبر $minString نقاط على الأقل.';
  }

  @override
  String get homeCaptureOn => 'التسجيل يعمل';

  @override
  String get homeCaptureOff => 'التسجيل متوقف';

  @override
  String get homeCaptureStarting => 'جارٍ البدء…';

  @override
  String get homeStart => 'بدء التسجيل';

  @override
  String get homeStop => 'إيقاف التسجيل';

  @override
  String homeSessionLine(String time) {
    return 'منذ $time';
  }

  @override
  String homeSessionCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString صورة في هذه الجلسة',
      many: '$countString صورة في هذه الجلسة',
      few: '$countString صور في هذه الجلسة',
      two: 'صورتان في هذه الجلسة',
      one: 'صورة واحدة في هذه الجلسة',
      zero: 'لا صور في هذه الجلسة بعد',
    );
    return '$_temp0';
  }

  @override
  String get homeExplainAndroid =>
      'سيطلب أندرويد الإذن بتسجيل الشاشة بأكملها. تبقى علامة في شريط الحالة وإشعارٌ ظاهرين ما دام التسجيل يعمل. عند قفل الشاشة قد يُنهي أندرويد التسجيل، ولا يُستأنف من تلقاء نفسه أبدًا.';

  @override
  String get homeExplainBrowser =>
      'سيسألك المتصفح أي شاشة أو نافذة أو علامة تبويب تريد مشاركتها، ويعرض علامة المشاركة طوال مدتها. يعمل التسجيل فقط ما دامت علامة التبويب هذه مفتوحة.';

  @override
  String get homeExplainDesktop =>
      'تُلتقط صورة للشاشة الرئيسية ما دامت هذه النافذة مفتوحة، وتُظهر النافذة أن التسجيل يعمل. إغلاق النافذة يوقفه.';

  @override
  String get homeNoCapture => 'تسجيل الشاشة غير متاح على هذا الجهاز.';

  @override
  String homeEvery(String interval) {
    return 'صورة كل $interval';
  }

  @override
  String stopReasonSystem(String time) {
    return 'أنهى النظام التسجيل عند $time، مثلًا لأن الشاشة قُفلت أو أُوقفت المشاركة. لا يُستأنف من تلقاء نفسه.';
  }

  @override
  String stopReasonStorage(String time) {
    return 'توقّف التسجيل عند $time لعدم وجود مساحة تخزين فارغة. أفرغ بعض المساحة أو خفّض حدّ التخزين، ثم ابدأ من جديد.';
  }

  @override
  String stopReasonError(String time) {
    return 'توقّف التسجيل عند $time لأنه تعذّر التقاط الصور أو حفظها. ابدأه من جديد؛ وإن تكرر ذلك فانسخ بيانات التشخيص من الإعدادات.';
  }

  @override
  String get startDenied => 'لم يُمنح الإذن، لذلك لا يُسجَّل أي شيء.';

  @override
  String get startDeniedAndroid =>
      'لم يُمنح الإذن، لذلك لا يُسجَّل أي شيء. يحتاج التسجيل إلى مشاركة الشاشة وإلى إشعاره: تأكّد من السماح بإشعارات هذا التطبيق.';

  @override
  String get startUnsupported => 'تسجيل الشاشة غير متاح هنا.';

  @override
  String get startUnsupportedDesktop =>
      'لم يُعثر على أداة لقطات شاشة على هذا الحاسوب، لذلك لا يمكن تسجيل أي شيء.';

  @override
  String get startFailed => 'تعذّر بدء التسجيل. حاول مرة أخرى.';

  @override
  String get statStored => 'الصور المحفوظة';

  @override
  String get statStorage => 'المساحة المستخدمة';

  @override
  String statStorageOf(String used, String cap) {
    return '$used من $cap';
  }

  @override
  String get statOldest => 'أقدم صورة';

  @override
  String get statNone => 'لا شيء';

  @override
  String homeRetentionLine(int days) {
    final intl.NumberFormat daysNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String daysString = daysNumberFormat.format(days);

    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'تُحذف الصور بعد $daysString يوم.',
      many: 'تُحذف الصور بعد $daysString يومًا.',
      few: 'تُحذف الصور بعد $daysString أيام.',
      two: 'تُحذف الصور بعد يومين.',
      one: 'تُحذف الصور بعد يوم واحد.',
    );
    return '$_temp0';
  }

  @override
  String get homeRetentionClosedNote =>
      'يجري الحذف ما دام هذا التطبيق مفتوحًا.';

  @override
  String get noticeSettingsDamaged =>
      'تعذّرت قراءة ملف الإعدادات، لذلك يعمل التطبيق بالإعدادات الافتراضية. ولكي لا تُحذف أي صورة خطأً، لن تُحذف الصور القديمة حتى تتجاهل هذه الرسالة. راجع الإعدادات أولًا.';

  @override
  String get noticeSettingsNotSaved =>
      'تعذّر حفظ تغييرك الأخير، وسيضيع عند إغلاق التطبيق. تأكّد من وجود مساحة تخزين فارغة.';

  @override
  String get noticePasscodeDamaged =>
      'تعذّرت قراءة ملف الرمز السري. نُقل جانبًا، ويلزم رمز سري جديد.';

  @override
  String get passcodeProblemTitle => 'لا يمكن قراءة ملف الرمز السري';

  @override
  String get passcodeProblemBody =>
      'يحفظ التطبيق رمزه السري في ملف تتعذّر قراءته الآن، أو أنه مفقود بينما لا تزال هناك صور محفوظة. وبدونه تبقى الصور مغلقة. إن كان الجهاز مشغولًا أو استُعيد للتوّ من نسخة احتياطية، فحاول مرة أخرى. وإلا فلا سبيل إلا حذف كل الصور والبدء من جديد.';

  @override
  String get passcodeProblemReset => 'حذف كل شيء والبدء من جديد';

  @override
  String get passcodeProblemResetBody =>
      'يحذف هذا كل الصور المحفوظة ويُعدّ التطبيق من جديد برمز سري جديد. لا يمكن التراجع عن ذلك.';

  @override
  String get passcodeProblemStill => 'لا تزال قراءة ملف الرمز السري متعذّرة.';

  @override
  String get galleryEmptyTitle => 'لا صور بعد';

  @override
  String get galleryEmptyBody => 'تظهر الصور هنا بعد تشغيل التسجيل.';

  @override
  String get galleryToday => 'اليوم';

  @override
  String get galleryYesterday => 'أمس';

  @override
  String galleryCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString صورة',
      many: '$countString صورة',
      few: '$countString صور',
      two: 'صورتان',
      one: 'صورة واحدة',
      zero: 'لا صور',
    );
    return '$_temp0';
  }

  @override
  String get galleryDeleteAll => 'حذف كل الصور';

  @override
  String galleryDeleteAllConfirm(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'حذف كل الصور المحفوظة وعددها $countString؟ لا يمكن التراجع عن ذلك.',
      many:
          'حذف كل الصور المحفوظة وعددها $countString؟ لا يمكن التراجع عن ذلك.',
      few: 'حذف كل الصور المحفوظة وعددها $countString؟ لا يمكن التراجع عن ذلك.',
      two: 'حذف الصورتين المحفوظتين؟ لا يمكن التراجع عن ذلك.',
      one: 'حذف الصورة المحفوظة الوحيدة؟ لا يمكن التراجع عن ذلك.',
    );
    return '$_temp0';
  }

  @override
  String get galleryLoadError => 'تعذّر عرض قائمة الصور.';

  @override
  String get galleryRefresh => 'تحديث';

  @override
  String get viewerTitle => 'صورة';

  @override
  String get viewerDeleteConfirm => 'حذف هذه الصورة؟ لا يمكن التراجع عن ذلك.';

  @override
  String viewerInfo(String width, String height, String size) {
    return '$width × $height · $size';
  }

  @override
  String get viewerPrevious => 'صورة أحدث';

  @override
  String get viewerNext => 'صورة أقدم';

  @override
  String get imageLocked => 'أدخل رمزك السري لرؤية الصور.';

  @override
  String get imageDamaged => 'لا يمكن فتح هذه الصورة.';

  @override
  String get imageMissing => 'حُذفت هذه الصورة.';

  @override
  String captureSemantics(String time) {
    return 'صورة التُقطت عند $time';
  }

  @override
  String get usageWindowDay => 'آخر 24 ساعة';

  @override
  String get usageWindowTwoDays => 'آخر 48 ساعة';

  @override
  String get usageAccessTitle => 'الوصول إلى بيانات الاستخدام متوقف';

  @override
  String get usageAccessBody =>
      'لعرض التطبيقات التي استُخدمت، يحتاج أندرويد إلى أن تسمح لهذا التطبيق بـ«الوصول إلى بيانات الاستخدام» من إعدادات النظام. لا تُقرأ إلا أوقات فتح التطبيقات، ولا شيء مما بداخلها.';

  @override
  String get usageOpenSettings => 'فتح إعدادات الوصول إلى بيانات الاستخدام';

  @override
  String get usageEmptyTitle => 'لا استخدام مسجَّل للتطبيقات';

  @override
  String get usageEmptyBody => 'ليس لدى النظام سجلّ للتطبيقات في هذه الفترة.';

  @override
  String usageTotal(String duration) {
    return 'إجمالي الوقت في التطبيقات: $duration';
  }

  @override
  String usageSessions(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'فُتح $countString مرة',
      many: 'فُتح $countString مرة',
      few: 'فُتح $countString مرات',
      two: 'فُتح مرتين',
      one: 'فُتح مرة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get usageOngoing => 'قيد الاستخدام الآن';

  @override
  String get usageLoadError => 'تعذّرت قراءة سجلّ الاستخدام.';

  @override
  String get usageNote => 'يحتفظ النظام بهذا السجلّ بضعة أيام فقط.';

  @override
  String get usageSessionsTitle => 'الخط الزمني';

  @override
  String get usageTotalsTitle => 'حسب التطبيق';

  @override
  String get settingsCapture => 'التسجيل';

  @override
  String get settingsInterval => 'التقاط صورة كل';

  @override
  String get settingsIntervalOther => 'غير ذلك…';

  @override
  String get settingsIntervalDialogTitle => 'الثواني بين الصور';

  @override
  String settingsIntervalDialogHint(String min, String max) {
    return 'من $min إلى $max';
  }

  @override
  String get settingsQuality => 'جودة الصورة';

  @override
  String get settingsScale => 'حجم الصورة';

  @override
  String percentValue(String value) {
    return '$value٪';
  }

  @override
  String get settingsStorage => 'التخزين';

  @override
  String get settingsRetention => 'الاحتفاظ بالصور لمدة';

  @override
  String daysValue(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString يوم',
      many: '$countString يومًا',
      few: '$countString أيام',
      two: 'يومان',
      one: 'يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String get settingsCap => 'حدّ التخزين';

  @override
  String get settingsCapHelp =>
      'حين تشغل الصور مساحة أكبر من هذه، تُحذف الأقدم أولًا.';

  @override
  String get settingsActiveHours => 'وقت الشاشة يوميًا، لأجل التقدير';

  @override
  String hoursValue(String hours) {
    return '$hours س';
  }

  @override
  String get estimateTitle => 'التخزين المقدَّر';

  @override
  String get estimatePerPicture => 'لكل صورة';

  @override
  String get estimatePerDay => 'يوميًا';

  @override
  String get estimatePerWeek => 'أسبوعيًا';

  @override
  String estimateSteady(int days) {
    final intl.NumberFormat daysNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String daysString = daysNumberFormat.format(days);

    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'مع الاحتفاظ بـ$daysString يوم',
      many: 'مع الاحتفاظ بـ$daysString يومًا',
      few: 'مع الاحتفاظ بـ$daysString أيام',
      two: 'مع الاحتفاظ بيومين',
      one: 'مع الاحتفاظ بيوم واحد',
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
      other: 'بناءً على آخر $countString صورة التُقطت على هذا الجهاز.',
      many: 'بناءً على آخر $countString صورة التُقطت على هذا الجهاز.',
      few: 'بناءً على آخر $countString صور التُقطت على هذا الجهاز.',
      two: 'بناءً على آخر صورتين التُقطتا على هذا الجهاز.',
      one: 'بناءً على آخر صورة التُقطت على هذا الجهاز.',
    );
    return '$_temp0';
  }

  @override
  String get estimateBasisAssumed =>
      'تقدير تقريبي إلى أن تُلتقط الصور الأولى. تعتمد الأحجام الفعلية على ما يظهر على الشاشة.';

  @override
  String estimateOverCap(String cap, String days) {
    return 'هذا أكثر من حدّ التخزين البالغ $cap. وللبقاء ضمنه ستُحذف الصور بعد عدد من الأيام يقارب $days.';
  }

  @override
  String get settingsSecurity => 'الأمان';

  @override
  String get settingsChangePin => 'تغيير الرمز السري';

  @override
  String get settingsPattern => 'الفتح بالنقش';

  @override
  String get settingsPatternHelp =>
      'طريقة ثانية للدخول. يبقى الرمز السري صالحًا.';

  @override
  String get settingsFingerprint => 'الفتح ببصمة الإصبع';

  @override
  String get settingsFingerprintHelp => 'يبقى الرمز السري صالحًا.';

  @override
  String get settingsFingerprintUnavailable =>
      'لا توجد بصمة مُعدّة على هذا الجهاز.';

  @override
  String get settingsAutoLock => 'القفل عند الترك لمدة';

  @override
  String get autoLockImmediately => 'فورًا';

  @override
  String get enterCurrentPin => 'أدخل رمزك السري الحالي';

  @override
  String get newPinTitle => 'اختر رمزًا سريًا جديدًا';

  @override
  String get pinChanged => 'تم تغيير الرمز السري.';

  @override
  String patternDraw(int min) {
    final intl.NumberFormat minNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String minString = minNumberFormat.format(min);

    return 'ارسم نقشًا عبر $minString نقاط على الأقل';
  }

  @override
  String get patternConfirm => 'ارسم النقش مرة أخرى';

  @override
  String get patternMismatch => 'النقشان غير متطابقين. ابدأ من جديد.';

  @override
  String patternTooShort(int min) {
    final intl.NumberFormat minNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String minString = minNumberFormat.format(min);

    return 'صِل $minString نقاط على الأقل.';
  }

  @override
  String get patternSaved => 'تم حفظ النقش.';

  @override
  String get patternRemoved => 'تمت إزالة النقش.';

  @override
  String get changeFailed =>
      'تعذّر حفظ التغيير. تأكّد من وجود مساحة تخزين فارغة.';

  @override
  String get settingsAppearance => 'المظهر';

  @override
  String get settingsLanguage => 'اللغة';

  @override
  String get languageSystem => 'لغة النظام';

  @override
  String get settingsTheme => 'السمة';

  @override
  String get themeSystem => 'النظام';

  @override
  String get themeLight => 'فاتحة';

  @override
  String get themeDark => 'داكنة';

  @override
  String get settingsAbout => 'حول';

  @override
  String aboutVersion(String version) {
    return 'الإصدار $version';
  }

  @override
  String get aboutPrivacy =>
      'كل ما يسجّله هذا التطبيق يبقى على هذا الجهاز. لا يُجري التطبيق أي اتصال بالشبكة من تلقاء نفسه.';

  @override
  String get aboutDiagnostics => 'نسخ بيانات التشخيص';

  @override
  String get aboutDiagnosticsHelp =>
      'سجلّ تقني قصير للإبلاغ عن مشكلة. لا يحتوي على صور ولا على أسماء تطبيقات.';

  @override
  String get diagnosticsCopied => 'تم نسخ بيانات التشخيص.';

  @override
  String get settingsData => 'البيانات المحفوظة';

  @override
  String get settingsDeleteAll => 'حذف كل الصور';

  @override
  String get settingsReset => 'إعادة ضبط التطبيق';

  @override
  String get settingsResetHelp => 'يحذف كل الصور والرمز السري.';

  @override
  String get deletedAll => 'حُذفت كل الصور.';

  @override
  String get deleteFailed => 'تعذّر حذف الصور. حاول مرة أخرى.';

  @override
  String durationHoursMinutes(String hours, String minutes) {
    return '$hours س $minutes د';
  }

  @override
  String durationMinutes(String minutes) {
    return '$minutes د';
  }

  @override
  String durationMinutesSeconds(String minutes, String seconds) {
    return '$minutes د $seconds ث';
  }

  @override
  String durationSeconds(String seconds) {
    return '$seconds ث';
  }

  @override
  String sizeBytes(String value) {
    return '$value بايت';
  }

  @override
  String sizeKb(String value) {
    return '$value ك.ب';
  }

  @override
  String sizeMb(String value) {
    return '$value م.ب';
  }

  @override
  String sizeGb(String value) {
    return '$value غ.ب';
  }

  @override
  String get projectOpenTitle => 'المطوّر والتواصل والدعم';

  @override
  String get projectOpenHelp => 'من يصنع آينا، وكيف تتواصل معه، وكيف تدعمه.';

  @override
  String get projectScreenTitle => 'المطوّر والدعم';

  @override
  String get projectAuthorTitle => 'عن المطوّر';

  @override
  String get projectAuthorIntro =>
      'يطوّر آينا ويصونه مطوّر مستقل. تواصل معه للإبلاغ عن مشكلة أو لاقتراح فكرة أو للتعاون.';

  @override
  String get projectContactName => 'الاسم';

  @override
  String get projectContactGithub => 'GitHub';

  @override
  String get projectContactTelegram => 'تيليجرام';

  @override
  String get projectContactEmail => 'البريد الإلكتروني';

  @override
  String get projectContactPhone => 'الجوال';

  @override
  String get projectPhoneNote =>
      'المكالمات والرسائل النصية من داخل إيران فقط. من خارج إيران استخدم تيليجرام فقط.';

  @override
  String get projectCopy => 'نسخ';

  @override
  String get projectCopied => 'تم النسخ.';

  @override
  String get projectCopyFailed => 'تعذر النسخ.';

  @override
  String get supportTitle => 'ادعم المشروع';

  @override
  String get supportIntro =>
      'إذا كان آينا مفيدًا لك وتود مساعدته على مواصلة النمو، فيمكنك استخدام إحدى الطرق أدناه. الدعم اختياري تمامًا وأي مبلغ موضع تقدير.';

  @override
  String get supportAvailableIn => 'يمكن استخدامها في:';

  @override
  String get supportCardTitle => 'بطاقة مصرفية إيرانية';

  @override
  String get supportCardCountries =>
      'إيران فقط: بطاقات المصارف الإيرانية على شبكة Shetab. لا يمكن الدفع بها من خارج إيران؛ استخدم خيار العملة المشفرة بدلًا منها.';

  @override
  String get supportCardNumberLabel => 'رقم البطاقة';

  @override
  String get supportCryptoTitle => 'العملة المشفرة USDT (تيثر)';

  @override
  String get supportCryptoCountries =>
      'كل الدول: من أي مكان تتوفر فيه محفظة عملات مشفرة أو منصة تداول، دون الحاجة إلى بطاقة مصرفية.';

  @override
  String get supportCryptoNetworkLabel => 'الشبكة';

  @override
  String get supportCryptoNetworkValue =>
      'BEP20 (BNB Smart Chain، وتسمى أيضًا BSC)';

  @override
  String get supportCryptoAddressLabel => 'عنوان المحفظة';

  @override
  String get supportCryptoWarning =>
      'أرسل USDT فقط عبر شبكة BEP20. إرسال عملة أخرى أو استخدام شبكة أخرى إلى هذا العنوان يؤدي إلى ضياع المبلغ.';

  @override
  String get supportCheckNote =>
      'قبل الدفع، قارن الرقم أو العنوان بالصفحة الرسمية للمشروع على GitHub. شكرًا لدعمك.';

  @override
  String get projectLicenceNote =>
      'يُنشر هذا التطبيق برخصة MIT: يمكنك استخدامه وتعديله ومشاركته بحرية.';
}
