local wezterm = require('wezterm')
local config = wezterm.config_builder()

-- Module setup runs first; per-field assignments later in this file override
-- module settings if a field is ever set in both places. links.lua owns
-- hyperlink_rules; mouse.lua owns mouse_bindings and mouse-related options.
require('links').setup(config)
require('mouse').setup(config)

local act = wezterm.action
local act_callback = wezterm.action_callback
local mux = wezterm.mux
local equalize_tab = require('balance-panes').equalize_tab
local pane_move = require('pane-move')

wezterm.on('gui-startup', function(cmd)
  local _, _, window = mux.spawn_window(cmd or {})
  window:gui_window():maximize()
end)

config.leader = { key = 'Space', mods = 'CTRL', timeout_milliseconds = 1000 }
config.window_decorations = 'MACOS_USE_BACKGROUND_COLOR_AS_TITLEBAR_COLOR|TITLE|RESIZE'
config.adjust_window_size_when_changing_font_size = false
config.audible_bell = 'Disabled'
config.check_for_updates = false
config.color_scheme = 'Windows High Contrast (base16)' -- 'Windows NT (base16)'
config.enable_csi_u_key_encoding = true
config.enable_scroll_bar = true
config.enable_tab_bar = true
config.exit_behavior = 'Close'
config.harfbuzz_features = { 'calt=0', 'clig=0', 'liga=0' }
config.font = wezterm.font('Server Mono')
-- config.font = wezterm.font('BlexMono Nerd Font Mono')
config.font_size = 22
config.force_reverse_video_cursor = true
config.hide_tab_bar_if_only_one_tab = true
config.max_fps = 120
config.native_macos_fullscreen_mode = true
config.pane_focus_follows_mouse = true
config.quit_when_all_windows_are_closed = false
config.scrollback_lines = 100000
config.unicode_version = 14
config.use_dead_keys = false
config.use_fancy_tab_bar = true
config.use_resize_increments = true
config.keys = {
  { action = act.CloseCurrentPane({ confirm = true }), key = 'w', mods = 'SUPER' },
  { action = act.ShowLauncher, key = 'l', mods = 'LEADER' },
  {
    action = act.SplitPane({ direction = 'Down', size = { Percent = 50 } }),
    key = 'Enter',
    mods = 'SUPER|SHIFT',
  },
  { action = act.SplitPane({ direction = 'Right', size = { Percent = 50 } }), key = 'Enter', mods = 'SUPER' },
  { action = act.ToggleFullScreen, key = 'f', mods = 'ALT|CTRL' },
  { action = pane_move.break_out, key = 't', mods = 'SUPER|SHIFT' },
  { action = pane_move.bring, key = 'b', mods = 'SUPER|SHIFT' },
  { action = pane_move.send, key = 's', mods = 'SUPER|SHIFT' },
  {
    action = act_callback(function(window) equalize_tab(window) end),
    key = '=',
    mods = 'LEADER',
  },
  {
    action = act_callback(function(window, pane)
      window:perform_action(act.CloseCurrentPane({ confirm = false }), pane)
      equalize_tab(window)
    end),
    key = 'q',
    mods = 'LEADER',
  },
}
config.window_close_confirmation = 'NeverPrompt'
config.window_padding = { bottom = '0.1cell', left = '0.1cell', right = '0.1cell', top = '0.1cell' }
config.window_frame = {
  border_bottom_color = 'red',
  border_bottom_height = '0.1cell',
  border_left_color = 'red',
  border_left_width = '0.1cell',
  border_right_color = 'red',
  border_right_width = '0.1cell',
  border_top_color = 'red',
  border_top_height = '0.1cell',
}

return config
