#!/bin/sh
# Run by GitHub with a virtual phone attached. First opens the exact file staff install, then runs the phone tests.
set -e
cd "$(dirname "$0")"
adb install -r release/KVK-Stock.apk
adb logcat -c
adb shell am start -W -n app.kvkerp.stock/.MainActivity
sleep 5
adb logcat -d -b crash
adb shell pidof app.kvkerp.stock
adb shell uiautomator dump /sdcard/ui.xml
adb shell cat /sdcard/ui.xml | grep -q 'resource-id="app.kvkerp.stock:id/sign_in"'
echo "KVK-Stock.apk opens and shows the sign-in page"
adb uninstall app.kvkerp.stock
gradle connectedDebugAndroidTest || { adb logcat -d -t 400 '*:W'; exit 1; }
