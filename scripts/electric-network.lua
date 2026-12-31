--- Decides which electric network a player monitors. This always depends on the surface that the player is looking at.
---
--- - Selected network: chosen by a player for one surface. Never replaced by the mod.
---   Stored in `player_table.networks[surface_index]`.
--- - Main network: chosen automatically, the network with the highest consumption. Shared by the players of a force.
---   Stored in `storage.main_networks[force_index][surface_index]`.
---
--- Searching all poles is expensive in large factories, so that is only done when there is no known network.
--- After that, `check_main` looks for a larger network in small steps.
local electric_network = {}

local constants = require("constants")

--- @class NetworkSelection
--- @field surface_index uint
--- @field position MapPosition? Position of the pole, `nil` for the network of a space platform
--- @field pole LuaEntity?
--- @field sub_network LuaElectricSubNetwork? Last known network, still valid if only the pole was removed

--- @class MainNetwork: NetworkSelection
--- @field id uint? Changes when the network is split or merged
--- @field consumption double Highest consumption of the last hours, see `finish_check`
--- @field challenger uint? Id of the larger network that was found by the previous check
--- @field next_search uint
--- @field next_check uint
--- @field scan table?

--- @param selection NetworkSelection
--- @return LuaElectricSubNetwork?
local function resolve(selection)
  local pole = selection.pole
  if selection.position and not (pole and pole.valid) then
    -- An upgraded or rebuilt pole is a new entity at the same position
    local surface = game.get_surface(selection.surface_index)
    pole = surface
      and surface.find_entities_filtered({ type = "electric-pole", position = selection.position, limit = 1 })[1]
    selection.pole = pole
  end

  if pole and pole.valid then
    selection.sub_network = pole.electric_network
  elseif not selection.position then
    local surface = game.get_surface(selection.surface_index)
    selection.sub_network = surface and surface.global_electric_network
  end

  local sub_network = selection.sub_network
  return sub_network and sub_network.valid and sub_network or nil
end

--- The power that machines receive, without charging accumulators.
--- The requested power is not suitable: during an outage it rises to many times the normal value, because every machine
--- wants to fill its buffer.
--- @param sub_network LuaElectricSubNetwork
--- @return double consumption
--- @return double demand
local function get_consumption(sub_network)
  local flow = sub_network.parent_network.flow_last_tick
  local demand = flow.primary_demand + flow.secondary_demand
  return math.min(demand, flow.maximum_production), demand
end

local function get_poles(force, surface, area)
  return surface.find_entities_filtered({ type = "electric-pole", force = force, area = area })
end

--- Remembers the pole of the network with the highest consumption. The demand only decides if nothing has power.
local function add_poles(scan, poles)
  for _, pole in pairs(poles) do
    local id = pole.electric_network_id
    if id and not scan.seen[id] then
      scan.seen[id] = true
      local consumption, demand = get_consumption(pole.electric_network)
      if
        not scan.pole
        or consumption > scan.consumption
        or (consumption == scan.consumption and demand > scan.demand)
      then
        scan.pole = pole
        scan.consumption = consumption
        scan.demand = demand
      end
    end
  end
end

--- @param main MainNetwork
local function set_main(main, pole, consumption)
  main.pole = pole
  main.position = pole.position
  main.sub_network = nil
  main.id = nil
  main.challenger = nil
  main.consumption = consumption
end

--- @return LuaElectricSubNetwork?
--- @return MainNetwork
local function get_main(force, surface)
  local mains = storage.main_networks[force.index]
  if not mains then
    mains = {}
    storage.main_networks[force.index] = mains
  end
  local main = mains[surface.index]
  if not main then
    main = { surface_index = surface.index, consumption = 0, next_search = 0, next_check = 0 }
    mains[surface.index] = main
  end

  local sub_network = main.position and resolve(main)
  if not sub_network and game.tick >= main.next_search then
    local scan = { seen = {} }
    add_poles(scan, get_poles(force, surface))
    main.scan = nil
    main.next_search = game.tick + constants.network_search_interval
    main.next_check = game.tick + constants.network_check_interval
    if scan.pole then
      set_main(main, scan.pole, scan.consumption)
      sub_network = resolve(main)
    end
  end

  return sub_network, main
end

--- @param area BoundingBox
local function extend_bounds(bounds, area)
  bounds.left = math.min(bounds.left, area.left_top.x)
  bounds.top = math.min(bounds.top, area.left_top.y)
  bounds.right = math.max(bounds.right, area.right_bottom.x)
  bounds.bottom = math.max(bounds.bottom, area.right_bottom.y)
end

--- The generated part of the surface. Going through all chunks is expensive on large maps, so that is only done once.
--- @param surface LuaSurface
local function get_bounds(surface)
  local bounds = storage.surface_bounds[surface.index]
  if not bounds then
    bounds = { left = 0, top = 0, right = 0, bottom = 0 }
    for chunk in surface.get_chunks() do
      extend_bounds(bounds, chunk.area)
    end
    storage.surface_bounds[surface.index] = bounds
  end
  return bounds
end

--- @param e EventData.on_chunk_generated
function electric_network.on_chunk_generated(e)
  local bounds = storage.surface_bounds[e.surface.index]
  if bounds then
    extend_bounds(bounds, e.area)
  end
end

--- @param main MainNetwork
--- @param sub_network LuaElectricSubNetwork
--- @param pole LuaEntity? In the network with the highest consumption
local function finish_check(main, sub_network, pole)
  main.scan = nil
  main.next_check = game.tick + constants.network_check_interval

  local challenger = pole and pole.valid and pole.electric_network
  if challenger and challenger ~= sub_network then
    local consumption = get_consumption(challenger)
    if consumption > main.consumption * constants.network_switch_factor then
      if main.challenger == challenger.id then
        set_main(main, pole, consumption)
      else
        -- Check again soon, because this can be a short peak, for example of laser turrets
        main.challenger = challenger.id
        main.next_check = game.tick + constants.network_confirm_interval
      end
      return
    end
  end

  -- Only let the remembered consumption decrease slowly, so that a production stop or an outage does not make the main
  -- network look small
  main.challenger = nil
  main.consumption = math.max(main.consumption * constants.network_consumption_decay, (get_consumption(sub_network)))
end

--- Looks for a larger network, in a small part of the surface at a time. Called once per second for viewed surfaces.
function electric_network.check_main(force, surface)
  if surface.has_global_electric_network then
    return
  end
  local sub_network, main = get_main(force, surface)
  if not sub_network then
    return
  end
  if main.id and main.id ~= sub_network.id then
    -- Split or merged, so the remembered consumption may be of a network that no longer exists
    main.consumption = get_consumption(sub_network)
    main.next_check = game.tick
  end
  main.id = sub_network.id

  local scan = main.scan
  if not scan then
    if game.tick < main.next_check then
      return
    end
    main.scan = { seen = {}, left = get_bounds(surface).left }
    return
  end

  local bounds = get_bounds(surface)
  if scan.left < bounds.right then
    local right = scan.left + constants.network_check_width
    add_poles(scan, get_poles(force, surface, { { scan.left, bounds.top }, { right, bounds.bottom } }))
    scan.left = right
    return
  end

  finish_check(main, sub_network, scan.pole)
end

--- @param player LuaPlayer
--- @return LuaElectricSubNetwork?
--- @return NetworkSelection
--- @return boolean automatic
function electric_network.get(player, player_table)
  local surface = player.surface
  local selected = player_table.networks[surface.index]
  if selected then
    return resolve(selected), selected, false
  end
  if surface.has_global_electric_network then
    return surface.global_electric_network, { surface_index = surface.index }, true
  end
  local sub_network, main = get_main(player.force, surface)
  return sub_network, main, true
end

--- @param sub_network LuaElectricSubNetwork
--- @param cache table<uint, ElectricNetworkFlow> Results of the current update, shared between players
function electric_network.read(sub_network, cache)
  local flow = cache[sub_network.id]
  if not flow then
    flow = sub_network.parent_network.flow_last_tick
    cache[sub_network.id] = flow
  end
  return flow
end

--- @param pole LuaEntity
function electric_network.select_pole(player_table, pole)
  local surface_index = pole.surface.index
  player_table.networks[surface_index] = { surface_index = surface_index, position = pole.position, pole = pole }
end

--- Selects the network of a space platform.
function electric_network.select_surface(player_table, surface_index)
  player_table.networks[surface_index] = { surface_index = surface_index }
end

--- Returns to the automatic selection, or keeps the network that is monitored right now.
--- @param player LuaPlayer
function electric_network.set_automatic(player, player_table, automatic)
  local surface_index = player.surface.index
  if automatic then
    player_table.networks[surface_index] = nil
    return
  end
  local sub_network, selection = electric_network.get(player, player_table)
  if sub_network then
    player_table.networks[surface_index] = {
      surface_index = surface_index,
      position = selection.position,
      pole = selection.pole,
      sub_network = sub_network,
    }
  end
end

--- Surface indexes can be reused, so nothing of a deleted surface may be kept.
function electric_network.on_surface_deleted(surface_index)
  storage.surface_bounds[surface_index] = nil
  for _, mains in pairs(storage.main_networks) do
    mains[surface_index] = nil
  end
  for _, player_table in pairs(storage.players) do
    player_table.networks[surface_index] = nil
  end
end

--- @param surface LuaSurface
--- @return LocalisedString
local function get_surface_name(surface)
  if surface.platform then
    return surface.platform.name
  end
  if surface.planet then
    return surface.planet.prototype.localised_name
  end
  return surface.localised_name or surface.name
end

--- @param player LuaPlayer
--- @param sub_network LuaElectricSubNetwork?
--- @param selection NetworkSelection
--- @param automatic boolean
--- @return LocalisedString caption
--- @return LocalisedString tooltip
--- @return string key Changes together with the caption and the tooltip
function electric_network.describe(player, sub_network, selection, automatic)
  local surface = player.surface
  local name = get_surface_name(surface)
  if not sub_network then
    return { "statsgui.network-none", name },
      { automatic and "statsgui.no-network-tooltip" or "statsgui.network-lost-tooltip" },
      "none/" .. surface.index .. "/" .. tostring(automatic)
  end

  local position = selection.position
  local coordinates = position and string.format(" (%d, %d)", position.x, position.y) or ""
  local caption = { "statsgui.network", { "", name, coordinates } }
  local mode = "statsgui.network-global"
  if position then
    mode = automatic and "statsgui.network-automatic" or "statsgui.network-selected"
  end
  return caption, { "", caption, "\n", { mode } }, surface.index .. coordinates .. "/" .. tostring(automatic)
end

return electric_network
