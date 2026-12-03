#!/usr/bin/env bash
# Полная инициализация Waydroid + GAPPS + libndk 0.2.3 + Widevine с нуля (запускать на чистой ОС)
set -e
REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
sudo -v

echo "[1/3] Инициализация образов Waydroid (LineageOS 20 / Android 13 GAPPS)..."
sudo waydroid init -s GAPPS \
  -c https://ota.waydro.id/system \
  -v https://ota.waydro.id/vendor

sudo systemctl enable --now waydroid-container

echo "[2/3] Установка ARM-транслятора libndk и Widevine L3 через waydroid_script..."
if ! test -d "$HOME/waydroid_script"; then
  git clone https://github.com/casualsnek/waydroid_script "$HOME/waydroid_script"
fi
cd "$HOME/waydroid_script"
python3 -m venv venv
venv/bin/pip install -r requirements.txt
sudo venv/bin/python3 main.py install libndk
sudo venv/bin/python3 main.py install widevine

echo "[3/3] Применение всех наших кастомных настроек Surface Pro 7+..."
"$REPO_DIR/install-all.sh"
