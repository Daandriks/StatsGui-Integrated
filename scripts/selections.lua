--- The items, fluids and recipes that a player selected in Quick settings. Every one of them gets its own cell.
--- These lists are stored in the save, because the settings of Factorio cannot contain lists.
local selections = {}

local constants = require("constants")

local production_flow = require("scripts.production-flow")

--- @class Selection
--- @field list SelectionEntry[]
--- @field period uint? Index in `production_flow.periods`
--- @field quality string? For the whole list, "all" for every quality together

--- @class SelectionEntry
--- @field name string
--- @field quality string? "all" for every quality together
--- @field amount uint? Target per minute, or the minimum stock

--- @class SelectionType
--- @field elem_type "item"|"fluid"|"recipe"
--- @field has_period boolean?
--- @field entry_quality boolean? Whether every entry has its own quality

--- @type table<string, SelectionType>
selections.types = {
  items = { elem_type = "item", has_period = true, entry_quality = true },
  fluids = { elem_type = "fluid", has_period = true },
  recipes = { elem_type = "recipe" },
  science = { elem_type = "item", has_period = true },
  stock = { elem_type = "item", entry_quality = true },
}

--- @return table<string, Selection>
function selections.new()
  local result = {}
  for id, selection_type in pairs(selections.types) do
    result[id] = { list = {}, period = selection_type.has_period and production_flow.default_period or nil }
  end
  result.science.quality = "all"
  return result
end

--- Removes what does not exist anymore, for example after another mod was removed.
function selections.validate(player_table)
  local all = player_table.selections or selections.new()
  player_table.selections = all
  for id, selection in pairs(selections.new()) do
    all[id] = all[id] or selection
  end
  for id, selection in pairs(all) do
    local existing = prototypes[selections.types[id].elem_type]
    local function get_quality(quality)
      return quality and quality ~= "all" and not prototypes.quality[quality] and "all" or quality
    end
    selection.quality = get_quality(selection.quality)
    local list = {}
    for _, entry in ipairs(selection.list) do
      if existing[entry.name] then
        entry.quality = get_quality(entry.quality)
        list[#list + 1] = entry
      end
    end
    selection.list = list
  end
end

--- @param index uint The next free index adds an entry
--- @param name string? Nil removes the entry
function selections.set_entry(player_table, id, index, name)
  local list = player_table.selections[id].list
  local entry = list[index]
  if not name then
    table.remove(list, index)
  elseif entry then
    entry.name = name
  elseif #list < constants.selection_limit then
    list[#list + 1] = { name = name, quality = selections.types[id].entry_quality and "all" or nil }
  end
end

--- @return string[] names Science packs that a laboratory can use, in the order of the game
local function get_science_packs()
  local seen, names = {}, {}
  for _, lab in pairs(prototypes.get_entity_filtered({ { filter = "type", type = "lab" } })) do
    for _, name in pairs(lab.lab_inputs or {}) do
      local item = prototypes.item[name]
      if not seen[name] and item and not item.hidden then
        seen[name] = true
        names[#names + 1] = name
      end
    end
  end
  table.sort(names, function(a, b)
    local first, second = prototypes.item[a], prototypes.item[b]
    if first.subgroup.name ~= second.subgroup.name then
      return first.subgroup.order .. first.subgroup.name < second.subgroup.order .. second.subgroup.name
    elseif first.order ~= second.order then
      return first.order < second.order
    end
    return a < b
  end)
  return names
end

function selections.select_all_science(player_table)
  local list = {}
  for i, name in ipairs(get_science_packs()) do
    if i <= constants.selection_limit then
      list[i] = { name = name }
    end
  end
  player_table.selections.science.list = list
end

-- CELLS

--- What a cell with a product shows, in the order of `groups.lua`
--- @type table<string, "produced"|"consumed"|"net">
local flow_kinds = {
  ["item-production"] = "produced",
  ["item-consumption"] = "consumed",
  ["item-balance"] = "net",
  ["fluid-production"] = "produced",
  ["fluid-consumption"] = "consumed",
  ["science-produced"] = "produced",
  ["science-consumed"] = "consumed",
}

--- @param stat StatsGroupStat
--- @param offset uint
--- @return StatCell
local function new_empty_cell(stat, offset)
  return {
    key = stat.name .. "/none",
    stat = stat,
    offset = offset,
    empty = true,
    icon = "virtual-signal/signal-question-mark",
    width = constants.empty_width,
    name_width = stat.name_width,
  }
end

--- Adds the cells of a stat with a selection.
--- @param result StatCell[]
--- @param stat StatsGroupStat
--- @param offset uint
--- @param flow_cells table<string, StatCell[]> The cells in which the flows of a product are together
function selections.add_cells(result, player_table, stat, offset, flow_cells)
  local id, kind = stat.selection, flow_kinds[stat.name]
  if kind and flow_cells[id] then
    for _, cell in ipairs(flow_cells[id]) do
      cell.flows[#cell.flows + 1] = kind
      cell.key = cell.key .. "+" .. kind
      cell.width = cell.width + constants.flow_widths[kind]
      cell.value_width = cell.width
    end
    return
  end

  local selection, elem_type = player_table.selections[id], selections.types[id].elem_type
  local added = {}
  for i, entry in ipairs(selection.list) do
    if not stat.needs_amount or entry.amount then
      local quality = entry.quality or selection.quality
      local caption = prototypes[elem_type][entry.name].localised_name
      if stat.suffix then
        caption = { "", caption, " ", { stat.suffix } }
      end
      added[#added + 1] = {
        key = table.concat({ id, i, entry.name, quality or "", kind or stat.name }, "/"),
        stat = stat,
        offset = offset + i,
        elem_type = elem_type,
        name = entry.name,
        quality = quality,
        period = selection.period,
        amount = entry.amount,
        flows = kind and { kind },
        caption = caption,
        icon = elem_type .. "/" .. entry.name,
        width = kind and constants.flow_padding + constants.flow_widths[kind] or stat.width,
        name_width = kind and constants.product_name_width or constants.product_suffix_name_width,
      }
    end
  end
  if kind then
    flow_cells[id] = added
  end
  for _, cell in ipairs(added) do
    result[#result + 1] = cell
  end
  if #added == 0 then
    result[#result + 1] = new_empty_cell(stat, offset)
  end
end

return selections
