local constants = require("constants")

data:extend({
  {
    type = "string-setting",
    name = "statsgui-position",
    setting_type = "runtime-per-user",
    default_value = "left",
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
    name = "statsgui-show-playtime-in-days",
    setting_type = "runtime-per-user",
    default_value = false,
    order = "ad",
  },
})

for _, sensor_data in pairs(constants.builtin_sensors) do
  data:extend({
    {
      type = "bool-setting",
      name = "statsgui-show-sensor-" .. sensor_data.name,
      setting_type = "runtime-per-user",
      default_value = sensor_data.enabled,
      order = sensor_data.order,
    },
  })
end
