--- Describes every group and statistic, in the order in which they are shown.
--- The mod settings, the panels and the categories in Quick settings are generated from this list.
---
--- To add a group or a statistic: add it here, add its calculation to `scripts/stats/<group>.lua` and its texts to the
--- locale. See `docs/onderhoud.md` for the list of texts.
---
--- @class StatsGroup
--- @field name string Used in the setting `statsgui-show-group-<name>` and the locale key `statsgui.group-<name>`
--- @field enabled boolean Default value of the setting
--- @field header_width uint? Width of the name in the horizontal layout, for a name longer than about 11 characters
--- @field external boolean? Whether the stats of other mods are shown in this group
--- @field stats StatsGroupStat[]
---
--- @class StatsGroupStat
--- @field name string Used in the setting `statsgui-show-sensor-<name>`
--- @field enabled boolean? Default value of the setting, false by default
--- @field label string? Locale key of the name, `statsgui.<name>` by default. The explanation has `-tooltip` behind it
--- @field value string? Name of the calculation, the name of the stat by default
--- @field scope "player"|"electric"|"planet"|"force"|"world" What the value is about
--- @field private boolean? Whether the value can be different for every player, although the scope is larger
--- @field team boolean? Whether the value is only about the team of the player, although the scope is a planet
--- @field rate uint? Seconds between two updates, 1 by default
--- @field mark "estimate"|nil What the player has to know about how exact the value is
--- @field icon SpritePath
--- @field alert_icon SpritePath? Replaces the icon while there is something wrong
--- @field width uint Width of the value in the horizontal layout, fixed so that the panel keeps its size
--- @field name_width uint? Width of the name in the vertical layout, if it is longer than usual

--- @type StatsGroup[]
local groups = {
  {
    name = "general",
    enabled = true,
    external = true,
    stats = {
      {
        name = "research",
        enabled = true,
        label = "statsgui.research-finished",
        scope = "force",
        mark = "estimate",
        icon = "virtual-signal/signal-science-pack",
        width = 64,
      },
      { name = "position", scope = "player", icon = "virtual-signal/signal-map-marker", width = 88 },
      { name = "evolution", enabled = true, scope = "planet", rate = 5, icon = "entity/small-biter", width = 52 },
      { name = "pollution", scope = "planet", private = true, icon = "airborne-pollutant/pollution", width = 76 },
      {
        name = "playtime",
        enabled = true,
        scope = "world",
        private = true,
        icon = "virtual-signal/signal-hourglass",
        width = 68,
      },
      {
        name = "daytime",
        enabled = true,
        label = "statsgui.time",
        scope = "planet",
        icon = "virtual-signal/signal-sun",
        width = 96,
      },
    },
  },
  {
    name = "electricity",
    enabled = false,
    stats = {
      {
        name = "power-consumption",
        enabled = true,
        scope = "electric",
        icon = "virtual-signal/signal-lightning",
        width = 60,
      },
      { name = "available-power", enabled = true, scope = "electric", icon = "entity/steam-engine", width = 60 },
      {
        name = "power-satisfaction",
        enabled = true,
        scope = "electric",
        icon = "utility/check_mark_white",
        alert_icon = "utility/warning_white",
        width = 46,
      },
      {
        name = "power-utilization",
        enabled = true,
        scope = "electric",
        icon = "virtual-signal/signal-speed",
        width = 46,
      },
      {
        name = "accumulator-charge",
        enabled = true,
        scope = "electric",
        icon = "virtual-signal/signal-battery-mid-level",
        width = 46,
      },
    },
  },
}

for _, group in ipairs(groups) do
  for _, stat in ipairs(group.stats) do
    stat.enabled = stat.enabled or false
    stat.label = stat.label or "statsgui." .. stat.name
    stat.value = stat.value or stat.name
    stat.rate = stat.rate or 1
  end
end

return groups
