#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ ! -f android/gradlew ]]; then
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT
  flutter create --no-pub --platforms=android --project-name exam_lists --org com.school --android-language kotlin "$tmp/exam_lists"
  rm -rf android
  cp -a "$tmp/exam_lists/android" android
fi
activity=android/app/src/main/kotlin/com/school/exam_lists/MainActivity.kt
mkdir -p "$(dirname "$activity")"
cp tool/MainActivity.kt "$activity"
python3 - <<'PY'
from pathlib import Path
# A separate application ID lets previous releases remain installed for backup.
# Keep the Kotlin namespace and launch activity unchanged.
gradle = Path('android/app/build.gradle.kts')
config = gradle.read_text().replace('applicationId = "com.school.exam_lists"',
                                    'applicationId = "com.school.qawaemi"')
if config.count('applicationId = "com.school.qawaemi"') != 1:
    raise SystemExit('Unexpected Android application ID')
gradle.write_text(config)
p=Path('android/app/src/main/AndroidManifest.xml')
s=p.read_text()
for label in ('exam_lists', 'قوائمي'):
    s=s.replace(f'android:label="{label}"','android:label="قوائمي ١٨"')
if 'android:allowBackup=' not in s:
    s=s.replace('<application','<application android:allowBackup="false"',1)
p.write_text(s)
PY
chmod +x android/gradlew

cp -R tool/icons/* android/app/src/main/res/

flutter pub get
