--- The part of Quick settings with the lists of `selections.lua`.
local selection_settings = {}

local constants = require("constants")

local production_flow = require("scripts.production-flow")
local selections = require("scripts.selections")

--- @class SelectionSection
--- @field id string The list in `selections.types`
--- @field stats string[] The stats that use this list
--- @field amount string? Locale key of the amount of every entry
--- @field filters table[]? Limits what can be selected

--- @type table<string, SelectionSection[]> By the name of the group
local sections = {
  production = {
    {
      id = "items",
      stats = { "item-production", "item-consumption", "item-balance", "production-target" },
      amount = "statsgui.target",
    },
    { id = "fluids", stats = { "fluid-production", "fluid-consumption" } },
    { id = "recipes", stats = { "recipe-productivity" } },
  },
  logistics = {
    { id = "stock", stats = { "tracked-stock", "low-stock" }, amount = "statsgui.minimum" },
  },
  research = {
    {
      id = "science",
      stats = { "science-produced", "science-consumed" },
      filters = { { filter = "subgroup", subgroup = "science-pack" } },
    },
  },
}

--- @type table<string, string> Locale keys
local titles = {
  items = "statsgui.items",
  fluids = "statsgui.fluids",
  recipes = "statsgui.recipes",
  science = "statsgui.science-packs",
  stock = "statsgui.tracked-items",
}

local function add_line(parent)
  local line = parent.add({ type = "line" })
  line.style.top_margin = 2
  line.style.bottom_margin = 2
end

--- A row with a name at the left, and space for an element at the right.
local function add_row(parent, label, tooltip)
  local flow = parent.add({ type = "flow", style = "player_input_horizontal_flow" })
  flow.add({ type = "label", caption = tooltip and { "", label, " [img=info]" } or label, tooltip = tooltip })
  flow.add({ type = "empty-widget" }).style.horizontally_stretchable = true
  return flow
end

--- Only if there is more than one quality.
local function add_quality(parent, value, tags, enabled, width)
  local qualities = production_flow.get_qualities()
  if #qualities < 2 then
    return
  end
  local items, selected_index = { { "statsgui.all-qualities" } }, 1
  for i, name in ipairs(qualities) do
    items[i + 1] = prototypes.quality[name].localised_name
    if name == value then
      selected_index = i + 1
    end
  end
  parent.add({
    type = "drop-down",
    items = items,
    selected_index = selected_index,
    enabled = enabled,
    tags = tags,
  }).style.width = width
end

--- @param index uint Index in the drop-down
--- @return string
local function get_quality(index)
  return production_flow.get_qualities()[index - 1] or "all"
end

local function add_period(parent, selection, id, enabled)
  local flow = add_row(parent, { "statsgui.measured-period" }, { "statsgui.measured-period-tooltip" })
  local items = {}
  for i, period in ipairs(production_flow.periods) do
    items[i] = { "statsgui.period-" .. period.name }
  end
  flow.add({
    type = "drop-down",
    items = items,
    selected_index = selection.period,
    enabled = enabled,
    tags = { statsgui = "selection-period", id = id },
  }).style.width =
    constants.quick_settings_wide_drop_down_width
end

--- @param section SelectionSection
--- @param index uint
--- @param entry SelectionEntry?
local function add_elem_button(parent, section, index, entry, style, enabled)
  local elem_type = selections.types[section.id].elem_type
  return parent.add({
    type = "choose-elem-button",
    style = style,
    elem_type = elem_type,
    [elem_type] = entry and entry.name,
    elem_filters = section.filters,
    enabled = enabled,
    tooltip = not entry and { "statsgui.add-" .. elem_type } or nil,
    tags = { statsgui = "selection-entry", id = section.id, index = index },
  })
end

--- Only icons, for a list in which the entries have no settings.
local function add_slots(parent, section, selection, enabled)
  local columns = constants.quick_settings_slot_columns
  local frame = parent.add({ type = "frame", style = "slot_button_deep_frame" })
  local slots = frame.add({ type = "table", style = "slot_table", column_count = columns })
  local used = math.min(#selection.list + 1, constants.selection_limit)
  for i = 1, math.ceil(used / columns) * columns do
    add_elem_button(slots, section, i, selection.list[i], "slot_button", enabled and i <= used)
  end
end

--- A row for each entry, with its own quality and amount.
local function add_entries(parent, section, selection, enabled)
  local has_quality = #production_flow.get_qualities() > 1
  local head = parent.add({ type = "flow", style = "player_input_horizontal_flow" })
  head.add({ type = "label", caption = { "statsgui.item" } }).style.width = 40
  if has_quality then
    head.add({ type = "label", caption = { "statsgui.selected-quality" } }).style.width = 104
  end
  head.add({
    type = "label",
    caption = { "", { section.amount }, " [img=info]" },
    tooltip = { section.amount .. "-tooltip" },
  })
  for i = 1, math.min(#selection.list + 1, constants.selection_limit) do
    local entry = selection.list[i]
    local row = parent.add({ type = "flow", style = "player_input_horizontal_flow" })
    add_elem_button(row, section, i, entry, "slot_button_in_shallow_frame", enabled).style.size = 36
    if entry then
      local function get_tags(action)
        return { statsgui = action, id = section.id, index = i }
      end
      add_quality(row, entry.quality, get_tags("selection-entry-quality"), enabled, 104)
      row.add({
        type = "textfield",
        style = "short_number_textfield",
        text = entry.amount and string.format("%.0f", entry.amount) or "",
        numeric = true,
        enabled = enabled,
        tooltip = { section.amount .. "-tooltip" },
        tags = get_tags("selection-amount"),
      }).style.width = 64
      row.add({
        type = "sprite-button",
        style = "tool_button_red",
        sprite = "utility/trash",
        tooltip = { "statsgui.remove" },
        enabled = enabled,
        tags = get_tags("selection-remove"),
      })
    else
      row.add({ type = "label", caption = { "statsgui.add-item" } }).style.font_color = { 0.6, 0.6, 0.6 }
    end
  end
end

--- @param enabled boolean Whether the group is shown
function selection_settings.add(parent, player_table, group, enabled)
  for _, section in ipairs(sections[group.name] or {}) do
    local id, selection = section.id, player_table.selections[section.id]
    local used = false
    for _, name in pairs(section.stats) do
      used = used or player_table.settings["show_" .. name]
    end
    local section_enabled = enabled and used
    add_line(parent)
    parent.add({
      type = "label",
      style = "caption_label",
      caption = { "", { titles[id] }, " [img=info]" },
      tooltip = { titles[id] .. "-tooltip" },
    })
    if selection.period then
      add_period(parent, selection, id, section_enabled)
    end
    if selection.quality and #production_flow.get_qualities() > 1 then
      local row = add_row(parent, { "statsgui.selected-quality" })
      local tags = { statsgui = "selection-quality", id = id }
      add_quality(row, selection.quality, tags, section_enabled, constants.quick_settings_wide_drop_down_width)
    end
    if section.amount then
      add_entries(parent, section, selection, section_enabled)
    else
      add_slots(parent, section, selection, section_enabled)
    end
    if id == "science" then
      parent.add({
        type = "button",
        caption = { "statsgui.select-all-science" },
        tooltip = { "statsgui.select-all-science-tooltip" },
        enabled = section_enabled,
        tags = { statsgui = "selection-all-science" },
      }).style.horizontally_stretchable =
        true
    end
  end
end

-- ACTIONS

--- What happens if the player changes something. Returns whether Quick settings has to be built again.
--- @type table<string, fun(player_table: table, element: LuaGuiElement): boolean>
selection_settings.actions = {
  ["selection-period"] = function(player_table, element)
    player_table.selections[element.tags.id].period = element.selected_index
    return false
  end,
  ["selection-quality"] = function(player_table, element)
    player_table.selections[element.tags.id].quality = get_quality(element.selected_index)
    return false
  end,
  ["selection-entry"] = function(player_table, element)
    selections.set_entry(player_table, element.tags.id, element.tags.index, element.elem_value)
    return true
  end,
  ["selection-entry-quality"] = function(player_table, element)
    local entry = player_table.selections[element.tags.id].list[element.tags.index]
    entry.quality = get_quality(element.selected_index)
    return false
  end,
  ["selection-amount"] = function(player_table, element)
    local entry = player_table.selections[element.tags.id].list[element.tags.index]
    entry.amount = tonumber(element.text)
    -- Keeps the cursor in the field
    return false
  end,
  ["selection-remove"] = function(player_table, element)
    selections.set_entry(player_table, element.tags.id, element.tags.index)
    return true
  end,
  ["selection-all-science"] = function(player_table)
    selections.select_all_science(player_table)
    return true
  end,
}

return selection_settings
