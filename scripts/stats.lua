--- The calculation of every stat in `groups.lua`, by the name of its value. There is one file for each group.
---
--- A function receives what its scope is about, see `scripts/metrics.lua`, and returns:
--- 1. the value, or `nil` without a value, which is not the same as 0
--- 2. whether there is a problem
--- 3. more information for the tooltip
--- 4. another icon than the one in `groups.lua`
--- @alias StatFunction fun(source: any, context: MetricsContext, cell: StatCell, state: table): LocalisedString?, boolean?, LocalisedString?, SpritePath?
local stats = {}

local groups = require("groups")

for _, group in pairs(groups) do
  for name, calculate in pairs(require("scripts.stats." .. group.name)) do
    stats[name] = calculate
  end
end

-- Stats about a selected product, which belong to more than one group
for name, calculate in pairs(require("scripts.stats.products")) do
  stats[name] = calculate
end

return stats
