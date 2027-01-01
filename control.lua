local constants = require("constants")

local cells = require("scripts.cells")
local counters = require("scripts.counters")
local dashboard = require("scripts.dashboard")
local dashboard_migration = require("scripts.dashboard-migration")
local electric_network = require("scripts.electric-network")
local external_sensors = require("scripts.external-sensors")
local logistic_network = require("scripts.logistic-network")
local panel_layout = require("scripts.panel-layout")
local player_data = require("scripts.player-data")
local preprocessors = require("scripts.preprocessors")
local quick_settings = require("scripts.quick-settings")
local scan = require("scripts.scan")
local selection_settings = require("scripts.selection-settings")
local selections = require("scripts.selections")
local surfaces = require("scripts.surfaces")

--- @param player_index uint
--- @return LuaPlayer?
--- @return table? player_table
local function get_player(player_index)
  local player = game.get_player(player_index)
  local player_table = storage.players[player_index]
  if player and player_table then
    return player, player_table
  end
end

--- @param player LuaPlayer
--- @param cache table?
local function update_dashboard(player, player_table, cache)
  if dashboard.update(player, player_table, cache) then
    quick_settings.raise(player_table)
  end
end

--- @param player LuaPlayer
local function refresh(player, player_table)
  player_data.update_settings(player, player_table)
  update_dashboard(player, player_table)
  quick_settings.refresh(player, player_table)
end

--- @param e { player_index: uint }
local function update_player(e)
  local player, player_table = get_player(e.player_index)
  if player then
    update_dashboard(player, player_table)
    quick_settings.update_network(player, player_table)
  end
end

-- -----------------------------------------------------------------------------
-- EVENT HANDLERS

-- BOOTSTRAP

script.on_init(function()
  storage.main_logistic_networks = {}
  storage.main_networks = {}
  storage.players = {}
  storage.research_progress_samples = {}
  counters.init()
  storage.surface_bounds = {}
  storage.surface_blocks = {}
  scan.reset()
  for i, player in pairs(game.players) do
    player_data.init(i)
    player_data.migrate_single_line(player)
    quick_settings.add_button(player)
    refresh(player, storage.players[i])
  end
end)

script.on_load(scan.register)

script.on_configuration_changed(function()
  storage.main_logistic_networks = storage.main_logistic_networks or {}
  storage.main_networks = storage.main_networks or {}
  storage.research_progress_samples = {}
  storage.research_progress_strings = nil
  counters.init()
  storage.surface_bounds = storage.surface_bounds or {}
  storage.surface_blocks = storage.surface_blocks or {}
  scan.reset()
  for i, player in pairs(game.players) do
    local player_table = storage.players[i]
    player_data.migrate_stats_window(player_table)
    quick_settings.add_button(player)
    quick_settings.close(player_table)
    player_data.migrate_counters(player_table)
    selections.validate(player_table)
    local migrate = not player_table.has_group_settings
    player_data.migrate_group_settings(player, player_table)
    player_data.update_settings(player, player_table)
    if migrate then
      dashboard_migration.migrate(player, player_table)
    end
    -- Rebuild the panels, because the groups or the stats of other mods may have changed
    dashboard.destroy(player_table)
    refresh(player, player_table)
  end
end)

-- PLAYER

script.on_event(defines.events.on_singleplayer_init, counters.on_singleplayer_init)

script.on_event(defines.events.on_player_joined_game, function(e)
  local player_table = storage.players[e.player_index]
  if player_table then
    counters.start_session(player_table)
  end
end)

script.on_event(defines.events.on_player_created, function(e)
  local player = game.get_player(e.player_index)
  player_data.init(e.player_index)
  quick_settings.add_button(player)
  refresh(player, storage.players[e.player_index])
end)

script.on_event(defines.events.on_player_removed, function(e)
  storage.players[e.player_index] = nil
end)

script.on_event({
  defines.events.on_cutscene_cancelled,
  defines.events.on_cutscene_finished,
  defines.events.on_cutscene_started,
  defines.events.on_player_changed_surface,
  defines.events.on_player_controller_changed,
  defines.events.on_player_display_resolution_changed,
  defines.events.on_player_display_scale_changed,
}, update_player)

script.on_event(defines.events.on_player_died, function(e)
  counters.on_player_died(storage.players[e.player_index])
end)

script.on_event(defines.events.on_player_changed_position, function(e)
  counters.on_player_moved(game.get_player(e.player_index), storage.players[e.player_index])
end)

-- RESEARCH

script.on_event({
  defines.events.on_research_finished,
  defines.events.on_research_reversed,
}, function(e)
  counters.on_research_changed(e.research.force)
end)

script.on_event({
  defines.events.on_force_reset,
  defines.events.on_technology_effects_reset,
}, function(e)
  counters.on_research_changed(e.force)
end)

-- PRODUCTION

script.on_event(defines.events.on_rocket_launched, counters.on_rocket_launched)

-- DEFENSE

script.on_event(defines.events.on_entity_died, counters.on_entity_died, counters.entity_died_filters)

-- SURFACES AND FORCES

script.on_event(defines.events.on_chunk_generated, surfaces.on_chunk_generated)

script.on_event(defines.events.on_surface_deleted, function(e)
  electric_network.on_surface_deleted(e.surface_index)
  logistic_network.on_surface_deleted(e.surface_index)
  counters.on_surface_deleted(e.surface_index)
  scan.forget("surface_index", e.surface_index)
  surfaces.on_surface_deleted(e.surface_index)
end)

script.on_event(defines.events.on_forces_merged, function(e)
  storage.main_networks[e.source_index] = nil
  storage.main_logistic_networks[e.source_index] = nil
  scan.forget("force_index", e.source_index)
  counters.on_forces_merged(e)
end)

-- SETTINGS

-- Settings that do not change the layout
local other_settings = {
  ["statsgui-hide-panels-on-entity-hover"] = true,
  ["statsgui-lock-position"] = true,
  ["statsgui-show-playtime-in-days"] = true,
}

script.on_event(defines.events.on_runtime_mod_setting_changed, function(e)
  if string.sub(e.setting, 1, 9) ~= "statsgui-" or not e.player_index then
    return
  end
  local player, player_table = get_player(e.player_index)
  if player and not player_table.is_migrating then
    if not other_settings[e.setting] then
      panel_layout.remeasure_bar(player_table)
    end
    refresh(player, player_table)
  end
end)

-- INTERFACE OF THE GAME

script.on_event(defines.events.on_selected_entity_changed, function(e)
  local player, player_table = get_player(e.player_index)
  if player then
    dashboard.update_hover(player, player_table)
  end
end)

script.on_event(defines.events.on_string_translated, function(e)
  local player, player_table = get_player(e.player_index)
  if player and panel_layout.on_string_translated(player_table, e) then
    update_dashboard(player, player_table)
  end
end)

-- TICK

-- there is no event for the moment at which the panels are shown again
script.on_nth_tick(10, function()
  for _, player in pairs(game.connected_players) do
    local player_table = storage.players[player.index]
    if player_table.hovering then
      dashboard.update_hover(player, player_table)
    end
  end
end)

-- update stats once per second
script.on_nth_tick(60, function()
  -- run preprocessors
  for _, preprocessor in pairs(preprocessors) do
    preprocessor()
  end
  -- update GUIs
  local cache, checked, demand = {}, {}, {}
  for _, player in pairs(game.connected_players) do
    local player_table = storage.players[player.index]
    local needs, force, surface = cells.get_needs(player.index, player_table), player.force, player.surface
    for kind in pairs(needs.scans) do
      scan.add_demand(demand, kind, force, surface)
    end
    if needs.electric then
      -- once per surface, and not for players who selected a network themselves
      local key = force.index .. "/" .. surface.index
      if not checked[key] and not player_table.networks[surface.index] then
        checked[key] = true
        electric_network.check_main(force, surface)
      end
    end
    -- another mod can rebuild the button bar
    quick_settings.add_button(player)
    update_dashboard(player, player_table, cache)
    quick_settings.update_network(player, player_table)
  end
  scan.update(demand)
end)

-- GUI

script.on_event(defines.events.on_gui_location_changed, function(e)
  local player, player_table = get_player(e.player_index)
  if player and dashboard.on_moved(player, player_table, e.element) then
    quick_settings.raise(player_table)
  end
end)

--- @type table<string, fun(player: LuaPlayer, player_table: table, element: LuaGuiElement)>
local gui_actions = {
  ["toggle"] = function(player, player_table)
    player_table.selecting_network = nil
    quick_settings.toggle(player, player_table)
  end,
  ["setting"] = function(player, _, element)
    player.mod_settings[element.tags.setting] = { value = element.state }
  end,
  ["category"] = function(player, player_table, element)
    quick_settings.select(player, player_table, element.tags.category)
  end,
  ["layout"] = function(player, _, element)
    player.mod_settings["statsgui-panel-layout-" .. element.tags.group] =
      { value = element.switch_state == "left" and "horizontal" or "vertical" }
  end,
  ["position"] = function(player, _, element)
    player.mod_settings["statsgui-panel-position-" .. element.tags.group] =
      { value = constants.positions[element.selected_index] }
  end,
  ["reset-layout"] = function(player, player_table, element)
    dashboard.reset_position(player_table, element.tags.group)
    refresh(player, player_table)
  end,
  ["reset-all-layouts"] = function(player, player_table)
    dashboard.reset_position(player_table)
    panel_layout.remeasure_bar(player_table)
    refresh(player, player_table)
  end,
  ["automatic-network"] = function(player, player_table, element)
    local network = element.tags.group == "logistics" and logistic_network or electric_network
    network.set_automatic(player, player_table, element.state)
    refresh(player, player_table)
  end,
  ["select-network"] = function(player, player_table, element)
    local logistic = element.tags.group == "logistics"
    quick_settings.close(player_table)
    player_table.selecting_network = logistic and "logistic" or true
    player.print({ logistic and "statsgui.select-logistic-network-hint" or "statsgui.select-network-hint" })
  end,
}

for name, action in pairs(selection_settings.actions) do
  gui_actions[name] = function(player, player_table, element)
    local rebuild = action(player_table, element)
    cells.invalidate(player.index, player_table)
    update_dashboard(player, player_table)
    if rebuild then
      quick_settings.refresh(player, player_table)
    end
  end
end

local function on_gui_action(e, types)
  local element = e.element
  if element.get_mod() ~= script.mod_name or not types[element.type] then
    return
  end
  local action = gui_actions[element.tags.statsgui]
  local player, player_table = get_player(e.player_index)
  if action and player then
    action(player, player_table, element)
  end
end

script.on_event(defines.events.on_gui_click, function(e)
  on_gui_action(e, { button = true, ["sprite-button"] = true })
end)

script.on_event(defines.events.on_gui_checked_state_changed, function(e)
  on_gui_action(e, { checkbox = true })
end)

script.on_event(defines.events.on_gui_elem_changed, function(e)
  on_gui_action(e, { ["choose-elem-button"] = true })
end)

script.on_event(defines.events.on_gui_text_changed, function(e)
  on_gui_action(e, { textfield = true })
end)

script.on_event(defines.events.on_gui_switch_state_changed, function(e)
  on_gui_action(e, { switch = true })
end)

script.on_event(defines.events.on_gui_selection_state_changed, function(e)
  on_gui_action(e, { ["drop-down"] = true })
end)

--- Selects the network of the electric pole, space platform or roboport that the player opened after clicking "Select
--- network".
--- @param e EventData.on_gui_opened
local function select_network(player, player_table, e)
  local entity = e.gui_type == defines.gui_type.entity and e.entity
  if entity and entity.type == "space-platform-hub" then
    -- The network of a platform is opened from the hub
    return
  end
  local logistic = player_table.selecting_network == "logistic"
  player_table.selecting_network = nil
  if logistic then
    if not (entity and entity.type == "roboport" and entity.force == player.force) then
      return
    end
    logistic_network.select_roboport(player_table, entity)
  elseif entity and entity.type == "electric-pole" then
    electric_network.select_pole(player_table, entity)
  elseif e.gui_type == defines.gui_type.global_electric_network then
    electric_network.select_surface(player_table, player.surface.index)
  else
    return
  end
  player.opened = nil
  update_dashboard(player, player_table)
  quick_settings.open(player, player_table)
end

script.on_event(defines.events.on_gui_opened, function(e)
  local player, player_table = get_player(e.player_index)
  if not player then
    return
  end
  if player_table.selecting_network then
    select_network(player, player_table, e)
  end
  if e.entity and e.entity.valid and e.entity.type == "locomotive" then
    update_dashboard(player, player_table)
  end
end)

script.on_event(defines.events.on_gui_closed, function(e)
  local player, player_table = get_player(e.player_index)
  if not player then
    return
  end
  if e.element and e.element == player_table.quick_settings then
    quick_settings.close(player_table)
  end
  if e.entity and e.entity.valid and e.entity.type == "locomotive" then
    update_dashboard(player, player_table)
  end
end)

-- -----------------------------------------------------------------------------
-- REMOTE INTERFACE

remote.add_interface("StatsGui", {
  add_preprocessor = function(interface, func)
    -- create a dummy function that calls the specified remote interface and returns what it returns
    preprocessors[#preprocessors + 1] = function()
      return remote.call(interface, func)
    end
  end,
  add_sensor = function(interface, func)
    -- create a dummy function that calls the specified remote interface and returns what it returns
    external_sensors.list[#external_sensors.list + 1] = function(player)
      return remote.call(interface, func, player)
    end
  end,
  version = function()
    return constants.interface_version
  end,
})
