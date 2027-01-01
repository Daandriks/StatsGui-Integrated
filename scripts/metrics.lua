--- Calculates the values of the visible stats, and only when they are due. Players who see the same thing share one
--- calculation. Nothing is calculated for a stat that no connected player can see.
local metrics = {}

local electric_network = require("scripts.electric-network")
local format = require("scripts.format")
local logistic_network = require("scripts.logistic-network")
local stats = require("scripts.stats")

--- @class MetricsContext What a player sees, during one update
--- @field player LuaPlayer
--- @field player_table table
--- @field settings table
--- @field force LuaForce
--- @field surface LuaSurface
--- @field second uint
--- @field cache table Results that are shared between the players during one update
--- @field sources table<string, MetricsSource>

--- @class MetricsSource What a stat is about
--- @field value any Nil if there is nothing to calculate
--- @field key string Changes if this is about something else, for example another surface
--- @field tooltip LocalisedString? Describes the network
--- @field tooltip_key string?
--- @field lost boolean? Whether the network that the player selected does not exist anymore

--- @class MetricsRecord The latest result of a cell, stored in `player_table.values`
--- @field scope string
--- @field value LocalisedString?
--- @field value_key string
--- @field alert boolean?
--- @field detail LocalisedString?
--- @field detail_key string
--- @field icon SpritePath?
--- @field state table For a calculation that needs something from the previous time

--- @type table<string, fun(context: MetricsContext): MetricsSource>
local sources = {}

sources.player = function(context)
  return { value = context.player, key = "" }
end

sources.planet = function(context)
  return { value = context.surface, key = context.force.index .. "/" .. context.surface.index }
end

sources.force = function(context)
  return { value = context.force, key = tostring(context.force.index) }
end

sources.world = function()
  return { value = true, key = "" }
end

sources.electric = function(context)
  local player, player_table = context.player, context.player_table
  local sub_network, selection, automatic = electric_network.get(player, player_table)
  local _, tooltip, tooltip_key = electric_network.describe(player, sub_network, selection, automatic)
  if sub_network then
    return {
      value = electric_network.read(sub_network, context.cache),
      network = sub_network,
      key = tostring(sub_network.id),
      tooltip = tooltip,
      tooltip_key = tooltip_key,
    }
  end
  -- A missing selected network is a problem, a surface without electricity is not
  return {
    key = automatic and "none" or "lost",
    lost = not automatic,
    tooltip = { "", { automatic and "statsgui.no-network" or "statsgui.network-lost" }, "\n", tooltip },
    tooltip_key = tooltip_key,
  }
end

sources.logistic = function(context)
  local player, player_table = context.player, context.player_table
  local network, selection, automatic = logistic_network.get(player, player_table)
  local _, tooltip, tooltip_key = logistic_network.describe(player, network, selection, automatic)
  if network then
    local key = context.force.index .. "/" .. context.surface.index .. "/" .. network.network_id
    return { value = network, key = key, tooltip = tooltip, tooltip_key = tooltip_key }
  end
  return {
    key = automatic and "none" or "lost",
    lost = not automatic,
    tooltip = { "", { automatic and "statsgui.no-logistic-network" or "statsgui.network-lost" }, "\n", tooltip },
    tooltip_key = tooltip_key,
  }
end

--- @param player LuaPlayer
--- @param cache table?
--- @return MetricsContext
function metrics.get_context(player, player_table, cache)
  return {
    player = player,
    player_table = player_table,
    settings = player_table.settings,
    force = player.force,
    surface = player.surface,
    second = math.floor(game.tick / 60),
    cache = cache or {},
    sources = {},
  }
end

--- @param context MetricsContext
--- @param scope string
--- @return MetricsSource
function metrics.get_source(context, scope)
  local source = context.sources[scope]
  if not source then
    source = sources[scope](context)
    context.sources[scope] = source
  end
  return source
end

--- @param context MetricsContext
--- @param cell StatCell
--- @return MetricsRecord
function metrics.read(context, cell)
  local stat = cell.stat
  local source = metrics.get_source(context, stat.scope)
  local values = context.player_table.values
  local record = values[cell.key]
  if record and record.scope == source.key and (context.second + cell.offset) % stat.rate ~= 0 then
    return record
  end

  local shared_key = (cell.empty and cell.key or cell.value) .. "/" .. source.key
  if stat.scope == "player" or stat.private then
    shared_key = context.player.index .. "/" .. shared_key
  end
  local shared = context.cache[shared_key]
  if shared then
    values[cell.key] = shared
    return shared
  end

  local state = record and record.scope == source.key and record.state or {}
  local value, alert, detail, icon
  if cell.empty then
    detail = { "statsgui.nothing-selected" }
  elseif source.value then
    value, alert, detail, icon = stats[stat.value](source.value, context, cell, state)
  end
  record = {
    scope = source.key,
    value = value,
    value_key = format.key(value),
    alert = alert or source.lost,
    detail = detail,
    detail_key = format.key(detail),
    icon = icon,
    state = state,
  }
  values[cell.key] = record
  context.cache[shared_key] = record
  return record
end

return metrics
