# Flutter App: Photo Uploader (Riverpod + go_router + dio + image_picker)

## Быстрый старт
1. Установи Flutter SDK и запусти `flutter doctor`.
2. Установи зависимости:
```bash
flutter pub get
```
3. Запуск:
```bash
# Android эмулятор
flutter run

# Windows десктоп / iOS симулятор / Web — также поддерживаются
```

Важно: Backend должен быть поднят на `http://localhost:8080` (или `http://10.0.2.2:8080` для Android эмулятора). База и MinIO поднимаются через docker-compose в проекте `server_loader_photo`.

## Возможности
- Выбор до 5 фото из галереи (image_picker)
- Очередная загрузка (по одному файлу), прогресс «Uploading photo X of Y»
- Статусы по каждому фото: Pending / Uploading / Uploaded / Error
- Кнопка «Retry failed» — дозагружает только упавшие

## Архитектура клиента
- `lib/main.dart` — инициализация Riverpod и маршрутизация через go_router
- `lib/upload/upload_models.dart` — модели UI состояний (статусы/прогресс)
- `lib/upload/upload_provider.dart` — Notifier с очередью загрузок, HTTP через dio
- `lib/upload/upload_screen.dart` — UI: выбор, список, прогресс, retry

## Почему так (обоснование)
- Riverpod — современный типобезопасный state management, легко тестировать и масштабировать логику очереди.
- go_router — единообразная навигация и масштабируемые маршруты.
- dio — гибкий и быстрый HTTP-клиент с коллбэками прогресса (удобно для загрузки файлов).
- image_picker — нативный и стабильный плагин для выбора фото.
- Надёжность структуры — строгая очередность (одна загрузка в момент времени), явные статусы и прогресс; UI и логика отделены, что упрощает поддержку.

## Платформенные заметки
- Android: включены INTERNET и READ_MEDIA_IMAGES; для SDK <= 32 используется READ_EXTERNAL_STORAGE; разрешён cleartext HTTP для локальной разработки.
- iOS: `NSPhotoLibraryUsageDescription` и ATS `NSAllowsArbitraryLoads=true` для локального HTTP.
