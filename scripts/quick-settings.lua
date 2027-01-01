--- The button in the mod button bar and its window. Changes the normal mod settings, so both ways of changing them are
--- always in sync.
local quick_settings = {}

local mod_gui = require("__core__.lualib.mod-gui")

local constants = require("constants")
local groups = require("groups")

local electric_network = require("scripts.electric-network")
local logistic_network = require("scripts.logistic-network")
local panel_layout = require("scripts.panel-layout")
local selection_settings = require("scripts.selection-settings")
local tooltips = require("scripts.tooltips")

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
--- @param tooltip LocalisedString?
local function add_setting(parent, player, name, caption, style, enabled, tooltip)
  local setting = "statsgui-" .. name
  return parent.add({
    type = "checkbox",
    style = style,
    state = player.mod_settings[setting].value --[[@as boolean]],
    caption = caption or { "mod-setting-name." .. setting },
    tooltip = tooltip,
    enabled = enabled,
    tags = { statsgui = "setting", setting = setting },
  })
end

local function add_button(parent, name, enabled, group_name)
  local button = parent.add({
    type = "button",
    caption = { "statsgui." .. name },
    tooltip = { "statsgui." .. name .. "-tooltip" },
    enabled = enabled,
    tags = { statsgui = name, group = group_name },
  })
  button.style.horizontally_stretchable = true
  return button
end

--- A scroll pane with the height of its parent, which is the same for every category.
local function add_pane(parent)
  local pane = parent.add({
    type = "scroll-pane",
    name = "pane",
    style = "naked_scroll_pane",
    horizontal_scroll_policy = "never",
  })
  pane.style.vertically_stretchable = true
  pane.style.horizontally_stretchable = true
  return pane
end

--- The header and the pane are kept as long as the category stays the same, so that the pane keeps its scroll position.
local function add_body(details)
  local body = (details.pane or add_pane(details)).add({ type = "flow", direction = "vertical" })
  body.style.horizontally_stretchable = true
  body.style.padding = { 8, 12, 12, 12 }
  body.style.vertical_spacing = 6
  return body
end

local function add_header(details)
  local header = details.header or details.add({ type = "frame", name = "header", style = "subheader_frame" })
  header.style.horizontally_stretchable = true
  return header
end

local function add_line(parent)
  local line = parent.add({ type = "line" })
  line.style.top_margin = 2
  line.style.bottom_margin = 2
end

local function add_dashboard_details(parent, player)
  add_header(parent).add({ type = "label", style = "subheader_caption_label", caption = { "statsgui.dashboard" } })
  local body = add_body(parent)
  add_setting(body, player, "show-dashboard")
  add_setting(body, player, "lock-position")
  add_setting(body, player, "show-group-headers")
  add_setting(
    body,
    player,
    "hide-panels-on-entity-hover",
    { "", { "mod-setting-name.statsgui-hide-panels-on-entity-hover" }, " [img=info]" },
    nil,
    nil,
    { "mod-setting-description.statsgui-hide-panels-on-entity-hover" }
  )
  add_button(body, "reset-all-layouts").style.top_margin = 4
end

--- The groups of which the player can select the network
local networks = {
  electricity = { module = electric_network, locale = "" },
  logistics = { module = logistic_network, locale = "logistic-" },
}

--- @param enabled boolean Whether the group is shown
local function add_network(parent, player, player_table, group, enabled)
  local network, locale = networks[group.name].module, networks[group.name].locale
  local sub_network, automatic = nil, true
  local caption, tooltip = { "statsgui.network", "–" }, nil
  if enabled then
    local selection
    sub_network, selection, automatic = network.get(player, player_table)
    caption, tooltip, player_table.quick_settings_network =
      network.describe(player, sub_network, selection, automatic)
  end
  local label = parent.add({ type = "label", caption = caption, tooltip = tooltip })
  label.style.maximal_width = constants.quick_settings_details_width - 24
  label.style.top_margin = 4
  local checkbox = parent.add({
    type = "checkbox",
    state = automatic,
    caption = { "statsgui.automatic-network" },
    tooltip = { "statsgui.automatic-" .. locale .. "network-tooltip" },
    -- There is nothing to keep without a network
    enabled = enabled and (sub_network ~= nil or not automatic),
    tags = { statsgui = "automatic-network", group = group.name },
  })
  player_table.quick_settings_network_elements = { label = label, checkbox = checkbox }
  add_button(parent, "select-network", enabled, group.name).tooltip =
    { "statsgui.select-" .. locale .. "network-tooltip" }
end

--- @param enabled boolean Whether the group is shown
local function add_position(parent, player_table, group, enabled)
  local flow = parent.add({ type = "flow", style = "player_input_horizontal_flow" })
  flow.add({
    type = "label",
    caption = { "", { "statsgui.default-position" }, " [img=info]" },
    tooltip = { "statsgui.default-position-tooltip" },
  })
  flow.add({ type = "empty-widget" }).style.horizontally_stretchable = true
  local items, selected_index = {}, nil
  for i, position in pairs(constants.positions) do
    items[i] = { "statsgui.position-" .. position }
    if position == player_table.settings.positions[group.name] then
      selected_index = i
    end
  end
  local drop_down = flow.add({
    type = "drop-down",
    items = items,
    selected_index = selected_index,
    enabled = enabled,
    tags = { statsgui = "position", group = group.name },
  })
  drop_down.style.width = constants.quick_settings_drop_down_width
end

local function add_group_details(parent, player, player_table, group)
  local header = add_header(parent)
  local enabled = add_setting(header, player, "show-group-" .. group.name, nil, "subheader_caption_checkbox").state
  local body = add_body(parent)
  add_position(body, player_table, group, enabled)
  body.add({ type = "label", caption = { "statsgui.default-layout" } })
  local flow = body.add({ type = "flow", style = "player_input_horizontal_flow" })
  flow.add({ type = "empty-widget" }).style.horizontally_stretchable = true
  flow.add({
    type = "switch",
    left_label_caption = { "statsgui.layout-horizontal" },
    right_label_caption = { "statsgui.layout-vertical" },
    switch_state = player_table.settings.layouts[group.name] == "horizontal" and "left" or "right",
    enabled = enabled,
    tags = { statsgui = "layout", group = group.name },
  })
  add_line(body)
  local selected = false
  for _, stat in pairs(group.stats) do
    local caption = { "", { stat.label }, " [img=info]" }
    add_setting(body, player, "show-sensor-" .. stat.name, caption, nil, enabled, tooltips.describe(stat))
    selected = selected or player_table.settings["show_" .. stat.name]
  end
  if enabled and not selected then
    body.add({ type = "label", style = "bold_label", caption = { "statsgui.select-statistic" } })
  end
  selection_settings.add(body, player_table, group, enabled)
  if networks[group.name] then
    add_line(body)
    add_network(body, player, player_table, group, enabled)
  end
  add_button(body, "reset-layout", nil, group.name).style.top_margin = 4
end

local function get_group(name)
  for _, group in pairs(groups) do
    if group.name == name then
      return group
    end
  end
end

--- Shows which groups are visible, and which category is selected.
local function update_list(player_table)
  local settings = player_table.settings
  for _, button in pairs(player_table.quick_settings.contents.list.pane.categories.children) do
    local name = button.tags.category
    button.toggled = name == (player_table.quick_settings_category or "dashboard")
    if name ~= "dashboard" then
      local status, tooltip = "utility/status_working", "statsgui.group-visible"
      if not settings.groups[name] then
        status, tooltip = "utility/status_inactive", "statsgui.group-hidden"
      elseif not settings.show_dashboard then
        status, tooltip = "utility/status_inactive", "statsgui.group-hidden-dashboard"
      end
      button.caption = { "", "[img=" .. status .. "]  ", { "statsgui.group-" .. name } }
      button.tooltip = { tooltip }
    end
  end
end

local function add_contents(player, player_table)
  update_list(player_table)
  local details = player_table.quick_settings.contents.details
  local group = get_group(player_table.quick_settings_category)
  local category = group and group.name or "dashboard"
  if details.tags.category == category then
    for _, child in pairs(details.children) do
      child.clear()
    end
  else
    details.clear()
    details.tags = { category = category }
  end
  if group then
    add_group_details(details, player, player_table, group)
  else
    add_dashboard_details(details, player)
  end
end

local function add_list(parent, height)
  local frame = parent.add({ type = "frame", name = "list", style = "inside_deep_frame" })
  frame.style.width = constants.quick_settings_list_width
  frame.style.height = height
  local list = add_pane(frame).add({ type = "flow", name = "categories", direction = "vertical" })
  list.style.vertical_spacing = 0
  local function add(name, caption)
    local button = list.add({
      type = "button",
      style = "list_box_item",
      caption = caption,
      tags = { statsgui = "category", category = name },
    })
    button.style.horizontally_stretchable = true
  end
  add("dashboard", { "statsgui.dashboard" })
  for _, group in pairs(groups) do
    add(group.name)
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

  -- Below the mod button bar, and smaller on a small screen
  local area = panel_layout.get_area(player, player_table)
  local x, y, scale = area.bar.x, area.bar.y + area.bar.height, area.scale
  local width = constants.quick_settings_list_width
    + constants.quick_settings_details_width
    + constants.quick_settings_frame_width
  x = math.max(0, math.min(x, area.screen_width - width))
  local height = math.min(constants.quick_settings_height, area.screen_height - y - constants.quick_settings_frame_height)

  local contents = window.add({ type = "flow", name = "contents" })
  contents.style.horizontal_spacing = 8
  add_list(contents, height)
  local details = contents.add({
    type = "frame",
    name = "details",
    style = "inside_shallow_frame",
    direction = "vertical",
  })
  details.style.width = constants.quick_settings_details_width
  details.style.height = height
  add_contents(player, player_table)

  window.location = { x = math.floor(x * scale), y = math.floor(y * scale) }
  player.opened = window
end

--- Keeps the window in front of the panels.
function quick_settings.raise(player_table)
  if is_open(player_table) then
    player_table.quick_settings.bring_to_front()
  end
end

--- @param category string "dashboard" or the name of a group
function quick_settings.select(player, player_table, category)
  player_table.quick_settings_category = category
  add_contents(player, player_table)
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
  local group = is_open(player_table) and get_group(player_table.quick_settings_category)
  local network = group and player_table.settings.groups[group.name] and networks[group.name]
  if not network then
    return
  end
  local sub_network, selection, automatic = network.module.get(player, player_table)
  local caption, tooltip, key = network.module.describe(player, sub_network, selection, automatic)
  if key == player_table.quick_settings_network then
    return
  end
  local elements = player_table.quick_settings_network_elements
  if not elements or not elements.label.valid or not elements.checkbox.valid then
    add_contents(player, player_table)
    return
  end
  -- Only these elements, because the player can be typing or have a selection window open
  player_table.quick_settings_network = key
  elements.label.caption = caption
  elements.label.tooltip = tooltip
  elements.checkbox.state = automatic
  elements.checkbox.enabled = sub_network ~= nil or not automatic
end

return quick_settings
