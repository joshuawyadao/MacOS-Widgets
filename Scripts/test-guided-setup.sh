#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
temporary="$(mktemp -d "${TMPDIR:-/tmp}/desktop-widgets-setup.XXXXXX")"
trap 'rm -rf -- "$temporary"' EXIT
xcrun swiftc -parse-as-library -module-cache-path "$temporary/cache" -typecheck Installer/*.swift Shared/Styling/WidgetTypography.swift
xcrun swiftc -parse-as-library -module-cache-path "$temporary/cache" Installer/{Installation,LegacyRefresh}.swift Shared/Styling/WidgetTypography.swift InstallerTests/*.swift -o "$temporary/tests"
"$temporary/tests"
