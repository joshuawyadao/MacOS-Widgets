#!/bin/bash

set -euo pipefail

resolve_developer_dir() {
    if [[ -n "${XCODE_DEVELOPER_DIR:-}" ]]; then
        if [[ -x "$XCODE_DEVELOPER_DIR/usr/bin/xcodebuild" ]]; then
            echo "$XCODE_DEVELOPER_DIR"
            return
        fi
        echo "FAIL: XCODE_DEVELOPER_DIR does not point to a full Xcode installation." >&2
        return 1
    fi

    if [[ -n "${DEVELOPER_DIR:-}" ]]; then
        if [[ -x "$DEVELOPER_DIR/usr/bin/xcodebuild" ]]; then
            echo "$DEVELOPER_DIR"
            return
        fi
        echo "FAIL: DEVELOPER_DIR does not point to a full Xcode installation." >&2
        return 1
    fi

    local system_selected
    system_selected="$(xcode-select --print-path 2>/dev/null || true)"
    if [[ -x "$system_selected/usr/bin/xcodebuild" ]]; then
        echo "$system_selected"
        return
    fi

    if [[ -x "/Applications/Xcode.app/Contents/Developer/usr/bin/xcodebuild" ]]; then
        echo "/Applications/Xcode.app/Contents/Developer"
        return
    fi

    echo "FAIL: Select a full Xcode installation or set DEVELOPER_DIR." >&2
    return 1
}

readonly SCRIPT_DIRECTORY="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly PROJECT_ROOT="$(cd "$SCRIPT_DIRECTORY/.." && pwd)"
readonly PROJECT_PATH="$PROJECT_ROOT/DesktopWidgets.xcodeproj"
readonly SCHEME="DesktopWidgets"
readonly SHARED_SCHEME="$PROJECT_PATH/xcshareddata/xcschemes/DesktopWidgets.xcscheme"
readonly RUNTIME_REFRESH_SCRIPT="$PROJECT_ROOT/Scripts/refresh-widget-runtime.sh"
readonly RUNTIME_REFRESH_TEST="$PROJECT_ROOT/Scripts/test-refresh-widget-runtime.sh"
readonly PERSONAL_TEAM_SCRIPT="$PROJECT_ROOT/Scripts/configure-personal-team.sh"
readonly FRIENDLY_INSTALL_SCRIPT="$PROJECT_ROOT/Scripts/personal-installation.sh"
readonly FRIENDLY_INSTALL_LIBRARY="$PROJECT_ROOT/Scripts/personal-installation-lib.sh"
readonly FRIENDLY_INSTALL_TEST="$PROJECT_ROOT/Scripts/test-personal-installation.sh"
readonly AUTOMATIC_REFRESH_LIBRARY="$PROJECT_ROOT/Scripts/automatic-refresh-lib.sh"
readonly AUTOMATIC_REFRESH_SCRIPT="$PROJECT_ROOT/Scripts/automatic-refresh.sh"
readonly AUTOMATIC_REFRESH_MANAGER="$PROJECT_ROOT/Scripts/manage-automatic-refresh.sh"
readonly AUTOMATIC_REFRESH_TEST="$PROJECT_ROOT/Scripts/test-automatic-refresh.sh"
readonly PACKAGE_SCRIPT="$PROJECT_ROOT/Scripts/package-personal-installer.sh"
readonly PACKAGE_TEST="$PROJECT_ROOT/Scripts/test-package-personal-installer.sh"
readonly INSTALL_COMMAND="$PROJECT_ROOT/Install Desktop Widgets.command"
readonly REFRESH_COMMAND="$PROJECT_ROOT/Refresh Desktop Widgets.command"
readonly ENABLE_AUTOMATIC_REFRESH_COMMAND="$PROJECT_ROOT/Enable Automatic Refresh.command"
readonly DISABLE_AUTOMATIC_REFRESH_COMMAND="$PROJECT_ROOT/Disable Automatic Refresh.command"
readonly PACKAGE_COMMAND="$PROJECT_ROOT/Package Desktop Widgets for Another Mac.command"
readonly INSTALL_GUIDE="$PROJECT_ROOT/Installation Guide.md"
readonly SIGNING_CONFIGURATION="$PROJECT_ROOT/Config/Signing.xcconfig"
readonly APP_ASSET_CATALOG="$PROJECT_ROOT/DesktopWidgetsApp/Resources/Assets.xcassets"
readonly APP_ICON_SET="$APP_ASSET_CATALOG/AppIcon.appiconset"
readonly APP_ICON_MANIFEST="$APP_ICON_SET/Contents.json"
readonly RELEASE_MARKETING_VERSION="1.0.0"
SELECTED_DEVELOPER_DIR="$(resolve_developer_dir)"
readonly SELECTED_DEVELOPER_DIR
readonly VERIFY_DIRECTORY="$(mktemp -d "${TMPDIR:-/tmp}/desktop-widgets-verify.XXXXXX")"
readonly DERIVED_DATA_PATH="$VERIFY_DIRECTORY/DerivedData"
readonly TEST_RESULT_BUNDLE="$VERIFY_DIRECTORY/DesktopWidgetsTests.xcresult"

cleanup() {
    if [[ "${KEEP_WIDGET_VERIFY_ARTIFACTS:-0}" == "1" ]]; then
        echo "Verification artifacts kept at: $VERIFY_DIRECTORY"
        return
    fi

    if [[ -n "$VERIFY_DIRECTORY" && "$VERIFY_DIRECTORY" == *"/desktop-widgets-verify."* ]]; then
        rm -rf -- "$VERIFY_DIRECTORY"
    fi
}
trap cleanup EXIT

require_file() {
    local path="$1"
    local description="$2"

    if [[ ! -s "$path" ]]; then
        echo "FAIL: Missing $description at $path" >&2
        exit 1
    fi
}

require_contains() {
    local path="$1"
    local expected="$2"
    local description="$3"

    if ! grep -Fq "$expected" "$path"; then
        echo "FAIL: $description was not found in $path" >&2
        exit 1
    fi
}

require_file "$RUNTIME_REFRESH_SCRIPT" "widget runtime refresh script"
if [[ ! -x "$RUNTIME_REFRESH_SCRIPT" ]]; then
    echo "FAIL: Widget runtime refresh script is not executable" >&2
    exit 1
fi
DEVELOPER_DIR="$SELECTED_DEVELOPER_DIR" /bin/bash -n "$RUNTIME_REFRESH_SCRIPT"
require_contains "$SHARED_SCHEME" "refresh-widget-runtime.sh" "Xcode Run widget runtime refresh action"
require_file "$RUNTIME_REFRESH_TEST" "widget runtime refresh regression test"
if [[ ! -x "$RUNTIME_REFRESH_TEST" ]]; then
    echo "FAIL: Widget runtime refresh regression test is not executable" >&2
    exit 1
fi
/bin/bash -n "$RUNTIME_REFRESH_TEST"
"$PROJECT_ROOT/Scripts/test-release-notarized-dmg.sh"
"$RUNTIME_REFRESH_TEST"

for executable in \
    "$FRIENDLY_INSTALL_SCRIPT" \
    "$FRIENDLY_INSTALL_LIBRARY" \
    "$FRIENDLY_INSTALL_TEST" \
    "$AUTOMATIC_REFRESH_LIBRARY" \
    "$AUTOMATIC_REFRESH_SCRIPT" \
    "$AUTOMATIC_REFRESH_MANAGER" \
    "$AUTOMATIC_REFRESH_TEST" \
    "$PACKAGE_SCRIPT" \
    "$PACKAGE_TEST" \
    "$INSTALL_COMMAND" \
    "$REFRESH_COMMAND" \
    "$ENABLE_AUTOMATIC_REFRESH_COMMAND" \
    "$DISABLE_AUTOMATIC_REFRESH_COMMAND" \
    "$PACKAGE_COMMAND"; do
    require_file "$executable" "personal installation helper"
    if [[ ! -x "$executable" ]]; then
        echo "FAIL: Personal installation helper is not executable: $executable" >&2
        exit 1
    fi
    /bin/bash -n "$executable"
done
require_file "$INSTALL_GUIDE" "non-developer installation guide"
"$FRIENDLY_INSTALL_TEST"
"$AUTOMATIC_REFRESH_TEST"
"$PACKAGE_TEST"

require_file "$PERSONAL_TEAM_SCRIPT" "Personal Team setup script"
if [[ ! -x "$PERSONAL_TEAM_SCRIPT" ]]; then
    echo "FAIL: Personal Team setup script is not executable" >&2
    exit 1
fi
/bin/bash -n "$PERSONAL_TEAM_SCRIPT"
require_file "$SIGNING_CONFIGURATION" "shared signing configuration"
require_contains "$SIGNING_CONFIGURATION" "#include? \"../Local.xcconfig\"" "optional local signing include"
require_contains "$SIGNING_CONFIGURATION" "CODE_SIGN_STYLE = Automatic" "automatic signing policy"
require_contains "$SIGNING_CONFIGURATION" 'DEVELOPMENT_TEAM = $(LOCAL_DEVELOPMENT_TEAM)' "local Personal Team setting"
require_contains "$SIGNING_CONFIGURATION" 'DESKTOP_WIDGETS_APP_BUNDLE_IDENTIFIER = com.joshuawyadao.DesktopWidgets' "legacy-compatible app bundle identifier default"
require_contains "$SIGNING_CONFIGURATION" 'DESKTOP_WIDGETS_EXTENSION_BUNDLE_IDENTIFIER = com.joshuawyadao.DesktopWidgets.Widgets' "legacy-compatible extension bundle identifier default"
require_contains "$SIGNING_CONFIGURATION" 'WIDGET_THEME_APP_GROUP = $(DEVELOPMENT_TEAM).com.joshuawyadao.desktop-widgets' "team-prefixed typography App Group setting"
require_contains "$SIGNING_CONFIGURATION" 'DESKTOP_WIDGETS_ENABLE_AUTOMATIC_REFRESH_COMMAND_PATH =' "automatic refresh enable-helper setting"
require_contains "$SIGNING_CONFIGURATION" 'DESKTOP_WIDGETS_DISABLE_AUTOMATIC_REFRESH_COMMAND_PATH =' "automatic refresh disable-helper setting"
require_contains "$PROJECT_PATH/project.pbxproj" 'PRODUCT_BUNDLE_IDENTIFIER = "$(DESKTOP_WIDGETS_APP_BUNDLE_IDENTIFIER)";' "locally configurable app bundle identifier"
require_contains "$PROJECT_PATH/project.pbxproj" 'PRODUCT_BUNDLE_IDENTIFIER = "$(DESKTOP_WIDGETS_EXTENSION_BUNDLE_IDENTIFIER)";' "locally configurable extension bundle identifier"
readonly APP_ICON_SETTING_COUNT="$(grep -c 'ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;' "$PROJECT_PATH/project.pbxproj")"
if [[ "$APP_ICON_SETTING_COUNT" != "2" ]]; then
    echo "FAIL: Expected the app Debug and Release configurations to compile AppIcon" >&2
    exit 1
fi
readonly RELEASE_VERSION_SETTING_COUNT="$(grep -c "MARKETING_VERSION = $RELEASE_MARKETING_VERSION;" "$PROJECT_PATH/project.pbxproj")"
if [[ "$RELEASE_VERSION_SETTING_COUNT" != "6" ]]; then
    echo "FAIL: Expected every build configuration to use marketing version $RELEASE_MARKETING_VERSION" >&2
    exit 1
fi
require_file "$APP_ASSET_CATALOG/Contents.json" "companion-app asset catalog metadata"
require_file "$APP_ICON_MANIFEST" "companion-app icon-set metadata"
for icon_contract in \
    "$APP_ICON_SET/AppIcon-16.png:16" \
    "$APP_ICON_SET/AppIcon-16@2x.png:32" \
    "$APP_ICON_SET/AppIcon-32.png:32" \
    "$APP_ICON_SET/AppIcon-32@2x.png:64" \
    "$APP_ICON_SET/AppIcon-128.png:128" \
    "$APP_ICON_SET/AppIcon-128@2x.png:256" \
    "$APP_ICON_SET/AppIcon-256.png:256" \
    "$APP_ICON_SET/AppIcon-256@2x.png:512" \
    "$APP_ICON_SET/AppIcon-512.png:512" \
    "$APP_ICON_SET/AppIcon-512@2x.png:1024"; do
    icon_path="${icon_contract%:*}"
    expected_size="${icon_contract##*:}"
    require_file "$icon_path" "companion-app icon representation"
    require_contains "$APP_ICON_MANIFEST" "$(basename "$icon_path")" "companion-app icon manifest entry"
    actual_width="$(sips -g pixelWidth "$icon_path" 2>/dev/null | awk '/pixelWidth:/ { print $2 }')"
    actual_height="$(sips -g pixelHeight "$icon_path" 2>/dev/null | awk '/pixelHeight:/ { print $2 }')"
    if [[ "$actual_width" != "$expected_size" || "$actual_height" != "$expected_size" ]]; then
        echo "FAIL: Expected $(basename "$icon_path") to be ${expected_size}x${expected_size}, found ${actual_width}x${actual_height}" >&2
        exit 1
    fi
done
require_contains "$PROJECT_ROOT/DesktopWidgetsApp/DesktopWidgetsApp.entitlements" 'com.apple.security.application-groups' "app typography App Group entitlement"
require_contains "$PROJECT_ROOT/DesktopWidgetsApp/DesktopWidgetsApp.entitlements" '$(WIDGET_THEME_APP_GROUP)' "app shared typography group"
require_contains "$PROJECT_ROOT/DesktopWidgetsExtension/DesktopWidgetsExtension.entitlements" 'com.apple.security.application-groups' "extension typography App Group entitlement"
require_contains "$PROJECT_ROOT/DesktopWidgetsExtension/DesktopWidgetsExtension.entitlements" '$(WIDGET_THEME_APP_GROUP)' "extension shared typography group"

readonly CERTIFICATE_SUBJECT_FIXTURE='subject=UID=ABC123DE45,CN=Apple Development: Example Developer (ABC123DE45),OU=ZYX987WV65,O=Example Developer,C=US'
readonly FIXTURE_TEAM_ID="$("$PERSONAL_TEAM_SCRIPT" --parse-certificate-subject "$CERTIFICATE_SUBJECT_FIXTURE")"
if [[ "$FIXTURE_TEAM_ID" != "ZYX987WV65" ]]; then
    echo "FAIL: Personal Team setup must read the certificate OU instead of its display-name identifier" >&2
    exit 1
fi

readonly SIGNING_REFERENCE_COUNT="$(grep -c 'baseConfigurationReference = F00000000000000000000019 /\* Signing.xcconfig \*/;' "$PROJECT_PATH/project.pbxproj")"
if [[ "$SIGNING_REFERENCE_COUNT" != "4" ]]; then
    echo "FAIL: Expected app and extension Debug/Release configurations to share Signing.xcconfig" >&2
    exit 1
fi
if grep -Eq 'DEVELOPMENT_TEAM[[:space:]]*=[[:space:]]*[A-Z0-9]{10}' "$PROJECT_PATH/project.pbxproj" "$SIGNING_CONFIGURATION"; then
    echo "FAIL: A machine-specific Apple Team ID is present in tracked signing configuration" >&2
    exit 1
fi
readonly GIT_WORKTREE_ROOT="$(git -C "$PROJECT_ROOT" rev-parse --show-toplevel 2>/dev/null || true)"
if [[ "$GIT_WORKTREE_ROOT" == "$PROJECT_ROOT" ]]; then
    (
        cd "$PROJECT_ROOT"
        python3 -IB Scripts/test-check-docs.py
        python3 -IB Scripts/check-docs.py
    )
    if ! git -C "$PROJECT_ROOT" check-ignore --quiet Local.xcconfig; then
        echo "FAIL: Local.xcconfig must remain ignored by Git" >&2
        exit 1
    fi
    if ! git -C "$PROJECT_ROOT" check-ignore --quiet Desktop-Widgets-Personal-Installer.zip; then
        echo "FAIL: Generated personal handoff archives must remain ignored by Git" >&2
        exit 1
    fi
else
    echo "Packaged source: skipping Git-only documentation and ignore checks."
fi
require_contains "$PROJECT_ROOT/DesktopWidgetsApp/Info.plist" "DesktopWidgetsDevelopmentTeam" "companion-app signing status metadata"
require_contains "$PROJECT_ROOT/DesktopWidgetsApp/Info.plist" "DesktopWidgetsRefreshCommandPath" "companion-app refresh helper metadata"
require_contains "$PROJECT_ROOT/DesktopWidgetsApp/Info.plist" "DesktopWidgetsEnableAutomaticRefreshCommandPath" "companion-app automatic refresh enable-helper metadata"
require_contains "$PROJECT_ROOT/DesktopWidgetsApp/Info.plist" "DesktopWidgetsDisableAutomaticRefreshCommandPath" "companion-app automatic refresh disable-helper metadata"
require_contains "$PROJECT_ROOT/DesktopWidgetsApp/Views/HomePage.swift" "Apple requires you to place widgets yourself" "macOS-controlled placement guidance"
require_contains "$PROJECT_ROOT/DesktopWidgetsApp/Views/HomePage.swift" "Refresh Desktop Widgets.command" "free provisioning refresh guidance"
require_contains "$PROJECT_ROOT/DesktopWidgetsApp/Views/HomePage.swift" "final 48 hours" "automatic maintenance renewal-window guidance"
require_contains "$PROJECT_ROOT/DesktopWidgetsApp/Views/ContentView.swift" "automaticStatusRevision &+= 1" "automatic maintenance status refresh on app activation"
require_contains "$PROJECT_ROOT/DesktopWidgetsApp/Views/HelpAndPrivacyPage.swift" "Technical details" "progressively disclosed installation diagnostics"
require_contains "$PROJECT_ROOT/DesktopWidgetsApp/Views/HelpAndPrivacyPage.swift" "no KeepAlive" "nonresident automatic maintenance guidance"
require_contains "$INSTALL_GUIDE" "Enable Automatic Refresh.command" "automatic maintenance enable guidance"
require_contains "$INSTALL_GUIDE" "automatic-refresh.log" "automatic maintenance diagnostics guidance"
require_contains "$INSTALL_GUIDE" "profile-free" "Xcode profile-free Personal Team guidance"
require_contains "$INSTALL_GUIDE" "Make it yours" "post-install personalization guidance"
require_contains "$INSTALL_GUIDE" "select your city" "Weather city personalization guidance"
require_contains "$INSTALL_GUIDE" "Calendar access is optional" "optional Calendar guidance"
require_contains "$FRIENDLY_INSTALL_SCRIPT" "Make it yours" "installer completion personalization guidance"
require_contains "$FRIENDLY_INSTALL_LIBRARY" "desktop_widgets_validate_required_entitlements" "complete signed-entitlement validation"
require_contains "$FRIENDLY_INSTALL_SCRIPT" "profile-free macOS Apple Development signatures" "profile-free signing acceptance after validation"
require_contains "$AUTOMATIC_REFRESH_LIBRARY" "DESKTOP_WIDGETS_PROFILELESS_RENEWAL_SECONDS=604800" "conservative profile-free renewal deadline"
require_contains "$AUTOMATIC_REFRESH_SCRIPT" "profileless_signed_at_epoch" "profile-free automatic-maintenance validation"

echo "[1/3] Running the complete Debug test suite"
DEVELOPER_DIR="$SELECTED_DEVELOPER_DIR" xcodebuild test -quiet \
    -project "$PROJECT_PATH" \
    -scheme "$SCHEME" \
    -configuration Debug \
    -destination "platform=macOS" \
    -derivedDataPath "$DERIVED_DATA_PATH" \
    -resultBundlePath "$TEST_RESULT_BUNDLE" \
    -enableCodeCoverage YES \
    CODE_SIGNING_ALLOWED=NO

echo "Test coverage by target"
DEVELOPER_DIR="$SELECTED_DEVELOPER_DIR" xcrun xccov view \
    --report \
    --only-targets \
    "$TEST_RESULT_BUNDLE"

echo "[2/3] Building a fresh unsigned Release app and widget extension"
DEVELOPER_DIR="$SELECTED_DEVELOPER_DIR" xcodebuild build -quiet \
    -project "$PROJECT_PATH" \
    -scheme "$SCHEME" \
    -configuration Release \
    -destination "platform=macOS" \
    -derivedDataPath "$DERIVED_DATA_PATH" \
    CODE_SIGNING_ALLOWED=NO

readonly APP_PATH="$DERIVED_DATA_PATH/Build/Products/Release/DesktopWidgets.app"
readonly APP_ICON_RESOURCE="$APP_PATH/Contents/Resources/AppIcon.icns"
readonly EXTENSION_PATH="$APP_PATH/Contents/PlugIns/DesktopWidgetsExtension.appex"
readonly EXTENSION_INFO="$EXTENSION_PATH/Contents/Info.plist"
readonly EXTENSION_BINARY="$EXTENSION_PATH/Contents/MacOS/DesktopWidgetsExtension"
readonly APP_INTENTS_METADATA="$EXTENSION_PATH/Contents/Resources/Metadata.appintents/extract.actionsdata"
readonly EXTENSION_STRINGS="$VERIFY_DIRECTORY/extension-strings.txt"

echo "[3/3] Checking the embedded extension, widget identities, and editor metadata"
require_file "$APP_PATH/Contents/Info.plist" "Release app bundle"
require_file "$APP_ICON_RESOURCE" "compiled companion-app icon"
require_file "$EXTENSION_INFO" "embedded WidgetKit extension"
require_file "$EXTENSION_BINARY" "widget extension executable"
require_file "$APP_INTENTS_METADATA" "App Intents metadata"

readonly APP_RELEASE_VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP_PATH/Contents/Info.plist")"
readonly EXTENSION_RELEASE_VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$EXTENSION_INFO")"
if [[ "$APP_RELEASE_VERSION" != "$RELEASE_MARKETING_VERSION" || "$EXTENSION_RELEASE_VERSION" != "$RELEASE_MARKETING_VERSION" ]]; then
    echo "FAIL: App and extension must both report release version $RELEASE_MARKETING_VERSION" >&2
    exit 1
fi

readonly EXTENSION_POINT="$(/usr/libexec/PlistBuddy -c "Print :NSExtension:NSExtensionPointIdentifier" "$EXTENSION_INFO")"
if [[ "$EXTENSION_POINT" != "com.apple.widgetkit-extension" ]]; then
    echo "FAIL: Expected a WidgetKit extension, found $EXTENSION_POINT" >&2
    exit 1
fi

require_contains "$APP_INTENTS_METADATA" "TimeAndDateStringConfigurationIntent" "Time & Date configuration metadata"
require_contains "$APP_INTENTS_METADATA" "WeatherV8ConfigurationIntent" "Weather configuration metadata"
require_contains "$APP_INTENTS_METADATA" "WeatherV8CityEntity" "Weather searchable city entity"
require_contains "$APP_INTENTS_METADATA" "BatteryConfigurationIntent" "Battery configuration metadata"
require_contains "$APP_INTENTS_METADATA" "PreviousCalendarMonthIntent" "Calendar previous-month interaction metadata"
require_contains "$APP_INTENTS_METADATA" "NextCalendarMonthIntent" "Calendar next-month interaction metadata"
require_contains "$APP_INTENTS_METADATA" "CurrentCalendarMonthIntent" "Calendar current-month interaction metadata"
require_contains "$APP_INTENTS_METADATA" "CalendarConfigurationIntent" "Calendar configuration metadata"
if ! jq -e '.actions.TimeAndDateStringConfigurationIntent.parameters[] | select(.name == "secondaryTimeZone" and .dynamicOptionsSupport > 0)' "$APP_INTENTS_METADATA" >/dev/null; then
    echo "FAIL: Time & Date second time zone is not exported as a dynamic configuration option" >&2
    exit 1
fi
require_contains "$APP_INTENTS_METADATA" "secondaryLabel" "Time & Date second-clock label metadata"
if ! jq -e '.actions.CalendarConfigurationIntent.parameters[] | select(.name == "viewMode" and .dynamicOptionsSupport > 0)' "$APP_INTENTS_METADATA" >/dev/null; then
    echo "FAIL: Calendar View is not exported as a dynamic configuration option" >&2
    exit 1
fi
if ! jq -e '.actions.CalendarConfigurationIntent.parameters[] | select(.name == "showEvents" and .valueType.primitive.wrapper.typeIdentifier == 1)' "$APP_INTENTS_METADATA" >/dev/null; then
    echo "FAIL: Calendar event indicator toggle is missing from App Intents metadata" >&2
    exit 1
fi
if ! jq -e '.actions.CalendarConfigurationIntent.parameters[] | select(.name == "showNextEventTime" and .valueType.primitive.wrapper.typeIdentifier == 1)' "$APP_INTENTS_METADATA" >/dev/null; then
    echo "FAIL: Calendar next-event time toggle is missing from App Intents metadata" >&2
    exit 1
fi
for parameter in showPower showStatus showEstimate showUpdated; do
    if ! jq -e --arg parameter "$parameter" '.actions.BatteryConfigurationIntent.parameters[] | select(.name == $parameter and .valueType.primitive.wrapper.typeIdentifier == 1 and .typeSpecificMetadata[1].int.wrapper == 1)' "$APP_INTENTS_METADATA" >/dev/null; then
        echo "FAIL: Battery $parameter toggle is missing from App Intents metadata" >&2
        exit 1
    fi
done
for parameter in showHealth showCycles; do
    if ! jq -e --arg parameter "$parameter" '.actions.BatteryConfigurationIntent.parameters[] | select(.name == $parameter and .valueType.primitive.wrapper.typeIdentifier == 1)' "$APP_INTENTS_METADATA" >/dev/null; then
        echo "FAIL: Battery $parameter toggle is missing from App Intents metadata" >&2
        exit 1
    fi
done
if grep -Fq 'citySearch' "$APP_INTENTS_METADATA"; then
    echo "FAIL: Weather metadata still exposes the retired Search City field" >&2
    exit 1
fi
if ! jq -e '.actions.WeatherV8ConfigurationIntent.parameters[] | select(.name == "city") | (.dynamicOptionsSupport > 0 and .valueType.entity.wrapper.typeName == "WeatherV8CityEntity")' "$APP_INTENTS_METADATA" >/dev/null; then
    echo "FAIL: Weather City parameter is not exported as a searchable city entity" >&2
    exit 1
fi
if ! jq -e '.entities.WeatherV8CityEntity.defaultQueryIdentifier | endswith(".WeatherV8CityQuery")' "$APP_INTENTS_METADATA" >/dev/null; then
    echo "FAIL: Weather city entity does not export its string-search query" >&2
    exit 1
fi
if grep -Fq 'WeatherV7ConfigurationIntent' "$APP_INTENTS_METADATA"; then
    echo "FAIL: Weather metadata still contains the retired two-field city configuration" >&2
    exit 1
fi
require_contains "$APP_INTENTS_METADATA" "detailPreset" "Weather preset editor parameter"

strings "$EXTENSION_BINARY" > "$EXTENSION_STRINGS"
require_contains "$EXTENSION_STRINGS" "com.joshuawyadao.desktop-widgets.time-and-date.configurable-v2-string" "Time & Date widget identity"
require_contains "$EXTENSION_STRINGS" "com.joshuawyadao.desktop-widgets.weather.entity-search-v8" "Weather widget identity"
require_contains "$EXTENSION_STRINGS" "com.joshuawyadao.desktop-widgets.battery.configurable-v2" "Battery widget identity"
require_contains "$EXTENSION_STRINGS" "com.joshuawyadao.desktop-widgets.calendar.configurable-v2" "Calendar widget identity"
readonly APP_CALENDAR_USAGE="$(/usr/libexec/PlistBuddy -c 'Print :NSCalendarsFullAccessUsageDescription' "$APP_PATH/Contents/Info.plist")"
readonly EXTENSION_CALENDAR_USAGE="$(/usr/libexec/PlistBuddy -c 'Print :NSCalendarsFullAccessUsageDescription' "$EXTENSION_INFO")"
if [[ -z "$APP_CALENDAR_USAGE" || -z "$EXTENSION_CALENDAR_USAGE" ]]; then
    echo "FAIL: Calendar full-access usage descriptions must be present in app and extension" >&2
    exit 1
fi
readonly APP_TYPOGRAPHY_GROUP="$(/usr/libexec/PlistBuddy -c 'Print :WidgetThemeAppGroupIdentifier' "$APP_PATH/Contents/Info.plist")"
readonly EXTENSION_TYPOGRAPHY_GROUP="$(/usr/libexec/PlistBuddy -c 'Print :WidgetThemeAppGroupIdentifier' "$EXTENSION_INFO")"
if [[ "$APP_TYPOGRAPHY_GROUP" != "$EXTENSION_TYPOGRAPHY_GROUP" || "$APP_TYPOGRAPHY_GROUP" != *.com.joshuawyadao.desktop-widgets ]]; then
    echo "FAIL: App and extension must expose the same team-prefixed typography App Group" >&2
    exit 1
fi
require_contains "$PROJECT_ROOT/DesktopWidgetsApp/DesktopWidgetsApp.entitlements" "com.apple.security.personal-information.calendars" "app Calendar sandbox entitlement"
require_contains "$PROJECT_ROOT/DesktopWidgetsExtension/DesktopWidgetsExtension.entitlements" "com.apple.security.personal-information.calendars" "extension Calendar sandbox entitlement"

echo "PASS: All four widgets passed behavior tests, Release compilation, embedding, identity, and editor-metadata checks."
