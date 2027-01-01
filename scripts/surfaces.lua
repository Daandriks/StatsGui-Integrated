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

--- @param e EventData.on_chunk_generated
function surfaces.on_chunk_generated(e)
  local bounds = storage.surface_bounds[e.surface.index]
  if bounds then
    extend_bounds(bounds, e.area)
  end
end

function surfaces.on_surface_deleted(surface_index)
  storage.surface_bounds[surface_index] = nil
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
