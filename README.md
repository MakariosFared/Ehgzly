# احجزلي — Ehgzly ⚽🎾

تطبيق **Flutter** متكامل بواجهة عربية كاملة (**RTL**) لإدارة وحجز الملاعب الرياضية (ملاعب خماسي وبادل) بوضعين سلسين للتبديل من أعلى الشاشة (**وضع العميل** و**وضع مالك المكان**)، مع محرك حجز مقاوم فعلياً لتعارض المواعيد (**Concurrency / Race Conditions**) مبني على **PostgreSQL / Supabase**.

---

## ✨ المميزات الرئيسية

### 1. وضع العميل (Client Mode)
- **استعراض الملاعب:** عرض الملاعب المتاحة مع الفلترة حسب النوع (`ملاعب خماسي` / `ملاعب بادل`)، الموقع، ساعات العمل، المزايا، وسعر الساعة.
- **تفاصيل الملعب والمواعيد اللحظية:** اختيار اليوم (شريط 7 أيام)، وعرض المواعيد ساعة بساعة (من `6:00 م` إلى `12:00 ص`) مع تحديث لحظي (**Supabase Realtime**) للمواعيد المتاحة والمحجوزة.
- **تأكيد الحجز:** مراجعة ملخص الموعد والسعر، إدخال الاسم ورقم الهاتف والملاحظات، وإرسال الطلب فوراً.
- **حجوزاتي (My Bookings):** متابعة حالة الحجوزات لحظياً (`قيد الانتظار` ← `مؤكد` أو `ملغي`) عبر معرف جهاز محلي (`SharedPreferences`) دون الحاجة لتسجيل دخول، مع إمكانية إلغاء الطلبات التي ما زالت قيد الانتظار.

### 2. وضع مالك المكان (Owner Mode)
- **لوحة متابعة فورية:** إحصائيات سريعة لعدد الحجوزات (`قيد الانتظار`، `مؤكد`، `يدوي`) وتحديث لحظي فور وصول أي طلب جديد.
- **الفلترة والتمييز:** فلترة الحجوزات حسب الملعب أو الحالة (`الكل` / `قيد الانتظار` / `مؤكد` / `ملغي`)، مع شارة واضحة لمصدر كل حجز (`من التطبيق` أم `حجز يدوي`).
- **إدارة الحالات:** أزرار `تأكيد الحجز` و`إلغاء` محمية بآلة حالات صارمة على مستوى قاعدة البيانات (الإلغاء يفتح الموعد تلقائياً).
- **إضافة حجز يدوي:** نموذج سريع لحجز موعد للعملاء عبر الهاتف أو الحضور المباشر، يُسجَّل كحجز `مؤكد` فوراً في نفس جدول الحجوزات (**مصدر واحد للحقيقة**) ويقفل الموعد أمام عملاء التطبيق في نفس اللحظة.

---

## 🧠 القرارات التقنية (Technical Decisions)

### 1. لماذا Supabase (PostgreSQL)؟
تم اختيار **Supabase** بدلاً من قواعد بيانات NoSQL (مثل Firestore) للأسباب التالية:
- **ضمانات ACID وقفل على مستوى الفهرس (B-Tree):** منع تعارض الحجوزات في PostgreSQL حتمي 100% على مستوى محرك قاعدة البيانات نفسه دون الاعتماد على المنطق البرمجي في التطبيق.
- **دوال RPC ذرية (`PL/pgSQL`):** التحقق من ساعات العمل، التاريخ بتوقيت القاهرة (`Africa/Cairo`)، تثبيت السعر من السيرفر (منع التلاعب بالسعر من العميل)، وإدراج الحجز تتم كلها داخل معاملة ذرية واحدة.
- **تحديث لحظي مدمج (`Realtime`):** اشتراك مباشر في تغييرات جدول `bookings` بحيث تنعكس الحجوزات الجديدة وتحديثات الحالة فوراً في وضع العميل ووضع المالك.
- **أمان مدمج (`Row-Level Security`):** الكتابة المباشرة في الجداول ممنوعة تماماً ومحصورة فقط في دوال الـ RPC الموثّقة (`SECURITY DEFINER`).

### 2. محرك منع التعارض (Concurrency & Race-Condition Engine)
الشرط الحاسم في أي نظام حجوزات هو أنه **لو طلب مستخدمان نفس الملعب في نفس اليوم ونفس الساعة (أو نطاقين متداخلين مثل `8:00–10:00` و`9:00–10:00`) في نفس المللي ثانية، يجب أن ينجح طلب واحد فقط ويُرفض الآخر برسالة واضحة**.

تم تحقيق ذلك عبر 3 طبقات متكاملة في ملفات الهجرة داخل [`supabase/migrations/`](supabase/migrations/):
1. **PostgreSQL GiST Range Exclusion Constraint (`excl_bookings_no_overlapping_slots`):**
   ```sql
   alter table public.bookings
     add constraint excl_bookings_no_overlapping_slots
     exclude using gist (
       venue_id with =,
       booking_date with =,
       int4range(start_hour, end_hour, '[)') with &&
     )
     where (status <> 'cancelled');
   ```
   يمنع رياضياً على مستوى محرك PostgreSQL أي تداخل كلي أو جزئي لنفس الملعب ونفس اليوم لجميع الحالات النشطة والمكتملة (`pending`, `confirmed`, `completed`)، بينما يؤدي الإلغاء (`cancelled`) لتحرير كامل ساعات الحجز تلقائياً.
2. **دالتا `create_booking` و`create_booking_range` الذريتان مع `pg_advisory_xact_lock`:**
   تُنشئ الحجز (ساعة واحدة أو عدة ساعات متتالية) كـ **صف واحد فقط** مع تسلسل ذري خالٍ من الـ Deadlocks لكل `(venue_id, booking_date)`، وتلتقط استثناءات `unique_violation` / `exclusion_violation` لتعيد استجابة JSON منظمة بكود `SLOT_ALREADY_BOOKED` ورسالة عربية واضحة.
3. **دالة `update_booking_status` مع `SELECT ... FOR UPDATE`:**
   تقفل الصف أثناء المعاملة لمنع تعارض تحديثات الحالة المتزامنة وتفرض انتقالات صالحة فقط (`pending` ← `confirmed` ← `completed` أو `cancelled`).

### 3. معمارية Flutter
- **Feature-First Clean Architecture:**
  ```text
  lib/
  ├── core/                # Config, DI (get_it), Errors, Theme, Formatters, Router, Shared Widgets
  └── features/
      ├── venues/          # Domain (Entity, Repo) + Data (Model, RepoImpl) + Presentation (Cubit, Pages, Widgets)
      ├── booking/         # Client Booking Flow + Realtime Slots + My Bookings
      └── owner/           # Owner Dashboard + Filters + Status Updates + Manual Booking Sheet
  ```
- **State Management:** `flutter_bloc` (`Cubit`) مع حالات غير قابلة للتعديل (`Equatable`).
- **Navigation:** `go_router` مع `ShellRoute` للتبديل السلس بين وضع العميل ووضع المالك.
- **UI/UX:** تصميم عربي RTL متكامل بخطي `Cairo` و`Tajawal`، شاشات تحميل `Shimmer`، وحالات `Empty` و`Error` مع زر إعادة المحاولة، وعزل أرقام الهواتف والأسعار (`LTR` + `tabularFigures`) لعدم انقلابها في RTL.

---

## 🚀 التشغيل المحلي (Local Setup)

### 1. تهيئة قاعدة البيانات (Supabase)
1. افتح لوحة تحكم مشروع Supabase الخاص بك ← **SQL Editor**.
2. شغّل ملفات الهجرة بالترتيب داخل [`supabase/migrations/`](supabase/migrations/):
   - `20261129000001_init_ehgzly.sql` (الجداول، الـ RLS، الـ Realtime، والـ 3 ملاعب التجريبية)
   - `20261130000001_block_completed_slots.sql` (إبقاء المواعيد المكتملة مقفولة)
   - `20261130000002_create_booking_range.sql` (دالة الحجز متعدد الساعات)
   - `20261130000003_single_row_range_bookings.sql` (قيد `EXCLUDE USING gist` + `pg_advisory_xact_lock` لحجز الفترة الكاملة كطلب واحد)

### 2. تشغيل تطبيق Flutter
```bash
flutter pub get
flutter run
```
> **ملاحظة:** بيانات مشروع Supabase مهيأة افتراضياً في [`lib/core/constants/app_config.dart`](lib/core/constants/app_config.dart) ويمكن استبدالها عند التشغيل أو البناء عبر:
> ```bash
> flutter run --dart-define=SUPABASE_URL=YOUR_URL --dart-define=SUPABASE_ANON_KEY=YOUR_KEY
> ```

---

## 🧪 الاختبارات (Concurrency & Quality Tests)

### 1. اختبارات الوحدة والتعارض (Unit & Concurrency Tests)
تختبر إرسال طلبين متزامنين (`Future.wait`) لنفس الموعد، قفل الحجز اليدوي ضد حجز التطبيق، تحرير الموعد عند الإلغاء، وتعامل `VenueBookingCubit` مع التعارض:
```bash
flutter test
```

### 2. اختبار التعارض الحي على PostgreSQL / Supabase
بعد تشغيل ملف الـ SQL Migration على Supabase، يمكنك تشغيل الاختبار الحي الذي يرسل طلبي `create_booking` متزامنين فعلياً لقاعدة البيانات ويثبت نجاح واحد فقط ورفض الثاني بـ `SLOT_ALREADY_BOOKED` ثم ينظف بيانات الاختبار تلقائياً:
```bash
flutter test test/live_supabase_concurrency_test.dart --dart-define=RUN_LIVE_TESTS=true
```

### 3. الفحص الثابت وبناء APK
```bash
flutter analyze
flutter build apk --release
```
يُنتج ملف الـ APK في المسار:
`build/app/outputs/flutter-apk/app-release.apk`

---

## 📋 ما ينقص للإنتاج وخطة التوسع (What's Missing / Production Roadmap)

تماشياً مع نطاق التاسك التجريبي، تم التركيز على محرك الحجز المقاوم للتعارض وتجربة العميل والمالك، بينما تظل العناصر التالية خارج النطاق الحالي وجاهزة للإضافة بسلاسة في المشروع الكامل:

1. **المصادقة وإدارة الأدوار (Auth & RBAC):**
   - حالياً يعتمد وضع العميل على `client_token` محلي لتتبع "حجوزاتي" بدون تسجيل دخول، ووضع المالك مفتوح للتجربة المباشرة من نفس التطبيق.
   - **للإنتاج:** تفعيل التسجيل برقم الهاتف ورمز التحقق (OTP)، فصل تطبيق العميل عن تطبيق المالك (مع مشاركة طبقة `core/` و`domain/` في Monorepo واحد)، وتقييد سياسات RLS بحيث يرى كل مالك حجوزات ملاعبه فقط (`owner_id = auth.uid()`).
2. **لوحة الإدارة والتحليلات (Admin Web Dashboard):**
   - غير مشمولة في التاسك التجريبي؛ يمكن بناؤها بـ Flutter Web فوق نفس قاعدة بيانات PostgreSQL مع جداول إضافية للمستخدمين والتقارير.
3. **الدفع الإلكتروني والسجلات المالية (Payments & Ledger):**
   - الحجز حالياً يتم بدون دفع إلكتروني (الدفع عند الملعب). للإنتاج يمكن إضافة جدول `transactions` منفصل بكل بند مالي مع بوابة دفع (مثل Paymob) وحجز مؤقت للموعد (Hold TTL) أثناء إتمام الدفع.
4. **الإشعارات (Push Notifications):**
   - إضافة Supabase Edge Function مع Firebase Cloud Messaging (FCM) لإرسال إشعارات فورية عند تأكيد الحجز أو إلغائه وتذكير قبل الموعد بساعة.
5. **النسخ الاحتياطي وبيئات التشغيل (Dev / Staging / Prod):**
   - فصل مشاريع Supabase لكل بيئة وتمرير المتغيرات عبر `--dart-define` في خطوط CI/CD.
