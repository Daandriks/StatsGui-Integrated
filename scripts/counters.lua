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
  --- @type table<uint, table<uint, uint>> By the index of the force and the surface
  storage.lost_buildings = storage.lost_buildings or {}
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
  local lost = storage.lost_buildings[e.destination.index] or {}
  for surface_index, count in pairs(storage.lost_buildings[e.source_index] or {}) do
    lost[surface_index] = (lost[surface_index] or 0) + count
  end
  storage.lost_buildings[e.destination.index] = lost
  storage.lost_buildings[e.source_index] = nil
  table.sort(launches)
  storage.rocket_launches[e.destination.index] = launches
  storage.rocket_launches[e.source_index] = nil
end

-- BUILDINGS

-- Everything that often dies and is not a building, so that the event is not raised for it
local other_types = {
  "asteroid",
  "capture-robot",
  "cargo-pod",
  "character",
  "cliff",
  "combat-robot",
  "construction-robot",
  "fish",
  "logistic-robot",
  "plant",
  "segment",
  "segmented-unit",
  "simple-entity",
  "spider-leg",
  "spider-unit",
  "tree",
  "turret",
  "unit",
  "unit-spawner",
}

--- @type LuaEntityDiedEventFilter[]
counters.entity_died_filters = {}
for i, type in ipairs(other_types) do
  counters.entity_died_filters[i] = { filter = "type", type = type, invert = true, mode = "and" }
end

--- @param e EventData.on_entity_died
function counters.on_entity_died(e)
  local entity, force = e.entity, e.force
  if not force or not entity.prototype.is_building or not force.is_enemy(entity.force) then
    return
  end
  local force_index, surface_index = entity.force.index, entity.surface.index
  local lost = storage.lost_buildings[force_index]
  if not lost then
    lost = {}
    storage.lost_buildings[force_index] = lost
  end
  lost[surface_index] = (lost[surface_index] or 0) + 1
end

--- @param force LuaForce
--- @param surface LuaSurface
--- @return uint
function counters.get_lost_buildings(force, surface)
  local lost = storage.lost_buildings[force.index]
  return lost and lost[surface.index] or 0
end

function counters.on_surface_deleted(surface_index)
  for _, lost in pairs(storage.lost_buildings) do
    lost[surface_index] = nil
  end
end

-- PLAYER

--- @param player_table table
function counters.init_player(player_table)
  player_table.deaths = player_table.deaths or 0
  --- In tiles, which are 1 meter
  player_table.distance = player_table.distance or 0
end

--- @param player_table table
function counters.on_player_died(player_table)
  player_table.deaths = player_table.deaths + 1
end

-- More than what is possible within a tile, so this was a teleport
local max_step = 16

--- Called for every tile, also in a vehicle. The straight lines between these points are a bit shorter than the real
--- distance.
--- @param player LuaPlayer
--- @param player_table table
function counters.on_player_moved(player, player_table)
  local position, surface_index = player.physical_position, player.physical_surface_index
  local last = player_table.last_position
  if last and last.surface_index == surface_index then
    local x, y = position.x - last.x, position.y - last.y
    local step = math.sqrt(x * x + y * y)
    if step <= max_step then
      player_table.distance = player_table.distance + step
    end
  end
  player_table.last_position = { x = position.x, y = position.y, surface_index = surface_index }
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
