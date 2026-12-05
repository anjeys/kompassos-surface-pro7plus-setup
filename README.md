# KompassOS (Aurora-DX Surface) + Waydroid для Microsoft Surface Pro 7+

**Железо:** i7-1165G7, Iris Xe (полный dual-controller LPDDR4x-4267, 16 ГБ), экран 2736x1824 3:2.
**ОС:** Dual Boot Windows 11 + Aurora (Fedora 45, ядро linux-surface), Waydroid 1.6.3 (LineageOS 20 / Android 13 GAPPS + libndk).

## Установка
    git clone <REPO_URL> ~/kompassos-surface-pro7plus-setup
    cd ~/kompassos-surface-pro7plus-setup && ./install-all.sh
С нуля (вместе с init Waydroid + libndk + widevine): `./init-waydroid-from-scratch.sh`

## Команды
- `waydroid-play` — запуск (сам перезапускает контейнер, если Android был мягко перезапущен; профиль питания performance).
- `waydroid-stop` — **единственный правильный выход**. Окно Waydroid не закрывается крестиком (правило KWin `closeable=false`), потому что закрытие вызывает краш hwcomposer (баг гонки в `xdg_toplevel_handle_close`, фикс — PR waydroid/android_hardware_waydroid#93).
- `waydroid-res [ultra|native24|balanced|hd|qhd]` — разрешение 3:2 (по умолчанию 1140x760 = сетка KDE при Scale 2.4).
- `waydroid-dpi [DPI] [JOY_DPI]` — DPI системы (140) и ro.sf.lcd_density для размера джойстиков (185).
- `waydroid-fix-aida64` — патч краша AIDA64 (см. ниже).

## Что входит
1. **GRUB / Dual Boot** — `configs/grub/custom.cfg` (gfxmode 640x480, chainload Windows), RTC local time.
2. **ZRAM** — zstd на весь объём RAM, `vm.swappiness=180`.
3. **KDE** — Scale 2.4, правило окна Waydroid (fullscreen, без рамки, не закрываемое).
4. **Тач Surface** — `iptsd@.service` (Restart=always), `iptsd.conf` (мультитач-калибровка, стилус выключен), udev скрывает сырой ithc-тач/стилус от libinput.
5. **Waydroid**:
   - `mesa_spoof.rc` — GPU-строки Mesa (Qualcomm / Adreno 630) через env на early-init; `ro.sf.lcd_density`.
   - `resetprop.rc` + `resetprop.sh` — после `sys.boot_completed` подмена всех разделов под Samsung Galaxy S23 Ultra (SM-S918B, user/release-keys), SoC SM8550, флаги verified boot/qemu=0, затирание ro.lineage.*; разрешение/DPI; фикс звука; жестовая навигация.
   - `waydroid.cfg [properties]` — gralloc minigbm_gbm_mesa, fake_wifi=*, курсор shm, no_background_subsurface, sf latch/backpressure.

## Известные проблемы
- **KWin 6.8.3** падает в `InputRedirection::syncTabletWithMouse`, если двигать мышь/тачпад в первые ~10 с после входа (KDE bug 529060). Это НЕ input-remapper. Обход: не трогать указатель несколько секунд после логина; лечится обновлением KWin.
- **После мягкого перезапуска Android** (`sys.system_server.start_count > 1`) ломаются netd/DNS и появляется «Система повреждена» (`Vendor interface is incompatible`). Лечится только полным перезапуском контейнера — `waydroid-play` делает это сам.
- **Камера** не работает: IPU6 Surface Pro 7+ требует патчей ядра (linux-surface PR #2252) и libcamera; Waydroid умеет только простые V4L2-камеры.
- **Античиты** (PUBG и т.п.) определяют Waydroid не по ro.*-свойствам. Подмена нужна только для совместимости в Play Store.

## Фикс AIDA64 (`bin/waydroid-fix-aida64`)
`libaida_cpuid.so` (split_config.x86_64.apk, смещение 0x4813): 32-битная вставка `mov edi,ebx; cpuid; mov esi,ebx; mov ebx,edi` обнуляет старшие биты `rbx` (JNIEnv*) → SIGSEGV. Патч: `push rbx; cpuid; mov esi,ebx; pop rbx; nop; nop`.

## Фикс звука
`audio.primary.waydroid.so` берёт `waydroid.pulse_runtime_path` (по умолчанию `/run/user/1000/pulse`) до монтирования сокета. Решение: свойство `/run/xdg/pulse` в waydroid.cfg, симлинк и перезапуск audio HAL в resetprop.sh, снятие mute WirePlumber в waydroid-play. PipeWire min-quantum=512 (#1683).
