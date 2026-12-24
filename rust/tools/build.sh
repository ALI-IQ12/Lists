#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
: "${ANDROID_NDK_HOME:?Set ANDROID_NDK_HOME to the NDK directory}"
: "${ANDROID_HOME:?Set ANDROID_HOME to the Android SDK directory}"
llvm="$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/linux-x86_64/bin"
BT="${BUILD_TOOLS:-$ANDROID_HOME/build-tools/35.0.0}"
jar="${ANDROID_JAR:-$ANDROID_HOME/platforms/android-35/android.jar}"
out="$PWD/target/apk"
mkdir -p "$out"
buildlib() {
 local abi="$1" target="$2" compiler="$3"
 mkdir -p "$out/lib/$abi"
 export RUSTFLAGS="-C linker=$llvm/${compiler}26-clang -C link-arg=-Wl,-z,max-page-size=16384"
 cargo build --locked --release --target "$target"
 cp "target/$target/release/libqawaemi.so" "$out/lib/$abi/"
}
if [[ "${1-}" != package ]]; then
 buildlib x86_64 x86_64-linux-android x86_64-linux-android
 if [[ "${1-}" != emu ]]; then
 buildlib arm64-v8a aarch64-linux-android aarch64-linux-android
 buildlib armeabi-v7a armv7-linux-androideabi armv7a-linux-androideabi
 fi
fi
if [[ "${1-}" == libs ]]; then exit 0; fi
work=$(mktemp -d "$out/work-XXXXXX")
mkdir -p "$work/classes" "$work/res/drawable-nodpi"
cp assets/app_icon.png "$work/res/drawable-nodpi/icon.png"
"$BT/aapt" package -f -I "$jar" -M android/AndroidManifest.xml -A assets -S "$work/res" -F "$work/unsigned.apk"
java -m jdk.compiler/com.sun.tools.javac.Main -encoding UTF-8 -source 8 -target 8 -classpath "$jar" -d "$work/classes" android/*.java
"$BT/d8" --lib "$jar" --min-api 26 --output "$work" "$work"/classes/org/qawaemi/nativeui/*.class
(cd "$work";zip -q unsigned.apk classes.dex)
(cd "$out";zip -q -0 "$work/unsigned.apk" lib/*/*.so)
"$BT/zipalign" -f -P 16 4 "$work/unsigned.apk" "$out/aligned.apk"
"$BT/zipalign" -c -P 16 4 "$out/aligned.apk"
echo "$out/aligned.apk"
