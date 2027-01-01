--- The panels with the stats, one window for each visible group. A panel is only rebuilt if its own structure changes,
--- otherwise only changed values are updated.
local dashboard = {}

local constants = require("constants")
local groups = require("groups")

local electric_network = require("scripts.electric-network")
local external_sensors = require("scripts.external-sensors")
local panel_layout = require("scripts.panel-layout")
local stats = require("scripts.stats")

local normal_color = { 1, 1, 1 }
local alert_color = { 1, 0.35, 0.3 }
local no_value = "–"

--- @class DashboardRow
--- @field key string Changes if the row has to be rebuilt
--- @field name LocalisedString?
--- @field value LocalisedString
--- @field tooltip LocalisedString
--- @field icon SpritePath?
--- @field alert boolean?
--- @field width uint
--- @field own_width boolean? Whether the value uses less than `width` if it is shorter

--- @class DashboardPanel Stored per player and per group, also while the group is hidden
--- @field placement PanelPlacement? Only if the player moved the panel
--- @field slots table<string, PanelSlot> The place of a panel that was not moved
--- @field reset table<string, boolean>? The slots that are assigned again without moving the other panels
--- @field enabled boolean? Whether the settings show this group, also if there is nothing to show
--- @field position string? The default position
--- @field layout "horizontal"|"vertical"?
--- @field structure string? The settings that decide the size, which does not change because of a value
--- @field external_rows uint? The highest number of stats of other mods with this structure
--- @field size PanelSize? Size with every selected stat
--- @field covers_info boolean? Whether the panel covers the information about entities
--- @field window LuaGuiElement?
--- @field key string? Changes if the window has to be rebuilt
--- @field labels LuaGuiElement[]?
--- @field shown_values string[]?
--- @field frame table? Size and alignment of the window
--- @field location GuiLocation? Last location that was set by the mod
--- @field shown_size PanelSize? Size of the window without a handle outside of the panel
--- @field moved_tick uint?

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
  local has_source, network_lost = true, false
  if group.electric_network then
    local sub_network, selection, automatic = electric_network.get(player, player_table)
    local _
    _, network_tooltip, network_key = electric_network.describe(player, sub_network, selection, automatic)
    if sub_network then
      source = electric_network.read(sub_network, cache)
    else
      -- A missing selected network is a problem, a surface without electricity is not
      has_source, network_lost = false, not automatic
      local status = automatic and "statsgui.no-network" or "statsgui.network-lost"
      network_tooltip = { "", { status }, "\n", network_tooltip }
    end
  end

  for _, stat in pairs(enabled_stats) do
    local value, alert
    if has_source then
      value, alert = stats[stat.name](source)
    end
    alert = alert or network_lost
    local tooltip = { stat.label }
    if network_tooltip then
      tooltip = { "", tooltip, "\n", { stat.label .. "-tooltip" }, "\n\n", network_tooltip }
    end
    rows[#rows + 1] = {
      key = stat.name .. (alert and "!" or ""),
      name = { stat.label },
      -- A selected stat keeps its place without a value, which is not the same as 0
      value = value or no_value,
      tooltip = tooltip,
      icon = alert and stat.alert_icon or stat.icon,
      alert = alert,
      width = stat.width,
    }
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

--- @return DashboardRow[] rows
--- @return string? network_key
function dashboard.get_rows(player, player_table, group, cache)
  if not player_table.settings.groups[group.name] then
    return {}
  end
  local rows, network_key = get_stat_rows(player, player_table, group, cache)
  if group.external then
    add_external_rows(player, rows)
  end
  return rows, network_key
end

--- Whether the settings show a group. This does not depend on the values.
function dashboard.is_enabled(settings, group)
  if not settings.groups[group.name] then
    return false
  end
  for _, stat in pairs(group.stats) do
    if settings["show_" .. stat.name] then
      return true
    end
  end
  return group.external == true and #external_sensors > 0
end

--- The rows that decide how much space a panel needs.
--- @param external_rows uint Number of stats of other mods
function dashboard.get_reserved_rows(settings, group, external_rows)
  local reserved = {}
  for _, stat in pairs(group.stats) do
    if settings["show_" .. stat.name] then
      reserved[#reserved + 1] = stat
    end
  end
  for _ = 1, external_rows do
    reserved[#reserved + 1] = { width = constants.external_width }
  end
  return reserved
end

--- @param rows DashboardRow[]
--- @return uint
function dashboard.count_external_rows(rows)
  local count = 0
  for _, row in pairs(rows) do
    count = count + (row.own_width and 1 or 0)
  end
  return count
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

--- @class PanelBuild
--- @field window LuaGuiElement
--- @field name string
--- @field header_width uint? Only if the headers are shown
--- @field unlocked boolean
--- @field right boolean
--- @field bottom boolean
--- @field labels LuaGuiElement[]

--- @param build PanelBuild
local function add_horizontal_line(parent, rows, build, first)
  local outer = parent.add({ type = "frame", style = "slot_window_frame" })
  local function add_outer_handle()
    local handle = add_handle(outer, build.window)
    handle.style.width = constants.handle_size
    handle.style.height = constants.cell_height
  end
  -- Without a header, the handle is at the side where the panel can grow without moving the values
  local outer_handle = first and build.unlocked and not build.header_width
  if outer_handle and build.right then
    add_outer_handle()
  end

  -- Same styles as the mod-gui button bar
  local inner = outer.add({ type = "frame", style = "mod_gui_inside_deep_frame" })
  if first and build.header_width then
    local cell = inner.add({ type = "frame", style = "shallow_frame" })
    cell.style.height = constants.cell_height
    local label_width = build.header_width - 8
    if build.unlocked then
      -- Inside the header, so that the panel keeps its size
      local handle = add_handle(cell, build.window)
      handle.style.width = constants.handle_size
      handle.style.height = 24
      label_width = label_width - constants.handle_size - 4
    end
    local label = cell.add({ type = "label", style = "caption_label", caption = { "statsgui.group-" .. build.name } })
    -- A name that is longer than expected makes the panel wider instead of being cut off
    label.style.minimal_width = label_width
    label.style.horizontal_align = "center"
  end
  for _, row in pairs(rows) do
    local cell = inner.add({ type = "frame", style = "shallow_frame", tooltip = row.tooltip })
    cell.style.height = constants.cell_height
    add_icon(cell, row.icon, 24)
    local label = cell.add({ type = "label", style = "semibold_label", tooltip = row.tooltip })
    if row.own_width then
      label.style.maximal_width = row.width
    else
      label.style.width = row.width
    end
    build.labels[#build.labels + 1] = label
  end
  if outer_handle and not build.right then
    add_outer_handle()
  end
end

--- @param build PanelBuild
local function add_vertical_panel(parent, rows, build)
  local outer = parent.add({ type = "frame", style = "non_draggable_frame", direction = "vertical" })
  local function add_outer_handle(margin)
    local handle = add_handle(outer, build.window)
    handle.style.width = constants.vertical_width
    handle.style.height = constants.handle_size
    handle.style[margin] = 4
  end
  local outer_handle = build.unlocked and not build.header_width
  if outer_handle and build.bottom then
    add_outer_handle("bottom_margin")
  end

  local inner = outer.add({ type = "frame", style = "inside_shallow_frame", direction = "vertical" })
  inner.style.width = constants.vertical_width
  inner.style.horizontally_stretchable = false
  if build.header_width then
    local header = inner.add({ type = "frame", style = "subheader_frame" })
    header.style.width = constants.vertical_width
    header.style.horizontally_stretchable = false
    header.add({
      type = "label",
      style = "subheader_caption_label",
      caption = { "statsgui.group-" .. build.name },
    })
    if build.unlocked then
      -- Same as the title bar of a normal window
      local handle = header.add({
        type = "empty-widget",
        style = "draggable_space_header",
        tooltip = { "statsgui.move" },
      })
      handle.style.horizontally_stretchable = true
      handle.style.height = 24
      handle.style.right_margin = 4
      handle.drag_target = build.window
    end
  end

  local rows_table = inner.add({ type = "table", style = "bordered_table", column_count = 3 })
  rows_table.style.column_alignments[3] = "right"
  for _, row in pairs(rows) do
    if not add_icon(rows_table, row.icon, 20) then
      rows_table.add({ type = "empty-widget" })
    end
    local name = rows_table.add({
      type = "label",
      style = "caption_label",
      caption = row.name or "",
      tooltip = row.tooltip,
    })
    name.style.width = constants.vertical_name_width
    local value = rows_table.add({ type = "label", style = "semibold_label", tooltip = row.tooltip })
    value.style.width = constants.vertical_value_width
    value.style.horizontal_align = "right"
    -- Without a name, the text is in the column for names, because that is the widest one
    build.labels[#build.labels + 1] = row.name and value or name
  end
  if outer_handle and not build.bottom then
    add_outer_handle("top_margin")
  end
end

-- PANELS

--- @return table<string, DashboardPanel>
local function get_panels(player_table)
  local panels = player_table.panels
  if not panels then
    panels = {}
    player_table.panels = panels
  end
  for _, group in pairs(groups) do
    panels[group.name] = panels[group.name] or { slots = {} }
  end
  return panels
end

--- @param panel DashboardPanel
local function destroy_window(panel)
  if panel.window and panel.window.valid then
    panel.window.destroy()
  end
  panel.window = nil
  panel.key = nil
  panel.labels = nil
  panel.shown_values = nil
  panel.frame = nil
  panel.location = nil
  panel.covers_info = nil
end

--- Closes all panels. Their places are kept.
function dashboard.destroy(player_table)
  for _, panel in pairs(player_table.panels or {}) do
    destroy_window(panel)
  end
end

--- There is no event for the end of a drag, so a panel counts as moving until it has not been moved for a while.
local function is_moving(panel)
  return panel.moved_tick and game.tick - panel.moved_tick <= 30
end

--- @param size PanelSize
--- @return table frame
local function get_frame(settings, size, vertical, right, bottom)
  local outer_handle = not settings.lock_position and not settings.show_group_headers
  local step = constants.window_step
  local function round_up(value)
    return math.ceil(value / step) * step
  end
  return {
    -- The contents are aligned to the edge that stays at its place. This way, the place of the values does not depend on
    -- the handle, the rounding of a GUI scale or the real width of the stats of other mods.
    width = right and round_up(size.width + (outer_handle and not vertical and constants.handle_space or 0)) or nil,
    height = bottom and round_up(size.height + (outer_handle and vertical and constants.handle_space or 0)) or nil,
    right = right,
    bottom = bottom,
  }
end

local function add_window(player, group, settings, frame)
  local window = player.gui.screen.add({
    -- Only frames can be dragged. A flow does not block the mouse where it is empty.
    type = settings.lock_position and "flow" or "frame",
    style = settings.lock_position and "horizontal_flow" or "invisible_frame",
    tags = { statsgui_panel = group.name },
  })
  if frame.width then
    window.style.minimal_width = frame.width
    window.style.horizontal_align = "right"
  end
  if frame.height then
    window.style.minimal_height = frame.height
    window.style.vertical_align = "bottom"
  end
  return window
end

local function round(value)
  return math.floor(value + 0.5)
end

--- @param panel DashboardPanel
local function update_location(panel, area, size, x, y)
  local frame, scale = panel.frame, area.scale
  local location = {
    x = frame.width and round((x + size.width) * scale) - round(frame.width * scale) or round(x * scale),
    y = frame.height and round((y + size.height) * scale) - round(frame.height * scale) or round(y * scale),
  }
  local current = panel.window.location
  if not current or current.x ~= location.x or current.y ~= location.y then
    panel.location = location
    panel.window.location = location
  end
end

--- The interface of the game goes first. A hidden panel keeps its window and its place.
--- @param player LuaPlayer
--- @param panel DashboardPanel
local function update_visibility(player, player_table, panel)
  local hidden = panel.covers_info and player_table.hovering
  if not hidden and panel.position ~= "right-side" and not panel.placement then
    -- Do not overlap the train GUI at the left and its control hints at the top right
    local opened = player.opened_gui_type == defines.gui_type.entity and player.opened
    hidden = opened and opened.type == "locomotive"
  end
  local visible = not hidden
  if panel.window.visible ~= visible then
    panel.window.visible = visible
  end
end

--- @param entry { group: StatsGroup, panel: DashboardPanel, rows: DashboardRow[], network_key: string?, available_width: double }
--- @return boolean rebuilt
local function update_panel(player, player_table, entry, area)
  local settings = player_table.settings
  local group, panel, rows = entry.group, entry.panel, entry.rows
  local header_width = panel_layout.get_header_width(settings, group)
  local vertical = panel.layout == "vertical"
  local size = panel_layout.get_size(rows, vertical, header_width, entry.available_width)
  local x, y, right, bottom = panel_layout.get_position(panel, area, size)
  local valid = panel.window and panel.window.valid
  local moving = valid and is_moving(panel)
  if moving then
    -- Keep the window while it is dragged to the other side of the screen
    right, bottom = panel.frame.right, panel.frame.bottom
  end

  local key = {
    panel.layout,
    tostring(settings.lock_position),
    tostring(settings.show_group_headers),
    tostring(right),
    tostring(bottom),
    math.floor(entry.available_width),
    entry.network_key or "",
  }
  for _, row in pairs(rows) do
    key[#key + 1] = row.key
  end
  key = table.concat(key, ",")
  local rebuilt = not valid or panel.key ~= key
  if rebuilt then
    destroy_window(panel)
    panel.frame = get_frame(settings, size, vertical, right, bottom)
    panel.window = add_window(player, group, settings, panel.frame)
    panel.key = key
    panel.labels = {}
    panel.shown_values = {}
    --- @type PanelBuild
    local build = {
      window = panel.window,
      name = group.name,
      header_width = header_width,
      unlocked = not settings.lock_position,
      right = right,
      bottom = bottom,
      labels = panel.labels,
    }
    if vertical then
      add_vertical_panel(panel.window, rows, build)
    else
      local flow = panel.window.add({ type = "flow", direction = "vertical" })
      flow.style.vertical_spacing = 0
      flow.style.horizontal_align = right and "right" or "left"
      for i, line in pairs(panel_layout.split_rows(rows, header_width, entry.available_width)) do
        add_horizontal_line(flow, line, build, i == 1)
      end
    end
  end

  for i, row in pairs(rows) do
    local shown = serpent.line(row.value)
    if panel.shown_values[i] ~= shown then
      panel.shown_values[i] = shown
      local label = panel.labels[i]
      label.caption = row.value
      label.style.font_color = row.alert and alert_color or normal_color
    end
  end

  panel.shown_size = size
  if rebuilt or not moving then
    panel.moved_tick = nil
    update_location(panel, area, size, x, y)
  end
  panel.covers_info = settings.hide_on_hover and panel_layout.covers_entity_info(panel, area)
  update_visibility(player, player_table, panel)
  return rebuilt
end

--- Panels that are in front of each other because there is not enough space: the last one is in front, so that the handles
--- of the others stay visible.
local function raise_cascade(entries, area)
  local cascade = {}
  for _, entry in pairs(entries) do
    local slot = not entry.panel.placement and entry.panel.slots[area.context]
    if slot and slot.cascade then
      cascade[#cascade + 1] = { window = entry.panel.window, order = slot.cascade }
    end
  end
  table.sort(cascade, function(a, b)
    return a.order < b.order
  end)
  for _, entry in pairs(cascade) do
    entry.window.bring_to_front()
  end
end

--- Determines the size with every selected stat. Only the settings change this size, or a stat that another mod adds.
--- @param panel DashboardPanel
--- @param rows DashboardRow[]
local function update_size(settings, group, panel, rows, available_width)
  local structure = { panel.layout, tostring(settings.show_group_headers) }
  for _, stat in pairs(group.stats) do
    structure[#structure + 1] = settings["show_" .. stat.name] and stat.name or nil
  end
  structure = table.concat(structure, ",")
  local external_rows = dashboard.count_external_rows(rows)
  if panel.external_rows and string.find(panel.structure or "", structure .. "+", 1, true) == 1 then
    -- Keep the space of a stat that has no value now
    external_rows = math.max(external_rows, panel.external_rows)
  end
  panel.external_rows = external_rows
  panel.structure = structure .. "+" .. external_rows
  panel.size = panel_layout.get_size(
    dashboard.get_reserved_rows(settings, group, external_rows),
    panel.layout == "vertical",
    panel_layout.get_header_width(settings, group),
    available_width
  )
end

--- Whether the game shows information about an entity, or did so until a moment ago.
--- @param player LuaPlayer
local function is_hovering(player, player_table)
  if player.selected and player.game_view_settings.show_entity_tooltip then
    player_table.hover_end = nil
    return true
  end
  if not player_table.hovering then
    return false
  end
  player_table.hover_end = player_table.hover_end or game.tick + constants.hover_delay
  return game.tick < player_table.hover_end
end

--- Hides the panels in front of the information about the entity that the player points at, and shows them again some time
--- after that. Does not change the panels in any other way.
--- @param player LuaPlayer
function dashboard.update_hover(player, player_table)
  if not player_table.settings.hide_on_hover then
    return
  end
  local hovering = is_hovering(player, player_table)
  if hovering == (player_table.hovering or false) then
    return
  end
  player_table.hovering = hovering
  for _, panel in pairs(player_table.panels or {}) do
    if panel.covers_info and panel.window and panel.window.valid then
      update_visibility(player, player_table, panel)
    end
  end
end

--- @param player LuaPlayer
--- @param cache table? Results that are shared between the players during one update
--- @return boolean changed Whether a panel is now in front of the other windows
function dashboard.update(player, player_table, cache)
  cache = cache or {}
  local settings = player_table.settings
  if not settings.show_dashboard or player.controller_type == defines.controllers.cutscene then
    dashboard.destroy(player_table)
    return false
  end

  local panels = get_panels(player_table)
  local area = panel_layout.get_area(player, player_table)
  player_table.hovering = is_hovering(player, player_table)

  local entries = {}
  for _, group in pairs(groups) do
    local panel = panels[group.name]
    local rows, network_key = dashboard.get_rows(player, player_table, group, cache)
    panel.enabled = dashboard.is_enabled(settings, group)
    panel.position = settings.positions[group.name]
    panel.layout = settings.layouts[group.name]
    -- The player decides what a moved panel can cover
    local available_width = panel.placement and area.screen_width or area.regions[panel.position].width
    if panel.enabled then
      update_size(settings, group, panel, rows, available_width)
    end
    if #rows == 0 then
      destroy_window(panel)
    else
      entries[#entries + 1] =
        { group = group, panel = panel, rows = rows, network_key = network_key, available_width = available_width }
    end
  end
  local changed = panel_layout.arrange(player_table, panels, area)

  for _, entry in pairs(entries) do
    changed = update_panel(player, player_table, entry, area) or changed
  end
  if changed then
    raise_cascade(entries, area)
  end
  return changed
end

-- POSITION

--- Remembers the position after the player moved a panel.
--- @param player LuaPlayer
--- @param element LuaGuiElement
--- @return boolean moved
function dashboard.on_moved(player, player_table, element)
  local name = element.tags.statsgui_panel
  local panel = name and player_table.panels and player_table.panels[name]
  if not panel or panel.window ~= element or element.type ~= "frame" then
    return false
  end
  local location = element.location
  local own_location = panel.location
  if own_location and own_location.x == location.x and own_location.y == location.y then
    return false
  end
  local area = panel_layout.get_area(player, player_table)
  local frame, size = panel.frame, panel.shown_size
  local x, y = location.x / area.scale, location.y / area.scale
  if frame.width then
    x = x + frame.width - size.width
  end
  if frame.height then
    y = y + frame.height - size.height
  end
  panel.placement = panel_layout.get_placement(area, x, y, size)
  panel.moved_tick = game.tick
  panel.covers_info = nil
  return true
end

--- Puts panels back at their default position. The settings stay the same.
--- @param name string? Name of the group, all groups by default
function dashboard.reset_position(player_table, name)
  for panel_name, panel in pairs(player_table.panels or {}) do
    if not name or panel_name == name then
      panel.placement = nil
      panel.moved_tick = nil
      panel.slots = {}
      panel.reset = name and { normal = true, remote = true } or nil
    end
  end
end

return dashboard
