--- The cells of every panel, which follow from the settings of a player. Almost every stat has one cell, a stat with a
--- selection has a cell for every selected product.
local cells = {}

local groups = require("groups")

local selections = require("scripts.selections")

--- @class StatCell
--- @field key string Unique within the panels of a player
--- @field value string The name of the calculation, with everything that changes the result
--- @field stat StatsGroupStat
--- @field offset uint Spreads stats that are not updated every second
--- @field icon SpritePath
--- @field width uint
--- @field name_width uint?
--- @field value_width uint?
--- @field empty boolean? Whether the player still has to select something
--- @field caption LocalisedString? The name, if that is not the name of the stat
--- @field elem_type "item"|"fluid"|"recipe"|nil
--- @field name string? Of the item, fluid or recipe
--- @field quality string?
--- @field period uint?
--- @field amount uint?
--- @field flows ("produced"|"consumed"|"net")[]?

--- @class CellNeeds What the visible cells of a player need
--- @field electric boolean
--- @field scans table<string, boolean>

-- Only follows from what is in `storage`, so this does not have to be stored
--- @type table<uint, { groups: table<string, StatCell[]>, needs: CellNeeds }>
local cache = {}

--- @type table<string, uint>
local offsets = {}
do
  local offset = 0
  for _, group in ipairs(groups) do
    for _, stat in ipairs(group.stats) do
      offset = offset + 1
      local shared = stat.reads and "reads/" .. stat.reads
      offsets[stat.name] = shared and offsets[shared] or offset
      if shared then
        offsets[shared] = offsets[stat.name]
      end
    end
  end
end

--- @return StatCell[]
local function get_group_cells(player_table, group)
  local result, flow_cells = {}, {}
  for _, stat in ipairs(group.stats) do
    if player_table.settings["show_" .. stat.name] then
      if stat.selection then
        selections.add_cells(result, player_table, stat, offsets[stat.name], flow_cells)
      else
        result[#result + 1] = {
          key = stat.name,
          stat = stat,
          offset = offsets[stat.name],
          icon = stat.icon,
          width = stat.width,
          name_width = stat.name_width,
        }
      end
    end
  end
  for _, cell in ipairs(result) do
    cell.value = cell.stat.value
    if cell.name then
      cell.value = table.concat({
        cell.stat.value,
        cell.elem_type,
        cell.name,
        cell.quality or "",
        cell.period or "",
        cell.amount or "",
        table.concat(cell.flows or {}, "+"),
      }, "/")
    end
  end
  return result
end

local function get_all(player_index, player_table)
  local entry = cache[player_index]
  if not entry then
    local settings = player_table.settings
    local needs = { electric = false, scans = {} }
    entry = { groups = {}, needs = needs }
    for _, group in ipairs(groups) do
      local list = get_group_cells(player_table, group)
      entry.groups[group.name] = list
      if settings.show_dashboard and settings.groups[group.name] then
        for _, cell in pairs(list) do
          needs.electric = needs.electric or cell.stat.scope == "electric"
          if cell.stat.scan then
            needs.scans[cell.stat.scan] = true
          end
        end
      end
    end
    cache[player_index] = entry
  end
  return entry
end

--- The cells of a group, also if the group is hidden.
--- @return StatCell[]
function cells.get(player_index, player_table, group)
  return get_all(player_index, player_table).groups[group.name]
end

--- @return CellNeeds
function cells.get_needs(player_index, player_table)
  return get_all(player_index, player_table).needs
end

--- Has to be called after every change in the settings or the selections of a player.
function cells.invalidate(player_index, player_table)
  cache[player_index] = nil
  -- The latest results, see `metrics.lua`
  player_table.values = {}
end

return cells
