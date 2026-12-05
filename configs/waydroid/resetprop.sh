#!/system/bin/sh
RP=/system/etc/resetprop
FP="samsung/dm3qxxx/dm3q:13/TP1A.220624.014/S918BXXU3AWGJ:user/release-keys"

# 1. Полный спуф всех разделов под Samsung Galaxy S23 Ultra (SM-S918B)
for p in "" "system." "vendor." "odm." "product." "system_ext." "vendor_dlkm." "bootimage."; do
    "$RP" -n "ro.product.${p}brand" "samsung"
    "$RP" -n "ro.product.${p}manufacturer" "samsung"
    "$RP" -n "ro.product.${p}model" "SM-S918B"
    "$RP" -n "ro.product.${p}device" "dm3q"
    "$RP" -n "ro.product.${p}name" "dm3qxxx"
    "$RP" -n "ro.${p}build.fingerprint" "$FP"
    "$RP" -n "ro.${p}build.id" "TP1A.220624.014"
    "$RP" -n "ro.${p}build.display.id" "TP1A.220624.014.S918BXXU3AWGJ"
    "$RP" -n "ro.${p}build.version.incremental" "S918BXXU3AWGJ"
    "$RP" -n "ro.${p}build.tags" "release-keys"
    "$RP" -n "ro.${p}build.type" "user"
done

# 2. Свойства сборки и чипсета Snapdragon 8 Gen 2 (SM8550-AC)
"$RP" -n ro.build.description "dm3qxxx-user 13 TP1A.220624.014 S918BXXU3AWGJ release-keys"
"$RP" -n ro.build.display.id "TP1A.220624.014.S918BXXU3AWGJ"
"$RP" -n ro.build.flavor "dm3qxxx-user"
"$RP" -n ro.build.product "dm3q"
"$RP" -n ro.build.device "dm3q"
"$RP" -n ro.build.host "SWDD6516"
"$RP" -n ro.build.user "dpi"
"$RP" -n ro.build.id "TP1A.220624.014"
"$RP" -n ro.build.version.incremental "S918BXXU3AWGJ"
"$RP" -n ro.build.tags "release-keys"
"$RP" -n ro.build.type "user"
"$RP" -n ro.soc.manufacturer "Qualcomm"
"$RP" -n ro.soc.model "SM8550-AC"
"$RP" -n ro.hardware.chipname "SM8550"
"$RP" -n ro.product.board "kalama"
"$RP" -n ro.bootloader "S918BXXU3AWGJ"
"$RP" -n ro.boot.bootloader "S918BXXU3AWGJ"
"$RP" -n ro.boot.hardware "qcom"
"$RP" -n ro.build.characteristics "nosdcard"
# Скрытие флагов эмулятора (QEMU), Root, ADB и статус заблокированного загрузчика (Verified Boot)
"$RP" -n ro.kernel.qemu "0"
"$RP" -n ro.boot.qemu "0"
"$RP" -n ro.boot.verifiedbootstate "green"
"$RP" -n ro.boot.flash.locked "1"
"$RP" -n ro.boot.vbmeta.device_state "locked"
"$RP" -n ro.boot.veritymode "enforcing"
"$RP" -n ro.boot.selinux "enforcing"
"$RP" -n ro.build.selinux "1"

# 3. Затираем свойства LineageOS
"$RP" -n ro.lineage.device "dm3q"
"$RP" -n ro.lineage.display.version "TP1A.220624.014.S918BXXU3AWGJ"
"$RP" -n ro.lineage.version "13"
"$RP" -n ro.lineage.releasetype "RELEASE"
"$RP" -n ro.modversion "S918BXXU3AWGJ"
"$RP" -n ro.lineagelegal.url ""
"$RP" -n debug.sf.latch_unsignaled "0"
"$RP" -n debug.sf.disable_backpressure "1"

# 4. Разрешение 1140x760 @ 140 dpi — точное совпадение 1:1 с логической сеткой KDE Plasma при Scale 2.4 (2736/2.4 x 1824/2.4)
/system/bin/wm size 1140x760
/system/bin/wm density 140

# 5. Фикс звука (Issue #2333): ждём монтирования сокета /run/xdg/pulse/native сессией Waydroid
mkdir -p /run/user/1000
ln -sfn /run/xdg/pulse /run/user/1000/pulse
chmod 755 /run /run/xdg /run/user /run/user/1000 2>/dev/null || true
for i in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15; do
    if [ -e /run/xdg/pulse/native ]; then
        chmod 755 /run/xdg/pulse 2>/dev/null || true
        chmod 666 /run/xdg/pulse/native 2>/dev/null || true
        setprop waydroid.pulse_runtime_path /run/xdg/pulse
        kill -9 $(pidof android.hardware.audio.service) 2>/dev/null || true
        break
    fi
    sleep 1
done

# 6. Убираем панель 3 кнопок снизу (чистые жесты: свайп снизу = Домой, свайп справа = Назад, левый край свободен для джойстика)
/system/bin/settings --lineage put system enable_taskbar 0 2>/dev/null || true
/system/bin/settings --lineage put system navigation_bar_hint 0 2>/dev/null || true
/system/bin/cmd overlay disable com.android.internal.systemui.navbar.threebutton 2>/dev/null || true
/system/bin/cmd overlay enable com.android.internal.systemui.navbar.gestural 2>/dev/null || true
/system/bin/settings put secure back_gesture_inset_scale_left 0
/system/bin/settings put secure back_gesture_inset_scale_right 1
# 7. Ускоренные анимации
/system/bin/settings put global window_animation_scale 0.5
/system/bin/settings put global transition_animation_scale 0.5
/system/bin/settings put global animator_duration_scale 0.5
