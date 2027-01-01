--- Remembers what Factorio does not remember itself. Everything here only reacts to events, nothing is measured
--- periodically, so this also continues while the stats are turned off.
local counters = {}

function counters.init()
  --- @type table<uint, uint> Changes if the technologies of a force change
  storage.research_changed = storage.research_changed or {}
end

--- @param force LuaForce
function counters.on_research_changed(force)
  storage.research_changed[force.index] = (storage.research_changed[force.index] or 0) + 1
end

--- Starts the session of a player: since loading the save in singleplayer, or since connecting in multiplayer.
function counters.start_session(player_table)
  player_table.session_start = game.ticks_played
end

--- Singleplayer has no event for a player who starts playing.
function counters.on_singleplayer_init()
  for _, player_table in pairs(storage.players) do
    counters.start_session(player_table)
  end
end

return counters
