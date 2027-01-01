--- Remembers what Factorio does not remember itself. Everything here only reacts to events, nothing is measured
--- periodically, so this also continues while the stats are turned off.
local counters = {}

function counters.init()
  --- @type table<uint, uint> Changes if the technologies of a force change
  storage.research_changed = storage.research_changed or {}
  --- @type uint Tick at which counting started
  storage.counting_since = storage.counting_since or game.ticks_played
  --- @type table<uint, uint[]> Ticks of the launches in the last hour, by the index of the force
  storage.rocket_launches = storage.rocket_launches or {}
end

--- @param force LuaForce
function counters.on_research_changed(force)
  storage.research_changed[force.index] = (storage.research_changed[force.index] or 0) + 1
end

-- ROCKETS

local hour = 60 * 60 * 60

--- @param launches uint[] The oldest first
local function remove_old_launches(launches)
  local first = 1
  while launches[first] and launches[first] <= game.ticks_played - hour do
    first = first + 1
  end
  if first > 1 then
    for i = 1, #launches do
      launches[i] = launches[i + first - 1]
    end
  end
end

--- @param e EventData.on_rocket_launched
function counters.on_rocket_launched(e)
  local entity = e.rocket_silo and e.rocket_silo.valid and e.rocket_silo or e.rocket
  if not entity or not entity.valid then
    return
  end
  local force_index = entity.force.index
  local launches = storage.rocket_launches[force_index] or {}
  storage.rocket_launches[force_index] = launches
  launches[#launches + 1] = game.ticks_played
  remove_old_launches(launches)
end

--- @param force LuaForce
--- @return uint? count Nil as long as a whole hour was not counted yet
function counters.get_rockets_last_hour(force)
  if game.ticks_played - storage.counting_since < hour then
    return nil
  end
  local launches = storage.rocket_launches[force.index] or {}
  remove_old_launches(launches)
  return #launches
end

--- @param e EventData.on_forces_merged
function counters.on_forces_merged(e)
  storage.research_changed[e.source_index] = nil
  counters.on_research_changed(e.destination)
  local launches, added = storage.rocket_launches[e.destination.index] or {}, storage.rocket_launches[e.source_index]
  for _, tick in pairs(added or {}) do
    launches[#launches + 1] = tick
  end
  table.sort(launches)
  storage.rocket_launches[e.destination.index] = launches
  storage.rocket_launches[e.source_index] = nil
end

-- SESSION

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
