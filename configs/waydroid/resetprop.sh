#!/system/bin/sh
RP=/system/etc/resetprop
FP="samsung/dm3qxxx/dm3q:13/TP1A.220624.014/S918BXXU3AWGJ:user/release-keys"

# 1. Маскируем все 7 разделов под официальный Samsung Galaxy S23 Ultra (SM-S918B)
for p in "" "system." "vendor." "odm." "product." "system_ext." "vendor_dlkm."; do
    "$RP" -n "ro.product.${p}brand" "samsung"
    "$RP" -n "ro.product.${p}manufacturer" "samsung"
    "$RP" -n "ro.product.${p}model" "SM-S918B"
    "$RP" -n "ro.product.${p}device" "dm3q"
    "$RP" -n "ro.product.${p}name" "dm3qxxx"
    "$RP" -n "ro.${p}build.fingerprint" "$FP"
    "$RP" -n "ro.${p}build.tags" "release-keys"
    "$RP" -n "ro.${p}build.type" "user"
done

# 2. Описание сборки, SoC Snapdragon 8 Gen 2 и статус официального загрузчика (для PUBG/CODM/AIDA64)
"$RP" -n ro.build.description "dm3qxxx-user 13 TP1A.220624.014 S918BXXU3AWGJ release-keys"
"$RP" -n ro.build.display.id "TP1A.220624.014.S918BXXU3AWGJ"
"$RP" -n ro.build.flavor "dm3qxxx-user"
"$RP" -n ro.build.product "dm3q"
"$RP" -n ro.build.characteristics "nosdcard"
"$RP" -n ro.soc.manufacturer "Qualcomm"
"$RP" -n ro.soc.model "SM8550-AC"
"$RP" -n ro.hardware.chipname "SM8550"
"$RP" -n ro.boot.verifiedbootstate "green"
"$RP" -n ro.boot.flash.locked "1"
"$RP" -n ro.boot.vbmeta.device_state "locked"
"$RP" -n ro.boot.warranty_bit "0"
"$RP" -n ro.warranty_bit "0"
"$RP" -n ro.debuggable "0"
"$RP" -n ro.secure "1"
"$RP" -n qemu.hw.mainkeys "1"

# 3. Удаляем из RAM все свойства LineageOS, по которым игры палят кастом/эмулятор
for prop in \
    ro.lineage.build.version \
    ro.lineage.build.version.plat.rev \
    ro.lineage.build.version.plat.sdk \
    ro.lineage.device \
    ro.lineage.display.version \
    ro.lineage.releasetype \
    ro.lineage.version \
    ro.lineagelegal.url \
    ro.modversion; do
    "$RP" --delete "$prop" >/dev/null 2>&1 || true
done

# 4. Применяем эталонное разрешение 3:2 (1368x912 @ 160 dpi)
/system/bin/wm size 1368x912
/system/bin/wm density 160
