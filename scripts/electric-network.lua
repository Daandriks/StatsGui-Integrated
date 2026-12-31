--- Decides which electric network a player monitors. This always depends on the surface that the player is looking at.
---
--- - Selected network: chosen by a player for one surface. Never replaced by the mod.
---   Stored in `player_table.networks[surface_index]`.
--- - Main network: chosen automatically, the network with the highest demand. Shared by the players of a force.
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
--- @field demand double Highest demand of the last hours, see `update_demand`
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

--- The requested power. Unlike the production, this does not depend on the time of day or on a power outage.
--- @param sub_network LuaElectricSubNetwork
local function get_demand(sub_network)
  local flow = sub_network.parent_network.flow_last_tick
  return flow.primary_demand + flow.secondary_demand
end

local function get_poles(force, surface, area)
  return surface.find_entities_filtered({ type = "electric-pole", force = force, area = area })
end

--- Remembers the pole of the network with the highest demand.
local function add_poles(scan, poles)
  for _, pole in pairs(poles) do
    local id = pole.electric_network_id
    if id and not scan.seen[id] then
      scan.seen[id] = true
      local demand = get_demand(pole.electric_network)
      if not scan.demand or demand > scan.demand then
        scan.demand = demand
        scan.pole = pole
      end
    end
  end
end

--- @param main MainNetwork
local function set_main(main, pole, demand)
  main.pole = pole
  main.position = pole.position
  main.sub_network = nil
  main.id = nil
  main.demand = demand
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
    main = { surface_index = surface.index, demand = 0, next_search = 0, next_check = 0 }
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
      set_main(main, scan.pole, scan.demand)
      sub_network = resolve(main)
    end
  end

  return sub_network, main
end

--- Remembers the highest demand and only lets it decrease slowly, so that a production stop does not make the main
--- network look small.
--- @param main MainNetwork
local function update_demand(main, sub_network)
  local demand = get_demand(sub_network)
  if main.id and main.id ~= sub_network.id then
    -- Split or merged, so the remembered demand may be of a network that no longer exists
    main.demand = demand
    main.next_check = game.tick
  end
  main.id = sub_network.id
  main.demand = math.max(main.demand, demand)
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
  update_demand(main, sub_network)

  local scan = main.scan
  if not scan then
    if game.tick < main.next_check then
      return
    end
    scan = { seen = {}, left = math.huge, right = -math.huge, top = math.huge, bottom = -math.huge }
    for chunk in surface.get_chunks() do
      scan.left = math.min(scan.left, chunk.x * 32)
      scan.right = math.max(scan.right, chunk.x * 32 + 32)
      scan.top = math.min(scan.top, chunk.y * 32)
      scan.bottom = math.max(scan.bottom, chunk.y * 32 + 32)
    end
    main.scan = scan
    return
  end

  if scan.left < scan.right then
    local right = scan.left + constants.network_check_width
    add_poles(scan, get_poles(force, surface, { { scan.left, scan.top }, { right, scan.bottom } }))
    scan.left = right
    return
  end

  main.scan = nil
  main.next_check = game.tick + constants.network_check_interval
  local pole = scan.pole
  if pole and pole.valid and pole.electric_network ~= sub_network then
    local demand = get_demand(pole.electric_network)
    if demand > main.demand * constants.network_switch_factor then
      set_main(main, pole, demand)
      return
    end
  end
  main.demand = main.demand * constants.network_demand_decay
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
