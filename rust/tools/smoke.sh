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
tap_label() {
 local x y
 read -r x y < <(python3 - "$dest/tree.xml" "$1" <<'XML'
import re,sys,xml.etree.ElementTree as ET
for node in ET.parse(sys.argv[1]).iter("node"):
 if sys.argv[2] in [node.get("text"), node.get("content-desc")]:
  a,b,c,d = map(int,re.findall(r"\d+", node.get("bounds")))
  print((a+c)//2,(b+d)//2)
  break
XML
 )
 tap "$x" "$y"
 sleep 1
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
   sleep 2
   assert_screen 'text="خط عريض"[^>]*checked="true"'
   snap style
   tap_label "خط عريض"
   assert_screen 'text="خط عريض"[^>]*checked="false"'
   tap_label "تطبيق التصميم"
   assert_screen 'content-desc="تخصيص"'
   tap_label "تخصيص"
   assert_screen 'text="خط عريض"[^>]*checked="false"'
   tap_label "خط عريض"
   tap_label "تطبيق التصميم"
   assert_screen 'content-desc="تخصيص"'
 elif [[ $name == people ]]; then
   tap_label "خارطة الجلوس"
   assert_screen 'content-desc="تلميذان"'
   snap seats
 fi
done
adb shell input swipe 350 1430 350 490 480
snap actions
assert_screen 'content-desc="مركز الطباعة"'
tap_label "مركز الطباعة"
assert_screen 'text="توفير الحبر"'
snap printer
adb shell pidof "$app"
adb shell dumpsys window |grep -E 'mCurrentFocus.*com.school.qawaemi.rust'
