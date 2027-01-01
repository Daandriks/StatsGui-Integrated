--- Decides which logistic network a player monitors. This always depends on the surface that the player is looking at.
---
--- - Selected network: chosen by a player for one surface. Never replaced by the mod.
---   Stored in `player_table.logistic_networks[surface_index]`.
--- - Main network: chosen automatically, the network with the most robots. Shared by the players of a force.
---   Stored in `storage.main_logistic_networks[force_index][surface_index]`.
---
--- Networks of personal roboports are never used. Has the same functions as `electric-network.lua`.
local logistic_network = {}

local constants = require("constants")

local production_flow = require("scripts.production-flow")
local surfaces = require("scripts.surfaces")

--- @class LogisticSelection
--- @field surface_index uint
--- @field force_index uint
--- @field position MapPosition? Position of the roboport
--- @field roboport LuaEntity?
--- @field network LuaLogisticNetwork? Last known network, still valid if only the roboport was removed

--- @class MainLogisticNetwork: LogisticSelection
--- @field challenger uint? Id of the larger network that was found by the previous check
--- @field next_check uint

--- Every network of a force on a surface, without the personal ones.
--- @param force LuaForce
--- @param surface LuaSurface
--- @return LuaLogisticNetwork[]
function logistic_network.get_all(force, surface)
  local result = {}
  for _, network in pairs(force.logistic_networks[surface.name] or {}) do
    local cell = network.find_cell_closest_to({ 0, 0 })
    if cell and not cell.mobile then
      result[#result + 1] = network
    end
  end
  return result
end

--- @param selection LogisticSelection
--- @param roboport LuaEntity
local function set_roboport(selection, roboport)
  selection.roboport = roboport
  selection.position = roboport.position
  selection.force_index = roboport.force.index
  selection.network = roboport.logistic_cell.logistic_network
end

--- @param selection LogisticSelection
--- @return LuaLogisticNetwork?
local function resolve(selection)
  local roboport = selection.roboport
  if selection.position and not (roboport and roboport.valid) then
    -- An upgraded or rebuilt roboport is a new entity at the same position
    local surface = game.get_surface(selection.surface_index)
    local filter =
      { type = "roboport", position = selection.position, force = selection.force_index, limit = 1 }
    roboport = surface and surface.find_entities_filtered(filter)[1]
    local network = selection.network
    if not roboport and network and network.valid then
      -- Only this roboport was removed
      local cell = network.find_cell_closest_to(selection.position)
      roboport = cell and cell.valid and cell.owner
    end
    if roboport then
      set_roboport(selection, roboport)
    end
  end

  if roboport and roboport.valid then
    local cell = roboport.logistic_cell
    selection.network = cell and cell.valid and cell.logistic_network or nil
  end
  local network = selection.network
  return network and network.valid and network or nil
end

local function count_robots(network)
  return network.all_logistic_robots + network.all_construction_robots
end

--- Goes through the networks of the surface. There are much less networks than electric poles, so that this does not
--- have to be done in steps.
--- @param main MainLogisticNetwork
--- @param current LuaLogisticNetwork?
local function check(main, force, surface, current)
  local largest, most = nil, -1
  for _, network in pairs(logistic_network.get_all(force, surface)) do
    local robots = count_robots(network)
    if robots > most then
      largest, most = network, robots
    end
  end
  main.next_check = game.tick + constants.logistic_network_check_interval

  local replace = not current
  if largest and current and largest ~= current and most > count_robots(current) * constants.network_switch_factor then
    -- Has to be larger twice in a row
    replace = main.challenger == largest.network_id
    main.challenger = largest.network_id
  else
    main.challenger = nil
  end
  if largest and replace then
    main.challenger = nil
    set_roboport(main, largest.find_cell_closest_to({ 0, 0 }).owner)
  end
end

--- @return LuaLogisticNetwork?
--- @return MainLogisticNetwork
local function get_main(force, surface)
  local mains = storage.main_logistic_networks[force.index]
  if not mains then
    mains = {}
    storage.main_logistic_networks[force.index] = mains
  end
  local main = mains[surface.index]
  if not main then
    main = { surface_index = surface.index, force_index = force.index, next_check = 0 }
    mains[surface.index] = main
  end
  local network = main.position and resolve(main)
  if not network and main.position then
    main.position, main.roboport, main.network = nil, nil, nil
    main.next_check = math.min(main.next_check, game.tick + constants.network_search_interval)
  end
  if game.tick >= main.next_check then
    check(main, force, surface, network)
    if not main.position then
      main.next_check = game.tick + constants.network_search_interval
    end
    network = main.position and resolve(main)
  end
  return network or nil, main
end

--- @param player LuaPlayer
--- @return LuaLogisticNetwork?
--- @return LogisticSelection
--- @return boolean automatic
function logistic_network.get(player, player_table)
  local surface = player.surface
  local selected = player_table.logistic_networks[surface.index]
  if selected then
    return resolve(selected), selected, false
  end
  local network, main = get_main(player.force, surface)
  return network, main, true
end

--- @param quality string? "all" or nothing for every quality together
--- @return uint
function logistic_network.get_stock(network, name, quality)
  if quality and quality ~= "all" then
    return network.get_item_count({ name = name, quality = quality })
  end
  local count = 0
  for _, each_quality in pairs(production_flow.get_qualities()) do
    count = count + network.get_item_count({ name = name, quality = each_quality })
  end
  return count
end

--- @param roboport LuaEntity
function logistic_network.select_roboport(player_table, roboport)
  local selection = { surface_index = roboport.surface.index }
  set_roboport(selection, roboport)
  player_table.logistic_networks[selection.surface_index] = selection
end

--- Returns to the automatic selection, or keeps the network that is monitored right now.
--- @param player LuaPlayer
function logistic_network.set_automatic(player, player_table, automatic)
  local surface_index = player.surface.index
  if automatic then
    player_table.logistic_networks[surface_index] = nil
    return
  end
  local network, selection = logistic_network.get(player, player_table)
  if network then
    player_table.logistic_networks[surface_index] = {
      surface_index = surface_index,
      force_index = selection.force_index,
      position = selection.position,
      roboport = selection.roboport,
      network = network,
    }
  end
end

--- Surface indexes can be reused, so nothing of a deleted surface may be kept.
function logistic_network.on_surface_deleted(surface_index)
  for _, mains in pairs(storage.main_logistic_networks) do
    mains[surface_index] = nil
  end
  for _, player_table in pairs(storage.players) do
    player_table.logistic_networks[surface_index] = nil
  end
end

--- @param player LuaPlayer
--- @param network LuaLogisticNetwork?
--- @param selection LogisticSelection
--- @param automatic boolean
--- @return LocalisedString caption
--- @return LocalisedString tooltip
--- @return string key Changes together with the caption and the tooltip
function logistic_network.describe(player, network, selection, automatic)
  local surface = player.surface
  local name = surfaces.get_name(surface)
  if not network then
    return { "statsgui.network-none", name },
      { automatic and "statsgui.no-logistic-network-tooltip" or "statsgui.logistic-network-lost-tooltip" },
      "none/" .. surface.index .. "/" .. tostring(automatic)
  end
  local position, custom_name = selection.position, network.custom_name
  local coordinates = string.format(" (%d, %d)", position.x, position.y)
  local text = { "", name, coordinates }
  if custom_name and custom_name ~= "" then
    text = { "", custom_name, ", ", name }
  end
  local caption = { "statsgui.network", text }
  local mode = automatic and "statsgui.logistic-network-automatic" or "statsgui.network-selected"
  return caption,
    { "", caption, "\n", { mode } },
    surface.index .. coordinates .. "/" .. tostring(automatic) .. "/" .. (custom_name or "")
end

return logistic_network
