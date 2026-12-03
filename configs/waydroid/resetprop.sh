#!/system/bin/sh
RP=/system/etc/resetprop
FP="samsung/dm3qxxx/dm3q:13/TP1A.220624.014/S918BXXU3AWGJ:user/release-keys"

for p in "" "system." "vendor." "odm." "system_ext." "vendor_dlkm."; do
    "$RP" -n "ro.product.${p}brand" "samsung"
    "$RP" -n "ro.product.${p}manufacturer" "samsung"
    "$RP" -n "ro.product.${p}model" "SM-S918B"
    "$RP" -n "ro.product.${p}device" "dm3q"
    "$RP" -n "ro.product.${p}name" "dm3qxxx"
    "$RP" -n "ro.${p}build.fingerprint" "$FP"
    "$RP" -n "ro.${p}build.tags" "release-keys"
    "$RP" -n "ro.${p}build.type" "user"
done
"$RP" -n ro.build.description "dm3qxxx-user 13 TP1A.220624.014 S918BXXU3AWGJ release-keys"
"$RP" -n ro.build.display.id "TP1A.220624.014.S918BXXU3AWGJ"
"$RP" -n ro.build.flavor "dm3qxxx-user"
"$RP" -n ro.build.product "dm3q"
"$RP" -n ro.build.characteristics "nosdcard"
"$RP" -n qemu.hw.mainkeys "1"

/system/bin/wm size 1368x912
/system/bin/wm density 160
