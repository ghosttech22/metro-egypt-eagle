# Metro Egypt Eagle 🦅 — مترو مصر إيجل

A Cairo Metro driver simulation built with Godot 4.
محاكاة لقائد مترو أنفاق القاهرة، مبنية بـ Godot 4.

---

## عن اللعبة / About the game

**بالعربي:** مترو مصر إيجل محاكاة لسائق مترو أنفاق القاهرة. اللاعب هو سائق على **الخط الثالث**، والمشوار بيبدأ قبل محطة الكيت كات ويوصلها كأول محطة. المحطات حقيقية من الخط الثالث، وكل محطة لها تصميمها الخاص.

**English:** Metro Egypt Eagle is a simulation game where you drive a Cairo Metro train. The player is a driver on **Line 3**. A run starts before Kit Kat station and arrives there as the first station. The stations are real Cairo Metro Line 3 stations, and each station has its own design.

## طريقة اللعب / Gameplay

**بالعربي:**

- قيادة القطار بين المحطات والتوقف في المحطة.
- فتح وغلق الأبواب لنزول الركاب وصعودهم.
- شاشة صغيرة في الكابينة بتوريك الركاب.
- كاميرات المحطة (زرار V) بتخليك تشوف المحطة من زواياها.
- المسؤولية: غلق الأبواب على راكب أو السفر قبل ما الصعود يخلص ليه عواقب — نجوم/مخالفة وفلوس في أعلى الشاشة.

**English:**

- Drive the train between stations and stop at the platform.
- Open and close the doors to let passengers off and on.
- A small screen in the cab shows the passengers.
- Station cameras (V key) let you see the station from its own viewpoints.
- Responsibility matters: closing the doors on a passenger, or leaving while people are still boarding, has consequences (stars / a penalty, with money shown at the top of the screen).

## التقنية / Tech

- **Engine:** Godot 4.3 (GDScript).
- **Target:** Android APK.
- **Offline:** the game is built to run offline, with no connection required.
- **Lighting:** the car's lighting is baked into the 3D model; the scenes carry no dynamic scene lights.

## الحالة / Status

**بالعربي:** نموذج قيد التطوير (prototype). مفيش نسخة منشورة، ولا تحميلات عامة، ولا إصدار رسمي لحد الآن.

**English:** Work in progress prototype. There is no published build, no public downloads and no release yet.

## اللي في المستودع / What is in this repository

**بالعربي:** سكريبتات GDScript والمشاهد (`*.tscn`) وملف المشروع (`project.godot`) و`export_presets.cfg` — نص بس. الأصول ثلاثية الأبعاد والتكسچرات **مش مرفوعة** هنا: الأصول الخارجية مرخّصة لصاحبها وبنستخدمها في البناء، ومش بنعيد توزيعها في المستودع.

**English:** The GDScript sources, the Godot scenes (`*.tscn`), `project.godot` and `export_presets.cfg` — text only. The 3D assets and textures are **not** included here: third-party assets stay with their authors and are used in the build, and are not redistributed in this repository.

## حقوق واعتمادات / Credits

- **التصميم والتطوير / Design and development:** GHØST Studio (GitHub: [@ghosttech22](https://github.com/ghosttech22)).
- **قاعدة موديل داخلية عربة المترو المستخدمة في البناء / Base subway car interior model used in the build:** "Subway train interior" by Lukas Hahn 3D (@specter), licensed **CC BY 4.0** — https://sketchfab.com/3d-models/subway-train-interior-f90d26d89ad44da4af508648f870a816 (not redistributed in this repository).

## تشغيل المشروع / Running the project

**بالعربي:** افتح فولدر المشروع بـ Godot 4.3. أول فتح بيعيد بناء مجلد `.godot` لوحده. المشهد اللي بيتفرج عليه: `walk.tscn` — أسهم الكيبورد للمشي، والكاميرا بتمشي لوحدها في مسار المشاهدة. ملاحظة: من غير ملفات الأصول (المش رفوعة هنا) المشاهد مش هتشتغل كاملة.

**English:** Open the project folder with Godot 4.3. On first open it rebuilds the `.godot` folder by itself. The walkthrough scene is `walk.tscn` — arrow keys to move, and the camera follows its own walkthrough path. Note: without the asset files (not included here) the scenes will not run fully.
