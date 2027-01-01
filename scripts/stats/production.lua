local counters = require("scripts.counters")
local format = require("scripts.format")
local scan = require("scripts.scan")

--- @type table<string, StatFunction>
local stats = {}

stats["mining-productivity"] = function(force)
  return format.bonus(force.mining_drill_productivity_bonus)
end

stats["active-assemblers"] = function(surface, context)
  local machines = scan.get("machines", context.force, surface)
  if machines then
    local value, detail = format.pair(machines.working, machines.total)
    return value, nil, detail
  end
end

stats["lacking-ingredients"] = function(surface, context)
  local machines = scan.get("machines", context.force, surface)
  if machines then
    return format.short(machines.lacking), machines.lacking > 0, { "statsgui.exact", format.exact(machines.lacking) }
  end
end

stats["full-output"] = function(surface, context)
  local machines = scan.get("machines", context.force, surface)
  if machines then
    return format.short(machines.full), machines.full > 0, { "statsgui.exact", format.exact(machines.full) }
  end
end

stats["belt-stack-size"] = function(force)
  return tostring(1 + force.belt_stack_size_bonus)
end

stats["rockets-launched"] = function(force)
  return format.count(force.rockets_launched)
end

stats["rockets-per-hour"] = function(force)
  local count = counters.get_rockets_last_hour(force)
  return count and format.short(count) .. "/h"
end

return stats
