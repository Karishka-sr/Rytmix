#!/usr/bin/env bash
# Сборка неподписанного Rytmix.ipa (macOS + Xcode + xcodegen).
# Запуск:  bash ios/build-ios.sh
set -euo pipefail

cd "$(dirname "$0")"

SCHEME="Rytmix"
PROJECT="Rytmix.xcodeproj"
BUILD_DIR="$PWD/build"
DERIVED="$BUILD_DIR/DerivedData"
IPA_PATH="$BUILD_DIR/Rytmix-ios.ipa"

if ! command -v xcodegen >/dev/null 2>&1; then
  echo "xcodegen не найден. Установи: brew install xcodegen" >&2
  exit 1
fi
if ! command -v xcodebuild >/dev/null 2>&1; then
  echo "xcodebuild не найден — нужен macOS с установленным Xcode." >&2
  exit 1
fi

echo "==> Генерирую Xcode-проект (xcodegen)"
xcodegen generate

echo "==> Собираю Rytmix.app (Release, iphoneos, без подписи)"
xcodebuild \
  -project "$PROJECT" \
  -scheme "$SCHEME" \
  -configuration Release \
  -sdk iphoneos \
  -destination "generic/platform=iOS" \
  -derivedDataPath "$DERIVED" \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  CODE_SIGN_ENTITLEMENTS="" \
  build

APP_PATH="$DERIVED/Build/Products/Release-iphoneos/Rytmix.app"
if [ ! -d "$APP_PATH" ]; then
  echo "Не найден собранный app: $APP_PATH" >&2
  exit 1
fi

# Если www не попал в бандл как папка — докладываем вручную.
if [ ! -d "$APP_PATH/www" ]; then
  echo "==> Докладываю www в бандл"
  cp -R "Rytmix/www" "$APP_PATH/www"
fi

echo "==> Упаковываю .ipa"
EXPORT_DIR="$BUILD_DIR/ipa"
rm -rf "$EXPORT_DIR"
mkdir -p "$EXPORT_DIR/Payload"
cp -R "$APP_PATH" "$EXPORT_DIR/Payload/Rytmix.app"
rm -f "$IPA_PATH"
(cd "$EXPORT_DIR" && zip -qry "$IPA_PATH" Payload)

echo "==> Готово: $IPA_PATH"
ls -lh "$IPA_PATH"
