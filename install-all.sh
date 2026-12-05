#!/usr/bin/env bash
# Полная автоустановка всех настроек KompassOS Surface Pro 7+ и Waydroid
set -e
DIR="$(cd "$(dirname "$0")" && pwd)"
sudo -v

echo "[1/8] Настройка локального времени RTC для Dual Boot с Windows 11..."
sudo timedatectl set-local-rtc 1 --adjust-system-clock

echo "[2/8] Установка меню GRUB для Dual Boot (/boot/grub2/custom.cfg)..."
if test -f "$DIR/configs/grub/custom.cfg"; then
  sudo cp "$DIR/configs/grub/custom.cfg" /boot/grub2/custom.cfg
fi

echo "[3/8] Установка конфигов ZRAM (15.4 ГБ zstd) и sysctl..."
sudo cp "$DIR/configs/systemd/zram-generator.conf" /etc/systemd/zram-generator.conf
sudo cp "$DIR/configs/sysctl/99-zram-tuning.conf" /etc/sysctl.d/99-zram-tuning.conf
sudo sysctl --system >/dev/null

echo "[4/8] Отключение input-remapper и восстановление настроек экрана/панели KDE Plasma..."
sudo systemctl disable --now input-remapper.service 2>/dev/null || true
mkdir -p ~/.config/autostart
cp "$DIR/configs/kde/input-remapper-autoload.desktop" ~/.config/autostart/ 2>/dev/null || true
cp "$DIR/configs/kde/kwinrulesrc" ~/.config/kwinrulesrc 2>/dev/null || true
cp "$DIR/configs/kde/kwinoutputconfig.json" ~/.config/kwinoutputconfig.json 2>/dev/null || true
kwriteconfig6 --file plasmashellrc --group PlasmaViews --group "Panel 2" --key panelVisibility 1 2>/dev/null || true
kwriteconfig6 --file plasmashellrc --group PlasmaViews --group "Panel 2" --key floating 1 2>/dev/null || true
kscreen-doctor output.eDP-1.scale.2.4 2>/dev/null || true

echo "[5/8] Настройка мультитача Surface Pro 7+ (iptsd keep-running + скрытие сырого дубля ithc)..."
sudo rm -rf /etc/systemd/system/iptsd@.service.d
sudo cp "$DIR/configs/systemd/iptsd@.service" /etc/systemd/system/iptsd@.service
sudo cp "$DIR/configs/udev/99-hide-raw-ithc-touch.rules" /etc/udev/rules.d/99-hide-raw-ithc-touch.rules
sudo systemctl daemon-reload
sudo udevadm control --reload-rules
sudo udevadm trigger --subsystem-match=input --action=change

echo "[6/8] Установка оверлеев Waydroid (GPU-спуф Mesa 26 + полный анти-эмулятор resetprop SM-S918B + экран 3:2)..."
sudo mkdir -p /var/lib/waydroid/overlay/system/etc/init
sudo cp "$DIR/configs/waydroid/mesa_spoof.rc" /var/lib/waydroid/overlay/system/etc/init/mesa_spoof.rc
sudo cp "$DIR/configs/waydroid/resetprop.rc" /var/lib/waydroid/overlay/system/etc/init/resetprop.rc
sudo cp "$DIR/configs/waydroid/resetprop.sh" /var/lib/waydroid/overlay/system/etc/resetprop.sh
sudo chmod 644 /var/lib/waydroid/overlay/system/etc/init/*.rc
sudo chmod 755 /var/lib/waydroid/overlay/system/etc/resetprop.sh

if test -f /var/lib/waydroid/waydroid.cfg; then
  sudo sed -i 's/^suspend_action = freeze/suspend_action = none/' /var/lib/waydroid/waydroid.cfg
  for kv in \
    "ro.hardware.gralloc = minigbm_gbm_mesa" \
    "persist.waydroid.multi_windows = false" \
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

echo "[7/8] Установка утилит waydroid-res, waydroid-dpi, waydroid-play в ~/.local/bin..."
mkdir -p ~/.local/bin
cp "$DIR/bin/"* ~/.local/bin/
chmod +x ~/.local/bin/waydroid-*

echo "[8/8] Все настройки успешно установлены!"

# Патч AIDA64 (libaida_cpuid.so 64-bit rbx cpuid crash fix)
if [ -x "$HOME/.local/bin/waydroid-fix-aida64" ]; then
    "$HOME/.local/bin/waydroid-fix-aida64" || true
fi

# Фикс звука Waydroid (Issue #2333 + снятие Mute в WirePlumber)
if [ -f /var/lib/waydroid/waydroid.cfg ]; then
    sudo sed -i '/^waydroid\.pulse_runtime_path/d' /var/lib/waydroid/waydroid.cfg
    echo "waydroid.pulse_runtime_path = /run/xdg/pulse" | sudo tee -a /var/lib/waydroid/waydroid.cfg >/dev/null
    sudo waydroid upgrade -o >/dev/null 2>&1 || true
fi
if [ -f "$HOME/.local/state/wireplumber/restore-stream" ]; then
    sed -i 's/\(Waydroid.*mute=\)true/\1false/g' "$HOME/.local/state/wireplumber/restore-stream" 2>/dev/null || true
fi

# Установка калибровки тачскрина Surface Pro 7+ (045E:0C1A) для iptsd и Waydroid
if [ -f "$DIR/configs/iptsd/iptsd.conf" ]; then
    sudo cp "$DIR/configs/iptsd/iptsd.conf" /etc/iptsd.conf
    sudo chmod 644 /etc/iptsd.conf
    sudo systemctl restart "iptsd@*.service" 2>/dev/null || true
fi
if [ -f "$DIR/configs/waydroid/wayland_touch.idc" ]; then
    sudo mkdir -p /var/lib/waydroid/overlay/system/usr/idc
    sudo cp "$DIR/configs/waydroid/wayland_touch.idc" /var/lib/waydroid/overlay/system/usr/idc/wayland_touch.idc
    sudo chmod 644 /var/lib/waydroid/overlay/system/usr/idc/wayland_touch.idc
fi

# Фикс обрыва звука Waydroid в PipeWire 1.6+ (Issue #1683: min-quantum = 512) и полосочек курсора
mkdir -p "$HOME/.config/pipewire/pipewire.conf.d"
cp "$DIR/configs/pipewire/99-waydroid-quantum.conf" "$HOME/.config/pipewire/pipewire.conf.d/99-waydroid-quantum.conf"
pw-metadata -n settings 0 clock.force-quantum 512 >/dev/null 2>&1 || true
if [ -f /var/lib/waydroid/waydroid.cfg ]; then
    sudo sed -i '/^persist\.waydroid\.cursor_on_subsurface/d' /var/lib/waydroid/waydroid.cfg
    echo "persist.waydroid.cursor_on_subsurface = false" | sudo tee -a /var/lib/waydroid/waydroid.cfg >/dev/null
    sudo sed -i '/^persist\.waydroid\.cursor_force_shm/d' /var/lib/waydroid/waydroid.cfg
    echo "persist.waydroid.cursor_force_shm = true" | sudo tee -a /var/lib/waydroid/waydroid.cfg >/dev/null
    sudo sed -i '/^persist\.waydroid\.no_background_subsurface/d' /var/lib/waydroid/waydroid.cfg
    echo "persist.waydroid.no_background_subsurface = true" | sudo tee -a /var/lib/waydroid/waydroid.cfg >/dev/null
    echo "persist.waydroid.fake_wifi = *" | sudo tee -a /var/lib/waydroid/waydroid.cfg >/dev/null
    sudo waydroid upgrade -o >/dev/null 2>&1 || true
fi

# Анти-мигание SurfaceFlinger: читается при старте SF, поэтому должно быть в waydroid.cfg
if [ -f /var/lib/waydroid/waydroid.cfg ]; then
    sudo sed -i '/^debug\.sf\.latch_unsignaled/d; /^debug\.sf\.disable_backpressure/d' /var/lib/waydroid/waydroid.cfg
    echo "debug.sf.latch_unsignaled = 0" | sudo tee -a /var/lib/waydroid/waydroid.cfg >/dev/null
    echo "debug.sf.disable_backpressure = 1" | sudo tee -a /var/lib/waydroid/waydroid.cfg >/dev/null
    sudo waydroid upgrade -o >/dev/null 2>&1 || true
fi
