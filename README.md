# برنامه‌ریز مربی علی اسدی (Flutter / Dart)

نسخه نیتیو موبایل اپلیکیشن مدیریت کلاس‌ها، تقویم شمسی و دیتابیس پوسترهای تمرینی **مربی علی اسدی** با طراحی تیره و شیشه‌ای (**Dark Glassmorphism**) الهام‌گرفته از **Flowline Calendar**.

## ویژگی‌های کلیدی
- **تقویم شمسی دقیق (`shamsi_date`)**: هفته ایرانی (شنبه تا جمعه)، نمایش تعطیلات رسمی ثابت خورشیدی، امکان ثبت تعطیل دلخواه و افکت نورانی متغیر بر اساس نوع روز (ایندیگو/بنفش برای روز کلاس، آبی یخی برای روز استراحت/تعطیل، طلایی/کهربایی برای روزهای پرترافیک یا ویژه).
- **طراحی شیشه‌ای و انیمیشنی Flowline**: پس‌زمینه عمیق ابسیدین با هاله نوری `TweenAnimationBuilder`، کارت‌های مات با `BackdropFilter`، انیمیشن تغییر روز (`AnimatedSwitcher`) و نوار پیشرفت نقطه‌ای (Segmented Dot Progress Bar).
- **زمان‌بندی بازه‌ای انعطاف‌پذیر**: پشتیبانی از **روزهای زوج** (شنبه، دوشنبه، چهارشنبه)، **روزهای فرد** (یکشنبه، سه‌شنبه، پنجشنبه) و **ترکیبی** روی بازه دلخواه شمسی با پیش‌نمایش زنده تعداد روزها.
- **گروه‌بندی چندگانه داخل هر کلاس**: تعریف زیرگروه‌های مختلف (مثلاً ۴۰ تا ۶۰ سال، ۲۰ تا ۴۵ سال، مبتدی) با پوسترهای تمرینی کاملاً مستقل برای هر گروه.
- **دیتابیس دائمی پوسترها (`sqflite` + `path_provider`)**: کپی دائمی تصاویر انتخاب‌شده با `image_picker` در حافظه داخلی اپ، دسته‌بندی سفارشی (رشته‌ها و سبک‌های تمرینی)، جستجو، فیلتر آنی، تعویض تصویر و حذف.
- **نمایشگر تمام‌صفحه لمسی**: بزرگنمایی (Pinch-to-Zoom) و ورق‌زدن بین پوسترهای گروه با `InteractiveViewer` و `PageView`.
- **یادآور محلی (`flutter_local_notifications` + `timezone`)**: اعلان قبل از شروع کلاس و بنر یادآوری.
- **پشتیبان‌گیری و بازیابی (JSON)**: خروجی و ورودی کامل داده‌ها و فایل‌های تصویری (با `share_plus` و `file_picker`).

## راه‌اندازی و بیلد

### ۱. ساخت اسکلت پلتفرم‌های اندروید و iOS
این بسته شامل کد کامل `lib/` و `pubspec.yaml` است. برای اتصال به فایل‌های بومی اندروید/iOS:

```bash
cd coach_planner_flutter
flutter create .
flutter pub get
```

### ۲. افزودن فونت فارسی `Vazirmatn`
فایل‌های `.ttf` فونت **Vazirmatn** (وزن‌های 400، 500، 600، 700، 800) را در پوشه `assets/fonts/` قرار دهید و بخش `fonts:` را در `pubspec.yaml` از حالت کامنت خارج کنید. تا زمانی که فونت اضافه نشود، اپلیکیشن از فونت پیش‌فرض سیستم استفاده خواهد کرد.

### ۳. مجوزهای اعلان (Notifications)
**Android (`android/app/src/main/AndroidManifest.xml`):**
```xml
<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
<uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM"/>
<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
```

**iOS (`ios/Runner/Info.plist`):**
مجوز دسترسی به گالری و دوربین برای `image_picker`:
```xml
<key>NSPhotoLibraryUsageDescription</key>
<string>برای انتخاب و ذخیره پوسترهای تمرینی در دیتابیس داخلی اپ</string>
<key>NSCameraUsageDescription</key>
<string>برای ثبت تصویر جدید پوستر تمرینی</string>
```

### ۴. خروجی گرفتن (Build APK)
```bash
flutter build apk --release
```
فایل خروجی در مسیر `build/app/outputs/flutter-apk/app-release.apk` ساخته خواهد شد.
