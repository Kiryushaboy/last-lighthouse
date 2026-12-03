#!/usr/bin/env bash
# Переподписать .aab ключом загрузки Google Play.
# tools/ci/resign_aab.sh <вход.aab> <выход.aab> <upload.keystore> <alias> <пароль>
set -euo pipefail
IN="$1"; OUT="$2"; KS="$3"; ALIAS="$4"; PW="$5"
TMP="$(mktemp -d)"
cp "$IN" "$TMP/in.aab"
# Старая подпись (тестовый ключ) удаляется, ставится новая.
zip -q -d "$TMP/in.aab" 'META-INF/*.SF' 'META-INF/*.RSA' 'META-INF/*.EC' 'META-INF/*.DSA' 'META-INF/MANIFEST.MF' || true
jarsigner -keystore "$KS" -storepass "$PW" -keypass "$PW" -sigalg SHA256withRSA -digestalg SHA-256 \
	-signedjar "$OUT" "$TMP/in.aab" "$ALIAS"
jarsigner -verify "$OUT" >/dev/null && echo "подписано: $OUT"
rm -rf "$TMP"
