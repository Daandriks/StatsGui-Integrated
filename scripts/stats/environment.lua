local format = require("scripts.format")
local production_flow = require("scripts.production-flow")

--- @type table<string, StatFunction>
local stats = {}

-- POLLUTION

--- The pollution per minute of a surface, shared by the stats about pollution.
--- @return { produced: double, absorbed: double, enemies: double }? flow Nil on a surface without pollution
local function get_flow(surface, context)
  if not surface.pollutant_type then
    return nil
  end
  local key = "pollution/" .. surface.index
  local flow = context.cache[key]
  if not flow then
    local statistics = surface.pollution_statistics
    local period = production_flow.default_period
    flow = { produced = 0, absorbed = 0, enemies = 0 }
    for name in pairs(statistics.input_counts) do
      flow.produced = flow.produced + production_flow.get(statistics, name, "input", period)
    end
    for name in pairs(statistics.output_counts) do
      local amount = production_flow.get(statistics, name, "output", period)
      flow.absorbed = flow.absorbed + amount
      local prototype = prototypes.entity[name]
      if prototype and prototype.type == "unit-spawner" then
        flow.enemies = flow.enemies + amount
      end
    end
    context.cache[key] = flow
  end
  return flow
end

local function format_flow(amount, signed)
  return (signed and format.signed(amount) or format.short(amount)) .. "/min",
    nil,
    { "statsgui.exact", format.exact(amount) }
end

stats["total-pollution"] = function(surface)
  if surface.pollutant_type then
    local pollution = surface.get_total_pollution()
    return format.short(pollution), nil, { "statsgui.exact", format.exact(pollution) }
  end
end

stats["pollution-produced"] = function(surface, context)
  local flow = get_flow(surface, context)
  if flow then
    return format_flow(flow.produced)
  end
end

stats["pollution-absorbed"] = function(surface, context)
  local flow = get_flow(surface, context)
  if flow then
    return format_flow(flow.absorbed)
  end
end

stats["pollution-growth"] = function(surface, context)
  local flow = get_flow(surface, context)
  if flow then
    return format_flow(flow.produced - flow.absorbed, true)
  end
end

stats["pollution-enemies"] = function(surface, context)
  local flow = get_flow(surface, context)
  if flow then
    return format_flow(flow.enemies)
  end
end

-- SUN

--- @param location LuaSpaceLocationPrototype
local function get_space_solar_power(location)
  return location.solar_power_in_space
end

--- The strength of sunlight, without day and night.
local function get_maximum_intensity(surface)
  local intensity = surface.solar_power_multiplier
  local platform = surface.platform
  if not platform then
    return intensity * surface.get_property("solar-power") / 100
  end
  local connection = platform.space_connection
  if connection then
    local from, to = get_space_solar_power(connection.from), get_space_solar_power(connection.to)
    return intensity * (from + (to - from) * platform.distance) / 100
  elseif platform.space_location then
    return intensity * get_space_solar_power(platform.space_location) / 100
  end
end

--- Whether the time of the day changes on a surface.
local function has_days(surface)
  return not surface.platform and not surface.always_day
end

--- @return double light 0 at night, 1 during the day
local function get_light(surface)
  if not has_days(surface) then
    return 1
  end
  local time, dusk, evening, morning, dawn =
    surface.daytime, surface.dusk, surface.evening, surface.morning, surface.dawn
  if time <= dusk or time >= dawn then
    return 1
  elseif time < evening then
    return (evening - time) / (evening - dusk)
  elseif time <= morning then
    return 0
  end
  return (time - morning) / (dawn - morning)
end

stats["solar-intensity"] = function(surface)
  local maximum = get_maximum_intensity(surface)
  if maximum then
    return (format.ratio(maximum * get_light(surface))), nil, { "statsgui.solar-maximum", (format.ratio(maximum)) }
  end
end

--- @param moment double Time of the day
local function get_time_until(surface, moment)
  if has_days(surface) and not surface.freeze_daytime then
    return format.time((moment - surface.daytime) % 1 * surface.ticks_per_day)
  end
end

stats["sunrise"] = function(surface)
  return get_time_until(surface, surface.morning)
end

stats["sunset"] = function(surface)
  return get_time_until(surface, surface.dusk)
end

-- PLANET

stats["gravity"] = function(surface)
  return string.format("%.4g", surface.get_property("gravity"))
end

return stats
