--- Carries the dashboard of 1.1.0, one window with all groups, over to a panel for each group. Every panel gets the place
--- that its group had in that window.
local dashboard_migration = {}

local constants = require("constants")
local groups = require("groups")

local dashboard = require("scripts.dashboard")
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

--- @param reserved boolean Whether to include stats without a value, which is the size that a slot needs
--- @return MigratedGroup[]
local function get_visible_groups(player, player_table, available_width, reserved)
  local settings = player_table.settings
  local visible = {}
  for _, group in pairs(groups) do
    local rows = dashboard.get_rows(player, player_table, group, {})
    if #rows > 0 then
      if reserved then
        rows = dashboard.get_reserved_rows(settings, group, rows)
      end
      visible[#visible + 1] = { group = group, rows = rows }
    end
  end
  local result = {}
  for i, entry in pairs(visible) do
    local vertical = settings.layout == "vertical"
    local header_width = panel_layout.get_header_width(settings, entry.group)
    -- 1.1.0 only showed headers if more than one group was visible
    local old_header_width = #visible > 1 and header_width or nil
    result[i] = {
      name = entry.group.name,
      old = panel_layout.get_size(entry.rows, vertical, old_header_width, available_width),
      new = panel_layout.get_size(entry.rows, vertical, header_width, available_width),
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
local function migrate_slots(player, player_table, panels)
  local settings = player_table.settings
  local area = panel_layout.get_area(player, settings)
  local handle = settings.lock_position and 0 or handle_size
  local entries = get_visible_groups(player, player_table, area.width, true)
  local below = settings.layout == "vertical" or get_total_width(entries) + handle > area.width
  local offset = 0
  for i = 1, #entries do
    -- The last group was the nearest to the minimap
    local entry = entries[(below or not area.right) and i or #entries + 1 - i]
    panels[entry.name].slots[area.context] = {
      x = below and 0 or offset,
      y = below and offset or 0,
      width = entry.new.width,
      height = entry.new.height,
      vertical = settings.layout == "vertical",
    }
    panels[entry.name].rank = i
    panels[entry.name].layout = settings.layout
    offset = offset + (below and entry.new.height or entry.new.width)
  end
  player_table.environment = { [area.context] = panel_layout.get_environment_key(settings, area) }
end

--- Gives the groups the position that they had in the window that the player moved.
local function migrate_placement(player, player_table, panels)
  local settings, placement = player_table.settings, player_table.placement
  local area = panel_layout.get_area(player, settings)
  local screen_width, screen_height = area.screen_width, area.screen_height
  local vertical = settings.layout == "vertical"
  local handle = settings.lock_position and 0 or handle_size
  local handle_x, handle_y = vertical and 0 or handle, vertical and handle or 0
  local entries = get_visible_groups(player, player_table, screen_width - handle_x, false)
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
    panels[entry.name].layout = settings.layout
  end
end

--- @param player LuaPlayer
function dashboard_migration.migrate(player, player_table)
  if player_table.panels then
    return
  end
  local panels = {}
  for _, group in pairs(groups) do
    panels[group.name] = { slots = {} }
  end
  player_table.panels = panels

  if player_table.placement then
    migrate_placement(player, player_table, panels)
  else
    migrate_slots(player, player_table, panels)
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
