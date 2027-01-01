--- The panels with the stats, one window for each visible group. A panel is only rebuilt if its own structure changes,
--- otherwise only changed values are updated.
local dashboard = {}

local constants = require("constants")
local groups = require("groups")

local cells = require("scripts.cells")
local external_sensors = require("scripts.external-sensors")
local format = require("scripts.format")
local metrics = require("scripts.metrics")
local panel_layout = require("scripts.panel-layout")
local tooltips = require("scripts.tooltips")

local normal_color = { 1, 1, 1 }
local alert_color = { 1, 0.35, 0.3 }
local no_value = "–"

--- @class DashboardRow
--- @field key string Changes if the row has to be rebuilt
--- @field name LocalisedString?
--- @field value LocalisedString
--- @field value_key string Changes together with the value
--- @field tooltip_key string Changes together with the tooltip
--- @field cell StatCell? Nil for a stat of another mod
--- @field record MetricsRecord?
--- @field tooltip LocalisedString? Only for a stat of another mod
--- @field icon SpritePath?
--- @field quality string?
--- @field alert boolean?
--- @field width uint
--- @field name_width uint?
--- @field value_width uint?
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
--- @field cells PanelCell[]?
--- @field frame table? Size and alignment of the window
--- @field location GuiLocation? Last location that was set by the mod
--- @field shown_size PanelSize? Size of the window without a handle outside of the panel
--- @field moved_tick uint?

--- @class PanelCell What is shown in one cell
--- @field label LuaGuiElement
--- @field sprite LuaGuiElement?
--- @field hints LuaGuiElement[] Elements with the tooltip
--- @field value string?
--- @field alert boolean?
--- @field icon SpritePath?
--- @field tooltip string?

-- CONTENTS

--- @param context MetricsContext
--- @param cell StatCell
--- @return DashboardRow
local function get_row(context, cell)
  local stat, record = cell.stat, metrics.read(context, cell)
  return {
    key = cell.key,
    name = cell.caption or { stat.label },
    -- A selected stat keeps its place without a value, which is not the same as 0
    value = record.value or no_value,
    value_key = record.value_key,
    tooltip_key = tooltips.get_key(context, cell, record),
    cell = cell,
    record = record,
    icon = record.alert and not cell.name and stat.alert_icon or record.icon or cell.icon,
    quality = cell.quality,
    alert = record.alert,
    width = cell.width,
    name_width = cell.name_width,
    value_width = cell.value_width,
  }
end

local function add_external_rows(player, rows)
  for i, sensor in pairs(external_sensors.list) do
    local caption = sensor(player)
    if caption then
      local name, value = external_sensors.split_caption(caption)
      rows[#rows + 1] = {
        key = "external-" .. i,
        name = name,
        value = value,
        value_key = format.key(value),
        tooltip = name or caption,
        tooltip_key = format.key(name or caption),
        width = constants.external_width,
        own_width = true,
      }
    end
  end
end

--- @param context MetricsContext
--- @return DashboardRow[] rows
function dashboard.get_rows(context, group)
  local rows = {}
  if not context.settings.groups[group.name] then
    return rows
  end
  for i, cell in ipairs(cells.get(context.player.index, context.player_table, group)) do
    rows[i] = get_row(context, cell)
  end
  if group.external then
    add_external_rows(context.player, rows)
  end
  return rows
end

--- Whether the settings show a group. This does not depend on the values.
--- @param player LuaPlayer
function dashboard.is_enabled(player, player_table, group)
  if not player_table.settings.groups[group.name] then
    return false
  end
  return #cells.get(player.index, player_table, group) > 0 or group.external == true and #external_sensors.list > 0
end

--- The rows that decide how much space a panel needs.
--- @param group_cells StatCell[]
--- @param external_rows uint Number of stats of other mods
local function get_reserved_rows(group_cells, external_rows)
  local reserved = {}
  for i, cell in ipairs(group_cells) do
    reserved[i] = cell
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

--- @return LuaGuiElement?
local function add_icon(parent, icon, size, quality)
  if icon and helpers.is_valid_sprite_path(icon) then
    if quality and quality ~= "all" and quality ~= "normal" then
      -- Only a button shows the quality in the same way as the game
      local button = parent.add({
        type = "sprite-button",
        style = "transparent_slot",
        sprite = icon,
        quality = quality,
        ignored_by_interaction = true,
      })
      button.style.size = size
      button.style.padding = 0
      return button
    end
    local sprite = parent.add({ type = "sprite", sprite = icon, resize_to_sprite = false })
    sprite.style.size = size
    sprite.style.stretch_image_to_widget_size = true
    return sprite
  end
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
--- @field cells PanelCell[]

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
    local cell = inner.add({ type = "frame", style = "shallow_frame" })
    cell.style.height = constants.cell_height
    local sprite = add_icon(cell, row.icon, 24, row.quality)
    local label = cell.add({ type = "label", style = "semibold_label" })
    if row.own_width then
      label.style.maximal_width = row.width
    else
      label.style.width = row.width
    end
    build.cells[#build.cells + 1] = { label = label, sprite = sprite, icon = row.icon, hints = { cell, label } }
  end
  if outer_handle and not build.right then
    add_outer_handle()
  end
end

--- @param build PanelBuild
--- @param columns PanelColumns
local function add_vertical_panel(parent, rows, build, columns)
  local width = columns.width * columns.count
  local outer = parent.add({ type = "frame", style = "non_draggable_frame", direction = "vertical" })
  local function add_outer_handle(margin)
    local handle = add_handle(outer, build.window)
    handle.style.width = width
    handle.style.height = constants.handle_size
    handle.style[margin] = 4
  end
  local outer_handle = build.unlocked and not build.header_width
  if outer_handle and build.bottom then
    add_outer_handle("bottom_margin")
  end

  local inner = outer.add({ type = "frame", style = "inside_shallow_frame", direction = "vertical" })
  inner.style.width = width
  inner.style.horizontally_stretchable = false
  if build.header_width then
    local header = inner.add({ type = "frame", style = "subheader_frame" })
    header.style.width = width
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

  local body = inner
  if columns.count > 1 then
    body = inner.add({ type = "flow", direction = "horizontal" })
    body.style.horizontal_spacing = 0
  end
  local rows_table
  for i, row in ipairs(rows) do
    if (i - 1) % columns.rows == 0 then
      rows_table = body.add({ type = "table", style = "bordered_table", column_count = 3 })
      rows_table.style.column_alignments[3] = "right"
      if columns.count > 1 then
        rows_table.style.width = columns.width
      end
    end
    local sprite = add_icon(rows_table, row.icon, 20, row.quality)
    if not sprite then
      rows_table.add({ type = "empty-widget" })
    end
    local name = rows_table.add({ type = "label", style = "caption_label", caption = row.name or "" })
    name.style.width = columns.name_width
    local value = rows_table.add({ type = "label", style = "semibold_label" })
    value.style.width = columns.value_width
    value.style.horizontal_align = "right"
    build.cells[#build.cells + 1] = {
      -- Without a name, the text is in the column for names, because that is the widest one
      label = row.name and value or name,
      sprite = sprite,
      icon = row.icon,
      hints = { name, value },
    }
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
  panel.cells = nil
  panel.labels = nil -- Of 1.2.1 and older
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

--- @param context MetricsContext
--- @param shown PanelCell
--- @param row DashboardRow
local function update_cell(context, shown, row)
  if shown.value ~= row.value_key then
    shown.value = row.value_key
    shown.label.caption = row.value
  end
  local alert = row.alert or false
  if shown.alert ~= alert then
    shown.alert = alert
    shown.label.style.font_color = alert and alert_color or normal_color
  end
  if shown.icon ~= row.icon and shown.sprite and helpers.is_valid_sprite_path(row.icon) then
    shown.icon = row.icon
    shown.sprite.sprite = row.icon
  end
  if shown.tooltip ~= row.tooltip_key then
    shown.tooltip = row.tooltip_key
    local tooltip = row.tooltip or tooltips.get(context, row.cell, row.record)
    for _, element in pairs(shown.hints) do
      element.tooltip = tooltip
    end
  end
end

--- @class DashboardEntry
--- @field group StatsGroup
--- @field panel DashboardPanel
--- @field rows DashboardRow[]
--- @field available PanelSize

--- @param context MetricsContext
--- @param entry DashboardEntry
--- @return boolean rebuilt
local function update_panel(context, entry, area)
  local player, player_table, settings = context.player, context.player_table, context.settings
  local group, panel, rows = entry.group, entry.panel, entry.rows
  local header_width = panel_layout.get_header_width(settings, group)
  local vertical = panel.layout == "vertical"
  local size, columns = panel_layout.get_size(rows, vertical, header_width, entry.available)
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
    math.floor(entry.available.width),
    columns and table.concat({ columns.count, columns.rows, columns.width }, "/") or "",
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
    panel.cells = {}
    --- @type PanelBuild
    local build = {
      window = panel.window,
      name = group.name,
      header_width = header_width,
      unlocked = not settings.lock_position,
      right = right,
      bottom = bottom,
      cells = panel.cells,
    }
    if vertical then
      add_vertical_panel(panel.window, rows, build, columns)
    else
      local flow = panel.window.add({ type = "flow", direction = "vertical" })
      flow.style.vertical_spacing = 0
      flow.style.horizontal_align = right and "right" or "left"
      for i, line in pairs(panel_layout.split_rows(rows, header_width, entry.available.width)) do
        add_horizontal_line(flow, line, build, i == 1)
      end
    end
  end

  for i, row in ipairs(rows) do
    update_cell(context, panel.cells[i], row)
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
--- @param context MetricsContext
--- @param panel DashboardPanel
--- @param rows DashboardRow[]
--- @param area PanelArea
--- @return PanelSize available The space for which the size was determined
local function update_size(context, group, panel, rows, area)
  local settings = context.settings
  local group_cells = cells.get(context.player.index, context.player_table, group)
  local structure = { panel.layout, tostring(settings.show_group_headers) }
  for _, cell in ipairs(group_cells) do
    structure[#structure + 1] = cell.key
  end
  structure = table.concat(structure, ",")
  local external_rows = dashboard.count_external_rows(rows)
  if panel.external_rows and string.find(panel.structure or "", structure .. "+", 1, true) == 1 then
    -- Keep the space of a stat that has no value now
    external_rows = math.max(external_rows, panel.external_rows)
  end
  panel.external_rows = external_rows
  panel.structure = structure .. "+" .. external_rows
  local reserved_rows, vertical = get_reserved_rows(group_cells, external_rows), panel.layout == "vertical"
  local header_width = panel_layout.get_header_width(settings, group)
  local available = panel_layout.get_available_size(panel, area)
  panel.size = panel_layout.get_size(reserved_rows, vertical, header_width, available)
  local beside = panel_layout.get_space_beside(panel, area, panel.size)
  if beside then
    available = beside
    panel.size = panel_layout.get_size(reserved_rows, vertical, header_width, available)
  end
  return available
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
  local settings = player_table.settings
  if not settings.show_dashboard or player.controller_type == defines.controllers.cutscene then
    dashboard.destroy(player_table)
    return false
  end

  local panels = get_panels(player_table)
  local area = panel_layout.get_area(player, player_table)
  player_table.hovering = is_hovering(player, player_table)

  local context = metrics.get_context(player, player_table, cache)
  local entries = {}
  for _, group in pairs(groups) do
    local panel = panels[group.name]
    local rows = dashboard.get_rows(context, group)
    panel.enabled = dashboard.is_enabled(player, player_table, group)
    panel.position = settings.positions[group.name]
    panel.layout = settings.layouts[group.name]
    local available = panel.enabled and update_size(context, group, panel, rows, area)
      or panel_layout.get_available_size(panel, area)
    if #rows == 0 then
      destroy_window(panel)
    else
      entries[#entries + 1] = { group = group, panel = panel, rows = rows, available = available }
    end
  end
  local changed = panel_layout.arrange(player_table, panels, area)

  for _, entry in pairs(entries) do
    changed = update_panel(context, entry, area) or changed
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
