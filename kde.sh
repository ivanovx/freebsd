#!/bin/sh
set -e

TARGET_USER="ivanovx"

echo "=== Проверка за root права ==="
if [ "$(id -u)" -ne 0 ]; then
    echo "Грешка: Пусни скрипта като root (или със sudo)."
    exit 1
fi

echo "=== 1. Инсталиране на Xorg, KDE и SDDM ==="
pkg update
pkg install -y xorg kde sddm

echo "=== 2. Добавяне на $TARGET_USER в група video ==="
if id "$TARGET_USER" >/dev/null 2>&1; then
    pw groupmod video -m "$TARGET_USER"
else
    echo "Внимание: Потребител $TARGET_USER не съществува, пропускам."
fi

echo "=== 3. Включване на dbus и sddm в /etc/rc.conf ==="
sysrc dbus_enable="YES"
sysrc sddm_enable="YES"

echo "=== 4. Добавяне на procfs в /etc/fstab (ако липсва) ==="
if ! grep -qE '^[[:space:]]*proc[[:space:]]+/proc[[:space:]]+procfs' /etc/fstab; then
    echo "proc    /proc    procfs    rw    0    0" >> /etc/fstab
fi
mount -a || true

echo "=== 5. Стартиране на услугите ==="
service dbus restart || service dbus start
service sddm restart || service sddm start

echo "=== Готово! KDE/SDDM би трябвало да е стартиран. ==="
