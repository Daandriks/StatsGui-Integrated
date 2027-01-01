--- Decides where the panels are. A panel that was moved by the player has a placement, every other panel has a slot near
--- the default corner of the screen. Only the panel that changes gets another slot, so the other panels never move.
---
--- All dimensions are unscaled.
local panel_layout = {}

local mod_gui = require("__core__.lualib.mod-gui")

local constants = require("constants")

--- @class PanelSize
--- @field width double
--- @field height double

--- @class PanelSlot: PanelSize
--- @field x double Distance to the default corner
--- @field y double
--- @field vertical boolean
--- @field cascade uint? Set if there was no free place, a higher number is in front of a lower number

--- @class PanelPlacement
--- @field x double Distance to the nearest edge of the screen
--- @field y double
--- @field right boolean Whether `x` is the distance to the right edge
--- @field bottom boolean Whether `y` is the distance to the bottom edge

--- @class PanelArea The screen, and the space for the slots. Determined once per update.
--- @field screen_width double
--- @field screen_height double
--- @field scale double
--- @field zone { x: double, y: double, width: double, height: double } The mod button bar
--- @field context "normal"|"remote" Remote view has its own slots, because there is less space
--- @field right boolean Whether the slots start at the right
--- @field x double Distance of the slots to the edge of the screen
--- @field y double
--- @field width double Width next to the mod button bar
--- @field full_width double Width below the mod button bar
--- @field height double
--- @field headers boolean

-- SIZE

--- @return uint? width Width of the name in the horizontal layout, nil if the headers are not shown
function panel_layout.get_header_width(settings, group)
  return settings.show_group_headers and (group.header_width or constants.header_width) or nil
end

--- @param rows { width: uint, icon: SpritePath? }[]
--- @param header_width uint?
--- @return uint width
local function get_line_width(rows, header_width)
  local width = 18 + (header_width and header_width + 8 or 0)
  for _, row in pairs(rows) do
    width = width + row.width + (row.icon and 46 or 18)
  end
  return width
end

--- Splits rows that are too wide together into multiple lines. Only the first line has a header.
function panel_layout.split_rows(rows, header_width, available_width)
  local lines = { {} }
  for _, row in pairs(rows) do
    local line = lines[#lines]
    line[#line + 1] = row
    if #line > 1 and get_line_width(line, #lines == 1 and header_width or nil) > available_width then
      line[#line] = nil
      lines[#lines + 1] = { row }
    end
  end
  return lines
end

--- @return PanelSize size Without a handle outside of the panel
function panel_layout.get_size(rows, vertical, header_width, available_width)
  if vertical then
    return { width = constants.vertical_width + 24, height = 24 + 32 * #rows + (header_width and 36 or 0) }
  end
  local lines, width = panel_layout.split_rows(rows, header_width, available_width), 0
  for i, line in pairs(lines) do
    width = math.max(width, get_line_width(line, i == 1 and header_width or nil))
  end
  return { width = width, height = constants.line_height * #lines }
end

-- POSITION

local function clamp(value, max)
  return math.max(0, math.min(value, max))
end

local function overlaps(a, b)
  return a.x < b.x + b.width and b.x < a.x + a.width and a.y < b.y + b.height and b.y < a.y + a.height
end

local function get_overlap(a, b)
  local width = math.min(a.x + a.width, b.x + b.width) - math.max(a.x, b.x)
  local height = math.min(a.y + a.height, b.y + b.height) - math.max(a.y, b.y)
  return width > 0 and height > 0 and width * height or 0
end

--- @param player LuaPlayer
--- @return double width
--- @return double height
--- @return double scale
function panel_layout.get_screen_size(player)
  local scale, resolution = player.display_scale, player.display_resolution
  return resolution.width / scale, resolution.height / scale, scale
end

--- The place of the mod button bar. Quick settings is opened from here, so the panels do not cover it.
local function get_button_zone(player)
  local remote = player.controller_type == defines.controllers.remote
  return {
    x = remote and constants.remote_view_left or 0,
    y = remote and constants.remote_view_top or 0,
    width = 16 + constants.button_width * #mod_gui.get_button_flow(player).children,
    height = constants.button_bar_height,
  }
end

--- @param player LuaPlayer
--- @return PanelArea
function panel_layout.get_area(player, settings)
  local width, height, scale = panel_layout.get_screen_size(player)
  local remote = player.controller_type == defines.controllers.remote
  local zone = get_button_zone(player)
  local area = {
    context = remote and "remote" or "normal",
    right = settings.position == "right",
    headers = settings.show_group_headers,
    screen_width = width,
    screen_height = height,
    scale = scale,
    zone = zone,
  }
  if not area.right then
    area.x, area.y = 0, constants.default_left_top + zone.y
    area.width = width - constants.side_panel_width
    area.full_width = area.width
  else
    area.x, area.y = constants.side_panel_width, 0
    if remote then
      area.x, area.y = area.x + constants.remote_view_border, constants.remote_view_top
    else
      local lines = (settings.adjust_for_ups and 1 or 0) + (settings.adjust_for_clock and 1 or 0)
      if lines > 0 then
        area.y = constants.indicator_margin + lines * constants.indicator_line_height
      end
    end
    area.full_width = width - area.x - zone.x
    area.width = area.full_width - zone.width
  end
  area.height = height - area.y
  return area
end

--- Identifies everything that can change the place of all panels at once.
--- @param area PanelArea
--- @return string
function panel_layout.get_environment_key(settings, area)
  return table.concat({
    math.floor(area.screen_width),
    math.floor(area.screen_height),
    math.floor(area.width),
    settings.position,
    settings.layout,
    tostring(settings.show_group_headers),
  }, ",")
end

--- The position of a panel on the screen. Never outside of the screen or in front of the mod button bar.
--- @param area PanelArea
--- @param size PanelSize
--- @return double x
--- @return double y
--- @return boolean right Whether the right edge stays at its place if the size changes
--- @return boolean bottom Whether the bottom edge stays at its place if the size changes
function panel_layout.get_position(panel, area, size)
  local place = panel.placement
  if not place then
    local slot = panel.slots[area.context]
    place = { x = area.x + slot.x, y = area.y + slot.y, right = area.right, bottom = false }
  end
  local max_x, max_y = area.screen_width - size.width, area.screen_height - size.height
  local x = clamp(place.right and max_x - place.x or place.x, max_x)
  local y = clamp(place.bottom and max_y - place.y or place.y, max_y)
  local zone = area.zone
  if overlaps({ x = x, y = y, width = size.width, height = size.height }, zone) then
    y = zone.y + zone.height
  end
  return x, y, place.right, place.bottom
end

--- Describes a position as the distance to the edges of the screen, so that it stays valid on another screen.
--- @param area PanelArea
--- @param size PanelSize
--- @param right boolean? The nearest edge by default
--- @param bottom boolean? The nearest edge by default
--- @return PanelPlacement
function panel_layout.get_placement(area, x, y, size, right, bottom)
  local max_x, max_y = area.screen_width - size.width, area.screen_height - size.height
  x, y = clamp(x, max_x), clamp(y, max_y)
  if right == nil then
    right = max_x - x < x
  end
  if bottom == nil then
    bottom = max_y - y < y
  end
  return { x = right and max_x - x or x, y = bottom and max_y - y or y, right = right, bottom = bottom }
end

-- SLOTS

--- The places of the mod button bar and the other panels, relative to the default corner. Hidden panels keep their place.
local function get_used_places(panels, name, area)
  local zone = area.zone
  local used = {
    {
      x = area.right and area.screen_width - area.x - zone.x - zone.width or zone.x - area.x,
      y = zone.y - area.y,
      width = zone.width,
      height = zone.height,
    },
  }
  for other_name, panel in pairs(panels) do
    if other_name ~= name then
      if not panel.placement then
        used[#used + 1] = panel.slots[area.context]
      elseif panel.size then
        local size = panel.size
        local x, y = panel_layout.get_position(panel, area, size)
        used[#used + 1] = {
          x = area.right and area.screen_width - area.x - x - size.width or x - area.x,
          y = y - area.y,
          width = size.width,
          height = size.height,
          vertical = panel.layout == "vertical",
        }
      end
    end
  end
  return used
end

local function is_free(place, used, width, height)
  if place.x < 0 or place.y < 0 or place.y + place.height > height then
    return false
  end
  -- A panel can be wider than the available space
  if place.x > 0 and place.x + place.width > width then
    return false
  end
  for _, other in pairs(used) do
    if overlaps(place, other) then
      return false
    end
  end
  return true
end

--- @return PanelSlot?
local function find_free_slot(size, vertical, used, width, height)
  local xs, ys = { 0 }, { 0 }
  for _, other in pairs(used) do
    xs[#xs + 1] = other.x + other.width
    ys[#ys + 1] = other.y + other.height
  end
  local best, best_first, best_second
  for _, x in pairs(xs) do
    for _, y in pairs(ys) do
      local slot = { x = x, y = y, width = size.width, height = size.height, vertical = vertical }
      -- Horizontal panels fill rows, vertical panels fill columns
      local first, second = vertical and x or y, vertical and y or x
      if
        (not best or first < best_first or (first == best_first and second < best_second))
        and is_free(slot, used, width, height)
      then
        best, best_first, best_second = slot, first, second
      end
    end
  end
  return best
end

--- The part with which a panel is moved.
local function get_handle(place, area)
  local size = constants.handle_reach
  if place.vertical then
    local y = area.headers and place.y or place.y + place.height - size
    return { x = place.x, y = y, width = place.width, height = size }
  end
  -- At the left, or at the side away from the corner if there is no header
  local near = area.headers and not area.right
  return { x = near and place.x or place.x + place.width - size, y = place.y, width = size, height = place.height }
end

--- Without enough space, panels are in front of each other. Keeps the handles of the other panels visible if possible.
--- @return PanelSlot
local function find_cascade_slot(size, vertical, used, area)
  local best, best_cost
  local cascade = 1
  local handles = {}
  for i, other in pairs(used) do
    handles[i] = get_handle(other, area)
    cascade = math.max(cascade, (other.cascade or 0) + 1)
  end
  local step = constants.cascade_step
  for y = 0, math.max(0, area.height - size.height), step do
    for x = 0, math.max(0, area.width - size.width), step do
      local slot = { x = x, y = y, width = size.width, height = size.height, vertical = vertical, cascade = cascade }
      local cost = 0
      for i, other in pairs(used) do
        local handle = handles[i]
        local covered = get_overlap(slot, handle)
        cost = cost + get_overlap(slot, other) + 100 * covered
        if covered >= handle.width * handle.height then
          -- This panel could not be moved anymore
          cost = cost + 1e7
        end
      end
      if not best or cost < best_cost then
        best, best_cost = slot, cost
      end
    end
  end
  return best
end

--- Gives a panel a slot if it has none, or if it does not fit in its slot anymore.
--- @param size PanelSize
--- @param vertical boolean
--- @return boolean changed
function panel_layout.assign_slot(panels, name, area, size, vertical)
  local panel = panels[name]
  local slot = panel.slots[area.context]
  if slot and slot.width == size.width and slot.height == size.height then
    return false
  end
  local used = get_used_places(panels, name, area)
  if slot then
    local resized = { x = slot.x, y = slot.y, width = size.width, height = size.height, vertical = vertical }
    if is_free(resized, used, area.full_width, area.height) then
      panel.slots[area.context] = resized
      return true
    end
  end
  panel.slots[area.context] =
    -- Only in front of the quickbar or below the mod button bar if there is no other place
    find_free_slot(size, vertical, used, area.width, area.height - constants.quickbar_height)
    or find_free_slot(size, vertical, used, area.width, area.height)
    or find_free_slot(size, vertical, used, area.full_width, area.height)
    or find_cascade_slot(size, vertical, used, area)
  return true
end

return panel_layout
