#!/usr/bin/env bash
# Облегчённый движок Godot для Android (arm64, настройки в tools/engine/custom.py).
# Готовый движок хранится в пререлизе engine-<версия>-<хэш настроек>: собирается один раз
# (~30–40 минут), дальше сборки игры только скачивают его.
# Результат: $HOME/engine/libgodot_android.so (путь печатается последней строкой).
set -euo pipefail

GODOT_VER="${GODOT_VER:-4.7.2}"
SDK="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-/usr/local/lib/android/sdk}}"
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
HASH="$(cat "$ROOT/tools/engine/custom.py" "$ROOT/tools/engine/build_engine.sh" | sha256sum | cut -c1-10)"
TAG="engine-${GODOT_VER}-${HASH}"
OUT="$HOME/engine"
mkdir -p "$OUT"

if gh release download "$TAG" -p libgodot_android.so -D "$OUT" --clobber 2>/dev/null; then
	echo "движок из $TAG" >&2
	echo "$OUT/libgodot_android.so"
	exit 0
fi

echo "собираю движок $TAG" >&2
SRC="$HOME/godot-src"
[ -d "$SRC" ] || git clone -q --depth 1 -b "${GODOT_VER}-stable" https://github.com/godotengine/godot.git "$SRC"
NDK_VER="$(grep -A1 'def get_ndk_version' "$SRC/platform/android/detect.py" | grep -o '"[0-9.]*"' | tr -d '"')"
SDKMANAGER="$(ls "$SDK"/cmdline-tools/*/bin/sdkmanager | head -1)"
(yes || true) | "$SDKMANAGER" --sdk_root="$SDK" "ndk;$NDK_VER" >/dev/null
python3 -m venv "$HOME/scons-env" && "$HOME/scons-env/bin/pip" install -q scons

cd "$SRC"
ANDROID_HOME="$SDK" "$HOME/scons-env/bin/scons" -j"$(nproc)" platform=android target=template_release arch=arm64 swappy=no profile="$ROOT/tools/engine/custom.py" >&2
SO="$SRC/platform/android/java/lib/libs/release/arm64-v8a/libgodot_android.so"
"$SDK/ndk/$NDK_VER/toolchains/llvm/prebuilt/linux-x86_64/bin/llvm-strip" --strip-unneeded "$SO"
cp "$SO" "$OUT/libgodot_android.so"
ls -la "$OUT" >&2

cd "$ROOT"
gh release create "$TAG" "$OUT/libgodot_android.so" --prerelease --title "Движок $GODOT_VER ($HASH)" \
	--notes "Облегчённый движок Godot для Android arm64 по tools/engine/custom.py." >&2 \
	|| gh release upload "$TAG" "$OUT/libgodot_android.so" --clobber >&2 || true
echo "$OUT/libgodot_android.so"
