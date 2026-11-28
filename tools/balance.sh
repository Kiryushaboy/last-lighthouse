#!/usr/bin/env bash
# Пачка проверок баланса: каждая строка аргументов — "НОЧЬ ГЕРОЙ БОНУСЫ".
# Пример: tools/balance.sh "7 mechanic -" "7 keeper hp=2,power=1"
# Запускает до $JOBS (по умолчанию nproc) ботов параллельно, у каждого свой сейв.
cd "$(dirname "$0")/.."
JOBS=${JOBS:-$(nproc)}
run() {
	read -r n h p <<<"$1"
	[ "$p" = "-" ] && p=""
	d=$(mktemp -d)
	XDG_DATA_HOME=$d NIGHT=$n HERO=$h PERKS=$p timeout 900 godot --headless --path . --fixed-fps 60 \
		-s res://tests/balance_test.gd 2>/dev/null | grep RESULT
	rm -rf "$d"
}
export -f run
printf '%s\n' "$@" | xargs -P "$JOBS" -I{} bash -c 'run "{}"'
