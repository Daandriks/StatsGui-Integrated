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
--- @field interval uint
--- @field next_tick uint
--- @field started uint
--- @field result table? Of the last complete round
--- @field duration uint? Of the last complete round, in ticks

local status = defines.entity_status
local is_working = { [status.working] = true, [status.low_power] = true }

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
--- @param queue_size uint
local function start_round(task, surface, queue_size)
  local bounds, size = surfaces.get_bounds(surface), constants.scan_block_size
  local blocks = {}
  for top = math.floor(bounds.top / size) * size, bounds.bottom - 1, size do
    for left = math.floor(bounds.left / size) * size, bounds.right - 1, size do
      add_block(task, blocks, left, top, size)
    end
  end
  task.blocks = blocks
  task.partial = kinds[task.kind].new_result()
  task.started = game.tick
  -- Leaves enough ticks for the other tasks
  task.interval = math.max(queue_size, math.floor(kinds[task.kind].duration / math.max(1, #blocks)))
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
    -- Counting is much faster than reading
    local count = 0
    for _, filter in pairs(filters) do
      count = count + surface.count_entities_filtered(filter)
    end
    task.known[key] = count > kind.limit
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
  for _, task in ipairs(storage.scan_queue) do
    if tick >= task.next_tick then
      local force, surface = game.forces[task.force_index], game.get_surface(task.surface_index)
      if force and surface then
        if not task.blocks then
          start_round(task, surface, #storage.scan_queue)
        end
        task.next_tick = tick + task.interval
        if #task.blocks > 0 then
          read_block(task, force, surface)
        end
        if #task.blocks == 0 then
          task.result, task.partial = task.partial, nil
          task.duration = tick - task.started + task.interval
          task.blocks = nil
        end
      end
      return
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
function scan.get(kind, force, surface)
  local task = storage.scans[get_task_key(kind, force.index, surface.index)]
  if task then
    return task.result, task.duration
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
