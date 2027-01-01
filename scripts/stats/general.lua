local flib_format = require("__flib__.format")
local flib_math = require("__flib__.math")

local format = require("scripts.format")
local research_progress = require("scripts.research-progress")
local surfaces = require("scripts.surfaces")

--- Number of ticks in a day of real time
local day = 60 * 60 * 60 * 24

--- @type table<string, StatFunction>
local stats = {}

stats.research = function(force)
  return research_progress.get(force)
end

stats.position = function(player)
  local position = player.position
  return flib_math.round(position.x) .. ", " .. flib_math.round(position.y)
end

stats.evolution = function(surface)
  return string.format("%.2f%%", game.forces.enemy.get_evolution_factor(surface) * 100)
end

stats.pollution = function(surface, context)
  -- Space platforms and some planets have no pollution
  if surface.pollutant_type then
    return string.format("%.2f PU", surface.get_pollution(context.player.position))
  end
end

stats.playtime = function(_, context)
  local ticks_played = game.ticks_played
  local days = math.floor(ticks_played / day)
  if days == 0 or not context.settings.playtime_in_days then
    return flib_format.time(ticks_played)
  end
  return { "statsgui.playtime-days", days, flib_format.time(ticks_played % day) }
end

stats.daytime = function(surface)
  local minutes = math.floor((surface.daytime + 0.5) * 24 * 60)
  local hours = math.floor(minutes / 60) % 24
  minutes = (minutes - minutes % 15) % 60
  local ticks_per_day = surface.ticks_per_day
  local days = math.floor(1 + (game.tick + ticks_per_day / 2) / ticks_per_day)
  return { "", string.format("%d:%02d, ", hours, minutes), { "statsgui.day" }, " " .. flib_format.number(days) }
end

stats["current-planet"] = function(surface)
  local name, kind = surfaces.get_name(surface)
  local icon = "virtual-signal/signal-map-marker"
  if kind == "planet" then
    icon = "space-location/" .. surface.planet.name
  elseif kind == "platform" then
    icon = "entity/space-platform-hub"
  end
  return name, nil, nil, icon
end

stats["session-duration"] = function(_, context)
  local start = context.player_table.session_start
  return start and format.time(game.ticks_played - start)
end

stats["game-speed"] = function()
  return string.format("%.2f", game.speed):gsub("%.?0+$", "") .. "×"
end

return stats
