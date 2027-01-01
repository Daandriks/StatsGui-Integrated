local format = require("scripts.format")

--- These are about the character of the player, also while the player looks at another place in Remote View.
--- @type table<string, StatFunction>
local stats = {}

local tiles_per_tick_to_km_per_hour = 216

local function format_speed(tiles_per_tick)
  return string.format("%.0f km/h", math.abs(tiles_per_tick) * tiles_per_tick_to_km_per_hour)
end

-- EQUIPMENT

--- @param player LuaPlayer
--- @return LuaEquipmentGrid?
local function get_grid(player)
  return player.character and player.character.grid
end

stats["battery-charge"] = function(player)
  local grid = get_grid(player)
  if grid and grid.battery_capacity > 0 then
    return (format.ratio(grid.available_in_batteries / grid.battery_capacity))
  end
end

stats["roboport-charge"] = function(player)
  local grid = get_grid(player)
  local energy, capacity = 0, 0
  for _, equipment in pairs(grid and grid.equipment or {}) do
    if equipment.type == "roboport-equipment" then
      energy = energy + equipment.energy
      capacity = capacity + equipment.max_energy
    end
  end
  return capacity > 0 and (format.ratio(energy / capacity)) or nil
end

stats["personal-robots"] = function(player)
  local cell = player.character and player.character.logistic_cell
  local network = cell and cell.logistic_network
  if network then
    return format.pair(network.available_construction_robots, network.all_construction_robots)
  end
end

stats["shield"] = function(player)
  local grid = get_grid(player)
  if grid and grid.max_shield > 0 then
    return string.format("%.0f / %.0f", grid.shield, grid.max_shield), grid.shield <= 0
  end
end

-- CHARACTER

stats["inventory-usage"] = function(player)
  local inventory = player.character and player.character.get_main_inventory()
  if inventory and #inventory > 0 then
    -- Empty slots with a filter are also empty
    local used = #inventory - inventory.count_empty_stacks(true, true)
    return (format.ratio(used / #inventory)), nil, { "statsgui.storage-detail", used, #inventory }
  end
end

stats["free-slots"] = function(player)
  local inventory = player.character and player.character.get_main_inventory()
  return inventory and tostring(inventory.count_empty_stacks())
end

stats["health"] = function(player)
  local character = player.character
  if character then
    return string.format("%.0f / %.0f", math.ceil(character.health), character.max_health),
      character.get_health_ratio() < 0.3
  end
end

stats["running-speed"] = function(player)
  return player.character and format_speed(player.character.character_running_speed)
end

stats["movement-bonus"] = function(player)
  local character = player.character
  if character then
    local grid = character.grid
    return format.bonus(
      character.force.character_running_speed_modifier
        + character.character_running_speed_modifier
        + (grid and grid.movement_bonus or 0)
    )
  end
end

stats["deaths"] = function(_, context)
  return format.count(context.player_table.deaths)
end

stats["distance"] = function(_, context)
  local meters = context.player_table.distance
  if meters < 999.5 then
    return string.format("≈ %.0f m", meters)
  end
  local kilometers = meters / 1000
  return string.format(kilometers < 99.95 and "≈ %.1f km" or "≈ %.0f km", kilometers)
end

-- VEHICLE

stats["vehicle-speed"] = function(player)
  local vehicle = player.physical_vehicle
  return vehicle and vehicle.speed and format_speed(vehicle.speed)
end

stats["vehicle-fuel"] = function(player)
  local vehicle = player.physical_vehicle
  local burner = vehicle and vehicle.burner
  if not burner or #burner.inventory == 0 then
    return nil
  end
  local filled = 0
  for i = 1, #burner.inventory do
    local stack = burner.inventory[i]
    if stack.valid_for_read then
      filled = filled + stack.count / stack.prototype.stack_size
    end
  end
  local text, percentage = format.ratio(filled / #burner.inventory)
  return text, percentage < 5
end

return stats
