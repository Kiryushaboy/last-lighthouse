# Облегчённый движок Godot для Android (только то, что нужно «Маяку»).
# Собирает tools/engine/build_engine.sh (platform/target/arch/swappy ещё и в его командной строке:
# флаги платформы Android перебивают профиль), подставляет tools/ci/build_android.sh.
# Добавили в игру то, чего здесь нет (3D, RegEx, видео, сеть кроме HTTPS) — включить модуль тут.
platform = "android"
target = "template_release"
arch = "arm64"
production = "yes"
optimize = "size"
lto = "full"
debug_symbols = "no"

# Игра 2D на GL Compatibility: без 3D, Vulkan, XR.
disable_3d = "yes"
disable_xr = "yes"
disable_navigation_2d = "yes"
vulkan = "no"
use_volk = "no"
swappy = "no"
accesskit = "no"
minizip = "no"  # ZIP-архивы игре не нужны (ресурсы лежат в APK как есть)
brotli = "no"  # только для шрифтов WOFF2, у нас .ttf

# Модули: всё выключено, кроме нужного.
modules_enabled_by_default = "no"
module_gdscript_enabled = "yes"
module_godot_physics_2d_enabled = "yes"
module_freetype_enabled = "yes"  # шрифты .ttf
module_text_server_fb_enabled = "yes"  # русский и английский, без сложной письменности
module_ogg_enabled = "yes"
module_vorbis_enabled = "yes"  # музыка и звуки .ogg
module_interactive_music_enabled = "yes"  # AudioStreamSynchronized (слои музыки вылазки)
module_webp_enabled = "yes"  # картинки в .ctex (.jpg тоже импортированы в .ctex, модуль jpg не нужен)
module_mbedtls_enabled = "yes"  # HTTPS статистики, Crypto, HMAC
module_noise_enabled = "yes"  # FastNoiseLite (тряска камеры)
