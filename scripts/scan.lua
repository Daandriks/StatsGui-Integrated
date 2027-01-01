--- Counts entities on a surface in small steps, because going through a whole surface at once would stop a large factory
--- for a moment. At most one block of a surface is read per tick, and only for stats that a connected player can see.
---
--- A task belongs to one kind of scan, one force and one surface, and goes through the surface in rounds. A stat shows the
--- result of the last complete round. Everything is in `storage`, so that it is the same for every player in multiplayer.
local scan = {}

local constants = require("constants")

local surfaces = require("scripts.surfaces")

--- @class ScanKind
--- @field priority uint A lower number goes first
--- @field duration uint The wanted number of ticks for a round
--- @field limit uint Blocks with more entities are split
--- @field get_filters fun(force: LuaForce): EntitySearchFilters[]
--- @field new_result fun(): table
--- @field read fun(entity: LuaEntity, result: table, filter_index: uint, force: LuaForce, surface: LuaSurface)

--- @class ScanBlock
--- @field [1] int Left
--- @field [2] int Top
--- @field [3] uint Size

--- @class ScanTask
--- @field kind string
--- @field force_index uint
--- @field surface_index uint
--- @field active boolean Whether a player can see the result
--- @field needed_tick uint
--- @field known table<string, boolean> Blocks of which the number of entities is known, `true` if it has to be split
--- @field blocks ScanBlock[]? The blocks that still have to be read in this round, the last one first
--- @field partial table?
--- @field next_tick uint
--- @field rounds uint? Number of complete rounds
--- @field started uint
--- @field result table? Of the last complete round
--- @field duration uint? Of the last complete round, in ticks
--- @field finished uint? Tick at which the last complete round ended

local status = defines.entity_status
local is_working = { [status.working] = true, [status.low_power] = true }

local lacks_ingredients = {
  [status.item_ingredient_shortage] = true,
  [status.fluid_ingredient_shortage] = true,
  [status.no_ingredients] = true,
}

--- @type table<string, ScanKind>
local kinds = {}

kinds.labs = {
  priority = 2,
  duration = 20 * 60,
  limit = 500,
  get_filters = function(force)
    return { { type = "lab", force = force } }
  end,
  new_result = function()
    return { total = 0, working = 0 }
  end,
  read = function(entity, result)
    result.total = result.total + 1
    if is_working[entity.status] then
      result.working = result.working + 1
    end
  end,
}

kinds.turrets = {
  priority = 1,
  duration = 10 * 60,
  limit = 500,
  get_filters = function(force)
    return { { type = { "ammo-turret", "artillery-turret" }, force = force } }
  end,
  new_result = function()
    return { empty = 0 }
  end,
  read = function(turret, result)
    if turret.status == status.no_ammo then
      result.empty = result.empty + 1
    end
  end,
}

-- Furnaces and rocket silos are only included in the problems, because they are not assembling machines
kinds.machines = {
  priority = 2,
  duration = 20 * 60,
  limit = 500,
  get_filters = function(force)
    return { { type = "assembling-machine", force = force }, { type = { "furnace", "rocket-silo" }, force = force } }
  end,
  new_result = function()
    return { total = 0, working = 0, lacking = 0, full = 0 }
  end,
  read = function(entity, result, filter_index)
    local entity_status = entity.status
    if filter_index == 1 then
      result.total = result.total + 1
      if is_working[entity_status] then
        result.working = result.working + 1
      end
    end
    if lacks_ingredients[entity_status] then
      result.lacking = result.lacking + 1
    elseif entity_status == status.full_output then
      result.full = result.full + 1
    end
  end,
}

local construction_fields = { "ghosts", "deconstruct", "upgrade" }

kinds.construction = {
  priority = 3,
  duration = 20 * 60,
  limit = 120,
  get_filters = function(force)
    return {
      { type = { "entity-ghost", "tile-ghost" }, force = force },
      -- Trees and rocks belong to nobody
      { to_be_deconstructed = true, force = { force, "neutral" } },
      { to_be_upgraded = true, force = force },
    }
  end,
  new_result = function()
    return { ghosts = 0, deconstruct = 0, upgrade = 0 }
  end,
  read = function(_, result, filter_index)
    local field = construction_fields[filter_index]
    result[field] = result[field] + 1
  end,
}

kinds.missing = {
  priority = 3,
  duration = 20 * 60,
  limit = 120,
  get_filters = function(force)
    return { { type = { "entity-ghost", "tile-ghost" }, force = force } }
  end,
  new_result = function()
    return { networks = {} }
  end,
  read = function(ghost, result, _, force, surface)
    -- Robots always use the first item
    local items = ghost.ghost_prototype.items_to_place_this
    local item = items and items[1]
    if not item then
      return
    end
    local quality = ghost.type == "entity-ghost" and ghost.quality.name or "normal"
    local key = item.name .. "/" .. quality
    for _, network in pairs(surface.find_logistic_networks_by_construction_area(ghost.position, force)) do
      local needs = result.networks[network.network_id]
      if not needs then
        needs = {}
        result.networks[network.network_id] = needs
      end
      local need = needs[key]
      if not need then
        need = { name = item.name, quality = quality, amount = 0 }
        needs[key] = need
      end
      need.amount = need.amount + (item.count or 1)
    end
  end,
}

--- @type string[]?
local storage_chests

local function get_storage_chests()
  if not storage_chests then
    storage_chests = {}
    for name, prototype in pairs(prototypes.get_entity_filtered({ { filter = "type", type = "logistic-container" } })) do
      if prototype.logistic_mode == "storage" then
        storage_chests[#storage_chests + 1] = name
      end
    end
  end
  return storage_chests
end

kinds.storage = {
  priority = 4,
  duration = 60 * 60,
  limit = 140,
  get_filters = function(force)
    local names = get_storage_chests()
    return #names > 0 and { { name = names, force = force } } or {}
  end,
  new_result = function()
    return { networks = {} }
  end,
  read = function(chest, result)
    local network = chest.logistic_network
    if not network then
      return
    end
    local slots = result.networks[network.network_id]
    if not slots then
      slots = { total = 0, empty = 0 }
      result.networks[network.network_id] = slots
    end
    local inventory = chest.get_inventory(defines.inventory.chest)
    local open_slots = inventory.supports_bar() and inventory.get_bar() - 1 or #inventory
    if open_slots >= #inventory then
      slots.total = slots.total + #inventory
      slots.empty = slots.empty + inventory.count_empty_stacks()
      return
    end
    -- Without the slots that the player closed with the red bar
    slots.total = slots.total + open_slots
    for i = 1, open_slots do
      if not inventory[i].valid_for_read then
        slots.empty = slots.empty + 1
      end
    end
  end,
}

--- @type string[]?
local building_types

local function get_building_types()
  if not building_types then
    building_types = {}
    local seen = {}
    for _, prototype in pairs(prototypes.entity) do
      if prototype.is_building and not seen[prototype.type] then
        seen[prototype.type] = true
        building_types[#building_types + 1] = prototype.type
      end
    end
  end
  return building_types
end

kinds.damage = {
  priority = 5,
  duration = 60 * 60,
  limit = 800,
  get_filters = function(force)
    return { { type = get_building_types(), force = force } }
  end,
  new_result = function()
    return { damaged = 0 }
  end,
  read = function(building, result)
    local ratio = building.get_health_ratio()
    if ratio and ratio < 1 then
      result.damaged = result.damaged + 1
    end
  end,
}

-- BLOCKS

local function get_key(left, top, size)
  return left .. "," .. top .. "," .. size
end

--- @param task ScanTask
--- @param blocks ScanBlock[]
local function add_block(task, blocks, left, top, size)
  if size > constants.scan_min_block_size and task.known[get_key(left, top, size)] then
    local half = size / 2
    add_block(task, blocks, left, top, half)
    add_block(task, blocks, left + half, top, half)
    add_block(task, blocks, left, top + half, half)
    add_block(task, blocks, left + half, top + half, half)
  else
    blocks[#blocks + 1] = { left, top, size }
  end
end

--- @param task ScanTask
--- @param surface LuaSurface
local function start_round(task, surface)
  local blocks = {}
  for _, block in ipairs(surfaces.get_blocks(surface)) do
    add_block(task, blocks, block[1], block[2], constants.scan_block_size)
  end
  task.blocks = blocks
  task.partial = kinds[task.kind].new_result()
  task.started = game.tick
end

--- @param task ScanTask
--- @param force LuaForce
--- @param surface LuaSurface
local function read_block(task, force, surface)
  local kind, blocks = kinds[task.kind], task.blocks
  local block = blocks[#blocks]
  local left, top, size = block[1], block[2], block[3]
  local right, bottom = left + size, top + size
  local key = get_key(left, top, size)
  local filters = kind.get_filters(force)
  for _, filter in pairs(filters) do
    filter.area = { { left, top }, { right, bottom } }
  end
  blocks[#blocks] = nil

  local can_split = size > constants.scan_min_block_size
  if can_split and task.known[key] == nil then
    -- Searching also takes longer if there are many other entities. Counting stops at the limit
    local crowded = constants.scan_crowded_block
    local area = { { left, top }, { right, bottom } }
    local split = surface.count_entities_filtered({ area = area, limit = crowded }) >= crowded
    if not split then
      local count = 0
      for _, filter in pairs(filters) do
        count = count + surface.count_entities_filtered(filter)
      end
      split = count > kind.limit
    end
    task.known[key] = split
    if task.known[key] then
      add_block(task, blocks, left, top, size)
      return
    end
  end

  local read, result, count = kind.read, task.partial, 0
  for i, filter in ipairs(filters) do
    local entities = surface.find_entities_filtered(filter)
    count = count + #entities
    for _, entity in pairs(entities) do
      -- An entity on the edge is found in more than one block, but only counts in the block with its center
      local position = entity.position
      local x, y = position.x, position.y
      if x >= left and x < right and y >= top and y < bottom then
        read(entity, result, i, force, surface)
      end
    end
  end
  if can_split and count > kind.limit then
    task.known[key] = true
  end
end

-- TASKS

local function on_tick()
  local tick = game.tick
  -- The task that waits the longest. The queue is in order of priority
  local task
  for _, other in ipairs(storage.scan_queue) do
    if other.next_tick <= tick and (not task or other.next_tick < task.next_tick) then
      task = other
    end
  end
  if not task then
    return
  end
  local force, surface = game.forces[task.force_index], game.get_surface(task.surface_index)
  if not force or not surface then
    return
  end

  if not task.blocks then
    start_round(task, surface)
  end
  local blocks = task.blocks
  if #blocks > 0 then
    read_block(task, force, surface)
  end
  -- Spreads the remaining blocks over the remaining time
  local remaining = task.started + kinds[task.kind].duration - tick
  task.next_tick = tick + math.max(1, math.floor(remaining / math.max(1, #blocks)))
  if #blocks == 0 then
    task.result, task.partial, task.blocks = task.partial, nil, nil
    task.duration = math.max(60, tick - task.started)
    task.finished = tick
    task.rounds = (task.rounds or 0) + 1
    if task.rounds % constants.scan_known_rounds == 0 then
      task.known = {}
    end
  end
end

--- Only uses an event for every tick while there is something to count. Also has to be called after loading a save.
function scan.register()
  local active = storage.scan_queue and #storage.scan_queue > 0
  script.on_event(defines.events.on_tick, active and on_tick or nil)
end

local function update_queue()
  local queue = {}
  for _, task in pairs(storage.scans) do
    if task.active then
      queue[#queue + 1] = task
    end
  end
  table.sort(queue, function(a, b)
    local a_priority, b_priority = kinds[a.kind].priority, kinds[b.kind].priority
    if a_priority ~= b_priority then
      return a_priority < b_priority
    elseif a.surface_index ~= b.surface_index then
      return a.surface_index < b.surface_index
    elseif a.force_index ~= b.force_index then
      return a.force_index < b.force_index
    end
    return a.kind < b.kind
  end)
  storage.scan_queue = queue
  scan.register()
end

local function get_task_key(kind, force_index, surface_index)
  return kind .. "/" .. force_index .. "/" .. surface_index
end

--- @class ScanDemand
--- @field kind string
--- @field force_index uint
--- @field surface_index uint

--- @param demand table<string, ScanDemand>
--- @param kind string
--- @param force LuaForce
--- @param surface LuaSurface
function scan.add_demand(demand, kind, force, surface)
  demand[get_task_key(kind, force.index, surface.index)] =
    { kind = kind, force_index = force.index, surface_index = surface.index }
end

--- Starts and stops the tasks. Called once per second.
--- @param demand table<string, ScanDemand> What the connected players can see right now
function scan.update(demand)
  local tasks, tick, changed = storage.scans, game.tick, false
  for key, wanted in pairs(demand) do
    local task = tasks[key]
    if not task then
      task = {
        kind = wanted.kind,
        force_index = wanted.force_index,
        surface_index = wanted.surface_index,
        known = {},
      }
      tasks[key] = task
    end
    task.needed_tick = tick
    if not task.active then
      task.active = true
      task.blocks, task.partial = nil, nil
      task.next_tick = tick
      changed = true
    end
  end
  for key, task in pairs(tasks) do
    if task.active and task.needed_tick ~= tick then
      task.active = false
      changed = true
    elseif not task.active and tick - task.needed_tick > constants.scan_result_lifetime then
      -- Until then, a player who quickly looks at another surface does not have to wait for a new result
      tasks[key] = nil
    end
  end
  if changed then
    update_queue()
  end
end

--- @param kind string
--- @param force LuaForce
--- @param surface LuaSurface
--- @return table? result Of the last complete round
--- @return uint? duration Of that round, in ticks
--- @return uint? finished Tick at which that round ended
function scan.get(kind, force, surface)
  local task = storage.scans[get_task_key(kind, force.index, surface.index)]
  if task then
    return task.result, task.duration, task.finished
  end
end

--- Forgets the tasks of a surface or a force that does not exist anymore.
--- @param field "force_index"|"surface_index"
--- @param index uint
function scan.forget(field, index)
  for key, task in pairs(storage.scans) do
    if task[field] == index then
      storage.scans[key] = nil
    end
  end
  update_queue()
end

--- Starts again, because the prototypes may have changed.
function scan.reset()
  storage.scans = {}
  storage.scan_queue = {}
  scan.register()
end

return scan
