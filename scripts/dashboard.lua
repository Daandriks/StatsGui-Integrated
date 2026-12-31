--- The window with the visible groups. It is only rebuilt if its structure changes, otherwise only changed values are
--- updated.
local dashboard = {}

local mod_gui = require("__core__.lualib.mod-gui")

local constants = require("constants")
local groups = require("groups")

local electric_network = require("scripts.electric-network")
local external_sensors = require("scripts.external-sensors")
local stats = require("scripts.stats")

local normal_color = { 1, 1, 1 }
local alert_color = { 1, 0.35, 0.3 }

--- @class DashboardRow
--- @field key string Changes if the row has to be rebuilt
--- @field name LocalisedString?
--- @field value LocalisedString
--- @field tooltip LocalisedString
--- @field icon SpritePath?
--- @field alert boolean?
--- @field width uint
--- @field own_width boolean? Whether the value uses less than `width` if it is shorter

--- @class DashboardPanel
--- @field name string
--- @field continued boolean? Whether this is a next line of the same group
--- @field rows DashboardRow[]

-- CONTENTS

--- @return DashboardRow[] rows
--- @return string? network_key
local function get_stat_rows(player, player_table, group, cache)
  local settings = player_table.settings
  local rows = {}

  local enabled_stats = {}
  for _, stat in pairs(group.stats) do
    if settings["show_" .. stat.name] then
      enabled_stats[#enabled_stats + 1] = stat
    end
  end
  if #enabled_stats == 0 then
    return rows
  end

  local source = player
  local network_tooltip, network_key
  if group.electric_network then
    local sub_network, selection, automatic = electric_network.get(player, player_table)
    local _
    _, network_tooltip, network_key = electric_network.describe(player, sub_network, selection, automatic)
    if not sub_network then
      rows[1] = {
        key = "no-network",
        value = { automatic and "statsgui.no-network" or "statsgui.network-lost" },
        tooltip = network_tooltip,
        -- A missing selected network is a problem, a surface without electricity is not
        icon = automatic and "virtual-signal/signal-lightning" or "utility/electricity_icon_unplugged",
        width = 140,
      }
      return rows, network_key
    end
    source = electric_network.read(sub_network, cache)
  end

  for _, stat in pairs(enabled_stats) do
    local value, alert = stats[stat.name](source)
    if value then
      local tooltip = { stat.label }
      if network_tooltip then
        tooltip = { "", tooltip, "\n", { stat.label .. "-tooltip" }, "\n\n", network_tooltip }
      end
      rows[#rows + 1] = {
        key = stat.name .. (alert and "!" or ""),
        name = { stat.label },
        value = value,
        tooltip = tooltip,
        icon = alert and stat.alert_icon or stat.icon,
        alert = alert,
        width = stat.width,
      }
    end
  end
  return rows, network_key
end

local function add_external_rows(player, rows)
  for i, sensor in pairs(external_sensors) do
    local caption = sensor(player)
    if caption then
      local name, value = stats.split_caption(caption)
      rows[#rows + 1] = {
        key = "external-" .. i,
        name = name,
        value = value,
        tooltip = name or caption,
        width = constants.external_width,
        own_width = true,
      }
    end
  end
end

--- @return DashboardPanel[] panels
--- @return string network_key
local function get_panels(player, player_table, cache)
  local settings = player_table.settings
  local panels, network_key = {}, ""
  if not settings.show_dashboard or player.controller_type == defines.controllers.cutscene then
    return panels, network_key
  end
  for _, group in pairs(groups) do
    if settings.groups[group.name] then
      local rows, key = get_stat_rows(player, player_table, group, cache)
      network_key = key or network_key
      if group.external then
        add_external_rows(player, rows)
      end
      if #rows > 0 then
        panels[#panels + 1] = { name = group.name, rows = rows }
      end
    end
  end
  return panels, network_key
end

-- LAYOUT

local function add_icon(parent, icon, size)
  if icon and helpers.is_valid_sprite_path(icon) then
    local sprite = parent.add({ type = "sprite", sprite = icon, resize_to_sprite = false })
    sprite.style.size = size
    sprite.style.stretch_image_to_widget_size = true
    return true
  end
  return false
end

--- @return LuaGuiElement
local function add_handle(parent, window)
  local handle = parent.add({ type = "empty-widget", style = "draggable_space", tooltip = { "statsgui.move" } })
  handle.style.margin = 0
  handle.drag_target = window
  return handle
end

--- @param panel DashboardPanel
--- @return uint width
local function get_horizontal_width(panel, headers)
  local width = 18
  if headers and not panel.continued then
    width = width + constants.header_width + 8
  end
  for _, row in pairs(panel.rows) do
    width = width + row.width + (row.icon and 46 or 18)
  end
  return width
end

--- Splits groups that are too wide into multiple lines.
--- @param panels DashboardPanel[]
--- @return DashboardPanel[]
local function split_panels(panels, headers, available_width)
  local lines = {}
  for _, panel in pairs(panels) do
    local line = { name = panel.name, rows = {} }
    lines[#lines + 1] = line
    for _, row in pairs(panel.rows) do
      line.rows[#line.rows + 1] = row
      if #line.rows > 1 and get_horizontal_width(line, headers) > available_width then
        line.rows[#line.rows] = nil
        line = { name = panel.name, rows = { row }, continued = true }
        lines[#lines + 1] = line
      end
    end
  end
  return lines
end

--- @param panel DashboardPanel
--- @param window LuaGuiElement? Adds a handle to move this window
local function add_horizontal_panel(parent, panel, window, headers, labels)
  local outer = parent.add({ type = "frame", style = "slot_window_frame" })
  if window then
    local handle = add_handle(outer, window)
    handle.style.width = constants.handle_size
    handle.style.height = constants.cell_height
  end
  -- Same styles as the mod-gui button bar
  local inner = outer.add({ type = "frame", style = "mod_gui_inside_deep_frame" })
  if headers and not panel.continued then
    local cell = inner.add({ type = "frame", style = "shallow_frame" })
    cell.style.height = constants.cell_height
    local label = cell.add({ type = "label", style = "caption_label", caption = { "statsgui.group-" .. panel.name } })
    label.style.width = constants.header_width - 8
    label.style.horizontal_align = "center"
  end
  for _, row in pairs(panel.rows) do
    local cell = inner.add({ type = "frame", style = "shallow_frame", tooltip = row.tooltip })
    cell.style.height = constants.cell_height
    add_icon(cell, row.icon, 24)
    local label = cell.add({ type = "label", style = "semibold_label", tooltip = row.tooltip })
    if row.own_width then
      label.style.maximal_width = row.width
    else
      label.style.width = row.width
    end
    labels[#labels + 1] = label
  end
end

--- @param panel DashboardPanel
--- @param window LuaGuiElement? Adds a handle to move this window
--- @return uint height
local function add_vertical_panel(parent, panel, window, headers, labels)
  local height = 24 + 32 * #panel.rows
  local outer = parent.add({ type = "frame", style = "non_draggable_frame", direction = "vertical" })
  if window then
    local handle = add_handle(outer, window)
    handle.style.width = constants.vertical_width
    handle.style.height = constants.handle_size
    handle.style.bottom_margin = 4
    height = height + constants.handle_size + 8
  end
  local inner = outer.add({ type = "frame", style = "inside_shallow_frame", direction = "vertical" })
  inner.style.width = constants.vertical_width
  inner.style.horizontally_stretchable = false
  if headers then
    local header = inner.add({ type = "frame", style = "subheader_frame" })
    header.style.width = constants.vertical_width
    header.style.horizontally_stretchable = false
    header.add({
      type = "label",
      style = "subheader_caption_label",
      caption = { "statsgui.group-" .. panel.name },
    })
    height = height + 36
  end

  local rows_table = inner.add({ type = "table", style = "bordered_table", column_count = 3 })
  rows_table.style.column_alignments[3] = "right"
  for _, row in pairs(panel.rows) do
    if not add_icon(rows_table, row.icon, 20) then
      rows_table.add({ type = "empty-widget" })
    end
    local name = rows_table.add({
      type = "label",
      style = "caption_label",
      caption = row.name or "",
      tooltip = row.tooltip,
    })
    name.style.width = row.name and constants.vertical_name_width or 0
    local value = rows_table.add({ type = "label", style = "semibold_label", tooltip = row.tooltip })
    value.style.width = constants.vertical_value_width + (row.name and 0 or constants.vertical_name_width)
    value.style.horizontal_align = "right"
    labels[#labels + 1] = value
  end
  return height
end

--- @param panels DashboardPanel[]
--- @param available_width double
--- @param align "left"|"right" Of groups below each other
--- @return LuaGuiElement[] labels
--- @return uint width Unscaled
--- @return uint height Unscaled
local function add_panels(window, panels, settings, available_width, align)
  local labels = {}
  local headers = settings.show_group_headers and #panels > 1
  local handle_window = not settings.lock_position and window or nil

  if settings.layout == "vertical" then
    local flow = window.add({ type = "flow", direction = "vertical" })
    flow.style.vertical_spacing = 0
    local height = 0
    for i, panel in pairs(panels) do
      height = height + add_vertical_panel(flow, panel, i == 1 and handle_window or nil, headers, labels)
    end
    return labels, constants.vertical_width + 24, height
  end

  local handle_width = handle_window and constants.handle_size + 8 or 0
  local lines = split_panels(panels, headers, available_width - handle_width)
  local total_width, largest_width = 0, 0
  for i, line in pairs(lines) do
    local width = get_horizontal_width(line, headers) + (i == 1 and handle_width or 0)
    total_width = total_width + width
    largest_width = math.max(largest_width, width)
  end
  -- Put the groups below each other if they do not fit next to each other
  local stacked = total_width > available_width
  local flow = window.add({ type = "flow", direction = stacked and "vertical" or "horizontal" })
  if stacked then
    flow.style.vertical_spacing = 0
    flow.style.horizontal_align = align
  else
    flow.style.horizontal_spacing = 0
  end
  for i, line in pairs(lines) do
    add_horizontal_panel(flow, line, i == 1 and handle_window or nil, headers, labels)
  end
  local panel_height = constants.cell_height + 17
  return labels, stacked and largest_width or total_width, stacked and panel_height * #lines or panel_height
end

-- POSITION

--- @param player LuaPlayer
--- @return double width Unscaled
--- @return double height Unscaled
--- @return double scale
local function get_screen_size(player)
  local scale = player.display_scale
  local resolution = player.display_resolution
  return resolution.width / scale, resolution.height / scale, scale
end

--- Whether the dashboard is at its default position, at the top right.
local function is_at_top_right(player_table)
  return not player_table.placement and player_table.settings.position == "right"
end

--- Whether the window is a flow that spans the screen up to the side panel. The empty part of a flow does not block the
--- mouse, and the position does not depend on the calculated width. A flow cannot be dragged.
local function is_docked(player_table)
  return is_at_top_right(player_table) and player_table.settings.lock_position
end

--- @return { x: double, y: double, right: boolean?, bottom: boolean? } placement Unscaled distance to the screen edges
local function get_default_placement(player, settings)
  if settings.position == "left" then
    return { x = 0, y = constants.default_left_top }
  end
  if player.controller_type == defines.controllers.remote then
    return {
      right = true,
      x = constants.side_panel_width + constants.remote_view_border,
      y = constants.remote_view_top,
    }
  end
  local lines = (settings.adjust_for_ups and 1 or 0) + (settings.adjust_for_clock and 1 or 0)
  local top = lines > 0 and constants.indicator_margin + lines * constants.indicator_line_height or 0
  return { right = true, x = constants.side_panel_width, y = top }
end

--- The width up to the side panel, and next to the mod button bar at the top right. The player decides what a moved
--- dashboard can cover.
local function get_available_width(player, player_table)
  local width = get_screen_size(player)
  if player_table.placement then
    return width
  end
  if player_table.settings.position == "left" then
    return width - constants.side_panel_width
  end
  local left = player.controller_type == defines.controllers.remote and constants.remote_view_left or 0
  local buttons = #mod_gui.get_button_flow(player).children
  local right = get_default_placement(player, player_table.settings).x
  return width - left - 16 - constants.button_width * buttons - right
end

local function clamp(value, max)
  return math.max(0, math.min(value, max))
end

local function update_location(player, player_table)
  local window = player_table.window
  local width, height, scale = get_screen_size(player)
  local placement = player_table.placement or get_default_placement(player, player_table.settings)

  if is_docked(player_table) then
    window.style.width = math.max(0, math.floor(width) - placement.x)
    window.location = { x = 0, y = math.floor(placement.y * scale) }
    return
  end

  -- There is no event for the end of a drag, so wait until the window has not been moved for a while
  if player_table.moved_tick and game.tick - player_table.moved_tick <= 30 then
    return
  end
  player_table.moved_tick = nil

  -- Never outside of the screen
  local max_x, max_y = width - player_table.width, height - player_table.height
  local x = clamp(placement.right and max_x - placement.x or placement.x, max_x)
  local y = clamp(placement.bottom and max_y - placement.y or placement.y, max_y)
  local location = { x = math.floor(x * scale), y = math.floor(y * scale) }
  local current = window.location
  if not current or current.x ~= location.x or current.y ~= location.y then
    player_table.location = location
    window.location = location
  end
end

--- Remembers the position after the player moved the window, as the distance to the nearest edges of the screen.
--- @param player LuaPlayer
function dashboard.on_moved(player, player_table)
  if is_docked(player_table) then
    return
  end
  local location = player_table.window.location
  local own_location = player_table.location
  if own_location and own_location.x == location.x and own_location.y == location.y then
    return
  end
  local width, height, scale = get_screen_size(player)
  local max_x, max_y = width - player_table.width, height - player_table.height
  local x, y = clamp(location.x / scale, max_x), clamp(location.y / scale, max_y)
  local right, bottom = max_x - x < x, max_y - y < y
  player_table.placement = {
    x = right and max_x - x or x,
    y = bottom and max_y - y or y,
    right = right,
    bottom = bottom,
  }
  player_table.moved_tick = game.tick
end

function dashboard.reset_position(player_table)
  player_table.placement = nil
  player_table.moved_tick = nil
end

-- WINDOW

function dashboard.destroy(player_table)
  if player_table.window and player_table.window.valid then
    player_table.window.destroy()
  end
  player_table.window = nil
  player_table.window_key = nil
  player_table.labels = nil
  player_table.shown_values = nil
end

--- @param panels DashboardPanel[]
--- @return string key Changes if the window has to be rebuilt
local function get_window_key(player_table, panels, network_key, available_width)
  local settings = player_table.settings
  local key = {
    settings.layout,
    tostring(settings.lock_position),
    tostring(settings.show_group_headers),
    tostring(is_docked(player_table)),
    math.floor(available_width),
    network_key,
  }
  for _, panel in pairs(panels) do
    key[#key + 1] = panel.name
    for _, row in pairs(panel.rows) do
      key[#key + 1] = row.key
    end
  end
  return table.concat(key, ",")
end

local function add_window(player, player_table)
  if is_docked(player_table) then
    local window = player.gui.screen.add({ type = "flow", direction = "horizontal" })
    window.style.horizontal_align = "right"
    return window
  end
  -- Only frames can be dragged
  return player.gui.screen.add({ type = "frame", style = "invisible_frame" })
end

--- @param player LuaPlayer
--- @param cache table? Results that are shared between the players during one update
function dashboard.update(player, player_table, cache)
  local panels, network_key = get_panels(player, player_table, cache or {})
  if #panels == 0 then
    dashboard.destroy(player_table)
    return
  end

  local available_width = get_available_width(player, player_table)
  local key = get_window_key(player_table, panels, network_key, available_width)
  if player_table.window_key ~= key or not player_table.window.valid then
    dashboard.destroy(player_table)
    local window = add_window(player, player_table)
    player_table.window = window
    player_table.window_key = key
    player_table.shown_values = {}
    local placement = player_table.placement or get_default_placement(player, player_table.settings)
    local align = placement.right and "right" or "left"
    player_table.labels, player_table.width, player_table.height =
      add_panels(window, panels, player_table.settings, available_width, align)
  end

  local i = 0
  for _, panel in pairs(panels) do
    for _, row in pairs(panel.rows) do
      i = i + 1
      local shown = serpent.line(row.value)
      if player_table.shown_values[i] ~= shown then
        player_table.shown_values[i] = shown
        local label = player_table.labels[i]
        label.caption = row.value
        label.style.font_color = row.alert and alert_color or normal_color
      end
    end
  end

  update_location(player, player_table)
  -- Do not overlap the control hints of the train GUI
  local opened = player.opened_gui_type == defines.gui_type.entity and player.opened
  player_table.window.visible = not (opened and opened.type == "locomotive" and is_at_top_right(player_table))
end

return dashboard
