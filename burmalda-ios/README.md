# Burmalda — звуковая шкатулка для iOS

Нативное приложение на **SwiftUI** (iOS 16+): 21 звук уже внутри, 5 тем оформления, живой анимированный фон, стеклянные карточки, поиск, категории, избранное, рулетка случайного звука, автоповтор и мини-плеер. Интернет нужен только для обновления каталога — все уже загруженные звуки работают офлайн.

- Приложение и сборки: **https://github.com/Hokch1k/burmalda**
- Обновляемый каталог звуков: **https://github.com/Hokch1k/burmalda-sounds**

## Что внутри

- **21 встроенный звук** (Патрик, Фотоаппарат, Пук, Музыка, Первый человек, Меллстрой и другие) — играют сразу после установки, без сети.
- **Обновляемый каталог**: приложение проверяет `catalog.json` в интернете, скачивает только новые или изменившиеся звуки и кладёт их в кэш. При следующем запуске они доступны офлайн.
- **Офлайн-режим**: если сети нет, приложение показывает встроенные и ранее скачанные звуки, а когда интернет появляется — само докачивает обновления.
- **Автообновление** можно выключить в настройках; там же — кнопка ручной проверки, сброс загруженных обновлений и статус синхронизации.
- **5 тем оформления** в настройках: «Неон», «Закат», «Кибер», «Матрица» и «Баблгам». Тема меняет анимированный фон, акценты, чипы, кнопки, плеер и экран настроек; выбор запоминается.
- **Автоповтор звука**: кнопка с двумя стрелками в мини-плеере зацикливает текущий звук. Повтор сохраняется при переходе к следующему звуку и сбрасывается при закрытии плеера.
- **Логотип Burmalda** в шапке главного экрана и в настройках.
- **Интерфейс**: живой градиентный фон (Canvas + TimelineView), стеклянные карточки, пружинные нажатия, эквалайзер, рулетка, полноэкранные настройки, тактильная отдача.
- **Проверка целостности**: SHA-256 для каждого скачанного файла, проверка имени файла и структуры каталога.
- **Иконка приложения** и шрифты Unbounded / Manrope (OFL) уже в комплекте.

## Установка IPA (без Apple Developer Program)

GitHub Actions собирает **unsigned IPA**. Его можно установить через SideStore, Feather или AltStore — они подписывают приложение бесплатным Apple ID.

1. Открой вкладку **Actions**: https://github.com/Hokch1k/burmalda/actions (workflow **Build Burmalda (unsigned IPA)**).
2. Дождись зелёной сборки (запускается автоматически при пуше в `main`, либо вручную через **Run workflow**).
3. Скачай артефакт **Burmalda-unsigned-ipa** и распакуй `Burmalda-unsigned.ipa`.
4. Установи IPA через SideStore / Feather / AltStore.

Готовая сборка также лежит локально в `burmalda-ios/dist/Burmalda-unsigned.ipa`.

Bundle ID: `com.hokch1k.burmalda`, версия `1.1` (build 2).

## Как добавить звук без пересборки приложения

Каталог и файлы звуков лежат в отдельном публичном репозитории **`Hokch1k/burmalda-sounds`**. Приложение тянет оттуда:

```
https://raw.githubusercontent.com/Hokch1k/burmalda-sounds/main/catalog.json
https://cdn.jsdelivr.net/gh/Hokch1k/burmalda-sounds@main/catalog.json
```

Первый адрес — основной, второй — запасной (CDN). Звуки скачиваются по адресу `sounds/<file>` относительно `catalog.json`.

### Способ 1: через скрипт (рекомендуется)

Скрипт сам пересчитает длительность, SHA-256, придумает `id`, обновит `version` и `updatedAt`.

```bash
# клонируем репозиторий с каталогом
git clone https://github.com/Hokch1k/burmalda-sounds.git
cd burmalda-sounds
pip install -r requirements.txt   # необязательно: скрипт использует только стандартную библиотеку

# добавляем новые звуки
cp ~/Downloads/novyi-zvuk.mp3 sounds/
python3 scripts/rebuild_catalog.py

# проверяем изменения и отправляем
git status
git diff catalog.json
git add sounds catalog.json overrides.json
git commit -m "add: новый звук"
git push
```

После пуша открой приложение → **Настройки → Проверить обновления** (или просто перезапусти при появлении интернета). Новый звук появится в коллекции, а всплывающая подсказка напишет, сколько звуков добавилось. Пересобирать IPA не нужно.

Требования к скрипту: Python 3.9+ и `ffprobe` (из состава FFmpeg) в `PATH`. Поддерживаются `.mp3`, `.m4a`, `.wav`, `.aac`, `.caf`.

### Способ 2: вручную через веб-интерфейс GitHub

1. Загрузи новый файл в папку `sounds/` (имя — только латиница, цифры, `-`, `_`; без пробелов и вложенных папок).
2. Открой `catalog.json` → **Edit** и добавь объект в массив `sounds`:

```json
{
  "id": "novyi-zvuk",
  "title": "Новый звук",
  "subtitle": "необязательная подпись",
  "file": "novyi-zvuk.mp3",
  "category": "memes",
  "emoji": "🎉",
  "colors": ["#56CCF2", "#2F80ED"],
  "duration": 3.5,
  "checksum": "<sha256 файла, необязательно>"
}
```

3. Увеличь `version` (например, `1` → `2`) и обнови `updatedAt`.
4. **Commit changes**.

Важно: `id` должен быть уникальным; `file` должен совпадать с именем загруженного файла; `title` обязателен. Если `checksum` указан, он должен быть корректной SHA-256 в hex (или убери поле совсем). Длительность влияет только на подпись на карточке.

### Названия, эмодзи и цвета

В `overrides.json` можно задать для каждого файла своё название, подпись, категорию, эмодзи, цвета и `id`. После правки запусти `scripts/rebuild_catalog.py`.

Доступные категории: `memes` (Мемы), `mellstroy` (Mellstroy), `effects` (Эффекты), `music` (Музыка). Всё остальное попадёт в «Другое».

## Как работает офлайн-логика

1. При запуске UI сразу показывает встроенный каталог (`Burmalda/Resources/Catalog/catalog.json`) и звуки из бандла — сеть для этого не нужна.
2. Если есть интернет, `SoundStore` скачивает `catalog.json` (с обходом кэша), валидирует его и сравнивает с локальным кэшем.
3. Для каждого звука:
   - если файл уже есть в кэше и его SHA-256 совпадает — ничего не качаем;
   - если файла нет в кэше, но он есть в бандле и совпадает по SHA-256 — используем встроенный;
   - иначе скачиваем `sounds/<file>` и атомарно сохраняем в `Application Support/Burmalda/sounds/`.
4. Скачанный каталог сохраняется в `Application Support/Burmalda/catalog.json` и используется при следующих запусках как основной.
5. Если сеть пропала, приложение не очищает коллекцию: остаются встроенные и уже скачанные звуки. При появлении сети `NWPathMonitor` запускает синхронизацию.
6. Если сервер вернул битый каталог, слишком большой файл, несовпавшую контрольную сумму или небезопасное имя файла — такой звук не попадёт в приложение.
7. Звуки, удалённые из каталога, перестают показываться, а их файлы вычищаются из кэша. Кнопка «Сбросить загруженные звуки» удаляет кэш и возвращает встроенный набор.

Кэш и бандл — разные вещи: обновление никогда не портит встроенный набор, потому что скачанное пишется только в `Application Support`.

## Локальная сборка на macOS

```bash
brew install xcodegen
cd burmalda-ios
xcodegen generate
open Burmalda.xcodeproj
```

Или из терминала:

```bash
xcodebuild build \
  -project burmalda-ios/Burmalda.xcodeproj \
  -scheme Burmalda \
  -configuration Release \
  -sdk iphoneos \
  -derivedDataPath burmalda-ios/build \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" \
  ARCHS=arm64 ONLY_ACTIVE_ARCH=NO
```

Для установки на iPhone без Apple Developer Program используй unsigned IPA из Actions и SideStore / Feather / AltStore.

## Структура

```
burmalda-ios/
├── project.yml                       # XcodeGen-спека
├── Burmalda/
│   ├── BurmaldaApp.swift
│   ├── Models/Sound.swift            # SoundItem, SoundCatalog, SoundCategory
│   ├── Services/
│   │   ├── SoundStore.swift          # каталог, кэш, офлайн-логика, синхронизация
│   │   ├── SoundPlayer.swift         # AVAudioPlayer, прогресс, пауза, повтор
│   │   ├── CatalogService.swift      # загрузка каталога и файлов, SHA-256
│   │   └── CatalogValidator.swift    # защита от битого каталога
│   ├── Theme/
│   │   ├── Theme.swift               # нейтральные цвета и шрифты
│   │   └── AppTheme.swift            # 5 тем оформления + ThemeManager
│   ├── Views/
│   │   ├── RootView.swift            # фон, тосты, мини-плеер
│   │   ├── HomeView.swift            # главный экран
│   │   ├── SettingsView.swift        # настройки и обновления
│   │   ├── SoundCard.swift           # карточка звука
│   │   ├── PlayerBar.swift           # нижний плеер
│   │   ├── AuroraBackgroundView.swift# анимированный фон
│   │   └── Components.swift          # стили кнопок, эквалайзер, тост
│   └── Resources/
│       ├── Sounds/                   # 21 mp3
│       ├── Catalog/catalog.json      # встроенный каталог
│       ├── Fonts/                    # Unbounded + Manrope (OFL)
│       └── Assets.xcassets/          # иконка, логотип, шум, цвета
├── dist/Burmalda-unsigned.ipa        # готовая сборка (не коммитится)
└── README.md

.github/workflows/build-burmalda.yml  # сборка unsigned IPA (macos-latest)

burmalda-catalog/                     # содержимое репозитория burmalda-sounds
├── catalog.json
├── overrides.json
├── requirements.txt
├── sounds/                           # mp3-файлы
└── scripts/rebuild_catalog.py
```

## Примечания

- Шрифты Unbounded и Manrope распространяются по лицензии SIL Open Font License; тексты лицензий лежат рядом со шрифтами.
- `ITSAppUsesNonExemptEncryption = false` — приложение использует только стандартный HTTPS, это не требует экспортной декларации.
- Минимальная версия iOS — 16.0. Приложение работает в тёмной теме, на iPhone и iPad.
