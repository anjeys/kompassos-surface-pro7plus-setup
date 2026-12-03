# KompassOS (Universal Blue / Aurora-DX Surface) Setup for Microsoft Surface Pro 7+

Полная конфигурация, скрипты автонастройки и хронология исправлений для **Microsoft Surface Pro 7+** (Intel Core i7-1165G7, Intel Iris Xe GT2, 16 GB RAM, экран 2736x1824 3:2) в связке **Dual Boot Windows 11 + KompassOS (kompassos-dx-surface)** и **Waydroid (Android 13 + Genshin Impact / 3D Games)**.

## Быстрая установка с нуля

    git clone <REPO_URL> ~/kompassos-surface-pro7plus-setup
    cd ~/kompassos-surface-pro7plus-setup
    ./install-all.sh

## Что входит в сборку

1. **Dual Boot и GRUB (`configs/grub/custom.cfg`)**:
   - Читаемый шрифт меню GRUB на матрице 2736x1824 при включённом Secure Boot (`gfxmode=640x480`).
   - Цепочка загрузки Windows 11 (`bootmgfw.efi`) и синхронизация времени RTC (`timedatectl set-local-rtc 1`).

2. **ZRAM 15.4 GiB zstd и тюнинг ядра (`configs/systemd/zram-generator.conf`, `configs/sysctl/99-zram-tuning.conf`)**:
   - Полный объём сжатого swap в ОЗУ с алгоритмом `zstd` и `vm.swappiness = 180`.

3. **Исправление падений KWin (`configs/kde/`)**:
   - Отключение `input-remapper.service` и его автозапуска, вызывавшего гонку инициализации стилуса (`syncTabletWithMouse`).
   - Правило полноэкранного режима без рамок для окна Waydroid (`kwinrulesrc`) + автоскрытие панели KDE (`panelVisibility=2`).

4. **Исправление мультитача Surface Pro 7+ (`configs/systemd/10-keep-running.conf`, `configs/udev/99-hide-raw-ithc-touch.rules`)**:
   - Защита демона `iptsd@dev-hidraw2.service` от преждевременной остановки через 6 секунд после загрузки.
   - Скрытие дублирующего однопальцевого устройства `Intel Touch Host Controller` от `libinput` (`LIBINPUT_IGNORE_DEVICE=1`), чтобы работал исключительно мультитач `IPTSD Virtual Touchscreen`.

5. **Waydroid + Genshin Impact (`configs/waydroid/`)**:
   - **GPU-спуфинг для Mesa 26 (`mesa_spoof.rc`)**: так как `libgallium_dri.so` в образе Waydroid скомпилирован без `libexpat` (`xmlconfig` отключён и `drirc.d` не читается), опции `ignore_discard_framebuffer=true`, `force_gl_vendor=Qualcomm`, `force_gl_renderer="Adreno (TM) 630"` передаются напрямую через переменные окружения `on early-init`.
   - **Неблокирующий спуфинг устройства (`resetprop.rc`, `resetprop.sh`)**: маскировка всех разделов (`system`, `vendor`, `odm`, `system_ext`, `vendor_dlkm`) под **Samsung Galaxy S23 Ultra (`SM-S918B`, `user`, `release-keys`)** в оперативной памяти после `sys.boot_completed=1`.
   - **Экран 3:2 без чёрных полос (`1368x912 @ 180 dpi`)**: ровно 1/2 от физической матрицы `2736x1824` (целочисленный скейлинг 2x2 пикселя) и отключённая навигационная панель (`qemu.hw.mainkeys=1`).

6. **Утилиты управления (`bin/`)**:
   - `waydroid-play` — запуск сессии и полноэкранного окна.
   - `waydroid-res [ultra | balanced | hd | qhd]` — переключение разрешений 3:2 на лету (912x608 / 1200x800 / 1368x912 / 1824x1216).
   - `waydroid-dpi [160 | 180 | 200]` — настройка масштаба иконок с автоматическим перезапуском игры.

## Заметка по настройке панели KDE Plasma
- Масштаб экрана KDE Plasma установлен на **240% (`Scale: 2.4` / `1140x760`)** (`kscreen-doctor output.eDP-1.mode.1 output.eDP-1.scale.2.4`).
- **Видимость нижней панели меняется вручную:** Правый клик по панели → *Настроить панель (Show Panel Configuration)* → *Видимость (Visibility)* → выбрать *Скрывать автоматически (Auto Hide)* или *Окна могут перекрывать (Dodge Windows)*.

## Фикс вылета AIDA64 при создании отчёта (`libaida_cpuid.so` / `Java_com_finalwire_aidaengine_SysInfo_getCpuidReg+109`)

- **Причина бага:** В 64-битной библиотеке `split_config.x86_64.apk!libaida_cpuid.so` (STORED по смещению `0x4000`) функция `Java_com_finalwire_aidaengine_SysInfo_getCpuidReg` (`0x07d0`) сохраняет 64-битный указатель `JNIEnv *env` в регистр `rbx` (`mov rbx, rdi`). Вокруг инструкции `cpuid` по смещению `0x0813` (`0x4813` в APK) использована 32-битная вставка `89 df 0f a2 89 de 89 fb` (`mov edi, ebx; cpuid; mov esi, ebx; mov ebx, edi`), которая обнуляет старшие 32 бита регистра `rbx` и приводит к `SIGSEGV` на `0x083d` (`+109`) при вызове `(*env)->SetIntArrayRegion`.
- **Решение (`bin/waydroid-fix-aida64`):** 8-байтный бинарный патч по смещению `0x4813` заменяет `89 df 0f a2 89 de 89 fb` на `53 0f a2 89 de 5b 90 90` (`push rbx; cpuid; mov esi, ebx; pop rbx; nop; nop`), сохраняя полный 64-битный указатель `JNIEnv*` на стеке.

## Фикс звука в Waydroid (LineageOS 20 / PipeWire 1.6.11, Issue #2333 + WirePlumber Mute)

- **Причина 1 (перезапись `PULSE_RUNTIME_PATH` внутри `audio.primary.waydroid.so`):** Дизассемблирование `adev_open()` (`0x2948..0x2974` в `/vendor/lib/hw/audio.primary.waydroid.so`) показало, что при старте `android.hardware.audio.service` вызывается `property_get("waydroid.pulse_runtime_path", buf, "/run/user/1000/pulse")` и `setenv("PULSE_RUNTIME_PATH", buf, 1)` с флагом принудительной перезаписи (`overwrite=1`). Поскольку сервис `vendor.audio-hal` (`class hal`) стартует на раннем этапе загрузки контейнера до того, как `waydroid session start` смонтирует `/run/xdg/pulse/native` и выставит свойство `waydroid.pulse_runtime_path`, переменная `PULSE_RUNTIME_PATH` затиралась несуществующим путём `/run/user/1000/pulse`.
- **Причина 2 (сохранённый `mute=true` в WirePlumber):** В `~/.local/state/wireplumber/restore-stream` для профиля `sink-input-by-application-name:Waydroid` сохранялся флаг `mute=true` (`Звук выключен: да`), из-за чего даже при активном потоке `ALC274 Analog:playback` звук в динамиках отсутствовал.
- **Решение:**
  1. В `/var/lib/waydroid/waydroid.cfg` прописано `waydroid.pulse_runtime_path = /run/xdg/pulse` (применяется через `waydroid upgrade -o`).
  2. В `configs/waydroid/resetprop.sh` создаётся симлинк `/run/user/1000/pulse -> /run/xdg/pulse`, ожидается появление сокета `/run/xdg/pulse/native` и перезапускаются `android.hardware.audio.service` и `audioserver`.
  3. В `bin/waydroid-play` и `install-all.sh` сбрасывается `mute=false` в `~/.local/state/wireplumber/restore-stream` и снимается Mute со входа PipeWire (`pactl set-sink-input-mute`).
