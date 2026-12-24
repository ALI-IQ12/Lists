#!/usr/bin/env bash
set -euo pipefail
dest="$1"
mkdir -p "$dest"
app=com.school.qawaemi.rust
main=$app/org.qawaemi.nativeui.MainActivity
adb shell am start -W -n "$main"
sleep 3
snap() {
 sleep 1
 adb shell pidof "$app" >/dev/null
 adb exec-out screencap -p > "$dest/$1.png"
}
tap() { adb shell input tap "$1" "$2"; }
snap home
tap 600 510
snap grades
adb shell input keyevent 4
sleep 1
adb shell am start -W -n "$main"
sleep 1
for pair in '535 lists' '390 editor' '250 gallery' '110 people' '674 home2'; do
 read -r x name <<<"$pair"
 tap "$x" 1484
 snap "$name"
done
adb shell pidof "$app"
adb shell dumpsys window |grep -E 'mCurrentFocus.*com.school.qawaemi.rust'
