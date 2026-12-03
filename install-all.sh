#!/usr/bin/env bash
set -e
DIR="$(cd "$(dirname "$0")" && pwd)"
sudo -v

echo "[1/7] Настройка локального RTC для Dual Boot с Windows 11..."
sudo timedatectl set-local-rtc 1 --adjust-system-clock

echo "[2/7] Установка конфигов ZRAM (16 ГБ zstd) и sysctl..."
sudo cp "$DIR/configs/systemd/zram-generator.conf" /etc/systemd/zram-generator.conf
sudo cp "$DIR/configs/sysctl/99-zram-tuning.conf" /etc/sysctl.d/99-zram-tuning.conf
sudo sysctl --system >/dev/null

echo "[3/7] Отключение input-remapper (причина падений KWin)..."
sudo systemctl disable --now input-remapper.service 2>/dev/null || true
mkdir -p ~/.config/autostart
cp "$DIR/configs/kde/input-remapper-autoload.desktop" ~/.config/autostart/ 2>/dev/null || true
kscreen-doctor output.eDP-1.mode.1 output.eDP-1.scale.2.4 2>/dev/null || true
cp "$DIR/configs/kde/plasmashellrc" ~/.config/plasmashellrc 2>/dev/null || true

echo "[4/7] Настройка мультитача Surface Pro 7+ (iptsd + скрытие дубля ithc)..."
sudo mkdir -p /etc/systemd/system/iptsd@.service.d
sudo cp "$DIR/configs/systemd/10-keep-running.conf" /etc/systemd/system/iptsd@.service.d/10-keep-running.conf
sudo cp "$DIR/configs/udev/99-hide-raw-ithc-touch.rules" /etc/udev/rules.d/99-hide-raw-ithc-touch.rules
sudo systemctl daemon-reload
sudo udevadm control --reload-rules
sudo udevadm trigger --subsystem-match=input --action=change

echo "[5/7] Установка оверлеев Waydroid (GPU-спуф Mesa 26 + resetprop SM-S918B + экран 3:2)..."
sudo mkdir -p /var/lib/waydroid/overlay/system/etc/init
sudo cp "$DIR/configs/waydroid/mesa_spoof.rc" /var/lib/waydroid/overlay/system/etc/init/mesa_spoof.rc
sudo cp "$DIR/configs/waydroid/resetprop.rc" /var/lib/waydroid/overlay/system/etc/init/resetprop.rc
sudo cp "$DIR/configs/waydroid/resetprop.sh" /var/lib/waydroid/overlay/system/etc/resetprop.sh
sudo chmod 644 /var/lib/waydroid/overlay/system/etc/init/*.rc
sudo chmod 755 /var/lib/waydroid/overlay/system/etc/resetprop.sh

if [ -f /var/lib/waydroid/waydroid.cfg ]; then
  sudo sed -i 's/^suspend_action = freeze/suspend_action = none/' /var/lib/waydroid/waydroid.cfg
  for kv in \
    "ro.hardware.gralloc = minigbm_gbm_mesa" \
    "persist.waydroid.multi_windows = false" \
    "qemu.hw.mainkeys = 1" \
    "ro.product.brand = samsung" \
    "ro.product.manufacturer = samsung" \
    "ro.product.model = SM-S918B" \
    "ro.product.device = dm3q" \
    "ro.product.name = dm3qxxx"; do
    key="${kv%% =*}"
    sudo sed -i "/^${key}[[:space:]]*=/d" /var/lib/waydroid/waydroid.cfg
    echo "$kv" | sudo tee -a /var/lib/waydroid/waydroid.cfg >/dev/null
  done
  sudo waydroid upgrade -o >/dev/null 2>&1 || true
fi

echo "[6/7] Установка утилит waydroid-res, waydroid-dpi, waydroid-play в ~/.local/bin..."
mkdir -p ~/.local/bin
cp "$DIR/bin/"* ~/.local/bin/
chmod +x ~/.local/bin/waydroid-*

echo "[7/7] Готово! Все настройки применены."
