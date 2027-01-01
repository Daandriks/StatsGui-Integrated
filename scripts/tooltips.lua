--- Explains what a value is, where it is about and how exact it is.
local tooltips = {}

local format = require("scripts.format")
local metrics = require("scripts.metrics")
local production_flow = require("scripts.production-flow")
local scan = require("scripts.scan")
local surfaces = require("scripts.surfaces")

--- @param lines LocalisedString
--- @param line LocalisedString?
local function add_line(lines, line)
  if line then
    lines[#lines + 1] = { "", "\n", line }
  end
end

--- What a stat means, without the current situation.
--- @param stat StatsGroupStat
--- @return LocalisedString
function tooltips.describe(stat)
  local lines = { "", { stat.label .. "-tooltip" } }
  add_line(lines, stat.mark and { "statsgui.mark-" .. stat.mark })
  add_line(lines, stat.scan and { "statsgui.mark-delayed" })
  add_line(lines, stat.selection and { "statsgui.select-below" })
  return lines
end

--- @param context MetricsContext
--- @param stat StatsGroupStat
--- @return LocalisedString
local function get_scope(context, stat)
  local scope = stat.scope
  if scope == "planet" then
    local name, kind = surfaces.get_name(context.surface)
    return { stat.team and "statsgui.scope-place-team" or "statsgui.scope-place", { "statsgui." .. kind }, name }
  end
  return { "statsgui.scope-" .. scope }
end

--- The period, quality and amounts of a selected product.
--- @param lines LocalisedString
--- @param cell StatCell
local function add_product_lines(lines, cell)
  if cell.quality and #production_flow.get_qualities() > 1 then
    local quality = cell.quality == "all" and { "statsgui.all-qualities" } or prototypes.quality[cell.quality].localised_name
    add_line(lines, { "statsgui.quality", quality })
  end
  if cell.period then
    add_line(lines, { "statsgui.average-over", { "statsgui.period-" .. production_flow.periods[cell.period].name } })
  end
end

local function get_seconds(ticks)
  return math.max(1, math.floor(ticks / 60 + 0.5))
end

--- When the last complete count was. Changes every second, so that the time stays correct while the tooltip is open.
--- @param context MetricsContext
--- @param stat StatsGroupStat
--- @return LocalisedString?
local function get_delay(context, stat)
  if not stat.scan then
    return nil
  end
  local _, duration, finished = scan.get(stat.scan, context.force, context.surface)
  if not duration then
    return { "statsgui.delayed-first" }
  end
  return { "statsgui.delayed", get_seconds(game.tick - finished), get_seconds(duration) }
end

--- A string that changes together with the tooltip.
--- @param context MetricsContext
--- @param cell StatCell
--- @param record MetricsRecord
--- @return string
function tooltips.get_key(context, cell, record)
  local source, stat = metrics.get_source(context, cell.stat.scope), cell.stat
  local key = source.key .. "/" .. (source.tooltip_key or "") .. "/" .. record.detail_key .. "/" .. cell.value
  return stat.scan and key .. "/" .. format.key(get_delay(context, stat)) or key
end

--- @param context MetricsContext
--- @param cell StatCell
--- @param record MetricsRecord
--- @return LocalisedString
function tooltips.get(context, cell, record)
  local stat = cell.stat
  local source = metrics.get_source(context, stat.scope)
  local lines = { "", cell.caption or { stat.label } }
  add_line(lines, { cell.flows and "statsgui.flow-tooltip" or stat.label .. "-tooltip" })
  add_line(lines, record.detail)
  add_product_lines(lines, cell)
  add_line(lines, stat.period and { "statsgui.average-over", { "statsgui.period-" .. stat.period } })
  add_line(lines, stat.mark and { "statsgui.mark-" .. stat.mark })
  add_line(lines, get_delay(context, stat))
  if source.tooltip then
    add_line(lines, { "", "\n", source.tooltip })
  else
    add_line(lines, get_scope(context, stat))
  end
  return lines
end

return tooltips
