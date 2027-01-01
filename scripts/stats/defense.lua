local counters = require("scripts.counters")
local format = require("scripts.format")
local production_flow = require("scripts.production-flow")
local scan = require("scripts.scan")

--- @type table<string, StatFunction>
local stats = {}

-- ALERTS

--- The alerts of Factorio are different for every player.
--- @return table<defines.alert_type, Alert[]>
local function get_alerts(surface, context)
  return context.player.get_alerts({ surface = surface })[surface.index] or {}
end

stats["under-attack"] = function(surface, context)
  local count, seen = 0, {}
  for _, alert in pairs(get_alerts(surface, context)[defines.alert_type.entity_under_attack] or {}) do
    local target = alert.target
    if target and target.valid and not (target.unit_number and seen[target.unit_number]) then
      count = count + 1
      seen[target.unit_number or count] = true
    end
  end
  return format.short(count), count > 0
end

local military_alerts = {
  { type = defines.alert_type.entity_under_attack, locale = "statsgui.alert-under-attack" },
  { type = defines.alert_type.entity_destroyed, locale = "statsgui.alert-destroyed" },
  { type = defines.alert_type.turret_out_of_ammo, locale = "statsgui.alert-no-ammo" },
  { type = defines.alert_type.turret_fire, locale = "statsgui.alert-turret-fire" },
}

stats["military-alerts"] = function(surface, context)
  local alerts, count, detail = get_alerts(surface, context), 0, { "" }
  for _, kind in ipairs(military_alerts) do
    local amount = #(alerts[kind.type] or {})
    count = count + amount
    detail[#detail + 1] = { "", #detail > 1 and "\n" or "", { kind.locale, amount } }
  end
  return format.short(count), count > 0, detail
end

-- BUILDINGS

stats["buildings-lost"] = function(surface, context)
  return format.count(counters.get_lost_buildings(context.force, surface))
end

stats["turrets-no-ammo"] = function(surface, context)
  local turrets = scan.get("turrets", context.force, surface)
  if turrets then
    return format.short(turrets.empty), turrets.empty > 0
  end
end

stats["damaged-buildings"] = function(surface, context)
  local buildings = scan.get("damage", context.force, surface)
  if buildings then
    return format.short(buildings.damaged), nil, { "statsgui.exact", format.exact(buildings.damaged) }
  end
end

-- ENEMIES

-- "turret" is the type of worms
local enemy_types = { ["unit"] = true, ["spider-unit"] = true, ["segmented-unit"] = true, ["turret"] = true }
local nest_types = { ["unit-spawner"] = true }

--- @param types table<string, boolean>
--- @param read fun(statistics: LuaFlowStatistics, name: string, total: double): double
local function sum_kills(surface, context, types, read)
  local statistics = context.force.get_kill_count_statistics(surface)
  local sum = 0
  for name, total in pairs(statistics.input_counts) do
    local prototype = prototypes.entity[name]
    if prototype and types[prototype.type] then
      sum = sum + read(statistics, name, total)
    end
  end
  return sum
end

local function read_total(_, _, total)
  return total
end

local function read_per_minute(statistics, name)
  return production_flow.get(statistics, name, "input", production_flow.default_period)
end

stats["enemies-killed"] = function(surface, context)
  return format.count(sum_kills(surface, context, enemy_types, read_total))
end

stats["enemies-killed-rate"] = function(surface, context)
  local kills = sum_kills(surface, context, enemy_types, read_per_minute)
  return format.short(kills) .. "/min", nil, { "statsgui.exact", format.exact(kills) }
end

stats["nests-destroyed"] = function(surface, context)
  return format.count(sum_kills(surface, context, nest_types, read_total))
end

-- AMMUNITION

--- @type string[]?
local ammo_items

local function get_ammo_items()
  if not ammo_items then
    ammo_items = {}
    for name in pairs(prototypes.get_item_filtered({ { filter = "type", type = "ammo" } })) do
      ammo_items[#ammo_items + 1] = name
    end
  end
  return ammo_items
end

stats["ammo-consumption"] = function(surface, context)
  local statistics = context.force.get_item_production_statistics(surface)
  local sum = 0
  for _, name in pairs(get_ammo_items()) do
    sum = sum + production_flow.get(statistics, name, "output", production_flow.default_period, nil, true)
  end
  return format.short(sum) .. "/min", nil, { "statsgui.exact", format.exact(sum) }
end

stats["artillery-range"] = function(force)
  return format.bonus(force.artillery_range_modifier)
end

return stats
