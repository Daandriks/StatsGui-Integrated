--- The cells of every panel, which follow from the settings of a player. Almost every stat has one cell.
local cells = {}

local groups = require("groups")

--- @class StatCell
--- @field key string Unique within the panels of a player
--- @field value string The name of the calculation, with everything that changes the result
--- @field stat StatsGroupStat
--- @field offset uint Spreads stats that are not updated every second

--- @class CellNeeds What the visible cells of a player need
--- @field electric boolean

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
      offsets[stat.name] = offset
    end
  end
end

--- @return StatCell[]
local function get_group_cells(settings, group)
  local result = {}
  for _, stat in ipairs(group.stats) do
    if settings["show_" .. stat.name] then
      result[#result + 1] = { key = stat.name, value = stat.value, stat = stat, offset = offsets[stat.name] }
    end
  end
  return result
end

local function get_all(player_index, player_table)
  local entry = cache[player_index]
  if not entry then
    local settings = player_table.settings
    entry = { groups = {}, needs = { electric = false } }
    for _, group in ipairs(groups) do
      local list = get_group_cells(settings, group)
      entry.groups[group.name] = list
      if settings.show_dashboard and settings.groups[group.name] then
        for _, cell in pairs(list) do
          entry.needs.electric = entry.needs.electric or cell.stat.scope == "electric"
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

--- Has to be called after every change in the settings of a player.
function cells.invalidate(player_index, player_table)
  cache[player_index] = nil
  -- The latest results, see `metrics.lua`
  player_table.values = {}
end

return cells
