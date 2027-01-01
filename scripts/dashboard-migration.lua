--- Carries the panels of older versions over. Every panel keeps its place.
--- - 1.2.0 had one default position for all groups
--- - 1.1.0 had one window with all groups, which becomes a panel for each group
local dashboard_migration = {}

local constants = require("constants")
local groups = require("groups")

local dashboard = require("scripts.dashboard")
local metrics = require("scripts.metrics")
local panel_layout = require("scripts.panel-layout")

--- Size of the handle in the window of 1.1.0, which was at the left or at the top of the first group
local handle_size = constants.handle_size + 8
-- 1.1.0 calculated with a slightly lower line than it really was
local old_line_height = constants.line_height - 1

--- @class MigratedGroup
--- @field name string
--- @field old PanelSize Size in the window of 1.1.0, without the handle
--- @field new PanelSize
--- @field x double Position in the window of 1.1.0
--- @field y double

--- @param layout "horizontal"|"vertical" Layout of the window of 1.1.0
--- @return MigratedGroup[]
local function get_visible_groups(player, player_table, layout, available_width)
  local settings = player_table.settings
  local visible = {}
  -- These versions had one column for each group
  local available = { width = available_width, height = math.huge }
  local context = metrics.get_context(player, player_table)
  for _, group in pairs(groups) do
    local rows = dashboard.get_rows(context, group)
    if #rows > 0 then
      visible[#visible + 1] = { group = group, rows = rows }
    end
  end
  local result = {}
  for i, entry in pairs(visible) do
    local vertical = layout == "vertical"
    local header_width = panel_layout.get_header_width(settings, entry.group)
    -- 1.1.0 only showed headers if more than one group was visible
    local old_header_width = #visible > 1 and header_width or nil
    result[i] = {
      name = entry.group.name,
      old = panel_layout.get_size(entry.rows, vertical, old_header_width, available),
      new = panel_layout.get_size(entry.rows, vertical, header_width, available),
    }
  end
  return result
end

--- @param entries MigratedGroup[]
--- @return double total_width
local function get_total_width(entries)
  local width = 0
  for _, entry in pairs(entries) do
    width = width + entry.old.width
  end
  return width
end

--- Gives the groups a slot at the place that they had near the default corner.
local function migrate_window_slots(player, player_table, panels, layout, position)
  local settings = player_table.settings
  local area = panel_layout.get_area(player, player_table)
  local region = area.regions[position]
  local handle = settings.lock_position and 0 or handle_size
  local entries = get_visible_groups(player, player_table, layout, region.width)
  local below = layout == "vertical" or get_total_width(entries) + handle > region.width
  local offset = 0
  for i = 1, #entries do
    -- The last group was the nearest to the minimap
    local entry = entries[(below or not region.right) and i or #entries + 1 - i]
    panels[entry.name].slots[area.context] = {
      region = position,
      x = below and 0 or offset,
      y = below and offset or 0,
      width = entry.new.width,
      height = entry.new.height,
      vertical = layout == "vertical",
    }
    offset = offset + (below and entry.new.height or entry.new.width)
  end
end

--- Gives the groups the position that they had in the window that the player moved.
local function migrate_window_placement(player, player_table, panels, layout)
  local settings, placement = player_table.settings, player_table.placement
  local area = panel_layout.get_area(player, player_table)
  local screen_width, screen_height = area.screen_width, area.screen_height
  local vertical = layout == "vertical"
  local handle = settings.lock_position and 0 or handle_size
  local handle_x, handle_y = vertical and 0 or handle, vertical and handle or 0
  local entries = get_visible_groups(player, player_table, layout, screen_width - handle_x)
  local below = vertical or get_total_width(entries) + handle > screen_width

  local width, height = 0, 0
  for i, entry in pairs(entries) do
    local entry_width = entry.old.width + (i == 1 and handle_x or 0)
    local entry_height = entry.old.height + (i == 1 and handle_y or 0)
    if below then
      entry.y = height + (i == 1 and handle_y or 0)
      width, height = math.max(width, entry_width), height + entry_height
    else
      entry.x, entry.y = width + (i == 1 and handle_x or 0), 0
      width, height = width + entry_width, math.max(height, entry_height)
    end
  end

  if not vertical then
    height = height / constants.line_height * old_line_height
  end
  local max_x, max_y = math.max(0, screen_width - width), math.max(0, screen_height - height)
  local window_x = math.max(0, math.min(placement.right and max_x - placement.x or placement.x, max_x))
  local window_y = math.max(0, math.min(placement.bottom and max_y - placement.y or placement.y, max_y))
  for i, entry in pairs(entries) do
    local x = entry.x
    if below then
      x = placement.right and width - entry.old.width or (i == 1 and handle_x or 0)
    end
    -- A single group gets a header. Keep the values at their place if the panel is at the right.
    x = window_x + x + (placement.right and entry.old.width - entry.new.width or 0)
    local y = window_y + entry.y + (placement.bottom and entry.old.height - entry.new.height or 0)
    -- The same edges for every group, so that the groups stay next to each other on another screen
    panels[entry.name].placement =
      panel_layout.get_placement(area, x, y, entry.new, placement.right == true, placement.bottom == true)
  end
end

--- Adds the default position to the slots of 1.2.0.
local function migrate_slots(player, player_table, position)
  player_table.environment = nil
  for _, group in pairs(groups) do
    local panel = player_table.panels[group.name]
    if panel then
      panel.rank = nil
      -- A hidden group does not keep its slot anymore
      local enabled = dashboard.is_enabled(player, player_table, group)
      for context, slot in pairs(panel.slots) do
        slot.region = position
        panel.slots[context] = enabled and slot or nil
      end
    end
  end
end

--- Has to be called after the settings were carried over, and only once.
--- @param player LuaPlayer
function dashboard_migration.migrate(player, player_table)
  -- The hidden settings of these versions
  local layout = player.mod_settings["statsgui-layout"].value --[[@as string]]
  local position = player.mod_settings["statsgui-position"].value == "left" and "left-side" or "top-right"
  if player_table.panels then
    migrate_slots(player, player_table, position)
    return
  end
  local panels = {}
  for _, group in pairs(groups) do
    panels[group.name] = { slots = {} }
  end
  player_table.panels = panels

  if player_table.placement then
    migrate_window_placement(player, player_table, panels, layout)
  else
    migrate_window_slots(player, player_table, panels, layout, position)
  end

  if player_table.window and player_table.window.valid then
    player_table.window.destroy()
  end
  for _, name in pairs({
    "window",
    "window_key",
    "labels",
    "shown_values",
    "width",
    "height",
    "placement",
    "location",
    "moved_tick",
  }) do
    player_table[name] = nil
  end
end

return dashboard_migration
