--- Decides where the panels are. A panel that was moved by the player has a placement, every other panel has a slot at the
--- default position of its group. Moving or resetting one panel never moves another panel. The slots at a position are only
--- assigned again after a change in the settings or in the interface of the game, never because of a value.
---
--- All dimensions are unscaled.
local panel_layout = {}

local mod_gui = require("__core__.lualib.mod-gui")

local constants = require("constants")
local groups = require("groups")

--- @class PanelSize
--- @field width double
--- @field height double

--- @class PanelPlace: PanelSize A place on the screen
--- @field x double
--- @field y double

--- @class PanelSlot: PanelSize
--- @field region string The default position for which the slot was assigned
--- @field structure string? The settings for which the slot was assigned
--- @field x double Distance to the start of the region
--- @field y double
--- @field vertical boolean
--- @field cascade uint? Set if there was no free place, a higher number is in front of a lower number

--- @class PanelPlacement
--- @field x double Distance to the nearest edge of the screen
--- @field y double
--- @field right boolean Whether `x` is the distance to the right edge
--- @field bottom boolean Whether `y` is the distance to the bottom edge

--- @class PanelRegion One of the default positions
--- @field right boolean Whether the panels start at the right
--- @field column boolean Whether the panels are placed below each other, instead of next to each other
--- @field x double Distance to the left or right edge of the screen
--- @field y double
--- @field width double Width next to the other parts of the interface
--- @field full_width double Width below the other parts of the interface
--- @field height double

--- @class PanelArea The screen and the interface of the game. Determined once per update.
--- @field screen_width double
--- @field screen_height double
--- @field scale double
--- @field context "normal"|"remote" Remote view has its own slots, because its interface is different
--- @field headers boolean
--- @field bar PanelPlace The mod button bar
--- @field button_zone PanelPlace The part of that bar that a moved panel cannot cover
--- @field block PanelPlace The block with the minimap
--- @field regions table<string, PanelRegion>
--- @field key string Changes if the interface changes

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

--- @class PanelColumns The columns of the vertical layout
--- @field count uint
--- @field rows uint Number of rows in each column
--- @field width uint Width of one column
--- @field name_width uint
--- @field value_width uint

--- As many rows below each other as the screen has space for. Names get the width that they need, if there is space for it.
--- @param rows { name_width: uint?, value_width: uint? }[]
--- @param header_height uint
--- @param available PanelSize
--- @return PanelColumns
local function get_columns(rows, header_height, available)
  local name_width, value_width = constants.vertical_name_width, constants.vertical_value_width
  for _, row in pairs(rows) do
    name_width = math.max(name_width, row.name_width or 0)
    value_width = math.max(value_width, row.value_width or 0)
  end
  local other_width = constants.vertical_width - constants.vertical_name_width - constants.vertical_value_width
  local min_width = other_width + constants.vertical_name_width + value_width
  local space = available.width - constants.vertical_padding
  local max_rows = math.floor((available.height - constants.vertical_padding - header_height) / constants.row_height)
  max_rows = math.max(constants.vertical_min_rows, max_rows)
  local count = math.ceil(#rows / max_rows)
  count = math.max(1, math.min(count, math.floor(space / min_width)))
  if count > 1 or name_width > constants.vertical_name_width then
    local max_name_width = math.floor(space / count) - other_width - value_width
    name_width = math.max(constants.vertical_name_width, math.min(name_width, max_name_width))
  end
  return {
    count = count,
    rows = math.max(1, math.ceil(#rows / count)),
    width = other_width + name_width + value_width,
    name_width = name_width,
    value_width = value_width,
  }
end

--- The space that a panel can use without covering the interface of the game.
--- @param panel DashboardPanel
--- @param area PanelArea
--- @return PanelSize
function panel_layout.get_available_size(panel, area)
  if panel.placement then
    -- The player decides what a moved panel can cover
    return { width = area.screen_width, height = area.screen_height - constants.quickbar_height }
  end
  local region = area.regions[panel.position]
  return { width = region.width, height = region.height - constants.quickbar_height }
end

--- The space next to the minimap, for a panel that does not fit below it.
--- @param panel DashboardPanel
--- @param area PanelArea
--- @param size PanelSize With the space at the default position
--- @return PanelSize? available Nil if the panel fits at its default position
function panel_layout.get_space_beside(panel, area, size)
  local region = area.regions[panel.position]
  if panel.placement or not region.column or size.height <= region.height then
    return nil
  end
  return {
    width = area.block.x - area.bar.x - area.bar.width,
    height = area.screen_height - area.block.y - constants.quickbar_height,
  }
end

--- @param available PanelSize
--- @return PanelSize size Without a handle outside of the panel
--- @return PanelColumns? columns Only for the vertical layout
function panel_layout.get_size(rows, vertical, header_width, available)
  if vertical then
    local header_height = header_width and constants.vertical_header_height or 0
    local columns = get_columns(rows, header_height, available)
    return {
      width = columns.width * columns.count + constants.vertical_padding,
      height = constants.vertical_padding + constants.row_height * columns.rows + header_height,
    },
      columns
  end
  local lines, width = panel_layout.split_rows(rows, header_width, available.width), 0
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

-- INTERFACE OF THE GAME
-- The size of a GUI element cannot be read, so the dimensions are calculated from what is shown.

--- @param characters string
--- @return table<string, boolean>
local function get_set(characters)
  local set = {}
  for character in string.gmatch(characters, ".") do
    set[character] = true
  end
  return set
end

local narrow_characters = get_set("iljtfrI.,:;'|!()[]1 ")
local wide_characters = get_set("mwMWOQGDH@%")

local function get_text_width(text)
  local width = 0
  -- Every match is one UTF-8 character
  for character in string.gmatch(text, "[%z\1-\127\194-\244][\128-\191]*") do
    if narrow_characters[character] then
      width = width + constants.narrow_character_width
    elseif wide_characters[character] then
      width = width + constants.wide_character_width
    else
      width = width + constants.character_width
    end
  end
  return width
end

--- @class ButtonBar
--- @field key string Changes if a button appears or disappears
--- @field width double
--- @field measured boolean
--- @field texts table<string, string> Translated texts
--- @field requests table<uint, string>

--- Buttons of other mods can have a text, which makes them wider.
--- @param bar ButtonBar
--- @return double width
--- @return boolean known Whether the text is known
local function get_button_width(player, bar, button)
  local text = button.type == "button" and button.caption or ""
  local known = true
  if type(text) == "table" then
    local key = serpent.line(text)
    if not bar.texts[key] then
      known = false
      local requested = false
      for _, requested_key in pairs(bar.requests) do
        requested = requested or requested_key == key
      end
      local id = not requested and player.request_translation(text)
      if id then
        bar.requests[id] = key
      end
    end
    text = bar.texts[key]
  end
  if text == "" then
    return constants.button_width, known
  end
  local width = text and get_text_width(text) or constants.unknown_text_width
  return math.max(constants.button_width, width + constants.button_text_padding), known
end

--- The width is kept until a button appears or disappears, or until the player changes the layout. This way, a button with a
--- changing text does not move the panels.
--- @return double
local function get_bar_width(player, player_table, buttons)
  local key = {}
  for _, button in pairs(buttons) do
    key[#key + 1] = button.visible and button.index or nil
  end
  key = table.concat(key, ",")
  --- @type ButtonBar
  local bar = player_table.button_bar
  if not bar or bar.key ~= key then
    bar = { key = key, measured = false, texts = {}, requests = {} }
    player_table.button_bar = bar
  end
  if not bar.measured then
    local width, measured = constants.button_bar_padding, true
    for _, button in pairs(buttons) do
      if button.visible then
        local button_width, known = get_button_width(player, bar, button)
        width, measured = width + button_width, measured and known
      end
    end
    bar.measured = measured
    if measured or not bar.width then
      bar.width = width
    end
    if measured then
      bar.texts, bar.requests = {}, {}
    end
  end
  return bar.width
end

--- Measures the mod button bar again at the next update.
function panel_layout.remeasure_bar(player_table)
  local bar = player_table.button_bar
  if bar then
    bar.measured, bar.texts, bar.requests = false, {}, {}
  end
end

--- @param e EventData.on_string_translated
--- @return boolean handled
function panel_layout.on_string_translated(player_table, e)
  local bar = player_table.button_bar
  local key = bar and bar.requests[e.id]
  if not key then
    return false
  end
  bar.requests[e.id] = nil
  bar.texts[key] = e.result
  return true
end

--- Whether remote view shows the list of surfaces, which is at the left of the mod button bar.
--- @param player LuaPlayer
local function has_surface_list(player)
  if not player.game_view_settings.show_surface_list then
    return false
  end
  local force = player.force
  if force.is_space_platforms_unlocked() or next(force.platforms) then
    return true
  end
  local count = 0
  for name in pairs(prototypes.space_location) do
    if force.is_space_location_unlocked(name) then
      count = count + 1
    end
  end
  for _, surface in pairs(game.surfaces) do
    if not surface.planet and not surface.platform and not force.get_surface_hidden(surface) then
      count = count + 1
    end
  end
  return count > 1
end

--- @param player LuaPlayer
--- @return PanelPlace bar The mod button bar
--- @return PanelPlace button_zone
local function get_bar(player, player_table, remote)
  local buttons = mod_gui.get_button_flow(player).children
  local x = 0
  if remote then
    x = has_surface_list(player) and constants.remote_view_left or constants.remote_view_border
  end
  local y, height = remote and constants.remote_view_top or 0, constants.button_bar_height
  return { x = x, y = y, width = get_bar_width(player, player_table, buttons), height = height },
    { x = x, y = y, width = constants.button_bar_padding + constants.button_width * #buttons, height = height }
end

--- @param player LuaPlayer
--- @return PanelPlace
local function get_block(player, screen_width, remote)
  local view, height = player.game_view_settings, 0
  if view.show_research_info then
    height = height + constants.block_research
  end
  if view.show_side_menu then
    height = height + constants.block_buttons
  end
  if view.show_minimap then
    height = height + constants.block_minimap
  end
  local pins = view.show_pins_gui and #player.get_pins() or 0
  if pins > 0 then
    height = height + constants.block_pins_padding + constants.block_pin * math.min(pins, constants.block_pins_max)
  end
  if remote and view.show_map_view_options then
    height = height + constants.block_map_options
  end
  if height > 0 then
    height = height + constants.block_padding
  end
  local width = constants.side_panel_width + (remote and constants.remote_view_border or 0)
  return { x = screen_width - width, y = remote and constants.remote_view_top or 0, width = width, height = height }
end

--- @param player LuaPlayer
--- @return PanelArea
function panel_layout.get_area(player, player_table)
  local settings = player_table.settings
  local width, height, scale = panel_layout.get_screen_size(player)
  local remote = player.controller_type == defines.controllers.remote
  local bar, button_zone = get_bar(player, player_table, remote)
  local block = get_block(player, width, remote)
  local edge, top = remote and constants.remote_view_border or 0, bar.y
  local bar_right, block_bottom = bar.x + bar.width, block.y + block.height

  local top_right_y = top
  local lines = (settings.adjust_for_ups and 1 or 0) + (settings.adjust_for_clock and 1 or 0)
  if lines > 0 and not remote then
    top_right_y = constants.indicator_margin + lines * constants.indicator_line_height
  end

  --- @type table<string, PanelRegion>
  local regions = {
    ["top-left"] = {
      right = false,
      column = false,
      x = bar_right,
      y = top,
      width = block.x - bar_right,
      full_width = width - edge - bar_right,
    },
    ["top-right"] = {
      right = true,
      column = false,
      x = block.width,
      y = top_right_y,
      width = block.x - bar_right,
      full_width = block.x - edge,
    },
    ["left-side"] = {
      right = false,
      column = true,
      x = bar.x,
      -- A horizontal panel next to the bar is slightly higher than the bar
      y = top + constants.line_height,
      width = block.x - bar.x,
      full_width = width - edge - bar.x,
    },
    ["right-side"] = {
      right = true,
      column = true,
      x = edge,
      y = block_bottom,
      width = width - 2 * edge,
      full_width = width - 2 * edge,
    },
  }
  for _, region in pairs(regions) do
    region.height = height - region.y
  end
  return {
    context = remote and "remote" or "normal",
    headers = settings.show_group_headers,
    screen_width = width,
    screen_height = height,
    scale = scale,
    bar = bar,
    button_zone = button_zone,
    block = block,
    regions = regions,
    key = string.format("%d,%d,%d,%d,%d,%d", width, height, bar.x, bar_right, block_bottom, top_right_y),
  }
end

-- POSITION

--- @param slot PanelSlot
--- @param area PanelArea
--- @return PanelPlace
local function get_slot_place(slot, area)
  local region = area.regions[slot.region]
  return {
    x = region.right and area.screen_width - region.x - slot.x - slot.width or region.x + slot.x,
    y = region.y + slot.y,
    width = slot.width,
    height = slot.height,
    vertical = slot.vertical,
    right = region.right,
    cascade = slot.cascade,
  }
end

--- The position of a panel on the screen. Never outside of the screen.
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
    local region = area.regions[slot.region]
    place = { x = region.x + slot.x, y = region.y + slot.y, right = region.right, bottom = false }
  end
  local max_x, max_y = area.screen_width - size.width, area.screen_height - size.height
  local x = clamp(place.right and max_x - place.x or place.x, max_x)
  local y = clamp(place.bottom and max_y - place.y or place.y, max_y)
  -- Quick settings is opened from the mod button bar, so a moved panel cannot cover it
  local zone = area.button_zone
  if overlaps({ x = x, y = y, width = size.width, height = size.height }, zone) then
    y = zone.y + zone.height
  end
  return x, y, place.right, place.bottom
end

--- Whether a panel covers the information that the game shows below the minimap while the player points at an entity.
--- @param area PanelArea
--- @return boolean
function panel_layout.covers_entity_info(panel, area)
  if panel.placement or panel.position ~= "right-side" then
    return false
  end
  local block = area.block
  local top = block.y + block.height
  return overlaps(
    get_slot_place(panel.slots[area.context], area),
    { x = block.x, y = top, width = block.width, height = area.screen_height - top }
  )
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

--- The places of the other panels and of the interface of the game, on the screen.
local function get_used_places(panels, name, area)
  local used = { area.bar, area.block }
  for other_name, panel in pairs(panels) do
    if other_name ~= name and panel.enabled then
      local slot = panel.slots[area.context]
      if panel.placement then
        local x, y, right = panel_layout.get_position(panel, area, panel.size)
        used[#used + 1] = {
          x = x,
          y = y,
          width = panel.size.width,
          height = panel.size.height,
          vertical = panel.layout == "vertical",
          right = right,
        }
      elseif slot then
        used[#used + 1] = get_slot_place(slot, area)
      end
    end
  end
  return used
end

local function is_free(slot, used, area, width, height, min_y)
  if slot.x < 0 or slot.y < (min_y or 0) or slot.y + slot.height > height then
    return false
  end
  -- A panel can be wider than the available space
  if slot.x > 0 and slot.x + slot.width > width then
    return false
  end
  local place = get_slot_place(slot, area)
  if place.x < 0 then
    return false
  end
  for _, other in pairs(used) do
    if overlaps(place, other) then
      return false
    end
  end
  return true
end

local function new_slot(panel, x, y)
  return {
    region = panel.position,
    structure = panel.structure,
    x = x,
    y = y,
    width = panel.size.width,
    height = panel.size.height,
    vertical = panel.layout == "vertical",
  }
end

--- @param min_y double? Also searches above the region, as low as possible
--- @return PanelSlot?
local function find_free_slot(panel, used, area, width, height, min_y)
  local region = area.regions[panel.position]
  local xs, ys = { 0 }, { 0 }
  for _, other in pairs(used) do
    xs[#xs + 1] = region.right and area.screen_width - region.x - other.x or other.x + other.width - region.x
    ys[#ys + 1] = other.y + other.height - region.y
  end
  if min_y then
    ys[#ys + 1] = height - panel.size.height
  end
  local best, best_first, best_second
  for _, x in pairs(xs) do
    for _, y in pairs(ys) do
      -- The direction only depends on the position, not on the layout of the panel
      local first, second = region.column and x or y, region.column and (min_y and -y or y) or x
      if not best or first < best_first or (first == best_first and second < best_second) then
        local slot = new_slot(panel, x, y)
        if is_free(slot, used, area, width, height, min_y) then
          best, best_first, best_second = slot, first, second
        end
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
  -- At the left, unless the panel has no header and stays at the left edge
  local left = area.headers or place.right
  return { x = left and place.x or place.x + place.width - size, y = place.y, width = size, height = place.height }
end

--- Without enough space, panels are in front of each other. The interface of the game always comes first, and the handles of
--- the other panels stay visible if possible.
--- @return PanelSlot
local function find_cascade_slot(panel, used, area)
  local region = area.regions[panel.position]
  local best, best_cost
  local cascade, handles = 1, {}
  for i, other in pairs(used) do
    handles[i] = get_handle(other, area)
    cascade = math.max(cascade, (other.cascade or 0) + 1)
  end
  local quickbar = {
    x = 0,
    y = area.screen_height - constants.quickbar_height,
    width = area.screen_width,
    height = constants.quickbar_height,
  }
  local step = constants.cascade_step
  local xs = {}
  for x = 0, math.max(0, region.full_width - panel.size.width), step do
    xs[#xs + 1] = x
  end
  -- Directly next to the minimap or the mod button bar, because a wide panel can only just fit there
  xs[#xs + 1] = region.right and area.screen_width - region.x - area.block.x
    or area.bar.x + area.bar.width - region.x
  local ys = {}
  for y = 0, math.max(0, region.height - panel.size.height), step do
    ys[#ys + 1] = y
  end
  if region.column then
    -- Next to the minimap or the mod button bar
    for y = area.bar.y - region.y, -1, step do
      ys[#ys + 1] = y
    end
  end
  for _, y in ipairs(ys) do
    for _, x in ipairs(xs) do
      local slot = new_slot(panel, x, y)
      slot.cascade = cascade
      local place = get_slot_place(slot, area)
      -- A panel that does not fit is moved back onto the screen, see `get_position`
      place.x = clamp(place.x, area.screen_width - place.width)
      place.y = clamp(place.y, area.screen_height - place.height)
      -- Even the smallest overlap with the interface of the game weighs more than all overlap between panels
      local cost = 1e9 * (get_overlap(place, area.bar) + get_overlap(place, area.block))
      if overlaps(place, quickbar) then
        cost = cost + 1e8
      end
      for i, other in pairs(used) do
        -- The first two are the interface of the game
        if i > 2 then
          local covered = get_overlap(place, handles[i])
          cost = cost + get_overlap(place, other) + 100 * covered
          if covered >= handles[i].width * handles[i].height then
            -- This panel could not be moved anymore
            cost = cost + 1e7
          end
        end
      end
      if not best or cost < best_cost then
        best, best_cost = slot, cost
      end
    end
  end
  return best
end

--- Gives every panel that was not moved by the player a slot at its default position.
---
--- - Moving a panel, or resetting only that panel, never moves another panel
--- - A change in the settings of a panel, or in the interface of the game, for example another pin, assigns every slot again.
---   This closes the gaps, and the result does not depend on the order of the changes
--- @param panels table<string, DashboardPanel>
--- @param area PanelArea
--- @return boolean changed
function panel_layout.arrange(player_table, panels, area)
  local context = area.context
  -- Whether the slots have to be assigned again
  local outdated = { normal = false, remote = false }

  local environment = player_table.environment or {}
  player_table.environment = environment
  if environment[context] and environment[context] ~= area.key then
    outdated[context] = true
  end
  environment[context] = area.key

  for _, panel in pairs(panels) do
    local slot = panel.slots[context]
    if panel.placement then
      panel.slots = {}
    elseif not panel.enabled then
      for slot_context in pairs(panel.slots) do
        outdated[slot_context] = true
      end
      panel.slots, panel.reset = {}, nil
    elseif not slot then
      if not (panel.reset and panel.reset[context]) then
        outdated[context] = true
      end
    elseif slot.region ~= panel.position or (slot.structure and slot.structure ~= panel.structure) then
      outdated[context] = true
    else
      slot.structure = panel.structure
      slot.width, slot.height = panel.size.width, panel.size.height
      slot.vertical = panel.layout == "vertical"
      -- Places of an older version can be in front of the interface of the game
      local place = get_slot_place(slot, area)
      if not slot.cascade and (overlaps(place, area.bar) or overlaps(place, area.block)) then
        outdated[context] = true
      end
    end
  end

  for _, panel in pairs(panels) do
    for slot_context in pairs(panel.slots) do
      if outdated[slot_context] then
        panel.slots[slot_context] = nil
      end
    end
  end

  local changed = false
  for _, group in ipairs(groups) do
    local panel = panels[group.name]
    if panel.enabled and not panel.placement and not panel.slots[context] then
      local region = area.regions[panel.position]
      local used = get_used_places(panels, group.name, area)
      panel.slots[context] =
        -- Only in front of the quickbar or below the other parts of the interface if there is no other place
        find_free_slot(panel, used, area, region.width, region.height - constants.quickbar_height)
        or find_free_slot(panel, used, area, region.width, region.height)
        or find_free_slot(panel, used, area, region.full_width, region.height)
        -- Next to the minimap or the mod button bar if there is not enough space below it
        or (region.column and find_free_slot(panel, used, area, region.full_width, region.height, area.bar.y - region.y))
        or find_cascade_slot(panel, used, area)
      if panel.reset then
        panel.reset[context] = nil
      end
      changed = true
    end
  end
  return changed
end

return panel_layout
