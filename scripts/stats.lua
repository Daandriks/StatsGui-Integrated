--- The value of every statistic in `groups.lua`, by name. Each function returns the value and whether it is a problem.
--- - Stats of a group with `electric_network` receive the flow of that network
--- - Other stats receive the player
--- A stat without a value returns `nil`, which is not the same as a value of 0.
--- @type table<string, fun(source: any): LocalisedString?, boolean?>
local stats = {}

local power_units = { " W", " kW", " MW", " GW", " TW", " PW" }

--- @param joules_per_tick double
local function format_power(joules_per_tick)
  local value = joules_per_tick * 60
  local unit = 1
  while value >= 999.5 and unit < #power_units do
    value = value / 1000
    unit = unit + 1
  end
  return string.format((unit > 1 and value < 99.95) and "%.1f" or "%.0f", value) .. power_units[unit]
end

--- Rounded down, so that a small shortage is never shown as 100%.
local function format_ratio(ratio)
  local percentage = math.floor(ratio * 1000 + 1e-6) / 10
  return string.format(percentage % 1 == 0 and "%d%%" or "%.1f%%", percentage), percentage
end

-- GENERAL

for _, name in pairs({ "research", "position", "evolution", "pollution", "playtime", "daytime" }) do
  -- These return `{ "", name, " = value", ... }`, the format of the original mod
  local sensor = require("scripts.sensor." .. name)
  stats[name] = function(player)
    local _, value = stats.split_caption(sensor(player))
    return value
  end
end

--- Splits a caption in the format `{ "", name, " = value", ... }` into its name and value.
--- Captions in any other format, which other mods can use, have no name.
--- @param caption LocalisedString?
--- @return LocalisedString? name
--- @return LocalisedString? value
function stats.split_caption(caption)
  if
    type(caption) ~= "table"
    or caption[1] ~= ""
    or type(caption[2]) ~= "table"
    or type(caption[3]) ~= "string"
    or string.sub(caption[3], 1, 3) ~= " = "
  then
    return nil, caption
  end
  local value = { "", string.sub(caption[3], 4) }
  for i = 4, #caption do
    value[#value + 1] = caption[i]
  end
  return caption[2], value
end

local get_pollution = stats.pollution
stats.pollution = function(player)
  -- Space platforms and some planets have no pollution
  return player.surface.pollutant_type and get_pollution(player) or nil
end

-- ELECTRICITY

stats["power-consumption"] = function(flow)
  return format_power(flow.total_transfer)
end

stats["available-power"] = function(flow)
  return format_power(flow.maximum_production)
end

stats["power-satisfaction"] = function(flow)
  if flow.maximum_consumption == 0 then
    return nil
  end
  local text, percentage = format_ratio(flow.total_transfer / flow.maximum_consumption)
  return text, percentage < 100
end

stats["power-utilization"] = function(flow)
  if flow.maximum_production == 0 then
    return nil
  end
  return (format_ratio(flow.total_transfer / flow.maximum_production))
end

stats["accumulator-charge"] = function(flow)
  if flow.accumulator_capacity == 0 then
    return nil
  end
  return (format_ratio(flow.accumulator_energy / flow.accumulator_capacity))
end

return stats
