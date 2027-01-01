--- Writes numbers in a way that always fits in the fixed width of a stat.
local format = {}

local flib_format = require("__flib__.format")

local prefixes = { "", "k", "M", "G", "T", "P", "E" }

local function format_si(value, unit)
  local index = 1
  while value >= 999.5 and index < #prefixes do
    value = value / 1000
    index = index + 1
  end
  return string.format((index > 1 and value < 99.95) and "%.1f" or "%.0f", value) .. " " .. prefixes[index] .. unit
end

--- @param joules_per_tick double
function format.power(joules_per_tick)
  return format_si(joules_per_tick * 60, "W")
end

--- @param joules double
function format.energy(joules)
  return format_si(joules, "J")
end

--- Rounded down, so that a small shortage is never shown as 100%.
--- @param ratio double
--- @return string
--- @return double percentage
function format.ratio(ratio)
  local percentage = math.floor(ratio * 1000 + 1e-6) / 10
  return string.format(percentage % 1 == 0 and "%d%%" or "%.1f%%", percentage), percentage
end

--- @param bonus double 0.1 is 10%
function format.bonus(bonus)
  return string.format("%+d%%", math.floor(bonus * 100 + 0.5))
end

--- At most 5 characters for values up to 999 million.
--- @param value double
function format.short(value)
  local sign = value < 0 and "−" or ""
  value = math.abs(value)
  if value == 0 then
    return "0"
  elseif value < 0.05 then
    return sign .. "<0.1"
  elseif value < 9.95 then
    return sign .. (string.gsub(string.format("%.1f", value), "%.0$", ""))
  elseif value < 999.5 then
    return sign .. string.format("%.0f", value)
  end
  for _, unit in ipairs({ "k", "M", "G", "T" }) do
    value = value / 1000
    if value < 999.5 or unit == "T" then
      return sign .. string.format(value < 9.95 and "%.1f" or "%.0f", value) .. unit
    end
  end
end

--- @param value double
function format.signed(value)
  if value == 0 then
    return "±0"
  end
  return (value > 0 and "+" or "") .. format.short(value)
end

--- With every digit, for tooltips.
--- @param value double
function format.exact(value)
  local rounded = math.floor(value * 100 + 0.5) / 100
  if rounded % 1 == 0 then
    return flib_format.number(rounded)
  end
  return string.format(math.abs(rounded) < 1000 and "%.2f" or "%.0f", rounded)
end

--- @param value uint
--- @return string
--- @return LocalisedString? detail The exact number, if that is not what is shown
function format.count(value)
  if value < 100000 then
    return flib_format.number(value)
  end
  return format.short(value), { "statsgui.exact", flib_format.number(value) }
end

--- @param value uint
--- @param total uint
--- @return string
--- @return LocalisedString? detail
function format.pair(value, total)
  if total < 10000 and value < 10000 then
    return value .. " / " .. total
  end
  return format.short(value) .. " / " .. format.short(total),
    { "statsgui.exact", flib_format.number(value) .. " / " .. flib_format.number(total) }
end

--- @param ticks double
function format.time(ticks)
  return flib_format.time(math.max(0, ticks))
end

--- Without more detail than an estimate has.
--- @param ticks double
--- @return LocalisedString
function format.estimated_time(ticks)
  local seconds = ticks / 60
  if seconds < 59.5 then
    return { "statsgui.about-seconds", string.format("%.0f", seconds) }
  elseif seconds < 59.5 * 60 then
    return { "statsgui.about-minutes", string.format("%.0f", seconds / 60) }
  elseif seconds < 99.5 * 3600 then
    return { "statsgui.about-hours", string.format("%.0f", seconds / 3600) }
  end
  return { "statsgui.more-than-hours", 99 }
end

--- A string that changes together with a value.
--- @param value LocalisedString?
--- @return string
function format.key(value)
  if type(value) ~= "table" then
    return tostring(value)
  end
  local parts = {}
  for i, part in ipairs(value) do
    parts[i] = format.key(part)
  end
  return "{" .. table.concat(parts, "\1") .. "}"
end

return format
