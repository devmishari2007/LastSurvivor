# الأصول الثنائية: القائمة والمصادر والاستعادة
# Binary assets: inventory, sources and restore steps

الأصول الثنائية غير مضمّنة في هذا المستودع (183 ملفًا، 36,061,318 بايت
مع الأيقونة). ملفات `*.import` النصية المرافقة مضمّنة، فإذا وضعت كل
ملف ثنائي في مكانه بالاسم نفسه استورده Godot 4.3 بنفس المعرفات
والإعدادات. القائمة الكاملة: [ASSETS-MANIFEST.txt](ASSETS-MANIFEST.txt).

Binary assets are not included in this repository (183 files,
36,061,318 bytes including the icon). Their text `*.import` sidecars
are included, so placing each binary back at the same path/name makes
Godot 4.3 import it with the same UIDs and settings. Full list:
[ASSETS-MANIFEST.txt](ASSETS-MANIFEST.txt).

## المصادر والرخص / Sources and licenses

| المسار / Path | العدد / Files | المصدر / Source | الرخصة / License |
|---|---|---|---|
| `assets/characters/Character_Soldier.glb` | 1 | Quaternius — Toon Shooter Game Kit، نسخة glTF: https://quaternius.com/packs/toonshootergamekit.html | CC0 1.0 |
| `assets/models/car/` (+ `Textures/colormap.png`) | 15 | Kenney — Car Kit 3.1: https://kenney.nl/assets/car-kit | CC0 1.0 |
| `assets/models/commercial/` (+ colormap) | 21 | Kenney — City Kit (Commercial) 2.1: https://kenney.nl/assets/city-kit-commercial | CC0 1.0 |
| `assets/models/suburban/` (+ colormap) | 34 | Kenney — City Kit (Suburban) 2.0: https://kenney.nl/assets/city-kit-suburban | CC0 1.0 |
| `assets/models/nature/` | 32 | Kenney — Nature Kit 2.1: https://kenney.nl/assets/nature-kit | CC0 1.0 |
| `assets/models/survival/` (+ colormap) | 32 | Kenney — Survival Kit: https://kenney.nl/assets/survival-kit | CC0 1.0 |
| `assets/textures/` | 18 | ambientCG خامات PBR نسخة 1K JPG (انظر الجدول تحت): https://ambientcg.com | CC0 1.0 |
| `assets/sky/kloppenheim_06_1k.hdr` | 1 | Poly Haven — Kloppenheim 06، نسخة 1k HDR: https://polyhaven.com/a/kloppenheim_06 | CC0 1.0 |
| `assets/fonts/Cairo.ttf` | 1 | خط Cairo من Google Fonts: https://fonts.google.com/specimen/Cairo | SIL OFL 1.1 |
| `assets/sounds/` (أصوات السلاح الستة) | 6 | The Free Firearm Sound Library (Ben Jaszczak, Brian Nelson, Kevin Heras, Matthew Nanney): https://opengameart.org/content/the-free-firearm-sound-library | CC0 1.0 |
| `assets/sounds/` (البقية) + `icon.png` | 21 + 1 | مصنّعة داخل المشروع نفسه (أصوات واجهة/علاج/انفجار/رياح/محرك مولّدة بالكود، وأيقونة المشروع) | ملك المشروع، MIT مع الكود |

### خامات ambientCG / ambientCG textures

كل خامة ملفان (`_color` و`_normalgl`) من حزمة 1K-JPG، أعيدت تسميتهما
بحروف صغيرة: `asphalt012` (Asphalt012)، `bricks097` (Bricks097)،
`concrete034` (Concrete034)، `grass004` (Grass004)، `ground111`
(Ground111)، `metal063` (Metal063)، `planks037a` (Planks037A)،
`rock063` (Rock063)، `roofingtiles013a` (RoofingTiles013A).
صفحة كل خامة: `https://ambientcg.com/view?id=<الاسم الأصلي>`.

Each texture is two files (`_color`, `_normalgl`) from the 1K-JPG pack,
renamed to lowercase (list above). Each texture page:
`https://ambientcg.com/view?id=<OriginalName>`.

### أصوات السلاح / Firearm sounds

`ak.wav`, `pistol.wav`, `rifle.wav`, `shotgun.wav`, `smg.wav`,
`sniper.wav` مقصوصة ومُطبّعة من تسجيلات المكتبة الأصلية، فالاستعادة
من المصدر تعطي التسجيلات الخام لا القصّات نفسها بالضبط.

`ak.wav`, `pistol.wav`, `rifle.wav`, `shotgun.wav`, `smg.wav`,
`sniper.wav` are trimmed and normalised from the library's original
recordings, so restoring from source gives the raw recordings, not the
exact same cuts.

## خطوات الاستعادة / Restore steps

1. نزّل كل حزمة من مصدرها في الجدول أعلاه (كلها مجانية بلا حساب عدا
   ما يطلبه الموقع نفسه). Download each pack from its source above.
2. انسخ الملفات المطلوبة فقط — أسماؤها في `ASSETS-MANIFEST.txt` — إلى
   مساراتها نفسها داخل المشروع. نماذج Kenney بصيغة GLB من مجلد
   `Models/GLB format` داخل كل حزمة، مع `Textures/colormap.png` حيث
   وُجدت. Copy only the needed files (names in `ASSETS-MANIFEST.txt`)
   to the same paths. Kenney models are the GLB files from each pack's
   `Models/GLB format` folder, plus `Textures/colormap.png` where present.
3. الأصوات المصنّعة داخل المشروع وأيقونته لا مصدر خارجي لها: تؤخذ من
   نسخة المشروع الأصلية أو من حزمة أصول مرفقة بإصدار رسمي إن وُجدت.
   The in-project synthesized sounds and the icon have no external
   source: take them from the original project copy or from an asset
   pack attached to an official release, if one exists.
4. افتح المشروع في Godot 4.3 واتركه يستورد؛ وجود ملفات `.import`
   يضمن نفس الإعدادات. Open the project in Godot 4.3 and let it
   import; the `.import` files guarantee the same settings.
5. تحقق سريع: `godot --headless --path . -- --autotest`.
   Quick check: `godot --headless --path . -- --autotest`.

ملاحظة: رخص CC0 تسمح بإعادة توزيع الأصول نفسها، فيمكن لاحقًا إرفاق
حزمة الأصول الكاملة كملف في إصدار (Release) بدل خطوات التنزيل اليدوية،
مع بقاء إشعارات [ASSET_CREDITS.md](../ASSET_CREDITS.md).

Note: CC0 permits redistributing the assets themselves, so the full
asset pack can later be attached to a Release instead of manual
downloads, keeping the [ASSET_CREDITS.md](../ASSET_CREDITS.md) notices.
