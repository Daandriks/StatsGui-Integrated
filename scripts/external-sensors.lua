--- Stats of other mods, added through the `StatsGui` remote interface. Shown at the end of the group with `external`.
local external_sensors = {}

--- @type (fun(player: LuaPlayer): LocalisedString?)[]
external_sensors.list = {}

--- Splits a caption in the format `{ "", name, " = value", ... }` into its name and value.
--- Captions in any other format, which other mods can use, have no name.
--- @param caption LocalisedString?
--- @return LocalisedString? name
--- @return LocalisedString? value
function external_sensors.split_caption(caption)
  if
    type(caption) ~= "table"
    or caption[1] ~= ""
    or type(caption[2]) ~= "table"
    or type(caption[3]) ~= "string"
    or string.sub(caption[3], 1, 3) ~= " = "
  then
    return nil, caption
  end
  local value = { "", string.sub(caption[3], 4) }
  for i = 4, #caption do
    value[#value + 1] = caption[i]
  end
  return caption[2], value
end

return external_sensors
