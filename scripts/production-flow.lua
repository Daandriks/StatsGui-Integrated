--- Reads the production statistics of Factorio, which are also shown in its production window.
local production_flow = {}

local periods = defines.flow_precision_index

--- The periods of the production window, in the same order
production_flow.periods = {
  { name = "five-seconds", index = periods.five_seconds },
  { name = "one-minute", index = periods.one_minute },
  { name = "ten-minutes", index = periods.ten_minutes },
  { name = "one-hour", index = periods.one_hour },
  { name = "ten-hours", index = periods.ten_hours },
  { name = "fifty-hours", index = periods.fifty_hours },
  { name = "two-hundred-fifty-hours", index = periods.two_hundred_fifty_hours },
  { name = "one-thousand-hours", index = periods.one_thousand_hours },
}
production_flow.default_period = 2

--- @type string[]?
local qualities

--- Every quality that exists in this game, in ascending order.
--- @return string[]
function production_flow.get_qualities()
  if not qualities then
    qualities = {}
    for name, quality in pairs(prototypes.quality) do
      if not quality.hidden then
        qualities[#qualities + 1] = name
      end
    end
    table.sort(qualities, function(a, b)
      local first, second = prototypes.quality[a], prototypes.quality[b]
      if first.level ~= second.level then
        return first.level < second.level
      end
      return a < b
    end)
  end
  return qualities
end

--- @param statistics LuaFlowStatistics
--- @param name string
--- @param category "input"|"output" What is produced is "input"
--- @param period uint Index in `production_flow.periods`
--- @param quality string? Every quality together by default. Nil for what has no quality
--- @param all_qualities boolean?
--- @return double amount_per_minute
function production_flow.get(statistics, name, category, period, quality, all_qualities)
  local options = { name = name, category = category, precision_index = production_flow.periods[period].index }
  if not all_qualities then
    options.name = quality and { name = name, quality = quality } or name
    return statistics.get_flow_count(options)
  end
  -- Without a quality, Factorio only returns the amount of normal quality
  local amount = 0
  for _, each_quality in pairs(production_flow.get_qualities()) do
    options.name = { name = name, quality = each_quality }
    amount = amount + statistics.get_flow_count(options)
  end
  return amount
end

return production_flow
