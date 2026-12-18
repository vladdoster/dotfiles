local wezterm = require('wezterm')
local act = wezterm.action
local mux = wezterm.mux

local M = {}

-- The Lua API cannot move a pane into another tab, so bring and send shell
-- out to `wezterm cli split-pane --move-pane-id`, which splits --pane-id and
-- moves an existing pane into the new split.
local wezterm_bin = wezterm.executable_dir .. '/wezterm'

-- Pane cwd for picker labels: nil when unknown, $HOME abbreviated to ~.
local function pane_cwd(p)
  local url = p:get_current_working_dir() -- Url object or nil on this build
  local path = url and url.file_path
  if not path then return nil end
  if #path > 1 then path = path:gsub('/+$', '') end
  local home = wezterm.home_dir
  if path == home then return '~' end
  if path:sub(1, #home + 1) == home .. '/' then return '~' .. path:sub(#home + 1) end
  return path
end

-- "<ids>  <title>  <cwd>" with empty parts omitted; kept compact because
-- these labels feed the fuzzy matcher.
local function choice_label(ids, title, cwd)
  local parts = { ids }
  if title and title ~= '' then table.insert(parts, title) end
  if cwd then table.insert(parts, cwd) end
  return table.concat(parts, '  ')
end

-- Choices from every tab in every window except the current tab.
-- tab_choices(tab, prefix) returns the choices for one tab.
local function other_tab_choices(current_tab_id, tab_choices)
  local choices = {}
  for _, mux_window in ipairs(mux.all_windows()) do
    local prefix = string.format('w%d', mux_window:window_id())
    local workspace = mux_window:get_workspace()
    if workspace ~= 'default' then prefix = string.format('[%s] %s', workspace, prefix) end
    for _, tab in ipairs(mux_window:tabs()) do
      if tab:tab_id() ~= current_tab_id then
        for _, choice in ipairs(tab_choices(tab, prefix)) do
          table.insert(choices, choice)
        end
      end
    end
  end
  return choices
end

local function pick(window, pane, title, choices, on_pick)
  window:perform_action(
    act.InputSelector({
      title = title,
      choices = choices,
      fuzzy = true,
      fuzzy_description = title .. ': ',
      action = wezterm.action_callback(function(inner_window, inner_pane, id)
        if id then on_pick(inner_window, inner_pane, id) end
      end),
    }),
    pane
  )
end

local function move_into_split(window, target_id, moved_id)
  local ok, _, stderr = wezterm.run_child_process({
    wezterm_bin,
    'cli',
    '--no-auto-start',
    'split-pane',
    '--right',
    '--pane-id',
    target_id,
    '--move-pane-id',
    moved_id,
  })
  if not ok then
    window:toast_notification('wezterm', 'Failed to move pane: ' .. stderr, nil, 4000)
    return
  end
  local moved = mux.get_pane(tonumber(moved_id))
  if moved then
    moved:activate()
    -- activate() focuses the pane and tab but is not documented to
    -- raise the OS window, so raise it for cross-window moves.
    local gui = moved:window():gui_window()
    if gui then gui:focus() end
  end
end

-- Pick any pane in another tab or window and split it into the current tab.
M.bring = wezterm.action_callback(function(window, pane)
  local choices = other_tab_choices(window:active_tab():tab_id(), function(tab, prefix)
    local out = {}
    for _, other in ipairs(tab:panes()) do
      table.insert(out, {
        id = tostring(other:pane_id()),
        label = choice_label(string.format('%s t%d p%d', prefix, tab:tab_id(), other:pane_id()), other:get_title(), pane_cwd(other)),
      })
    end
    return out
  end)
  if #choices == 0 then
    window:toast_notification('wezterm', 'No other tab to bring a pane from', nil, 4000)
    return
  end
  pick(window, pane, 'Bring pane here', choices, function(inner_window, inner_pane, id)
    move_into_split(inner_window, tostring(inner_pane:pane_id()), id)
  end)
end)

-- Move the current pane into a split in another tab, or into a new tab when
-- no other tab exists.
M.send = wezterm.action_callback(function(window, pane)
  local choices = other_tab_choices(window:active_tab():tab_id(), function(tab, prefix)
    local target = tab:active_pane()
    local label = tab:get_title()
    if label == nil or label == '' then label = target:get_title() end
    return {
      {
        id = tostring(target:pane_id()),
        label = choice_label(string.format('%s t%d', prefix, tab:tab_id()), label, pane_cwd(target)),
      },
    }
  end)
  if #choices == 0 then
    pane:move_to_new_tab():activate()
    return
  end
  pick(window, pane, 'Send pane to tab', choices, function(inner_window, inner_pane, id)
    move_into_split(inner_window, id, tostring(inner_pane:pane_id()))
  end)
end)

M.break_out = wezterm.action_callback(function(_, pane)
  pane:move_to_new_tab():activate()
end)

return M
