#!/bin/sh
set -e
info(){ printf "[INFO] %s\n" "$1"; }
warn(){ printf "[WARN] %s\n" "$1"; }
success(){ printf "[OK] %s\n" "$1"; }
CONFIRM=1
[ "$1" = "-y" ] && CONFIRM=0
info "This will remove: DerivedData, ModuleCache, iOS DeviceSupport, XCPGDevices, CoreSimulator caches."
if [ $CONFIRM -eq 1 ]; then
  printf "Proceed? [y/N]: "
  read ans
  [ "$ans" = "y" ] || [ "$ans" = "Y" ] || { warn "Aborted."; exit 1; }
fi
osascript -e 'tell application "Xcode" to quit' >/dev/null 2>&1 || true
osascript -e 'tell application "Simulator" to quit' >/dev/null 2>&1 || true
killall -9 Simulator >/dev/null 2>&1 || true
killall -9 com.apple.CoreSimulator.CoreSimulatorService >/dev/null 2>&1 || true
DD="$HOME/Library/Developer/Xcode/DerivedData"
MC="$HOME/Library/Developer/Xcode/DerivedData/ModuleCache.noindex"
DS="$HOME/Library/Developer/Xcode/iOS DeviceSupport"
XCPG="$HOME/Library/Developer/Xcode/XCPGDevices"
CS_CACHE="$HOME/Library/Developer/CoreSimulator/Caches"
info "Removing caches..."
[ -d "$MC" ] && rm -rf "$MC" || true
[ -d "$DD" ] && rm -rf "$DD" || true
[ -d "$DS" ] && rm -rf "$DS" || true
[ -d "$XCPG" ] && rm -rf "$XCPG" || true
[ -d "$CS_CACHE" ] && rm -rf "$CS_CACHE" || true
find "$HOME/Library/Developer/CoreSimulator/Devices" -type d -path '*/data/Library/Caches' -prune -exec rm -rf {} + 2>/dev/null || true
mkdir -p "$DD"
success "Caches cleared. Reopen Xcode, rebuild, and if on a device, keep it unlocked and wait for debugger support files to prepare."
