local format = require("scripts.format")
local surfaces = require("scripts.surfaces")

--- @type table<string, StatFunction>
local stats = {}

--- At most this many players in a tooltip
local max_players = 15

stats["connected-players"] = function()
  return format.pair(#game.connected_players, #game.players)
end

stats["teammates"] = function(force)
  return tostring(math.max(0, #force.connected_players - 1))
end

stats["player-locations"] = function(force)
  local players, seen, count, lines = force.connected_players, {}, 0, { "" }
  for i, player in ipairs(players) do
    local surface = player.physical_surface
    if not seen[surface.index] then
      seen[surface.index] = true
      count = count + 1
    end
    if i <= max_players then
      lines[#lines + 1] = { "", i > 1 and "\n" or "", player.name, ": ", (surfaces.get_name(surface)) }
    end
  end
  if #players > max_players then
    lines[#lines + 1] = { "", "\n", { "statsgui.more-products", #players - max_players } }
  end
  return { "statsgui.surface-count", count }, nil, lines
end

stats["personal-playtime"] = function(player)
  return format.time(player.online_time)
end

stats["registered-players"] = function()
  return format.count(#game.players)
end

return stats
