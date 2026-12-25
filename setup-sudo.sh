#!/bin/sh
# Инсталира sudo на FreeBSD и дава sudo права на потребител чрез групата wheel.
# Изпълнява се като root:  sh setup-sudo.sh [потребител]

set -eu

USERNAME="${1:-ivanovx}"
GROUP="wheel"
SUDOERS_DIR="/usr/local/etc/sudoers.d"
SUDOERS_FILE="${SUDOERS_DIR}/wheel"
VISUDO="/usr/local/sbin/visudo"

die() {
    echo "Грешка: $*" >&2
    exit 1
}

[ "$(uname -s)" = "FreeBSD" ] || die "скриптът е само за FreeBSD."
[ "$(id -u)" -eq 0 ] || die "изпълни скрипта като root (su -)."
pw usershow "$USERNAME" >/dev/null 2>&1 ||
    die "потребителят '$USERNAME' не съществува. Създай го с: adduser"

# 1. Инсталиране на sudo (и на самия pkg, ако липсва)
if [ -x /usr/local/bin/sudo ]; then
    echo "sudo вече е инсталиран."
else
    echo "Инсталиране на sudo..."
    env ASSUME_ALWAYS_YES=yes pkg install -y sudo
fi

# 2. Добавяне към wheel (останалите групи на потребителя се запазват)
if id -Gn "$USERNAME" | tr ' ' '\n' | grep -qx "$GROUP"; then
    echo "$USERNAME вече е в групата $GROUP."
else
    pw groupmod "$GROUP" -m "$USERNAME"
    echo "$USERNAME е добавен в групата $GROUP."
fi

# 3. Правило за wheel: проверява се, преди да влезе в сила
mkdir -p "$SUDOERS_DIR"
TMP="$(mktemp /tmp/sudoers.XXXXXX)"
trap 'rm -f "$TMP"' EXIT
echo "%${GROUP} ALL=(ALL:ALL) ALL" > "$TMP"
"$VISUDO" -cf "$TMP" >/dev/null || die "невалидно sudoers правило."
install -o root -g wheel -m 0440 "$TMP" "$SUDOERS_FILE"
"$VISUDO" -c >/dev/null || {
    rm -f "$SUDOERS_FILE"
    die "проверката на sudoers не мина; правилото е премахнато."
}

echo "Готово. Права на $USERNAME:"
/usr/local/bin/sudo -l -U "$USERNAME"
echo "Излез и влез отново като $USERNAME, после провери с: sudo whoami"
