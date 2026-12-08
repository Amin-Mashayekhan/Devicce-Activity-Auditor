# Ayna: one-pager

*An open record of your screen, kept on your device.*

## Problem

Devices do a lot while nobody is looking, and people are rarely able to see
afterwards what happened: which apps were open, what was on the screen, for
how long. The tools that answer this are usually built to watch someone
without their knowledge, or they send the record to a company's server. Both
are the wrong shape for someone who simply wants an honest record of their own
device, or of a shared one that everyone has agreed to record.

## Who it is for

- **People auditing their own device.** A record for yourself: what was I
  doing, which apps took my time.
- **Families and small teams, with consent.** A device that several people use
  and all of them know is recorded, for example a shared tablet or a shared
  workstation, with the agreement of everyone who uses it.
- **People who want an honest record for themselves**, kept private, on their
  own hardware, with no account.

It is **not** for watching a partner, an employee or a child without their
knowledge. It cannot be hidden, and it will not be made so.

## How it works

1. **Agree.** At first start the app explains what it records and asks you to
   confirm that everyone who uses the device knows. You choose a PIN.
2. **Record, visibly.** You switch capture on and pick the interval between
   pictures. On Android the system shows its capture sign and the app shows a
   notification that cannot be turned off while capture runs. On other
   platforms the app and the browser or window say so.
3. **Look back, locally.** Pictures (and, on Android, the system's list of
   which app was in front) are sealed on the device behind the PIN. They
   delete themselves after the number of days you choose.

## What makes it different

- **On the device.** No account, no server, no upload. The Android app has no
  network permission.
- **Visible by design.** No hidden icon, no silent capture. This is a
  property of the design, not a setting.
- **Honest about limits.** Platforms differ: Android captures while the app is
  closed and lists app use; the browser and desktop capture only while the app
  is open; Linux and macOS depend on a system screenshot tool. The app and its
  texts say so instead of promising the same everywhere.

## Business model: options only

`[OWNER: decision]` Nothing is decided. Options that fit the product's
promises (no data leaves the device, no ads or trackers):

- Free app, paid one-time unlock.
- Free for personal use, paid licence for organisations with consent
  policies.
- Paid app with no free tier.
- Open-source core with paid support or paid store builds.

Options that do **not** fit: selling or sharing data, advertising, any plan
that needs a server holding user pictures.

Price, currency, regions and store account: `[OWNER: decision]`.

## Next steps

1. Owner decisions: name, trademark and domain checks; final application id;
   release signing key; company name; contact address; business model.
2. Lawyer review of the privacy policy and store texts for the target
   countries.
3. Check on real devices what is still unverified (`docs/PROGRESS.md`,
   `docs/manual-test-checklist.md`), especially Linux and macOS.
4. Store forms and a closed test, in the owner's name (`docs/owner-tasks.md`).

---

# آینا: معرفی یک‌صفحه‌ای

*سابقه‌ای آشکار از صفحه‌ی شما، فقط روی دستگاه خودتان.*

## مسئله

دستگاه‌ها وقتی کسی نگاه نمی‌کند کارهای زیادی انجام می‌دهند و کمتر کسی می‌تواند
بعداً ببیند چه گذشته است: کدام برنامه‌ها باز بوده‌اند، روی صفحه چه بوده، چه
مدت. ابزارهایی که به این پرسش جواب می‌دهند معمولاً برای زیر نظر گرفتن کسی
بدون اطلاع او ساخته شده‌اند، یا سابقه را به سرور یک شرکت می‌فرستند. هر دو برای
کسی که فقط سابقه‌ای صادقانه از دستگاه خودش می‌خواهد، یا از دستگاهی مشترک که همه
با ثبتش موافق‌اند، مناسب نیستند.

## برای چه کسانی

- **کسانی که دستگاه خودشان را بررسی می‌کنند.** سابقه‌ای برای خودتان: چه
  می‌کردم، کدام برنامه‌ها وقتم را گرفتند.
- **خانواده‌ها و گروه‌های کوچک، با رضایت.** دستگاهی که چند نفر از آن استفاده
  می‌کنند و همه می‌دانند ثبت می‌شود، مثلاً یک تبلت یا رایانه‌ی مشترک، با موافقت
  همه‌ی استفاده‌کنندگان.
- **کسانی که برای خودشان سابقه‌ای صادقانه می‌خواهند**؛ خصوصی، روی دستگاه
  خودشان و بدون حساب کاربری.

این برنامه **برای** زیر نظر گرفتن همسر، همکار یا فرزند بدون اطلاع او **نیست**.
پنهان‌شدنی نیست و پنهان هم نخواهد شد.

## چطور کار می‌کند

1. **موافقت.** در اولین اجرا، برنامه توضیح می‌دهد چه چیزی ثبت می‌شود و از شما
   می‌خواهد تأیید کنید که همه‌ی استفاده‌کنندگان دستگاه خبر دارند. بعد یک رمز
   عددی انتخاب می‌کنید.
2. **ثبت آشکار.** ثبت را روشن می‌کنید و فاصله‌ی تصویرها را برمی‌گزینید. در
   اندروید سیستم نشانه‌ی ضبط صفحه را نشان می‌دهد و برنامه اعلانی دارد که تا وقتی
   ثبت ادامه دارد خاموش نمی‌شود. در بقیه‌ی سکوها خود برنامه و مرورگر یا پنجره
   این را نشان می‌دهند.
3. **مرور، روی خود دستگاه.** تصویرها (و در اندروید، فهرست برنامه‌ای که سیستم
   ثبت کرده) پشت رمز عددی روی دستگاه رمزگذاری و نگه‌داری می‌شوند و بعد از تعداد
   روزی که تعیین کرده‌اید خودبه‌خود حذف می‌شوند.

## چه چیزی آن را متفاوت می‌کند

- **روی دستگاه.** بدون حساب کاربری، بدون سرور، بدون بارگذاری. برنامه‌ی اندروید
  مجوز اینترنت ندارد.
- **آشکار از پایه.** نه آیکون پنهان، نه ثبت بی‌صدا. این ویژگیِ طراحی است، نه یک
  تنظیم.
- **صادق درباره‌ی محدودیت‌ها.** سکوها یکسان نیستند: اندروید حتی با بسته بودن
  برنامه ثبت می‌کند و مصرف برنامه‌ها را فهرست می‌کند؛ مرورگر و رایانه فقط تا
  وقتی برنامه باز است؛ لینوکس و مک به ابزار عکس‌برداری سیستم وابسته‌اند. برنامه و
  متن‌هایش به‌جای وعده‌ی یکسان، همین را می‌گویند.

## مدل کسب‌وکار: فقط گزینه‌ها

`[OWNER: تصمیم]` هنوز چیزی تصمیم‌گیری نشده. گزینه‌هایی که با قول‌های محصول
(بدون خروج داده، بدون تبلیغ و ردیاب) جور هستند:

- برنامه‌ی رایگان با یک بازکردن قفل پولی، یک‌بار.
- رایگان برای استفاده‌ی شخصی، پولی برای سازمان‌هایی که سیاست رضایت دارند.
- برنامه‌ی پولی بدون نسخه‌ی رایگان.
- هسته‌ی متن‌باز با پشتیبانی پولی یا نسخه‌ی پولی فروشگاه.

گزینه‌هایی که **جور نیستند**: فروش یا اشتراک داده، تبلیغات، هر طرحی که به
سروری برای نگه‌داری تصویر کاربران نیاز داشته باشد.

قیمت، واحد پول، کشورها و حساب فروشگاه: `[OWNER: تصمیم]`.

## گام‌های بعدی

1. تصمیم‌های مالک: نام، بررسی علامت تجاری و دامنه، شناسه‌ی نهایی برنامه، کلید
   امضای نسخه، نام شرکت، نشانی تماس، مدل کسب‌وکار.
2. بازبینی حقوقی سیاست حریم خصوصی و متن‌های فروشگاه برای کشورهای هدف.
3. بررسی آنچه هنوز روی دستگاه واقعی آزموده نشده (`docs/PROGRESS.md` و
   `docs/manual-test-checklist.md`)، به‌ویژه لینوکس و مک.
4. فرم‌های فروشگاه و آزمون بسته، به نام مالک (`docs/owner-tasks.md`).

---

# آينا: تعريف في صفحة واحدة

*سجلٌّ واضح لشاشتك، يبقى على جهازك.*

## المشكلة

تفعل الأجهزة أشياء كثيرة حين لا ينظر إليها أحد، ونادرًا ما يستطيع الناس أن
يروا بعد ذلك ما جرى: أي التطبيقات كانت مفتوحة، وماذا كان على الشاشة، وكم من
الوقت. والأدوات التي تجيب عن هذا السؤال تُبنى عادةً لمراقبة شخص دون علمه،
أو ترسل السجل إلى خادم شركة. وكلا الأمرين لا يناسب من يريد فقط سجلًّا صادقًا
لجهازه هو، أو لجهاز مشترك اتفق الجميع على تسجيله.

## لمن هو

- **من يراجعون جهازهم الشخصي.** سجلٌّ لنفسك: ماذا كنتُ أفعل، وأي التطبيقات
  أخذت وقتي.
- **العائلات والفرق الصغيرة، بموافقة الجميع.** جهاز يستخدمه عدة أشخاص ويعلم
  كلهم أنه يُسجَّل، مثل لوحي أو حاسوب مشترك، بموافقة كل من يستخدمه.
- **من يريدون سجلًّا صادقًا لأنفسهم**، خاصًّا، على أجهزتهم، بلا حساب.

وهو **ليس** لمراقبة شريك حياة أو موظف أو طفل دون علمه. لا يمكن إخفاؤه، ولن
يُجعل قابلًا للإخفاء.

## كيف يعمل

1. **الموافقة.** عند أول تشغيل يشرح التطبيق ما الذي يسجّله ويطلب منك أن تؤكد
   أن كل من يستخدم الجهاز يعلم. ثم تختار رمز PIN.
2. **تسجيل ظاهر.** تشغّل الالتقاط وتختار الفاصل بين الصور. في أندرويد يعرض
   النظام علامة الالتقاط ويعرض التطبيق إشعارًا لا يمكن إغلاقه ما دام الالتقاط
   يعمل. وعلى المنصات الأخرى يبيّن ذلك التطبيق نفسه والمتصفح أو النافذة.
3. **مراجعة محلية.** تُحفظ الصور (وفي أندرويد قائمة التطبيقات التي كانت في
   المقدمة بحسب النظام) مشفّرة على الجهاز خلف رمز PIN، وتُحذف من تلقاء نفسها
   بعد عدد الأيام الذي تختاره.

## ما الذي يميّزه

- **على الجهاز.** بلا حساب، وبلا خادم، وبلا رفع. تطبيق أندرويد ليس لديه إذن
  استخدام الشبكة.
- **ظاهر بالتصميم.** لا أيقونة مخفية ولا التقاط صامت. هذه خاصية في التصميم
  وليست إعدادًا.
- **صريح بشأن الحدود.** المنصات ليست متماثلة: أندرويد يلتقط حتى والتطبيق
  مغلق ويعرض استخدام التطبيقات؛ والمتصفح وسطح المكتب يلتقطان فقط ما دام
  التطبيق مفتوحًا؛ وLinux وmacOS يعتمدان على أداة لقطات الشاشة في النظام.
  والتطبيق ونصوصه يقولون هذا بدل أن يعدوا بالشيء نفسه في كل مكان.

## نموذج العمل: خيارات فقط

`[OWNER: قرار]` لم يُحسم شيء. خيارات تتوافق مع وعود المنتج (لا بيانات تغادر
الجهاز، ولا إعلانات ولا متتبعات):

- تطبيق مجاني مع فتح مدفوع لمرة واحدة.
- مجاني للاستخدام الشخصي، وترخيص مدفوع للمؤسسات التي لديها سياسات موافقة.
- تطبيق مدفوع بلا مستوى مجاني.
- نواة مفتوحة المصدر مع دعم مدفوع أو نسخ مدفوعة في المتجر.

خيارات **لا** تتوافق: بيع البيانات أو مشاركتها، والإعلانات، وأي خطة تتطلب
خادمًا يحتفظ بصور المستخدمين.

السعر والعملة والمناطق وحساب المتجر: `[OWNER: قرار]`.

## الخطوات التالية

1. قرارات المالك: الاسم، وفحص العلامة التجارية والنطاق، ومعرّف التطبيق
   النهائي، ومفتاح توقيع الإصدار، واسم الشركة، وعنوان التواصل، ونموذج العمل.
2. مراجعة قانونية لسياسة الخصوصية ونصوص المتجر للبلدان المستهدفة.
3. فحص ما لم يُتحقق منه بعد على أجهزة حقيقية (`docs/PROGRESS.md` و
   `docs/manual-test-checklist.md`)، خصوصًا Linux وmacOS.
4. نماذج المتجر واختبار مغلق، باسم المالك (`docs/owner-tasks.md`).
