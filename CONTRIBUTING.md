# المساهمة — Contributing

شكرًا لاهتمامك بالصامد الأخير. / Thanks for your interest in Last Survivor.

- قبل أي تعديل: استعد الأصول كما في [docs/ASSETS.md](docs/ASSETS.md)
  وتأكد أن `godot --headless --path . -- --autotest` يعمل عندك.
  Before changing anything: restore the assets per
  [docs/ASSETS.md](docs/ASSETS.md) and confirm the autotest above runs.
- الأصول الجديدة يجب أن تكون أصلية أو مرخّصة بما يسمح بإعادة التوزيع
  (CC0/OFL أو ما يعادلها)، مع ذكر مصدرها ورخصتها في
  [ASSET_CREDITS.md](ASSET_CREDITS.md). لا محتوى من ألعاب تجارية.
  New assets must be original or licensed for redistribution (CC0/OFL
  or equivalent), credited with source and license in
  [ASSET_CREDITS.md](ASSET_CREDITS.md). No commercial-game content.
- لا ترفع أبدًا: مفاتيح توقيع، `export_presets.cfg` المملوء، كلمات
  مرور، أو مجلد `.godot/`. ملف الإعدادات النموذجي وحده في المستودع.
  Never commit signing keys, a filled `export_presets.cfg`, passwords,
  or the `.godot/` folder. Only the example preset belongs in the repo.
- حافظ على الواجهة عربية/إنجليزية معًا، وعلى عمل اللعبة أوفلاين بالكامل.
  Keep the UI Arabic/English together and the game fully offline.
- صف تغييرك في طلب الدمج: ما الذي تغيّر وكيف جرّبته (جهاز/محاكاة).
  Describe your change in the pull request: what changed and how you
  tested it (device/simulation).
