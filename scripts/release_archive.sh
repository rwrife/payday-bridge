#!/usr/bin/env bash
set -euo pipefail

archive="$RUNNER_TEMP/PaydayBridge.xcarchive"
source_icon=AppStore/icon.png
catalog=PaydayBridge/Assets.xcassets/AppIcon.appiconset
args=()
case "${1:-}" in
  unsigned)
    args+=(CODE_SIGNING_ALLOWED=NO)
    ;;
  signed)
    if [ ! -s "$source_icon" ]; then
      echo "::error::Issue #7's generated App Store icon is required before publishing."
      exit 1
    fi
    args+=(-allowProvisioningUpdates
      -authenticationKeyPath "$RUNNER_TEMP/asc-api-key.p8"
      -authenticationKeyID "$ASC_KEY_ID"
      -authenticationKeyIssuerID "$ASC_ISSUER_ID"
      "DEVELOPMENT_TEAM=$ASC_TEAM_ID" "MARKETING_VERSION=$VERSION" "CURRENT_PROJECT_VERSION=$BUILD_NUMBER")
    ;;
  *)
    echo "::error::Usage: release_archive.sh unsigned|signed"
    exit 1
    ;;
esac

developer_dir=""
for app in /Applications/Xcode*.app; do
  [ -d "$app" ] || continue
  candidate="$app/Contents/Developer"
  if version="$(DEVELOPER_DIR="$candidate" xcodebuild -version 2>/dev/null)" \
    && [ "$version" = $'Xcode 26.0.1\nBuild version 17A400' ]; then
    developer_dir="$candidate"
    break
  fi
done
if [ -z "$developer_dir" ]; then
  echo "::error::Required Xcode 26.0.1 (17A400) is unavailable."
  exit 1
fi
export DEVELOPER_DIR="$developer_dir"
printf 'DEVELOPER_DIR=%s\n' "$DEVELOPER_DIR" >> "$GITHUB_ENV"
sdk="$(xcrun --sdk iphoneos --show-sdk-version)"
if [[ ! "$sdk" =~ ^[0-9]+\.[0-9]+(\.[0-9]+)?$ ]] || [ "${sdk%%.*}" -lt 26 ]; then
  echo "::error::iOS SDK 26 or newer is required; found $sdk."
  exit 1
fi

if [ -e "$source_icon" ]; then
  icon_name="$(python3 - "$catalog/Contents.json" <<'PY'
import json, sys
with open(sys.argv[1]) as f:
    images = json.load(f)["images"]
filenames = [image["filename"] for image in images
             if image.get("size") == "1024x1024" and "filename" in image]
if (len(filenames) != 1 or not isinstance(filenames[0], str)
        or filenames[0] in ("", ".", "..") or "/" in filenames[0] or "\\" in filenames[0]):
    sys.exit("Expected exactly one 1024x1024 AppIcon filename in the asset catalog.")
print(filenames[0])
PY
)"
  if ! cmp -s "$source_icon" "$catalog/$icon_name"; then
    echo "::error::App Store artwork and the Xcode AppIcon must match."
    exit 1
  fi
  if ! sips -g format -g pixelWidth -g pixelHeight -g hasAlpha "$source_icon" \
      | awk '/format: png$/ {png=1} /pixelWidth: 1024$/ {w=1} /pixelHeight: 1024$/ {h=1} /hasAlpha: no$/ {opaque=1}
             END {exit !(png && w && h && opaque)}'; then
    echo "::error::App Store artwork must be an opaque 1024x1024 PNG without an alpha channel."
    exit 1
  fi
fi

xcodebuild -quiet archive -project PaydayBridge.xcodeproj -scheme PaydayBridge \
  -configuration Release -destination 'generic/platform=iOS' -archivePath "$archive" "${args[@]}"

python3 - "$archive/Products/Applications/PaydayBridge.app" "$1" "$source_icon" <<'PY'
import os, plistlib, sys
from pathlib import Path

app = Path(sys.argv[1])
with (app / "Info.plist").open("rb") as f:
    info = plistlib.load(f)
if info.get("CFBundleIdentifier") != "com.infinityball.paydaybridge" or info.get("UIDeviceFamily") != [1]:
    sys.exit("Archive bundle identifier or device family does not match the iPhone-only contract.")
if not (app / "PrivacyInfo.xcprivacy").is_file():
    sys.exit("Privacy manifest is missing from the archive.")
if sys.argv[2] == "signed":
    if (info.get("CFBundleShortVersionString"), info.get("CFBundleVersion")) != (
        os.environ["VERSION"], os.environ["BUILD_NUMBER"]
    ):
        sys.exit("Archive version or build number does not match the requested release.")
if Path(sys.argv[3]).exists():
    primary_icon = info.get("CFBundleIcons", {}).get("CFBundlePrimaryIcon", {})
    if primary_icon.get("CFBundleIconName") != "AppIcon" or not (app / "Assets.car").is_file():
        sys.exit("AppIcon resources are missing from the archive.")
print("Verified archived iPhone-only bundle and resources.")
PY

if [ "$1" = signed ]; then
  codesign --verify --strict "$archive/Products/Applications/PaydayBridge.app"
fi
