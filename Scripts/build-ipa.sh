#!/bin/zsh
#
#  build-ipa.sh
#  Afiat
#
#  Builds an unsigned device IPA for Sideloadly (it signs it with your Apple ID).
#  Needs Xcode installed on this Mac.
#
set -euo pipefail

cd "$(dirname "$0")/.."

PROJECT="Afiat.xcodeproj"
SCHEME="Afiat"
CONFIG="Release"
BUILD_DIR="build"
DD="$BUILD_DIR/DerivedData"
APP_NAME="Afiat"

if ! xcode-select -p >/dev/null 2>&1; then
  echo "Xcode is not installed or not selected."
  echo "Install Xcode from the App Store, open it once, then run:"
  echo "  sudo xcode-select -s /Applications/Xcode.app"
  exit 1
fi

echo "▸ Building $APP_NAME for iPhone (unsigned)"
rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"

xcodebuild \
  -project "$PROJECT" \
  -scheme "$SCHEME" \
  -configuration "$CONFIG" \
  -destination 'generic/platform=iOS' \
  -derivedDataPath "$DD" \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  build

APP="$DD/Build/Products/$CONFIG-iphoneos/$APP_NAME.app"

if [ ! -d "$APP" ]; then
  echo "The app was not built at $APP"
  exit 1
fi

echo "▸ Packaging the IPA"
STAGE="$BUILD_DIR/Payload"
rm -rf "$STAGE"
mkdir -p "$STAGE"
cp -R "$APP" "$STAGE/"

mkdir -p "$BUILD_DIR/ipa"
rm -f "$BUILD_DIR/ipa/$APP_NAME.ipa"
(cd "$BUILD_DIR" && zip -qry "ipa/$APP_NAME.ipa" Payload)
rm -rf "$STAGE"

echo "▸ Done: $(pwd)/$BUILD_DIR/ipa/$APP_NAME.ipa"
echo "  Open Sideloadly, drag this IPA in, enter your Apple ID, then Start."
