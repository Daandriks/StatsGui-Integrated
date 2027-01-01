--- Estimates how long the current research takes. Based on "improved research queue" by sonaxaton:
--- https://github.com/dbeckwith/factorio-research-queue/blob/af6404ab696502a86eec40a4baf7fe00d0c714c7/control.lua#L316
local research_progress = {}

local flib_format = require("__flib__.format")

local constants = require("constants")

--- @class ResearchSample
--- @field tech string
--- @field progress double
--- @field tick uint

--- Adds a sample at most once per second. Only called while a player can see the result.
--- @param force LuaForce
--- @param tech LuaTechnology
--- @return ResearchSample[]
local function get_samples(force, tech)
  local all_samples, tick = storage.research_progress_samples, game.tick
  local samples = all_samples[force.index]
  local last = samples and samples[#samples]
  if last and tick - last.tick < 60 then
    return samples
  end
  if not last or tick - last.tick > 2 * 60 then
    -- The stat was turned off for some time
    samples = {}
    all_samples[force.index] = samples
  end
  samples[#samples + 1] = { tech = tech.name, progress = force.research_progress, tick = tick }
  if #samples > constants.research_progress_samples_count then
    table.remove(samples, 1)
  end
  return samples
end

--- @param force LuaForce
--- @return string? time
function research_progress.get(force)
  local tech = force.current_research
  if not tech then
    return nil
  end
  local samples = get_samples(force, tech)
  local estimated_ticks, count = 0, 0
  for i = 2, #samples do
    local previous, current = samples[i - 1], samples[i]
    if previous.tech == current.tech then
      -- How much the progress increased per tick
      local speed = (current.progress - previous.progress) / (current.tick - previous.tick)
      -- Do not count a negative speed, for whatever reason
      if speed > 0 then
        estimated_ticks = estimated_ticks + (1 - current.progress) / speed
        count = count + 1
      end
    end
  end
  return count > 0 and flib_format.time(estimated_ticks / count) or "∞"
end

return research_progress
