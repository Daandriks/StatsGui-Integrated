local format = require("scripts.format")
local scan = require("scripts.scan")

--- @type table<string, StatFunction>
local stats = {}

stats["current-research"] = function(force)
  local technology = force.current_research
  if technology then
    return technology.localised_name, nil, technology.localised_name, "technology/" .. technology.name
  end
end

stats["research-progress"] = function(force)
  return force.current_research and (format.ratio(force.research_progress)) or nil
end

stats["research-queue"] = function(force)
  local queue = force.research_queue
  local names = { "" }
  for i, technology in ipairs(queue) do
    names[#names + 1] = { "", i > 1 and "\n" or "", i .. ". ", technology.localised_name }
  end
  return tostring(#queue), nil, #queue > 0 and names or nil
end

stats["active-labs"] = function(surface, context)
  local labs = scan.get("labs", context.force, surface)
  if labs then
    local value, detail = format.pair(labs.working, labs.total)
    return value, nil, detail
  end
end

stats["lab-utilization"] = function(surface, context)
  local labs = scan.get("labs", context.force, surface)
  return labs and labs.total > 0 and (format.ratio(labs.working / labs.total)) or nil
end

stats["lab-productivity"] = function(force)
  return format.bonus(force.laboratory_productivity_bonus)
end

stats["lab-speed"] = function(force)
  return format.bonus(force.laboratory_speed_modifier)
end

stats["technologies"] = function(force, _, _, state)
  -- Going through all technologies is only necessary after a research was finished
  local changed = storage.research_changed[force.index] or 0
  if state.changed ~= changed then
    state.changed, state.total, state.researched = changed, 0, 0
    for _, technology in pairs(force.technologies) do
      if technology.enabled and not technology.prototype.hidden then
        state.total = state.total + 1
        state.researched = state.researched + (technology.researched and 1 or 0)
      end
    end
  end
  return format.pair(state.researched, state.total)
end

return stats
