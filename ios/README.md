# Rytmix для iOS

Нативная iOS-версия Rytmix на **Swift**: UIKit + Core Graphics (отрисовка поля), CADisplayLink
(игровой цикл), AVAudioPlayer (музыка), UIImpactFeedbackGenerator (вибро-отклик). Без WebView.
Карты `.nbg` и музыка `.m4a` взяты из Android-версии.

## Состав

- `Rytmix/Core/` — чистая логика (только Foundation, тестируется отдельно):
  - `BeatMap.swift` — парсер карт `.nbg` (`время, дорожка, холд`), загрузка из бандла
  - `GameEngine.swift` — судейство 300/100/50/MISS, комбо, очки, ранги, холд-ноты
  - `GameSettings.swift` — настройки (калибровка, скорость кольца) и рекорды в UserDefaults
- `Rytmix/UI/` — экраны на UIKit:
  - `MenuViewController.swift` — список песен и «Как играть» / «Настройки»
  - `GameView.swift` — игровое поле (Core Graphics) и обработка касаний
  - `GameViewController.swift` — обратный отсчёт, звук, HUD, пауза
  - `ResultsViewController.swift` — ранг, счёт, точность, счётчики 300/100/50/MISS
  - `TutorialViewController.swift`, `SettingsViewController.swift`, `Theme.swift`
- `Rytmix/Resources/maps/*.nbg`, `Rytmix/Resources/audio/*.m4a` — 7 карт и 7 треков
- `Rytmix/Assets.xcassets/AppIcon.appiconset/` — иконка
- `Rytmix/Info.plist` — настройки бандла (портрет, имя Rytmix)
- `tests/main.swift` — автотесты логики (парсинг карт, окна судейства, автопрохождение на SS, холды)
- `project.yml` — спецификация для [xcodegen](https://github.com/yonaskolb/XcodeGen)
- `build-ios.sh` — сборка `.ipa` (macOS + Xcode + xcodegen)

## Тесты логики

```bash
swiftc ios/Rytmix/Core/BeatMap.swift ios/Rytmix/Core/GameEngine.swift ios/Rytmix/Core/GameSettings.swift \
  ios/tests/main.swift -o /tmp/rytmix_tests
/tmp/rytmix_tests
```

## Собрать .ipa вручную (macOS)

```bash
brew install xcodegen
bash ios/build-ios.sh
# результат: ios/build/Rytmix-ios.ipa (без подписи)
```

## Собрать через GitHub Actions

Workflow `.github/workflows/build-ios.yml` запускается на macOS-раннере при пуше в `ios/**`
и при ручном запуске (Actions → «Build Rytmix iOS (.ipa)» → Run workflow).
Он прогоняет тесты логики, собирает `Rytmix-ios.ipa` и прикрепляет его к релизу `ios-v1.1`.

## Установка на iPhone

`.ipa` не подписан (нет Apple Developer-сертификата). Варианты:

1. AltStore / Sideloadly / Scarlet — переподписывают `.ipa` твоим Apple ID и ставят на телефон.
2. Xcode — открыть проект (после `xcodegen generate`), выбрать свою команду подписи и запустить на устройство.
