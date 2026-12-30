# الصامد الأخير — Last Survivor

**باتل رويال أوفلاين بمنظور أول/ثالث ضد 19 بوتًا، بمحرك Godot 4.3**
**An offline first/third-person battle royale against 19 bots, built with Godot 4.3**

لعبة أندرويد كاملة بلا إنترنت: خريطة مدينة/مزارع/معسكرات، 6 أسلحة بأسماء
أصلية، مركبات قابلة للقيادة، منطقة آمنة تتقلص، محرر ترتيب أزرار، إطلاق
بالضغط المستمر، وإحساس باقتراب العدو. الواجهة عربية/إنجليزية.

A complete offline Android game: a city/farm/camp map, 6 weapons with
original names, drivable vehicles, a shrinking safe zone, a button-layout
editor, hold-to-spray fire, and enemy-approach sense. Arabic/English UI.

## مهم قبل البناء / Read this first

هذا المستودع يحتوي **الكود والمشاهد وملفات الاستيراد النصية فقط**.
الأصول الثنائية (نماذج/صور/أصوات/خط/سماء — 183 ملفًا، نحو 36MB) غير
مضمّنة هنا؛ كلها مرخّصة CC0 أو OFL ومصادرها وخطوات استعادتها موثقة في
[docs/ASSETS.md](docs/ASSETS.md)، والقائمة الكاملة بأسماء الملفات في
[docs/ASSETS-MANIFEST.txt](docs/ASSETS-MANIFEST.txt). بدون استعادتها
لن تعمل اللعبة (الكود يحمّل الجندي والنماذج والخامات والأصوات منها).

This repository contains **code, scenes and text import sidecars only**.
The binary assets (models/images/sounds/font/sky — 183 files, ~36MB) are
not included; all are CC0- or OFL-licensed, with sources and restore
steps in [docs/ASSETS.md](docs/ASSETS.md) and the full file list in
[docs/ASSETS-MANIFEST.txt](docs/ASSETS-MANIFEST.txt). The game will not
run until they are restored (the code loads the soldier, models,
textures and sounds from them).

## البناء / Building

1. استعد الأصول كما في [docs/ASSETS.md](docs/ASSETS.md) وضعها في
   أماكنها (`assets/...` و`icon.png` في الجذر)، ثم افتح المشروع في
   Godot 4.3 واتركه يستوردها.
   Restore the assets per [docs/ASSETS.md](docs/ASSETS.md) into place
   (`assets/...` plus `icon.png` at the root), then open the project in
   Godot 4.3 and let it import them.
2. ثبّت قوالب تصدير Godot 4.3 واضبط مسار Android SDK وJDK في إعدادات
   المحرر. انسخ `export_presets.example.cfg` إلى `export_presets.cfg`
   واملأه بمفتاح توقيعك أنت — ملفك المملوء مستثنى من Git ولا يُرفع أبدًا.
   Install the Godot 4.3 export templates and set the Android SDK/JDK
   paths in editor settings. Copy `export_presets.example.cfg` to
   `export_presets.cfg` and fill in your own signing keystore — your
   filled file is git-ignored and must never be committed.
3. صدّر preset «Android» (arm64) من المحرر، أو:
   Export the "Android" preset (arm64) from the editor, or:

   ```
   godot --headless --path . --export-release "Android" out.apk
   ```

## اختبار سريع / Quick test

```
godot --headless --path . -- --autotest
```

محاكاة 14 ثانية وطباعة الحالة. / A 14-second simulation that prints state.

## بنية المشروع / Project layout

- `scripts/main.gd` — منطق اللعبة والخريطة والبوتات والمركبات.
  Game logic, map, bots, vehicles.
- `scripts/fighter.gd` — اللاعب/البوت ونموذج الجندي وأسلحته.
  Player/bot, soldier model and its weapons.
- `scripts/hud.gd` — القوائم وواجهة اللمس بالكود، عربي/إنجليزي.
  Menus and touch HUD built in code, Arabic/English.
- `scenes/main.tscn` — المشهد الرئيسي. / Main scene.
- `assets/**/*.import` — إعدادات استيراد نصية محفوظة لاستعادة الأصول
  بنفس المعرفات والإعدادات. / Text import settings kept so restored
  assets keep the same UIDs and settings.

## المطور / Developer

**Dev Mishari** — WhatsApp · Telegram [@TheLoneSpider](https://t.me/TheLoneSpider) ·
[Channel](https://t.me/TheLoneSpiderDev) ·
Instagram [@dev_mishari](https://instagram.com/dev_mishari) ·
YouTube [@thelonespiderdev](https://youtube.com/@thelonespiderdev) ·
GitHub [devmishari2007/LastSurvivor](https://github.com/devmishari2007/LastSurvivor)

داخل اللعبة: زر «معلوماتي» في القائمة الرئيسية يفتح هذه الروابط.
In game: the "My info" button in the main menu opens these links.

## الرخصة / License

الكود برخصة MIT باسم Dev Mishari — انظر [LICENSE](LICENSE). الأصول
ليست جزءًا من رخصة الكود: كل أصل برخصته (CC0/OFL) كما في
[ASSET_CREDITS.md](ASSET_CREDITS.md). لا محتوى من أي لعبة تجارية؛
الاسم والخريطة وأسماء الأسلحة أصلية.

Code is MIT-licensed under Dev Mishari — see [LICENSE](LICENSE). Assets
are not covered by the code license: each keeps its own (CC0/OFL) as in
[ASSET_CREDITS.md](ASSET_CREDITS.md). No content from any commercial
game; the name, map and weapon names are original.
