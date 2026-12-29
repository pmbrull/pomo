#!/usr/bin/env bash
# The promises in the README, checked: a rule nobody checks is broken by the first hurried fix.
set -euo pipefail
cd "$(dirname "$0")/.."
status=0

forbid() {
    local promise="$1" pattern="$2" where="$3" allow="${4:-^$}"
    local hits
    hits=$(grep -rnE "$pattern" "$where" --include='*.swift' 2>/dev/null | grep -vE "$allow" || true)
    if [ -n "$hits" ]; then
        printf '  \033[31m✗\033[0m %s\n%s\n' "$promise" "$hits"
        status=1
    fi
}

forbid "the library has no window code (ADR-0002)" \
    '^import (AppKit|SwiftUI|Cocoa|ServiceManagement|Carbon|ApplicationServices)' Sources/PomoKit
forbid "pomo never quits another app (ADR-0001)" \
    'forceTerminate|\.terminate\(' Sources 'NSApp\.terminate\(|NSApplication\.shared\.terminate\('
forbid "pomo needs no permission (ADR-0001)" \
    'AXIsProcessTrusted|AXUIElement|CGEvent\.tapCreate|CGRequestScreenCaptureAccess|SCShareableContent|UNUserNotificationCenter|NSAppleScript|\.addGlobalMonitorForEvents\(matching: *\[?\.key' \
    Sources
forbid "pomo never uses the network" \
    'URLSession|URLRequest|NWConnection|NWListener|CFSocket|import Network' Sources
forbid "colours and fonts live in Look/ (the approved design is one table)" \
    'Color\(red:|Color\(hex|NSColor\((srgb|calibrated|device)?[rR]ed:|\.font\(\.system|Font\.custom' \
    Sources/Pomo '^Sources/Pomo/Look/'

[ "$status" -eq 0 ] && printf '\033[32marchitecture checks hold\033[0m\n'
exit "$status"
