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

return stats
