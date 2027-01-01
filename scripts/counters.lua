--- Remembers what Factorio does not remember itself. Everything here only reacts to events, nothing is measured
--- periodically, so this also continues while the stats are turned off.
local counters = {}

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
