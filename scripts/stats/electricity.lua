local format = require("scripts.format")

--- These receive the flow of the electric network of the player.
--- @type table<string, StatFunction>
local stats = {}

stats["power-consumption"] = function(flow)
  return format.power(flow.total_transfer)
end

stats["available-power"] = function(flow)
  return format.power(flow.maximum_production)
end

stats["power-satisfaction"] = function(flow)
  if flow.maximum_consumption == 0 then
    return nil
  end
  local text, percentage = format.ratio(flow.total_transfer / flow.maximum_consumption)
  return text, percentage < 100
end

stats["power-utilization"] = function(flow)
  if flow.maximum_production == 0 then
    return nil
  end
  return (format.ratio(flow.total_transfer / flow.maximum_production))
end

stats["accumulator-charge"] = function(flow)
  if flow.accumulator_capacity == 0 then
    return nil
  end
  return (format.ratio(flow.accumulator_energy / flow.accumulator_capacity))
end

stats["power-reserve"] = function(flow)
  return format.power(math.max(0, flow.maximum_production - flow.total_transfer))
end

local function get_charging_rate(flow)
  return flow.tertiary_demand * flow.tertiary_demand_usage
end

local function get_discharging_rate(flow)
  return flow.tertiary_output * flow.tertiary_output_usage
end

stats["battery-runtime"] = function(flow, _, _, state)
  local rate = get_discharging_rate(flow) - get_charging_rate(flow)
  -- Average of the last seconds
  state.rate = state.rate and state.rate + (rate - state.rate) * 0.3 or rate
  -- Less than one watt is a rounding difference
  if flow.accumulator_energy > 0 and state.rate * 60 >= 1 and rate > 0 then
    return format.estimated_time(flow.accumulator_energy / state.rate)
  end
end

stats["stored-energy"] = function(flow)
  return flow.accumulator_capacity > 0 and format.energy(flow.accumulator_energy) or nil
end

stats["charging-rate"] = function(flow)
  return flow.accumulator_capacity > 0 and format.power(get_charging_rate(flow)) or nil
end

stats["discharging-rate"] = function(flow)
  return flow.accumulator_capacity > 0 and format.power(get_discharging_rate(flow)) or nil
end

stats["solar-contribution"] = function(flow)
  if flow.total_transfer == 0 then
    return nil
  end
  return (format.ratio(flow.solar_output * flow.solar_output_usage / flow.total_transfer))
end

stats["connected-networks"] = function(_, context)
  return tostring(#context.sources.electric.network.parent_network.sub_networks)
end

return stats
