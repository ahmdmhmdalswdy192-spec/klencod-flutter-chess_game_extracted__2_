# ♟️ الشطرنج المتطور - Chess Game Advanced

تطبيق شطرنج متطور مبني بـ **Flutter** مع منطق لعب كامل، واجهة حديثة، ودعم البناء التلقائي عبر **GitHub Actions**.

## ✨ المميزات

- ✅ منطق لعب كامل (جميع قوانين الشطرنج)
- ✅ حركة جميع القطع (ملك، ملكة، برج، فيل، حصان، بيادق)
- ✅ اكتشاف الشاه (Check) والشاه والمات (Checkmate)
- ✅ اكتشاف حالات التعادل (Stalemate، fifty-move rule، insufficient material)
- ✅ الحركات الخاصة: الإنتقال الخاص (Castling)، الإ passant، الترقي (Promotion)
- ✅ واجهة تفاعلية مع تحديد المربعات وإظهار الحركات المشروعة
- ✅ سجل الحركات على الجانب
- ✅ نافذة انتهاء اللعبة مع خيار إعادة التشغيل
- ✅ تصميم حديث بصيغة دارك مود مع تأثيرات بصرية على القطع
- ✅ جاهز للبناء على GitHub Actions وإنتاج APK

## 📂 هيكل المشروع

```
chess_game_extracted/
├── lib/
│   ├── main.dart                  # نقطة الدخول
│   ├── engine/
│   │   └── chess_engine.dart      # محرك الشطرنج (منطق اللعب)
│   └── ui/
│       ├── chess_board.dart       # لوحة الشطرنج التفاعلية
│       └── chess_piece.dart       # composant قطعة الشطرنج
├── android/                       # مشروع أندرويد (Gradle)
├── .github/
│   └── workflows/
│       └── main.yml               # workflow لبناء APK تلقائياً
├── pubspec.yaml                   # اعتمادات Flutter
├── .gitignore                     # ملفات مستبعدة من Git
└── README.md                      # هذا الملف
```

## 🚀 البناء والتشغيل محلياً

### المتطلبات
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (الإصدار 3.24.0 أو أحدث)
- Android Studio أو VS Code مع إضافات Flutter

### الخطوات
```bash
# 1. دخل إلى مجلد المشروع
cd chess_game_extracted

# 2. جلب الاعتمادات
flutter pub get

# 3. تشغيل على محاكي أو جهاز متصل
flutter run

# 4. بناء APK للإصدار النهائي
flutter build apk --release
```

سيتم إنشاء APK في:
```
build/app/outputs/flutter-apk/app-release.apk
```

## ☁️ النشر على GitHub Actions

يحتوي المشروع على ملف `.github/workflows/main.yml` يقوم بـ:
1. سحب الكود من المستودع
2. تثبيت Java 17 و Flutter
3. جلب الاعتمادات (`flutter pub get`)
4. بناء APK بالإصدار النهائي (`flutter build apk --release`)
5. رفع ملف APK كمرفق (artifact) يمكن تحميله

### كيفية التفعيل
1. أنشئ مستودعاً جديداً على GitHub
2. ارفع محتويات مجلد `chess_game_extracted` إلى المستودع
3. اذهب إلى تبويب **Actions** في المستودع
4. شغّل workflow "Build Flutter APK" handوياً، أو سيشتغل عند كل Push

## 🎮 طريقة اللعب

1. ابدأ اللعبة بدور **الأبيض**
2. انقر على قطعة لتحديدها (ستظهر المربعات المتاحة خضراء)
3. انقر على مربع الهدف لتنفيذ الحركة
4. يتم تسجيل كل حركة في السجل على الجانب
5. عند انتهاء اللعبة (شاه ومات أو تعادل)، تظهر نافذة النتيجة
6. اضغط "لعب مرة أخرى" لبدء لعبة جديدة

## 🛠️ تقنيات الاستخدام

- **Flutter** - إطار العمل لواجهة المستخدم
- **Dart** - لغة البرمجة
- **GitHub Actions** - التكامل والنشر المستمر (CI/CD)
- **Gradle** - بناء تطبيق أندرويد

## 📄 الترخيص

هذا المشروع مفتوح المصدر ومتاح للاستخدام والتعديل بحرية.

---

تطوير: تطبيق شطرنج متطور باستخدام Flutter ♟️
