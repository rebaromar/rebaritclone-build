#!/usr/bin/env bash
set -euo pipefail
app=com.abdulla.clonephone
adb install -g -r source/ClonePhone/app/build/outputs/apk/debug/app-debug.apk
adb shell wm size 1080x2400
adb shell wm density 420
adb shell settings put global window_animation_scale 0
adb shell settings put global transition_animation_scale 0
adb shell settings put global animator_duration_scale 0
adb shell wm dismiss-keyguard
adb shell am force-stop "$app"
adb logcat -c
adb shell am start -W -n "$app/.DesignPreviewActivity" --es language en
tap_or_check() {
    local text="$1" coordinates=""
    for attempt in {1..8}; do
        # The emulator's background launcher can leave a system dialog over our activity.
        if adb shell dumpsys window | grep -F 'mCurrentFocus=' | grep -q 'Application Not Responding: com.google.android.apps.nexuslauncher'; then
            adb shell am force-stop com.google.android.apps.nexuslauncher
            adb shell am start -W -n "$app/.DesignPreviewActivity" --es language en
        fi
        adb shell uiautomator dump /sdcard/usb-smoke.xml >/dev/null
        adb pull /sdcard/usb-smoke.xml usb-smoke.xml >/dev/null
        coordinates=$(python3 - "$text" <<'PY'
import re, sys, xml.etree.ElementTree as xml
for node in xml.parse("usb-smoke.xml").iter("node"):
    if node.get("text") == sys.argv[1]:
        x1, y1, x2, y2 = map(int, re.findall(r"\d+", node.get("bounds")))
        print((x1+x2)//2, (y1+y2)//2)
        break
PY
)
        [[ -n "$coordinates" ]] && break
    done
    if [[ -z "$coordinates" ]]; then
        adb shell dumpsys window | sed -n "/mCurrentFocus/p"
        cat usb-smoke.xml
        adb logcat -d -s AndroidRuntime
        echo "Screen text missing: $text"
        exit 1
    fi
    if [[ "${2:-}" == tap ]]; then
        read -r x y <<< "$coordinates"
        adb shell input tap "$x" "$y"
    fi
}
tap_or_check 'Send'
tap_or_check 'Receive' tap
tap_or_check 'Create QR'
tap_or_check 'Scan QR code'
adb shell input keyevent 4
tap_or_check 'Receive'
tap_or_check 'Transfer history'
tap_or_check 'Phone to phone' tap
tap_or_check 'This is the old phone' tap
tap_or_check 'Create QR'
tap_or_check 'Scan QR code'
adb shell input keyevent 4
tap_or_check 'This is the new phone' tap
tap_or_check 'Create QR'
tap_or_check 'Scan QR code'
adb shell input keyevent 4
adb shell input keyevent 4
tap_or_check 'Cable transfer' tap
tap_or_check 'New phone · Receive' tap
tap_or_check 'Change phone role' tap
tap_or_check 'Old phone · Send' tap
tap_or_check 'Change phone role'
adb shell am force-stop "$app"
adb shell am start -W -n "$app/.DesignPreviewActivity" --es screen selected-files --es language en
tap_or_check '10 files selected'
tap_or_check 'Create QR'
tap_or_check 'Scan QR code'
adb logcat -d -s AndroidRuntime > usb-runtime.log
if grep -q 'FATAL EXCEPTION' usb-runtime.log; then
    cat usb-runtime.log
    exit 1
fi
