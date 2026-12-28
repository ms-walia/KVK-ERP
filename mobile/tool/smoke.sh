#!/bin/bash
# Installs an app file on the connected phone and checks that it opens and reaches the live sign-in
# service. It signs in with a made-up email, so no real account or data is touched.
#   bash mobile/tool/smoke.sh path/to/app.apk
set -euo pipefail
out=smoke; mkdir -p $out
pkg=app.kvkerp.erp

screen() { adb shell rm -f /sdcard/ui.xml; adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1 || true; adb shell cat /sdcard/ui.xml 2>/dev/null || true; }
fail() {
  echo "$1"; screen; adb exec-out screencap -p > $out/failed.png
  adb logcat -d | grep -E "AndroidRuntime|flutter|ANR in|$pkg" | tail -60; exit 1
}
wait_for() {
  local ui
  for _ in $(seq 60); do
    ui=$(screen)
    if grep -q "$1" <<<"$ui"; then return 0; fi
    # A slow virtual phone's own apps (its home screen, say) can put this dialog over ours. Only ours is a failure.
    if grep -qE "KVK ERP (isn't responding|keeps stopping|has stopped)" <<<"$ui"; then fail "The app stopped or hung."; fi
    if grep -q 'android:id/aerr_wait' <<<"$ui"; then
      echo "Closing a dialog from the phone: $(grep -oE "text=\"[^\"]*isn't responding\"" <<<"$ui" || true)"
      tap 'android:id/aerr_wait' || true
    fi
    sleep 2
  done
  fail "Not on screen: $1"
}
# Taps the middle of the Nth node that matches a pattern.
tap() {
  read -r x1 y1 x2 y2 < <(screen | tr '>' '\n' | grep -E "$1" | sed -n "${2:-1}p" | sed -E 's/.*bounds="\[([0-9]+),([0-9]+)\]\[([0-9]+),([0-9]+)\]".*/\1 \2 \3 \4/') || return 1
  adb shell input tap $(((x1 + x2) / 2)) $(((y1 + y2) / 2)); sleep 2
}

adb shell wm dismiss-keyguard
adb install -r "$1"
adb logcat -c
adb shell monkey -p $pkg -c android.intent.category.LAUNCHER 1 >/dev/null
wait_for 'Krishi Vigyan Kendra staff sign-in'
adb exec-out screencap -p > $out/opened.png
tap 'class="android.widget.EditText"' 1; adb shell input text nobody@example.com
tap 'class="android.widget.EditText"' 2; adb shell input text not-a-real-password
adb shell input keyevent KEYCODE_ENTER
wait_for 'Wrong email or password'
adb exec-out screencap -p > $out/signed-in-check.png
log=$(adb logcat -d)
if grep -qE "Process: $pkg|ANR in $pkg" <<<"$log"; then grep -A30 -E "FATAL EXCEPTION|ANR in $pkg" <<<"$log"; exit 1; fi
echo "The app opens and reaches the live sign-in service."
