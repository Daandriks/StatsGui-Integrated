local groups = require("groups")

data:extend({
  {
    type = "string-setting",
    name = "statsgui-position",
    setting_type = "runtime-per-user",
    default_value = "right",
    allowed_values = { "left", "right" },
    order = "aa",
  },
  {
    type = "string-setting",
    name = "statsgui-layout",
    setting_type = "runtime-per-user",
    default_value = "horizontal",
    allowed_values = { "horizontal", "vertical" },
    order = "ab",
  },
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

for i, group in ipairs(groups) do
  local order = string.format("b%02d", i)
  add_bool_setting("statsgui-show-group-" .. group.name, group.enabled, order)
  data:extend({
    {
      type = "string-setting",
      name = "statsgui-layout-" .. group.name,
      setting_type = "runtime-per-user",
      -- The value of "statsgui-layout"
      default_value = "default",
      allowed_values = { "default", "horizontal", "vertical" },
      localised_name = { "statsgui.group-layout", { "statsgui.group-" .. group.name } },
      order = order .. "-00",
    },
  })
  for j, stat in ipairs(group.stats) do
    add_bool_setting("statsgui-show-sensor-" .. stat.name, stat.enabled, string.format("%s-%02d", order, j))
  end
end
