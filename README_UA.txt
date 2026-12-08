РИБОЛОВЛЯ УКРАЇНИ 3D — ПОВНИЙ ANDROID ПАКЕТ
==========================================

Вміст архіву:
1. www/index.html — повністю автономна офлайн 3D-гра (працює без інтернету).
2. www/manifest.json та www/sw.js — конфігурація PWA для миттєвого встановлення на Android як додаток.
3. package.json та capacitor.config.json — готовий проект Capacitor для компіляції підписаного .apk файлу.
4. .github/workflows/build-apk.yml — скрипт автоматичної хмарної збірки APK через GitHub Actions.

ЯК ЗАПУСТИТИ АБО ЗІБРАТИ APK:
Спосіб 1 (Найшвидший — встановлення на телефон без компіляції):
- Відкрийте папку www/ у будь-якому локальному веб-сервері або через Chrome на Android і натисніть «Встановити додаток» (Add to Home Screen). Гра працюватиме повністю офлайн як нативний додаток.

Спосіб 2 (Компіляція класичного .apk файлу на ПК):
1. Встановіть Node.js та Android Studio (Android SDK).
2. У терміналі в папці проекту виконайте:
   npm install
   npm run build:apk
3. Готовий файл з'явиться за шляхом: android/app/build/outputs/apk/debug/app-debug.apk

Спосіб 3 (Автоматична збірка APK без Android Studio через GitHub):
1. Завантажте вміст цього архіву в новий репозиторій на GitHub.
2. Перейдіть у вкладку Actions -> Build Android APK -> Run workflow.
3. За 2 хвилини скачайте готовий app-debug.apk у розділі Artifacts.
