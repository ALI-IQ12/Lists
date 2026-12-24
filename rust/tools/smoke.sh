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
assert_screen() {
 adb shell uiautomator dump /sdcard/check.xml >/dev/null
 adb exec-out cat /sdcard/check.xml > "$dest/tree.xml"
 if ! grep -Eq "$1" "$dest/tree.xml"; then
  echo "Expected $1 on this screen"
  return 1
 fi
}
snap home
tap 600 510
snap grades
adb shell input keyevent 4
sleep 1
for pair in '535 lists المحذوفات' '390 editor تراجع' '250 gallery تخصيص' '110 people إضافة تلميذ' '674 home2 القائمة التالية'; do
 read -r x name label <<<"$pair"
 tap "$x" 1600
 snap "$name"
 assert_screen "content-desc=\"$label\""
 if [[ $name == gallery ]]; then
   tap 136 248
   snap style
   assert_screen 'text="خط عريض"[^>]*checked="true"'
   adb shell input keyevent 4
   sleep 1
 fi
done
adb shell input swipe 350 1430 350 490 480
snap actions
adb shell pidof "$app"
adb shell dumpsys window |grep -E 'mCurrentFocus.*com.school.qawaemi.rust'

