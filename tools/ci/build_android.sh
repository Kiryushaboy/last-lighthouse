#!/usr/bin/env bash
# Сборка Android с Gradle (нужна для плагина AdMob). Запускается в GitHub Actions
# (.github/workflows/android.yml), но подходит и для любой Linux-машины с Android SDK и Java 17.
# Результат: build/last-lighthouse.apk (для установки на телефон) и build/last-lighthouse.aab (для Google Play).
set -euo pipefail

GODOT_VER="${GODOT_VER:-4.7.2}"
SDK="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-/usr/local/lib/android/sdk}}"
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"

if ! command -v godot >/dev/null; then
	mkdir -p "$HOME/godot"
	curl -sSL -o "$HOME/godot/g.zip" "https://github.com/godotengine/godot/releases/download/${GODOT_VER}-stable/Godot_v${GODOT_VER}-stable_linux.x86_64.zip"
	unzip -q -o "$HOME/godot/g.zip" -d "$HOME/godot"
	GODOT="$HOME/godot/Godot_v${GODOT_VER}-stable_linux.x86_64"
else
	GODOT="$(command -v godot)"
fi

TPL="$HOME/.local/share/godot/export_templates/${GODOT_VER}.stable"
if [ ! -f "$TPL/android_source.zip" ]; then
	curl -sSL -o "$HOME/tpl.tpz" "https://github.com/godotengine/godot/releases/download/${GODOT_VER}-stable/Godot_v${GODOT_VER}-stable_export_templates.tpz"
	mkdir -p "$HOME/tpl" "$(dirname "$TPL")"
	unzip -q -o "$HOME/tpl.tpz" -d "$HOME/tpl"
	rm -rf "$TPL"
	mv "$HOME/tpl/templates" "$TPL"
	rm -f "$HOME/tpl.tpz"
fi

# Версии из android_source.zip шаблона Godot 4.7 (compileSdk 36, build-tools 36.1.0).
SDKMANAGER="$(ls "$SDK"/cmdline-tools/*/bin/sdkmanager | head -1)"
(yes || true) | "$SDKMANAGER" --sdk_root="$SDK" "platforms;android-36" "build-tools;36.1.0" "platform-tools" >/dev/null

mkdir -p "$HOME/.config/godot"
cat > "$HOME/.config/godot/editor_settings-${GODOT_VER%.*}.tres" <<SETTINGS
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/android_sdk_path = "$SDK"
export/android/java_sdk_path = "${JAVA_HOME:-/usr/lib/jvm/temurin-17-jdk-amd64}"
SETTINGS

timeout 600 "$GODOT" --headless --path . --import || true
rm -rf android

mkdir -p build
# Ключ: настоящий ключ загрузки Google Play из секретов, иначе тестовый из репозитория.
if [ -n "${UPLOAD_KEYSTORE_B64:-}" ]; then
	echo "$UPLOAD_KEYSTORE_B64" | base64 -d > "$HOME/upload.keystore"
	export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$HOME/upload.keystore"
	export GODOT_ANDROID_KEYSTORE_RELEASE_USER="$UPLOAD_KEY_ALIAS"
	export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$UPLOAD_KEY_PASSWORD"
	HAVE_UPLOAD_KEY=1
else
	export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$ROOT/tools/ci/test.keystore"
	export GODOT_ANDROID_KEYSTORE_RELEASE_USER="test"
	export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="testtest"
	HAVE_UPLOAD_KEY=0
fi

# Облегчённый движок (только arm64, без 3D и лишних модулей, tools/engine/custom.py) подставляется
# в шаблон сборки. ENGINE=stock — обычный движок Godot (для сравнения).
if [ "${ENGINE:-slim}" != stock ]; then
	SO="$(tools/engine/build_engine.sh | tail -1)"
	python3 tools/engine/patch_template.py "$TPL/android_source.zip" "$SO"
fi

# LIGHT=1: отдельное приложение «Маяк тест» для проверки веток, без AAB. Ставится рядом с версией
# из Google Play и прежними сборками, конфликт подписей или номеров версий установке не мешает.
if [ "${LIGHT:-0}" = 1 ]; then
	sed -i 's|^package/unique_name="io.github.kiryushaboy.lastlighthouse"|package/unique_name="io.github.kiryushaboy.lastlighthouse.test"|' export_presets.cfg
	sed -i 's|^package/name=""|package/name="Маяк тест"|' export_presets.cfg
	grep -n '^package/' export_presets.cfg
fi

# --install-android-build-template работает только вместе с экспортом (сам по себе запускает игру).
timeout 1500 "$GODOT" --headless --path . --install-android-build-template --export-release "Android" build/last-lighthouse.apk
# AAB для Google Play. Без секрета ключа загрузки он подписан тестовым ключом: перед загрузкой
# в Play его переподписывают ключом загрузки (tools/ci/resign_aab.sh).
if [ "${LIGHT:-0}" != 1 ]; then
	timeout 1200 "$GODOT" --headless --path . --export-release "Android AAB" build/last-lighthouse.aab
fi
echo "upload key: $HAVE_UPLOAD_KEY"
ls -la build
