--- The button in the mod button bar and its window. Changes the normal mod settings, so both ways of changing them are
--- always in sync.
local quick_settings = {}

local mod_gui = require("__core__.lualib.mod-gui")

local constants = require("constants")
local groups = require("groups")

local electric_network = require("scripts.electric-network")

local section_width = 210
local column_count = 3

--- @param player LuaPlayer
function quick_settings.add_button(player)
  local flow = mod_gui.get_button_flow(player)
  if flow.statsgui_quick_settings then
    return
  end
  flow.add({
    type = "sprite-button",
    name = "statsgui_quick_settings",
    style = mod_gui.button_style,
    sprite = "statsgui-quick-settings",
    tooltip = { "statsgui.quick-settings-tooltip" },
    tags = { statsgui = "toggle" },
  })
end

--- @param name string Name of the setting, without prefix
--- @param caption LocalisedString? The name of the setting by default
local function add_setting(parent, player, name, caption, style, enabled)
  local setting = "statsgui-" .. name
  return parent.add({
    type = "checkbox",
    style = style,
    state = player.mod_settings[setting].value --[[@as boolean]],
    caption = caption or { "mod-setting-name." .. setting },
    enabled = enabled,
    tags = { statsgui = "setting", setting = setting },
  })
end

local function add_button(parent, name, enabled)
  local button = parent.add({
    type = "button",
    caption = { "statsgui." .. name },
    tooltip = { "statsgui." .. name .. "-tooltip" },
    enabled = enabled,
    tags = { statsgui = name },
  })
  button.style.horizontally_stretchable = true
  return button
end

--- @return LuaGuiElement header
--- @return LuaGuiElement body
local function add_section(parent)
  local frame = parent.add({ type = "frame", style = "inside_shallow_frame", direction = "vertical" })
  frame.style.width = section_width
  frame.style.vertically_stretchable = true
  local header = frame.add({ type = "frame", style = "subheader_frame" })
  header.style.horizontally_stretchable = true
  local body = frame.add({ type = "flow", direction = "vertical" })
  body.style.padding = { 8, 12, 12, 12 }
  body.style.vertical_spacing = 6
  return header, body
end

local function add_dashboard_section(parent, player)
  local header, body = add_section(parent)
  header.add({ type = "label", style = "subheader_caption_label", caption = { "statsgui.dashboard" } })
  add_setting(body, player, "show-dashboard")
  add_setting(body, player, "lock-position")
  add_setting(body, player, "show-group-headers").tooltip =
    { "mod-setting-description.statsgui-show-group-headers" }
  local layout = body.add({
    type = "switch",
    left_label_caption = { "string-mod-setting.statsgui-layout-horizontal" },
    right_label_caption = { "string-mod-setting.statsgui-layout-vertical" },
    switch_state = player.mod_settings["statsgui-layout"].value == "horizontal" and "left" or "right",
    tags = { statsgui = "layout" },
  })
  layout.style.top_margin = 4
  add_button(body, "reset-layout").style.top_margin = 4
end

--- @param enabled boolean Whether the group is shown
local function add_network(parent, player, player_table, enabled)
  local sub_network, automatic = nil, true
  local caption, tooltip = { "statsgui.network", "–" }, nil
  if enabled then
    local selection
    sub_network, selection, automatic = electric_network.get(player, player_table)
    caption, tooltip, player_table.quick_settings_network =
      electric_network.describe(player, sub_network, selection, automatic)
  end
  local label = parent.add({ type = "label", caption = caption, tooltip = tooltip })
  label.style.maximal_width = section_width - 24
  label.style.top_margin = 4
  parent.add({
    type = "checkbox",
    state = automatic,
    caption = { "statsgui.automatic-network" },
    tooltip = { "statsgui.automatic-network-tooltip" },
    -- There is nothing to keep without a network
    enabled = enabled and (sub_network ~= nil or not automatic),
    tags = { statsgui = "automatic-network" },
  })
  add_button(parent, "select-network", enabled)
end

local function add_contents(player, player_table)
  local contents = player_table.quick_settings.contents
  contents.clear()
  add_dashboard_section(contents, player)
  for _, group in pairs(groups) do
    local header, body = add_section(contents)
    local enabled = add_setting(header, player, "show-group-" .. group.name, nil, "subheader_caption_checkbox").state
    for _, stat in pairs(group.stats) do
      add_setting(body, player, "show-sensor-" .. stat.name, { stat.label }, nil, enabled)
    end
    if group.electric_network then
      add_network(body, player, player_table, enabled)
    end
  end
end

local function is_open(player_table)
  return player_table.quick_settings and player_table.quick_settings.valid
end

function quick_settings.close(player_table)
  if is_open(player_table) then
    player_table.quick_settings.destroy()
  end
  player_table.quick_settings = nil
end

--- @param player LuaPlayer
function quick_settings.open(player, player_table)
  quick_settings.close(player_table)

  local window = player.gui.screen.add({ type = "frame", name = "statsgui_quick_settings", direction = "vertical" })
  player_table.quick_settings = window

  local title_bar = window.add({ type = "flow", style = "frame_header_flow" })
  title_bar.drag_target = window
  title_bar.add({
    type = "label",
    style = "frame_title",
    caption = { "statsgui.quick-settings" },
    ignored_by_interaction = true,
  })
  local space = title_bar.add({
    type = "empty-widget",
    style = "draggable_space_header",
    ignored_by_interaction = true,
  })
  space.style.height = 24
  space.style.horizontally_stretchable = true
  title_bar.add({
    type = "sprite-button",
    style = "frame_action_button",
    sprite = "utility/close",
    tags = { statsgui = "toggle" },
  })

  local contents = window.add({ type = "table", name = "contents", column_count = column_count })
  contents.style.horizontal_spacing = 8
  contents.style.vertical_spacing = 8
  add_contents(player, player_table)

  -- Below the mod button bar
  local x, y = 0, constants.button_bar_height
  if player.controller_type == defines.controllers.remote then
    x, y = constants.remote_view_left, y + constants.remote_view_top
  end
  local scale = player.display_scale
  window.location = { x = math.floor(x * scale), y = math.floor(y * scale) }
  player.opened = window
end

function quick_settings.toggle(player, player_table)
  if is_open(player_table) then
    quick_settings.close(player_table)
  else
    quick_settings.open(player, player_table)
  end
end

--- Shows the current settings after they were changed.
function quick_settings.refresh(player, player_table)
  if is_open(player_table) then
    add_contents(player, player_table)
  end
end

--- Shows the current network after it changed, for example because the player went to another surface.
function quick_settings.update_network(player, player_table)
  if not is_open(player_table) or not player_table.settings.electric_network then
    return
  end
  local _, _, key = electric_network.describe(player, electric_network.get(player, player_table))
  if key ~= player_table.quick_settings_network then
    add_contents(player, player_table)
  end
end

return quick_settings
