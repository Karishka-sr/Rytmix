# Rytmix для iOS

iOS-версия Rytmix: нативная Swift-обёртка (`WKWebView`) + игровой движок на Canvas.
Карты `.nbg` и музыка `.m4a` взяты из Android-версии.

## Состав

- `Rytmix/AppDelegate.swift`, `Rytmix/GameViewController.swift` — оболочка приложения (WKWebView, аудио, safe area)
- `Rytmix/www/` — сама игра: `index.html`, `css/`, `js/game.js`, `js/maps.js`, `maps/*.nbg`, `audio/*.m4a`
- `Rytmix/Assets.xcassets/AppIcon.appiconset/` — иконка
- `Rytmix/Info.plist` — настройки бандла
- `project.yml` — спецификация для [xcodegen](https://github.com/yonaskolb/XcodeGen)
- `build-ios.sh` — сборка `.ipa` (macOS + Xcode + xcodegen)

## Собрать .ipa вручную (macOS)

```bash
brew install xcodegen
bash ios/build-ios.sh
# результат: ios/build/Rytmix-ios.ipa (без подписи)
```

## Собрать через GitHub Actions

Workflow `.github/workflows/build-ios.yml` запускается на macOS-раннере при пуше в `ios/**`
и при ручном запуске (Actions → «Build Rytmix iOS (.ipa)» → Run workflow).
Он собирает `Rytmix-ios.ipa` и прикрепляет его к релизу `ios-v1.0`.

## Установка на iPhone

`.ipa` не подписан (нет Apple Developer-сертификата). Варианты:

1. AltStore / Sideloadly / Scarlet — переподписывают `.ipa` твоим Apple ID и ставят на телефон.
2. Xcode — открыть проект (после `xcodegen generate`), выбрать свою команду подписи и запустить на устройство.
