local constants = require("constants")
local groups = require("groups")

data:extend({
  {
    type = "bool-setting",
    name = "statsgui-adjust-for-fps-ups",
    setting_type = "runtime-per-user",
    default_value = false,
    order = "ac",
  },
  {
    type = "bool-setting",
    name = "statsgui-adjust-for-clock",
    setting_type = "runtime-per-user",
    default_value = false,
    order = "ad",
  },
  {
    type = "bool-setting",
    name = "statsgui-show-playtime-in-days",
    setting_type = "runtime-per-user",
    default_value = false,
    order = "ae",
  },
  -- Setting of the original mod, only kept to carry its value over to the layout setting
  {
    type = "bool-setting",
    name = "statsgui-single-line",
    setting_type = "runtime-per-user",
    default_value = true,
    hidden = true,
  },
  -- Settings of 1.2.0 for all groups, only kept to carry their values over to the settings of every group
  {
    type = "string-setting",
    name = "statsgui-position",
    setting_type = "runtime-per-user",
    default_value = "right",
    allowed_values = { "left", "right" },
    hidden = true,
  },
  {
    type = "string-setting",
    name = "statsgui-layout",
    setting_type = "runtime-per-user",
    default_value = "horizontal",
    allowed_values = { "horizontal", "vertical" },
    hidden = true,
  },
})

local function add_bool_setting(name, default_value, order)
  data:extend({
    {
      type = "bool-setting",
      name = name,
      setting_type = "runtime-per-user",
      default_value = default_value,
      order = order,
    },
  })
end

add_bool_setting("statsgui-show-dashboard", true, "a")
add_bool_setting("statsgui-lock-position", true, "aba")
add_bool_setting("statsgui-show-group-headers", true, "abb")
add_bool_setting("statsgui-hide-panels-on-entity-hover", true, "abc")

for i, group in ipairs(groups) do
  local order = string.format("b%02d", i)
  add_bool_setting("statsgui-show-group-" .. group.name, group.enabled, order)
  data:extend({
    {
      type = "string-setting",
      name = "statsgui-panel-position-" .. group.name,
      setting_type = "runtime-per-user",
      default_value = "top-right",
      allowed_values = constants.positions,
      localised_name = { "statsgui.group-position", { "statsgui.group-" .. group.name } },
      localised_description = { "statsgui.default-position-tooltip" },
      order = order .. "-00a",
    },
    {
      type = "string-setting",
      name = "statsgui-panel-layout-" .. group.name,
      setting_type = "runtime-per-user",
      default_value = "horizontal",
      allowed_values = { "horizontal", "vertical" },
      localised_name = { "statsgui.group-layout", { "statsgui.group-" .. group.name } },
      order = order .. "-00b",
    },
    -- Setting of 1.2.0, only kept to carry its value over
    {
      type = "string-setting",
      name = "statsgui-layout-" .. group.name,
      setting_type = "runtime-per-user",
      -- The value of "statsgui-layout"
      default_value = "default",
      allowed_values = { "default", "horizontal", "vertical" },
      hidden = true,
    },
  })
  for j, stat in ipairs(group.stats) do
    data:extend({
      {
        type = "bool-setting",
        name = "statsgui-show-sensor-" .. stat.name,
        setting_type = "runtime-per-user",
        default_value = stat.enabled,
        localised_description = { stat.label .. "-tooltip" },
        order = string.format("%s-%02d", order, j),
      },
    })
  end
end
