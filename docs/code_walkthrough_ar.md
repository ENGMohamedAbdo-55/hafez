# الدليل الشامل لشرح كود وهندسة تطبيق حافظ (Hafez)

هذا المستند يشرح بالتفصيل الكود الكامل لتطبيق **حافظ (Hafez)**، طريقة تقسيم الطبقات (Layers)، كيفية ربط الميزات (Features) ببعضها البعض، آلية عمل قاعدة البيانات المحلية (Hive)، نظام الإشعارات، النسخ الاحتياطي، تقارير PDF، الأمان، وإعدادات المنصات (Android / iOS).

---

## 1. الفلسفة الهندسية للتطبيق
تم بناء تطبيق **حافظ** كمنتج **Offline-First 100%** لإدارة الأصول والأجهزة المنزلية والضمانات والصيانة والتذكيرات والمستندات بدون أي خادم (Backend) أو قواعد بيانات سحابية:
- **قاعدة البيانات الوحيدة**: `Hive` عبر `DatabaseService`، مع فصل كامل بين نماذج التخزين (`Models`) وكيانات العمل (`Entities`).
- **فصل المسؤوليات (Clean Architecture per Feature)**:
  - واجهة المستخدم (`Presentation`) لا تتعامل مع `Hive` أو الملفات مباشرة، بل تتحدث فقط مع `Cubit`.
  - الـ `Cubit` لا يعرف تفاصيل قاعدة البيانات، بل يعتمد على عقود الـ `Repository` أو الـ `UseCase` أو `AppServices`.
  - طبقة `Domain` مكتوبة بـ Dart خالص (`Equatable` + `dartz`) ولا تعتمد على Flutter أو Hive.
  - طبقة `Data` تحتوي على `LocalDataSource` (التعامل المباشر مع Hive) و `Model` (التحويل من/إلى Hive و JSON و Entity) و `RepositoryImpl` (التحقق من القواعد وتحويل الأخطاء إلى `Failure`).
- **حقن التبعيات (Dependency Injection)**: عبر `GetIt` في `lib/core/di/injection_container.dart`.

---

## 2. الهيكل العام للمشروع

```text
lib/
├── main.dart                     # نقطة البداية، التهيئة، قفل التطبيق، وربط الـ Cubits
├── core/
│   ├── di/
│   │   └── injection_container.dart
│   ├── database/
│   │   ├── database_service.dart
│   │   └── hive/
│   │       ├── adapters/         # 7 TypeAdapters يدوية ومستقرة
│   │       ├── default_category_seeder.dart
│   │       ├── hive_migration_manager.dart
│   │       └── hive_registry.dart
│   ├── notifications/
│   │   └── notification_service.dart
│   ├── services/
│   │   ├── app_router.dart       # GoRouter والمسارات
│   │   ├── app_services.dart     # القواعد المشتركة بين الميزات
│   │   ├── app_theme.dart        # الثيم الفاتح والداكن
│   │   ├── backup_service.dart   # النسخ الاحتياطي والاستعادة
│   │   ├── entitlement_service.dart
│   │   ├── file_storage_service.dart
│   │   ├── home_widget_service.dart
│   │   ├── pdf_report_service.dart
│   │   └── security_service.dart
│   └── utils/
│       ├── constants/            # الألوان، ثوابت Hive، المسارات، ثوابت التطبيق
│       ├── extensions/           # اختصارات BuildContext و DateTime
│       ├── helpers/              # حساب الضمان، تنسيق العملة والتاريخ، Failure
│       ├── validators/           # قواعد التحقق من المدخلات
│       └── widgets/              # مكونات UI قابلة لإعادة الاستخدام
└── features/
    ├── dashboard/                # الرئيسية، التحليلات، وتقارير PDF
    ├── assets/                   # الأصول، التصنيفات، ومسح/توليد QR
    ├── warranties/               # الضمانات وحساب حالتها
    ├── maintenance/              # سجل الصيانة وتكلفة الملكية
    ├── reminders/                # التذكيرات والربط بالإشعارات
    ├── documents/                # المستندات المرفقة وعارض PDF/الصور
    └── settings/                 # الإعدادات، القفل، والنسخ الاحتياطي
```

---

## 3. كيف تتدفق البيانات داخل كل Feature؟

أي عملية (مثلاً: إضافة أصل جديد أو تعديل ضمان) تمر بالمسار التالي:

```text
[UI Page / Form]
       │  (تستدعي دالة على الـ Cubit)
       ▼
[Feature Cubit] ──► [AppServices / UseCase] (عند وجود منطق مشترك أو حسابات)
       │  (تستدعي عقد Repository)
       ▼
[Domain Repository (Interface)]
       │  (ينفذها)
       ▼
[Data RepositoryImpl] ──► (تتحقق من الصحة وترجع Either<Failure, T>)
       │
       ▼
[LocalDataSource] ──► [DatabaseService.box] ──► (Hive على القرص)
```

### لماذا فصلنا `Entity` عن `Model`؟
- الـ `Entity` في `domain/entities/` كائن نقي (`Equatable`) يعبر عن منطق التطبيق فقط (مثل `WarrantyEntity` التي تحسب `status` و `remainingDays` ديناميكياً من التاريخ ولا تخزن حالة قد تصبح قديمة).
- الـ `Model` في `data/models/` مسؤول فقط عن التخزين في Hive والتحويل عبر `toEntity()` و `fromEntity()` و `toJson()` و `fromJson()` (المستخدمة في النسخ الاحتياطي).

---

## 4. شرح ملفات النواة (`lib/core/`)

### 4.1 قاعدة البيانات (`core/database/`)
- **`DatabaseService`** (`database_service.dart`):
  - يدير دورة حياة Hive بالكامل عبر `init({String? testDirectoryPath})`: في التشغيل العادي يستدعي `Hive.initFlutter()`، وفي الاختبارات يستقبل مجلداً مؤقتاً via `Hive.init(testDirectoryPath)`.
  - يضمن عدم الوصول لأي Box قبل إتمام التهيئة عبر `_requireBox<T>()`، ويرمي `DatabaseException` واضحة عند أي فشل.
  - يفتح 8 صناديق (Boxes):
    - `assetsBox` (`AssetModel`, `typeId: 1`)
    - `categoriesBox` (`CategoryModel`, `typeId: 2`)
    - `warrantiesBox` (`WarrantyModel`, `typeId: 3`)
    - `maintenanceBox` (`MaintenanceModel`, `typeId: 4`)
    - `remindersBox` (`ReminderModel`, `typeId: 5`)
    - `documentsBox` (`DocumentModel`, `typeId: 6`)
    - `settingsBox` (`AppSettingsModel`, `typeId: 7`)
    - `metaBox` (لتخزين `schema_version` وعلامة `defaults_seeded`)
- **الـ TypeAdapters اليدوية** (`core/database/hive/adapters/`):
  - تمت كتابة الـ 7 adapters يدوياً بنظام فهرسة الحقول (`writeByte(index)` / `fields[index]`) بدلاً من الاعتماد على `build_runner` لتجنب أي تعارضات أدوات توليد الكود وضمان التوافق عند إضافة حقول مستقبلية.
- **`HiveMigrationManager`**: يتحقق من رقم النسخة `schemaVersionKey` (حالياً `1`) ويطبق أي ترقيات مستقبلية بالتسلسل.
- **`DefaultCategorySeeder`**: يزرع 5 تصنيفات افتراضية محمية (`isDefault: true`) باللغتين العربية والإنجليزية عند أول تشغيل أو بعد مسح البيانات.

### 4.2 حقن التبعيات (`core/di/injection_container.dart`)
تُسجَّل كل المكونات بالترتيب التالي داخل `configureDependencies(...)`:
1. `Uuid` و `DatabaseService` (بعد `await databaseService.init()`).
2. `FileStorageService` و `NotificationGateway` (`NotificationService`) و `SecurityGateway` (`SecurityService`) و `EntitlementService` (`LocalEntitlementService`) و `PdfReportService`.
3. جميع الـ `LocalDataSource`s و الـ `Repository` implementations.
4. `AppServices` و `BackupService` و الـ UseCases (`CalculateAssetOwnershipUseCase`, `GetDashboardSummaryUseCase`, `GetExpenseAnalyticsUseCase`, `HomeWidgetSyncService`).
5. الـ Cubits: `SettingsCubit` مسجل كـ `LazySingleton` (لأن الثيم واللغة والقفل يتبعها التطبيق بالكامل)، وباقي الـ Cubits (`DashboardCubit`, `AssetsCubit`, `WarrantiesCubit`, `MaintenanceCubit`, `RemindersCubit`, `DocumentsCubit`) مسجلة كـ `Factory` وتُنشأ على مستوى جذر التطبيق داخل `MultiBlocProvider` في `main.dart`.

> **ملاحظة ذكية في الاختبارات**: دالة `configureDependencies` تقبل معاملات اختيارية (`testDatabasePath`, `testMediaRootPath`, `notificationGatewayOverride`, `securityGatewayOverride`)، مما يسمح بتشغيل اختبارات تكامل كاملة بقاعدة بيانات حقيقية معزولة وبـ Fake للإشعارات بدون أي تعديل في كود الإنتاج.

### 4.3 المنسق المركزي للعمليات المشتركة (`core/services/app_services.dart`)
بدلاً من أن يتصل `AssetsCubit` مباشرة بـ `WarrantyRepository` و `MaintenanceRepository` و `ReminderRepository` و `DocumentRepository`، تم تجميع العمليات العابرة للميزات في `AppServices`:
1. **`deleteAssetSafely(String assetId)`** (منع البيانات اليتيمة):
   - يحذف الضمان المرتبط ويلغي إشعاره.
   - يحذف جميع سجلات الصيانة المرتبطة ويلغي إشعاراتها.
   - يحذف التذكيرات المرتبطة ويلغي إشعاراتها.
   - يحذف المستندات المرتبطة وملفاتها الفعلية من القرص.
   - يحذف صورة الأصل وملفه المصغر إن وجدا.
   - في النهاية يحذف سجل الأصل نفسه.
2. **`reconcileNotifications()`** (مزامنة الإشعارات):
   - يقرأ إعدادات المستخدم الحالية (`notificationsEnabled` وتفضيلات كل نوع ولغة الإشعارات).
   - يلغي جميع الإشعارات المجدولة على النظام (`cancelAll`) لتجنب الإشعارات القديمة أو المكررة.
   - يعيد جدولة:
     - التذكيرات النشطة غير المكتملة ذات المواعيد المستقبلية (`rem_<id>`).
     - تنبيهات انتهاء الضمان قبل الانتهاء بعدد الأيام المحدد (`war_<id>` الساعة 9 صباحاً).
     - مواعيد الصيانة القادمة `nextMaintenanceDate` (`mnt_<id>` الساعة 9 صباحاً).
3. **`clearAllApplicationData()`**: يلغي كل الإشعارات، يحذف مجلد الميديا المحلي، ويفرّغ صناديق البيانات ويعيد زرع التصنيفات الافتراضية.

### 4.4 نظام الإشعارات (`core/notifications/notification_service.dart`)
- يعرّف واجهة `NotificationGateway` ليتمكن التطبيق والاختبارات من فحص الجدولة والإلغاء بسهولة.
- يستخدم `flutter_local_notifications` (`22.3.3`) مع `timezone` و `flutter_timezone` لضبط التوقيت المحلي الفعلي للجهاز (مع fallback آمن إلى `Africa/Cairo` ثم `UTC`).
- يولّد معرفات رقمية ثابتة وموجبة (31-bit FNV-1a hash) عبر `NotificationService.stableIdFromKey(...)` حتى لا تتعارض إشعارات التذكيرات والضمانات والصيانة.

### 4.5 إدارة الملفات المحلية (`core/services/file_storage_service.dart`)
- ينشئ مجلدين تحت مجلد مستندات التطبيق:
  - `hafez_media/images/` لصور الأصول.
  - `hafez_media/documents/` للمستندات المرفقة (PDF والصور).
- ينسخ أي ملف يختاره المستخدم باسم `UUID` فريد حتى لا يحدث استبدال لأي ملف، وإذا حُذف الملف الخارجي من المعرض لا يتأثر التطبيق.
- يحسب مساحة التخزين وعدد الملفات لعرضها في الإعدادات.

### 4.6 النسخ الاحتياطي والاستعادة (`core/services/backup_service.dart`)
يستخدم حزمتي `archive` و `crypto` لإنتاج ملف مضغوط محمول بامتداد `.hafezbackup` يحتوي على:
- `manifest.json`: رقم صيغة النسخة، إصدار التطبيق، وقت الإنشاء UTC، بصمة `SHA-256` لملف البيانات، وعدد السجلات.
- `data.json`: كل البيانات مع تحويل المسارات إلى مسارات نسبية محمولة (`media/images/...` و `media/documents/...`) حتى تعمل النسخة عند نقلها من هاتف لآخر.
- مجلد `media/`: نسخ فعلية من الصور والمستندات الموجودة.

**آلية الأمان عند الاستعادة (`restoreFromFile`)**:
1. فك الضغط في مجلد مؤقت مع فحص كل اسم ملف لمنع هجمات **Path Traversal** (`..`, مسارات مطلقة، أحرف تحكم، والتأكد من البقاء داخل المجلد المؤقت).
2. التحقق من وجود `manifest.json` و `data.json` وتوافق `formatVersion` ومطابقة بصمة `SHA-256` قبل لمس Hive.
3. تحليل كل النماذج (`fromJson`) في الذاكرة أولاً للتأكد من سلامتها.
4. أخذ لقطة احتياطية (Snapshot) في الذاكرة للبيانات الحالية قبل الاستبدال؛ وإذا فشل أي جزء أثناء الكتابة أو نسخ الميديا يتم التراجع (`Rollback`) فوراً لإبقاء بيانات المستخدم سليمة.
5. بعد نجاح الاستعادة، تُنسخ الملفات لمجلدات التطبيق الجديدة وتُحدّث المسارات في Hive وتُستدعى `reconcileNotifications()`.

### 4.7 تقارير PDF (`core/services/pdf_report_service.dart`)
يولد 7 أنواع من التقارير أوفلاين بالكامل باستخدام `pdf` و `printing`:
1. تقرير الأصول الكامل.
2. تقرير أصل واحد (مواصفاته + الضمان + جدول الصيانة + تكلفة الملكية).
3. تقرير الضمانات وحالتها.
4. تقرير سجل الصيانة.
5. التقرير المالي للمصاريف.
6. تقرير المصاريف الشهري.
7. تقرير المصاريف السنوي.
- يدعم العربية (`RTL`) والإنجليزية (`LTR`)، ترقيم الصفحات، التاريخ المحلي، والعملة.
- تحميل الخط العربي يتم أوفلاين من `assets/fonts/` (إن أُضيف خط) أو بالبحث عن خطوط النظام العربية على Android (`/system/fonts/NotoNaskhArabic-Regular.ttf`) ثم fallback.

### 4.8 الأمان والقفل (`core/services/security_service.dart` و `app_lock_page.dart`)
- **لا يُخزَّن رمز PIN في Hive أبداً**؛ بل يُولَّد `Salt` عشوائي 16 بايت ويُحسب `SHA-256(salt:pin)` ويُحفظ الاثنان في `FlutterSecureStorage` مع مقارنة ثابتة الزمن (`_constantTimeEquals`).
- يدعم المصادقة البيومترية عبر `local_auth`.
- في `main.dart` يراقب `WidgetsBindingObserver` حالة دورة حياة التطبيق (`paused` / `resumed`) لقفل التطبيق تلقائياً عند العودة إذا كان القفل مفعلاً.

### 4.9 التوجيه والمظهر والخدمات المساعدة
- **`AppRouter`** (`core/services/app_router.dart`): يستخدم `StatefulShellRoute.indexedStack` للأربعة تبويبات الرئيسية (الرئيسية، الأصول، التذكيرات، الإعدادات) للحفاظ على حالة كل تبويب، بينما تفتح صفحات التفاصيل والنماذج والتقارير والتحليلات والنسخ الاحتياطي على `rootNavigatorKey` مع زر رجوع سليم.
- **`AppTheme`** (`core/services/app_theme.dart`): ثيم Material 3 بالهوية الزمردية (`#087F5B`, `#10B981`, `#101A17`, `#1B2924`, `#F5F8F6`).
- **`HomeWidgetSyncService`** (`core/services/home_widget_service.dart`): يكتب ملف `home_widget_snapshot.json` بأقرب 3 صيانات و3 ضمانات تنتهي قريباً و3 تذكيرات مهمة لتكون جاهزة لويدجت النظام.
- **`EntitlementService`** (`core/services/entitlement_service.dart`): طبقة فصل جاهزة للترقية المستقبلية (Premium-ready) دون أي تدفقات دفع وهمية، وجميع الميزات متاحة حالياً في النسخة المجانية.

---

## 5. شرح الميزات (`lib/features/`) وكيفية ربطها

### 5.1 ربط الـ Cubits في `main.dart`
في جذر التطبيق (`HafezApp`):
- يتم توفير الـ 6 Cubits عبر `MultiBlocProvider`: `SettingsCubit`, `DashboardCubit`, `AssetsCubit`, `WarrantiesCubit`, `MaintenanceCubit`, `RemindersCubit`, `DocumentsCubit`.
- عبر `MultiBlocListener`، أي تغيير في قوائم `AssetsCubit` أو `WarrantiesCubit` أو `MaintenanceCubit` أو `RemindersCubit` يقوم تلقائياً بتحديث `DashboardCubit.loadDashboard()`.
- وعند تحديث `DashboardCubit.summary` يتم استدعاء `HomeWidgetSyncService.syncSnapshot()` تلقائياً.

### 5.2 تفاصيل كل Feature
1. **`dashboard`**:
   - `GetDashboardSummaryUseCase`: يقرأ من 4 مستودعات (`Asset`, `Warranty`, `Maintenance`, `Reminder`) ويحسب الإحصائيات الفعلية بدون أي أرقام ثابتة.
   - `GetExpenseAnalyticsUseCase`: يحسب إجمالي الشراء مقابل الصيانة مقابل تكلفة الملكية، المصاريف حسب التصنيف وحسب الأصل، والإنفاق الشهري (آخر 6 أشهر) والسنوي، ويعرضها عبر `fl_chart` في `AnalyticsPage`.
   - `ReportsPage`: واجهة اختيار تقارير PDF ومعاينتها وطباعتها أو مشاركتها عبر `PdfPreview`.
2. **`assets`**:
   - إدارة الأصول (`AssetsListPage`, `AssetFormPage`, `AssetDetailPage`) + إدارة التصنيفات (`CategoriesPage`) + توليد ومسح رمز QR (`QrScannerPage` بصيغة `hafez://asset/<id>`).
   - صفحة `AssetDetailPage` هي نقطة التجمع المحورية التي تعرض بيانات الأصل + ملخص تكلفة الملكية + الضمان المرتبط + سجل الصيانة + التذكيرات + المستندات المرفقة + QR Code + تصدير PDF للأصل الواحد.
3. **`warranties`**:
   - `WarrantyRepositoryImpl` تمنع وجود أكثر من ضمان واحد لكل أصل (حسب متطلب الـ MVP) وتتحقق أن تاريخ النهاية لا يسبق البداية.
   - `WarrantyCalculator` يحسب الحالة من التاريخ فقط (`DateOnly`) لتجنب أخطاء المناطق الزمنية.
4. **`maintenance`**:
   - تسجل الصيانة وتكاليفها وتاريخ الصيانة القادمة، وتسمح بتكلفة `0` وتمنع القيم السالبة.
   - تصفية حسب الأصل، نطاق التاريخ، ونطاق التكلفة.
5. **`reminders`**:
   - تقسيم التذكيرات إلى قادمة ومكتملة، زر تفعيل/إيقاف الإشعار، وزر إتمام/إعادة فتح، مع تحديث فوري للإشعارات المجدولة.
6. **`documents`**:
   - ربط المستندات بأصل أو ضمان، فلترة بالنوع والبحث بالاسم، دعم PDF والصور عبر `FilePicker` و `ImagePicker`، ومعالجة آمنة إذا فُقد الملف من القرص.
7. **`settings`**:
   - التحكم في المظهر (فاتح/داكن/تلقائي)، اللغة (العربية/الإنجليزية مع قلب اتجاه RTL/LTR فوري)، العملة (`EGP`, `SAR`, `AED`, `USD`)، تفاصيل الإشعارات، استهلاك التخزين، النسخ الاحتياطي، قفل PIN والبصمة، ومسح البيانات.

---

## 6. ملخص منطق التحقق والحسابات (`core/utils/`)
- **`WarrantyCalculator`**: مقارنة تاريخ اليوم بالتاريخ فقط؛ لو مرّ يوم الانتهاء تكون `expired`، لو متبقي 0–30 يوماً تكون `expiringSoon`، أكثر من 30 يوماً `active`.
- **`CurrencyFormatter`**: تنسيق الأرقام والعملات حسب اللغة والعملة المختارة (`ج.م` في العربية و `EGP` في الإنجليزية).
- **`AppValidators`**: يقبل الأرقام العربية الهندية (`٠١٢٣٤٥٦٧٨٩`) ويحوّلها تلقائياً عند التحقق من الأسعار والتكاليف ورموز PIN.
- **`CategoryIconHelper`**: خريطة أيقونات `const` ثابتة تربط الـ `codePoint` المخزن في Hive بأيقونات Material حتى لا يكسر الـ Icon Tree-Shaking في نسخ الـ Release.

---

## 7. تعديلات المنصات (`Android` و `iOS`)
1. **`android/app/build.gradle.kts`**: تفعيل `isCoreLibraryDesugaringEnabled = true` و `multiDexEnabled = true` وإضافة `desugar_jdk_libs:2.1.4` لدعم جدولة الإشعارات المحلية.
2. **`android/app/src/main/kotlin/com/example/hafez/MainActivity.kt`**: تحويل الوراثة إلى `FlutterFragmentActivity` لأن حزمة `local_auth` تتطلب FragmentActivity.
3. **`android/app/src/main/AndroidManifest.xml`**: إضافة أذونات `RECEIVE_BOOT_COMPLETED`, `VIBRATE`, `POST_NOTIFICATIONS`, `SCHEDULE_EXACT_ALARM`, `CAMERA`, `USE_BIOMETRIC` ومستقبلات `ScheduledNotificationReceiver` و `ScheduledNotificationBootReceiver` لاستمرار الإشعارات بعد إعادة تشغيل الهاتف.
4. **`android/gradle.properties`**: إضافة `kotlin.incremental=false` لحل مشكلة قفل ملفات الكاش التراكمية `.tab` على Windows عند البناء من Pub Cache على قرص `C:` إلى `D:`.
5. **`pubspec.yaml`**: تثبيت `flutter_local_notifications: ^22.3.3` و `permission_handler: ^12.0.1` للتوافق مع `compileSdk 36` و AGP `9.1.0` دون الحاجة إلى `android-37`.
6. **`ios/Runner/Info.plist` و `AppDelegate.swift`**: إضافة اللغتين `ar` و `en`، وأوصاف أذونات الكاميرا والمعرض و Face ID، وتعيين `UNUserNotificationCenter.current().delegate`.

---

## 8. هيكل الاختبارات (`test/`)
- **Unit Tests**:
  - `test/unit/warranty_calculator_test.dart`: حدود حساب حالة الضمان (منتهي، اليوم، 30 يوم، 31 يوم).
  - `test/unit/ownership_cost_and_validators_test.dart`: تكلفة الصيانة والملكية، الأرقام العربية، والتحويل من/إلى Model/JSON.
  - `test/unit/backup_and_analytics_test.dart`: تصدير واستعادة النسخة الاحتياطية مع الملفات، رفض `Path Traversal` والـ SHA-256 المزور، وحساب التحليلات.
  - `test/unit/phase3_security_pdf_entitlement_test.dart`: توليد تقارير PDF، لقطة HomeWidget، وصلاحيات Entitlement و PIN.
- **Repository Tests**:
  - `test/repository/hive_repositories_test.dart`: زرع التصنيفات وحماية الافتراضية، الاستمرارية بعد إغلاق وإعادة فتح Hive، والحذف المتسلسل للأصل.
- **Cubit & Integration Tests**:
  - `test/cubit/phase1_cubits_test.dart` و `test/cubit/phase2_documents_and_filters_test.dart`.
  - `test/integration/full_app_workflow_test.dart`: سيناريو كامل من إضافة أصل ← ضمان ← صيانة ← تذكير ← إعادة تشغيل ← نسخ احتياطي ← مسح البيانات ← استعادة والتحقق من الإشعارات.

---

## 9. كيف تضيف Feature جديدة مستقبلاً بنفس الأسلوب؟
1. أنشئ مجلداً تحت `lib/features/<feature_name>/` بالطبقات الثلاث (`domain/`, `data/`, `presentation/`).
2. إذا احتاجت تخزيناً جديداً في Hive، عرّف `typeId` جديداً غير مستخدم (`>= 8`) في `HiveConstants` واكتب الـ `TypeAdapter` وسجله في `HiveRegistry` وافتح الـ Box في `DatabaseService`.
3. عرّف `LocalDataSource` و `RepositoryImpl` و `Cubit` وسجلهم في `injection_container.dart`.
4. أضف المسار في `RouteConstants` و `AppRouter`، وأضف النصوص المترجمة في `assets/translations/ar.json` و `en.json` بدون أي نصوص ثابتة داخل الواجهة.
