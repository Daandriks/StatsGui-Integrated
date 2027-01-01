local constants = require("constants")

--- What several parts of the mod need to know about a surface.
local surfaces = {}

--- @param area BoundingBox
local function extend_bounds(bounds, area)
  bounds.left = math.min(bounds.left, area.left_top.x)
  bounds.top = math.min(bounds.top, area.left_top.y)
  bounds.right = math.max(bounds.right, area.right_bottom.x)
  bounds.bottom = math.max(bounds.bottom, area.right_bottom.y)
end

--- The generated part of the surface. Going through all chunks is expensive on large maps, so that is only done once.
--- @param surface LuaSurface
function surfaces.get_bounds(surface)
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

--- @class SurfaceBlocks
--- @field list MapPosition.1[] The left top of every block
--- @field seen table<string, boolean>

--- @param blocks SurfaceBlocks
--- @param area BoundingBox
local function add_to_blocks(blocks, area)
  local size = constants.scan_block_size
  local left, top = math.floor(area.left_top.x / size) * size, math.floor(area.left_top.y / size) * size
  local key = left .. "," .. top
  if not blocks.seen[key] then
    blocks.seen[key] = true
    blocks.list[#blocks.list + 1] = { left, top }
  end
end

--- The blocks with at least one generated chunk. A single chunk can be very far away, so the bounds are not suitable to go
--- through a surface in blocks.
--- @param surface LuaSurface
--- @return MapPosition.1[]
function surfaces.get_blocks(surface)
  local blocks = storage.surface_blocks[surface.index]
  if not blocks then
    blocks = { list = {}, seen = {} }
    for chunk in surface.get_chunks() do
      add_to_blocks(blocks, chunk.area)
    end
    storage.surface_blocks[surface.index] = blocks
  end
  return blocks.list
end

--- @param e EventData.on_chunk_generated
function surfaces.on_chunk_generated(e)
  local blocks = storage.surface_blocks[e.surface.index]
  if blocks then
    add_to_blocks(blocks, e.area)
  end
  local bounds = storage.surface_bounds[e.surface.index]
  if bounds then
    extend_bounds(bounds, e.area)
  end
end

function surfaces.on_surface_deleted(surface_index)
  storage.surface_bounds[surface_index] = nil
  storage.surface_blocks[surface_index] = nil
end

--- @param surface LuaSurface
--- @return LocalisedString name
--- @return "planet"|"platform"|"surface" kind
function surfaces.get_name(surface)
  if surface.platform then
    return surface.platform.name, "platform"
  end
  if surface.planet then
    return surface.planet.prototype.localised_name, "planet"
  end
  return surface.localised_name or surface.name, "surface"
end

return surfaces
