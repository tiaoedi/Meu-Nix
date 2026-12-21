-- ╔═══════════════════════════════════════════════════════════════╗
-- ║           Meu-NixOS Hyprland Config — Lua Edition                ║
-- ║                      Hyprland 0.55+                           ║
-- ╚═══════════════════════════════════════════════════════════════╝

local mainMod = "SUPER"
local files = 'gio open "$HOME"'
local browser = "env GTK_IM_MODULE=cedilla google-chrome-stable --ozone-platform=x11"
local term = "kitty"
local hyprbar = "hyprbar"

-- ── Monitor ──────────────────────────────────────────────────────

hl.monitor({
    output = "DP-1",
    mode = "1920x1080@165.0",
    position = "0x0",
    scale = 1,
    bitdepth = 10,
    -- HDR sempre ativo (preset HDR padrão, testado no Fedora e aprovado).
    -- SDR mais claro: brilho 1.8x e branco SDR em 250 nits.
    cm = "hdr",
    vrr = 1,
    sdrbrightness = 1.8,
    sdrsaturation = 1.0,
    sdr_max_luminance = 250,
})

hl.monitor({
    output = "HDMI-A-1",
    mode = "1920x1080@60",
    position = "0x-1080",
    scale = 1,
    bitdepth = 8,
    -- Monitor SDR (sem HDR): sRGB padrão, sem os ajustes de HDR do DP-1.
    cm = "srgb",
})


--hl.env("TZDIR", "/etc/zoneinfo")
hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")
hl.env("TERMINAL", term)
hl.env("QT_AUTO_SCREEN_SCALE_FACTOR", "1")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
-- Mesmo desenho e tamanho para Wayland, GTK e XWayland.
hl.env("HYPRCURSOR_THEME", "hyprbar-1")
hl.env("XCURSOR_THEME", "hyprbar-1")
hl.env("XCURSOR_SIZE", "32")
hl.env("HYPRCURSOR_SIZE", "32")
hl.env("AQ_DRM_DEVICES", "/dev/dri/card1")

-- Shake cursor: sacudir o mouse rápido amplia o cursor (estilo macOS).
-- Plugin em hypr/hyprland-shake-cursor neste repo (make install). Remover: comentar estas linhas.
-- Plugin C++ compilado de hypr/hyprland-shake-cursor (opcional: carrega se existir)
do
    local plugin = os.getenv("HOME") .. "/.local/lib/hyprland-plugins/shake-cursor.so"
    local fh = io.open(plugin, "r")
    if fh then
        fh:close()
        hl.plugin.load(plugin)
        hl.config({
            ["plugin.shake_cursor.scale"] = 3.0,
            ["plugin.shake_cursor.hold_ms"] = 1100,
            ["plugin.shake_cursor.reversals"] = 4,
        })
    else
        print("[hyprland.lua] shake-cursor.so ausente em " .. plugin .. " (plugin ignorado)")
    end
end

-- ── Config ───────────────────────────────────────────────────────
 hl.config({
    input = {
        kb_layout = "us",
        kb_variant = "intl",
        repeat_delay = 200,
        repeat_rate = 40,
        follow_mouse = 1,
        numlock_by_default = true,
        accel_profile = "flat",
        sensitivity = 0.8,
        touchpad = {
            natural_scroll = true,
            tap_to_click = true,
            drag_lock = true,
            disable_while_typing = true,
        },
    },

    render = {
        cm_enabled = true,
        cm_auto_hdr = 0, -- 0 = nao ativar HDR automatico (borrava video em fullscreen)
    },

    cursor = {
        no_hardware_cursors = 1,
        enable_hyprcursor = false,
    },

    ["misc.disable_hyprland_guiutils_check"] = true,

     general = {
     gaps_in = 3,
     gaps_out = 3,
     -- border_size: definido uma única vez no bloco hrprbar-settings no fim do arquivo.
     col = {
        active_border = { colors = { "rgba(7aa2f7aa)", "rgba(c4a7e7aa)" }, angle = 45 },
        inactive_border = "rgba(414868aa)",
     },
    layout = "dwindle",
    resize_on_border = true,
    extend_border_grab_area = 5,
    },

    decoration = {
    rounding = 12,
    -- active_opacity / inactive_opacity / blur: definidos uma única vez no bloco hrprbar-settings no fim do arquivo.
    shadow = {
        enabled = true,
        range = 20,
        render_power = 4,
        color = "rgba(00000066)",
        color_inactive = "rgba(00000033)",
    },
},

    scrolling = {
        fullscreen_on_one_column = true,
    },

    misc = {
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
        mouse_move_enables_dpms = true,
        -- VRR é controlado por monitor (DP-1 = vrr 1); o antigo misc:vrr=0 era ignorado no 0.57.
    },
    binds = {
        workspace_back_and_forth = true,
        movefocus_cycles_fullscreen = true,
    },
})

-- ── Animações ────────────────────────────────────────────────────
hl.curve("myBezier", { type = "bezier", points = { { 0.05, 0.9 }, { 0.1, 1.05 } } })
hl.animation({ leaf = "windows", enabled = true, speed = 7, bezier = "myBezier" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 7, bezier = "default", style = "popin 80%" })
hl.animation({ leaf = "border", enabled = true, speed = 10, bezier = "default" })
hl.animation({ leaf = "fade", enabled = true, speed = 7, bezier = "default" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 6, bezier = "default" })

-- ── Autostart (Consertado para destravar os portais no Fedora) ────
hl.on("hyprland.start", function()
    hl.exec_cmd("bash ~/.local/bin/kdeconnect-session-recover")
   -- hl.exec_cmd("hypridle")
    --hl.exec_cmd("pkill swaybg; sleep 1; swaybg -i ~/Pictures/Wallpapers/wallhaven-current.jpg -m fill")
    hl.exec_cmd(hyprbar .. " --daemon")
    --hl.exec_cmd("qs -c linuxbar")
    hl.exec_cmd("kdeconnect-indicator")
    hl.exec_cmd("nm-applet --indicator")
    hl.exec_cmd("wl-paste --watch cliphist store")
    -- polkit: sistema inicia hyprpolkitagent via modules/polkit.nix
end)
-- ── Keybinds ─────────────────────────────────────────────────────

-- 1. Sistema e janelas
hl.bind(mainMod .. " + SHIFT + R", hl.dsp.exec_cmd("bash ~/.local/bin/hypr-reload-full.sh"), { description = "Recarregar a configuração do Hyprland" })
hl.bind(mainMod .. " + Q", hl.dsp.window.close(), { description = "Fechar a janela ativa" })
hl.bind(mainMod .. " + SHIFT + E", hl.dsp.exit(), { description = "Sair do Hyprland" })
hl.bind(mainMod .. " + SHIFT + F", hl.dsp.window.fullscreen({ action = "toggle" }), { description = "Alternar tela cheia" })
hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }), { description = "Alternar maximizar/restaurar janela" })
hl.bind(mainMod .. " + V", hl.dsp.window.float({ action = "toggle" }), { description = "Alternar janela flutuante" })

-- 2. Layout
-- Alterna entre o scrolling nativo e o layout normal (dwindle).
local function toggle_layout()
    local current = hl.get_config("general.layout")
    if current == "scrolling" then
        hl.config({ general = { layout = "dwindle" } })
    elseif current == "dwindle" then
        hl.config({ general = { layout = "scrolling" } })
    end
end
hl.bind(mainMod .. " + SHIFT + SPACE", toggle_layout, { description = "Alternar layout dwindle/scrolling" })

-- 3. Aplicativos e lançadores
hl.bind(mainMod .. " + Return", hl.dsp.exec_cmd(term), { description = "Abrir terminal Kitty" })
hl.bind(mainMod .. " + SHIFT + Return", hl.dsp.exec_cmd(files), { description = "Abrir gerenciador de arquivos" })
hl.bind(mainMod .. " + F1", hl.dsp.exec_cmd("env GTK_IM_MODULE=cedilla brave"), { description = "Abrir navegador Brave" })
hl.bind(mainMod .. " + F2", hl.dsp.exec_cmd(browser), { description = "Abrir navegador Chrome" })
hl.bind(mainMod .. " + F3", hl.dsp.exec_cmd("firefox"), { description = "Abrir navegador Firefox" })
hl.bind(mainMod .. " + F4", hl.dsp.exec_cmd("gimp"), { description = "Abrir GIMP" })
hl.bind(mainMod .. " + F5", hl.dsp.exec_cmd(hyprbar .. " msg panel-toggle clipboard"), { description = "Abrir histórico da área de transferência" })
hl.bind(mainMod .. " + SHIFT + F5", hl.dsp.exec_cmd("cliphist list | rofi -dmenu -show-icons -theme ~/.config/rofi/hyprbar.rasi | cliphist decode | wl-copy"), { description = "Pesquisar e colar do histórico" })

hl.bind(mainMod .. " + F6", hl.dsp.exec_cmd("vlc"), { description = "Abrir VLC" })
hl.bind(mainMod .. " + F7", hl.dsp.exec_cmd(hyprbar .. " msg panel-toggle tiaoedi/calculator:panel"), { description = "Abrir/fechar hyprcalculadora" })
hl.bind(mainMod .. " + F8", hl.dsp.exec_cmd(files), { description = "Abrir gerenciador de arquivos" })
hl.bind(mainMod .. " + F9", hl.dsp.exec_cmd(hyprbar .. " msg panel-toggle tiaoedi/wellbeing:panel"), { description = "Abrir/fechar painel Bem-estar" })
hl.bind(mainMod .. " + F11", hl.dsp.exec_cmd("rofi -show drun -show-icons -theme ~/.config/rofi/hyprbar.rasi"), { description = "Abrir menu de aplicativos" })
hl.bind(mainMod .. " + F12", hl.dsp.exec_cmd(hyprbar .. " msg panel-toggle launcher"), { description = "Abrir lançador do Hyprbar" })
hl.bind(mainMod .. " + X", hl.dsp.exec_cmd(hyprbar .. " msg panel-toggle session"), { description = "Abrir painel de sessão" })
hl.bind(mainMod .. " + M", hl.dsp.exec_cmd("bash ~/.local/bin/toggle-monitor-mirror.sh"), { description = "Alternar espelhamento dos monitores" })
hl.bind(mainMod .. " + SHIFT + X", hl.dsp.exec_cmd("wlogout"), { description = "Abrir menu de saída" })
hl.bind(mainMod .. " + D", hl.dsp.exec_cmd("fuzzel"), { description = "Abrir lançador Fuzzel" })
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd("code"), { description = "Abrir Visual Studio Code" })

-- 4. Captura e gravação
hl.bind(mainMod .. " + P", hl.dsp.exec_cmd(hyprbar .. " msg screenshot-region"), { description = "Capturar uma região da tela" })
hl.bind(mainMod .. " + SHIFT + P", hl.dsp.exec_cmd(hyprbar .. " msg screenshot-fullscreen"), { description = "Capturar o monitor em foco" })
hl.bind(mainMod .. " + SHIFT + V", hl.dsp.exec_cmd(hyprbar .. " msg plugin noctalia/screen_recorder:service all start focused"), { description = "Iniciar gravação do monitor em foco" })
hl.bind("ALT + SHIFT + V", hl.dsp.exec_cmd(hyprbar .. " msg plugin noctalia/screen_recorder:service all start region"), { description = "Iniciar gravação de região selecionada" })
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.exec_cmd(hyprbar .. " msg plugin noctalia/screen_recorder:service all stop"), { description = "Parar gravação da tela" })
hl.bind(mainMod .. " + F10", hl.dsp.exec_cmd(hyprbar .. " msg panel-toggle kenn/keybind-cheatsheet:cheatsheet"), { description = "Abrir guia visual de atalhos" })
hl.bind(mainMod .. " + O", hl.dsp.exec_cmd(hyprbar .. " msg window-switcher"), { description = "Abrir alternador de janelas" })
hl.bind("SUPER + ALT + L", hl.dsp.exec_cmd("swaylock"), { description = "Bloquear a tela" })

-- 4b. Captura e gravação (Flameshot)
hl.bind("Print", hl.dsp.exec_cmd("flameshot"), { description = "Abrir Flameshot" })
hl.bind("CTRL + Print", hl.dsp.exec_cmd("flameshot screen"), { description = "Capturar a tela com Flameshot" })
hl.bind("ALT + Print", hl.dsp.exec_cmd("flameshot gui"), { description = "Selecionar região no Flameshot" })

-- 5. Redimensionamento de janelas
hl.bind("SUPER + R", hl.dsp.submap("resize"), { description = "Entrar no modo de redimensionamento" })
hl.define_submap("resize", function()
    hl.bind("L", hl.dsp.window.resize({ x = 40, y = 0, relative = true }), { repeating = true, description = "Aumentar largura da janela" })
    hl.bind("H", hl.dsp.window.resize({ x = -40, y = 0, relative = true }), { repeating = true, description = "Diminuir largura da janela" })
    hl.bind("K", hl.dsp.window.resize({ x = 0, y = -40, relative = true }), { repeating = true, description = "Diminuir altura da janela" })
    hl.bind("J", hl.dsp.window.resize({ x = 0, y = 40, relative = true }), { repeating = true, description = "Aumentar altura da janela" })
    hl.bind("escape", hl.dsp.submap("reset"), { description = "Sair do modo de redimensionamento" })
    hl.bind("Return", hl.dsp.submap("reset"), { description = "Sair do modo de redimensionamento" })
end)

-- 6. Foco e movimentação de janelas
-- HJKL e setas são equivalentes; um único loop define os 16 binds sem repetir código.
local nav_keys = {
    { key = "H", dir = "left", label = "esquerda" },
    { key = "L", dir = "right", label = "direita" },
    { key = "K", dir = "up", label = "acima" },
    { key = "J", dir = "down", label = "abaixo" },
    { key = "left", dir = "left", label = "esquerda" },
    { key = "right", dir = "right", label = "direita" },
    { key = "up", dir = "up", label = "acima" },
    { key = "down", dir = "down", label = "abaixo" },
}

for _, nav in ipairs(nav_keys) do
    hl.bind(mainMod .. " + " .. nav.key, hl.dsp.focus({ direction = nav.dir }), { description = "Focar janela: " .. nav.label })
    hl.bind(mainMod .. " + SHIFT + " .. nav.key, hl.dsp.window.move({ direction = nav.dir }), { description = "Mover janela: " .. nav.label })
end

-- 7. Espaços de trabalho persistentes (cinco no total)
-- Mantém os espaços 1 e 2 nos monitores onde já estão; distribui 3–5.
hl.workspace_rule({ workspace = "1", monitor = "DP-1", persistent = true })
hl.workspace_rule({ workspace = "2", monitor = "HDMI-A-1", persistent = true })
hl.workspace_rule({ workspace = "3", monitor = "DP-1", persistent = true })
hl.workspace_rule({ workspace = "4", monitor = "HDMI-A-1", persistent = true })
hl.workspace_rule({ workspace = "5", monitor = "DP-1", persistent = true })

for i = 1, 10 do
    local key = i % 10
    hl.bind(mainMod .. " + " .. key, hl.dsp.focus({ workspace = i }), { description = "Focar espaço de trabalho " .. i })
    hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }), { description = "Mover janela para espaço de trabalho " .. i })
end



-- 7. Espaços de trabalho
hl.bind(mainMod .. " + A", hl.dsp.workspace.toggle_special("magic"), { description = "Alternar espaço especial Magic" })
hl.bind(mainMod .. " + SHIFT + A", hl.dsp.window.move({ workspace = "special:magic" }), { description = "Mover janela para o espaço especial Magic" })

hl.bind("ALT + tab", hl.dsp.focus({ workspace = "m+1" }), { description = "Focar próximo espaço de trabalho" })
hl.bind("ALT + SHIFT + tab", hl.dsp.focus({ workspace = "m-1" }), { description = "Focar espaço de trabalho anterior" })

-- 8. Monitores e controles do mouse
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }), { description = "Avançar espaço de trabalho com a roda" })
hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }), { description = "Voltar espaço de trabalho com a roda" })

hl.bind("CONTROL + ALT + right", hl.dsp.focus({ workspace = "m+1" }), { description = "Focar monitor seguinte" })
hl.bind("CONTROL + ALT + left", hl.dsp.focus({ workspace = "m-1" }), { description = "Focar monitor anterior" })

hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true, description = "Arrastar janela com o mouse" })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true, description = "Redimensionar janela com o mouse" })

-- 9. Zoom do cursor
local function zoomfunction(value)
    local zoomvalue = hl.get_config("cursor:zoom_factor") or 1.0
    if (zoomvalue + value) > 3.0 then
        hl.config({ cursor = { zoom_factor = 3.0 } })
    elseif (zoomvalue + value) < 1.0 then
        hl.config({ cursor = { zoom_factor = 1.0 } })
    else
        hl.config({ cursor = { zoom_factor = zoomvalue + value } })
    end
end

hl.bind("SUPER + Minus", function() zoomfunction(-0.3) end, { repeating = true, description = "Diminuir zoom do cursor" })
hl.bind("SUPER + Equal", function() zoomfunction(0.3) end, { repeating = true, description = "Aumentar zoom do cursor" })

-- Window Rules
-- Waydroid: janela de telefone a meia escala; evita expansão pelo scrolling.
hl.window_rule({
    name = "waydroid-phone-window",
    match = { class = "^Waydroid$" },
    float = true,
    center = true,
    size = "540 960",
    suppress_event = "fullscreen maximize",
})

-- Navegadores (Chrome XWayland/Brave): não sincronizar fullscreen do compositor
-- com o cliente. Evita que Super+F (maximize, modo 1) "caia" quando o site pede
-- fullscreen (ex.: tecla F no YouTube), pois o pedido do cliente passaria a
-- conflitar com o estado maximizado já ativo.
hl.window_rule({
    name = "browser-fullscreen-no-sync",
    match = { class = "^(Google-chrome|google-chrome|Brave-browser|brave-browser)$" },
    sync_fullscreen = false,
})

hl.window_rule({
    name = "nautilus-floating",

    match = {
        class = "org.gnome.Nautilus",
    },

    float = true,
    center = true,
    size = "1200 700",
})

hl.window_rule({
    name = "mpv-floating",

    match = {
        class = "^(mpv|io%.mpv%.Mpv)$",
    },

    float = true,
    center = true,
    size = "1000 600",
})


hl.window_rule({
    name = "gnome-calculator-floating",

    match = {
        class = "org.gnome.Calculator",
    },

    float = true,
    center = true,
    size = "420 620",
})

hl.window_rule({
    name = "kitty-floating",

    match = {
        class = "^kitty$",
    },

    float = true,
    center = true,
    size = "1100 600",
})

-- For Hyprbar color templates
require("hyprbar").apply_theme()

-- Refresh after Hyprland has applied the new binds; no polling or service needed.
hl.on("config.reloaded", function()
    hl.exec_cmd("sleep 1; " .. hyprbar .. " msg plugin kenn/keybind-cheatsheet:data all refresh")
end)

-- hyprbar-mc appearance preset (remove this line to disable).
require("hyprbar-mc").apply()

-- hyprbar-settings:begin
-- valores: {"animations:workspace_wraparound": true, "decoration:active_opacity": 1.0, "decoration:blur:enabled": false, "decoration:inactive_opacity": 1.0, "general:border_size": 1, "general:gaps_workspaces": 0}
hl.config({
    ["animations.workspace_wraparound"] = true,
    ["decoration.active_opacity"] = 1.0,
    ["decoration.blur.enabled"] = false,
    ["decoration.inactive_opacity"] = 1.0,
    ["general.border_size"] = 1,
    ["general.gaps_workspaces"] = 0,
})
-- hyprbar-settings:end
