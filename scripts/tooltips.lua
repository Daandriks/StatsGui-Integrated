--- Explains what a value is, where it is about and how exact it is.
local tooltips = {}

local metrics = require("scripts.metrics")
local surfaces = require("scripts.surfaces")

--- @param stat StatsGroupStat
--- @return LocalisedString? text
local function get_mark(stat)
  if stat.mark then
    return { "statsgui.mark-" .. stat.mark }
  end
end

--- What a stat means, without the current situation.
--- @param stat StatsGroupStat
--- @return LocalisedString
function tooltips.describe(stat)
  local lines = { "", { stat.label .. "-tooltip" } }
  local mark = get_mark(stat)
  if mark then
    lines[#lines + 1] = "\n"
    lines[#lines + 1] = mark
  end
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

--- A string that changes together with the tooltip.
--- @param context MetricsContext
--- @param cell StatCell
--- @param record MetricsRecord
--- @return string
function tooltips.get_key(context, cell, record)
  local source = metrics.get_source(context, cell.stat.scope)
  return source.key .. "/" .. (source.tooltip_key or "") .. "/" .. record.detail_key
end

--- @param context MetricsContext
--- @param cell StatCell
--- @param record MetricsRecord
--- @return LocalisedString
function tooltips.get(context, cell, record)
  local stat = cell.stat
  local source = metrics.get_source(context, stat.scope)
  local lines = { "", { stat.label }, "\n", { stat.label .. "-tooltip" } }
  local function add(line)
    if line then
      lines[#lines + 1] = "\n"
      lines[#lines + 1] = line
    end
  end
  add(record.detail)
  add(get_mark(stat))
  if source.tooltip then
    lines[#lines + 1] = "\n"
    add(source.tooltip)
  else
    add(get_scope(context, stat))
  end
  return lines
end

return tooltips
