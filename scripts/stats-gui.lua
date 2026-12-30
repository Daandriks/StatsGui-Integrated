local mod_gui = require("__core__.lualib.mod-gui")

local constants = require("constants")

local sensors = require("scripts.sensors")

local stats_gui = {}

--- Splits the caption of a builtin sensor, `{ "", name, " = value", ... }`, into its name, value and icon.
--- Captions in any other format (i.e. from other mods) are shown as they are.
local function split_caption(caption)
  if
    type(caption) ~= "table"
    or caption[1] ~= ""
    or type(caption[2]) ~= "table"
    or type(caption[3]) ~= "string"
    or string.sub(caption[3], 1, 3) ~= " = "
  then
    return { value = caption }
  end

  local value = { "", string.sub(caption[3], 4) }
  for i = 4, #caption do
    value[#value + 1] = caption[i]
  end

  local icon = constants.icons[caption[2][1]]
  if icon and not helpers.is_valid_sprite_path(icon) then
    icon = nil
  end

  return { name = caption[2], value = value, icon = icon }
end

local function add_icon(parent, icon, size)
  local sprite = parent.add({ type = "sprite", sprite = icon, resize_to_sprite = false })
  sprite.style.size = size
  sprite.style.stretch_image_to_widget_size = true
end

--- Adds the outermost element, which stays in place for as long as the settings do not change.
local function add_window(player, settings)
  if settings.position == "right" then
    -- There is no native anchor next to the minimap, so use a flow that spans the screen up to the side panel.
    -- The empty part of a flow does not block the mouse.
    local window = player.gui.screen.add({ type = "flow", direction = "horizontal" })
    window.style.horizontal_align = "right"
    return window
  end

  if settings.layout == "horizontal" then
    local window = mod_gui.get_button_flow(player).add({ type = "flow", direction = "horizontal" })
    window.style.horizontal_spacing = 2
    return window
  end

  return mod_gui.get_frame_flow(player).add({ type = "flow", direction = "horizontal" })
end

--- Keeps the stats in front of the buttons of other mods, without changing the order of those buttons.
local function move_to_front(window)
  local parent = window.parent
  for i = window.get_index_in_parent(), 2, -1 do
    parent.swap_children(i, i - 1)
  end
end

local function add_horizontal(window, settings, rows)
  local parent = window
  if settings.position == "right" then
    -- Same styles as the mod-gui button bar
    parent = window
      .add({ type = "frame", style = "slot_window_frame" })
      .add({ type = "frame", style = "mod_gui_inside_deep_frame" })
  end

  local labels = {}
  for i, row in pairs(rows) do
    local cell = parent.add({ type = "frame", style = "shallow_frame", tooltip = row.name })
    cell.style.height = constants.cell_height
    if row.icon then
      add_icon(cell, row.icon, 24)
    end
    labels[i] = cell.add({ type = "label", style = "semibold_label", tooltip = row.name })
  end
  return labels
end

local function add_vertical(window, rows)
  local inner = window
    .add({ type = "frame", style = mod_gui.frame_style })
    .add({ type = "frame", style = "inside_shallow_frame" })
  inner.style.horizontally_stretchable = false
  local rows_table = inner.add({ type = "table", style = "bordered_table", column_count = 3 })
  rows_table.style.column_alignments[3] = "right"

  local labels = {}
  for i, row in pairs(rows) do
    if row.icon then
      add_icon(rows_table, row.icon, 20)
    else
      rows_table.add({ type = "empty-widget" })
    end
    rows_table.add({ type = "label", style = "caption_label", caption = row.name or "" })
    labels[i] = rows_table.add({ type = "label", style = "semibold_label" })
  end
  return labels
end

--- @param player LuaPlayer
local function update_location(player, player_table)
  local scale = player.display_scale
  local lines = (player_table.settings.adjust_for_ups and 1 or 0) + (player_table.settings.adjust_for_clock and 1 or 0)
  local top = lines > 0 and constants.indicator_margin + lines * constants.indicator_line_height or 0
  local right = constants.side_panel_width
  if player.controller_type == defines.controllers.remote then
    top = constants.remote_view_top
    right = right + constants.remote_view_border
  end

  local window = player_table.stats_window
  window.style.width = math.max(0, math.floor(player.display_resolution.width / scale) - right)
  window.location = { x = 0, y = math.floor(top * scale) }
end

function stats_gui.build(player, player_table)
  stats_gui.destroy(player_table)
  stats_gui.update(player, player_table)
end

function stats_gui.destroy(player_table)
  local window = player_table.stats_window
  if window and window.valid then
    local parent = window.parent
    window.destroy()
    -- Do not leave an empty mod-gui bar behind
    if parent.name == "mod_gui_inner_frame" and #parent.children == 0 then
      parent.parent.destroy()
    end
  end
  player_table.stats_window = nil
  player_table.labels = nil
  player_table.visible_sensors = nil
end

--- @param player LuaPlayer
function stats_gui.update(player, player_table)
  local rows = {}
  local visible_sensors = ""
  if player.controller_type ~= defines.controllers.cutscene then
    for i, sensor in pairs(sensors) do
      local caption = sensor(player)
      if caption then
        rows[#rows + 1] = split_caption(caption)
        visible_sensors = visible_sensors .. i .. ","
      end
    end
  end

  if #rows == 0 then
    stats_gui.destroy(player_table)
    return
  end

  local settings = player_table.settings
  local window = player_table.stats_window
  if not window or not window.valid then
    window = add_window(player, settings)
    player_table.stats_window = window
    player_table.visible_sensors = nil
  end

  -- Only recreate the contents if a stat was added or removed
  if player_table.visible_sensors ~= visible_sensors then
    window.clear()
    if settings.layout == "horizontal" then
      player_table.labels = add_horizontal(window, settings, rows)
    else
      player_table.labels = add_vertical(window, rows)
    end
    player_table.visible_sensors = visible_sensors
  end

  for i, row in pairs(rows) do
    player_table.labels[i].caption = row.value
  end

  if settings.position == "left" and settings.layout == "horizontal" then
    move_to_front(window)
  end

  if settings.position == "right" then
    update_location(player, player_table)
    -- Do not overlap the control hints of the train GUI
    local opened = player.opened_gui_type == defines.gui_type.entity and player.opened
    window.visible = not (opened and opened.type == "locomotive")
  end
end

return stats_gui
