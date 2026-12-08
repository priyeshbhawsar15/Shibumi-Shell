#!/usr/bin/env bash
# Runs the real BarSection.qml offscreen beside a stub WidgetSlot whose width
# the test controls, so it checks the fork's extra-widget pill on its own.
set -euo pipefail
repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
source "$repo_root/tests/lib/baselines.sh"
source "$repo_root/tests/lib/host-diagnostics.sh"
shibumi_load_omarchy_baseline
fixture=$(mktemp -d /tmp/sb-extra-pill.XXXXXXXX)
trap 'rm -rf -- "$fixture"' EXIT
mkdir -m 700 "$fixture/home" "$fixture/run" "$fixture/core"
cp "$repo_root/hancore.shibumi.bar/core/BarSection.qml" \
  "$repo_root/hancore.shibumi.bar/core/MonitorPolicy.js" "$fixture/core/"
cat > "$fixture/core/WidgetSlot.qml" <<'QML'
import QtQuick
Item {
  property var bar
  property var entry
  property real availableWidth: 0
  property string region: ""
  property string screenName: ""
  property real testWidth: entry ? Number(entry.width) || 0 : 0
  implicitWidth: testWidth
  implicitHeight: testWidth > 0 ? 20 : 0
  width: implicitWidth
  height: implicitHeight
}
QML
cp -a "$OMARCHY_PATH/shell/Commons" "$OMARCHY_PATH/shell/Ui" "$fixture/"
cp "$repo_root/tests/extra-pill-hidden-widget-regression.qml" "$fixture/shell.qml"
timeout --kill-after=2 15 env -i PATH=/usr/bin:/bin LANG=C.UTF-8 \
  HOME="$fixture/home" XDG_RUNTIME_DIR="$fixture/run" \
  XDG_CONFIG_HOME="$fixture/home/config" XDG_CACHE_HOME="$fixture/home/cache" \
  XDG_STATE_HOME="$fixture/home/state" XDG_DATA_HOME="$fixture/home/data" \
  DBUS_SESSION_BUS_ADDRESS="unix:path=$fixture/no-session-bus" \
  DBUS_SYSTEM_BUS_ADDRESS="unix:path=$fixture/no-system-bus" \
  QT_QPA_PLATFORM=offscreen QT_QPA_PLATFORMTHEME= QT_QUICK_BACKEND=software \
  /usr/bin/quickshell -p "$fixture" > "$fixture/runtime.log" 2>&1 || {
    tail -60 "$fixture/runtime.log" >&2
    exit 1
  }
if ! grep -q 'extra pill hidden widget regression passed' "$fixture/runtime.log"; then
  grep -E 'FAILED|TypeError|ReferenceError' "$fixture/runtime.log" >&2 || tail -60 "$fixture/runtime.log" >&2
  exit 1
fi
if grep -E 'Binding loop|TypeError|ReferenceError|WARN|ERROR' "$fixture/runtime.log" \
    | host_filter_startup_diagnostics >/dev/null; then
  tail -60 "$fixture/runtime.log" >&2
  exit 1
fi
printf 'extra pill hidden widget regression passed (isolated offscreen, not Wayland acceptance)\n'
