--- Describes every group and statistic, in the order in which they are shown.
--- The mod settings, the panels and the categories in Quick settings are generated from this list.
---
--- To add a group or a statistic: add it here, add its calculation to `scripts/stats.lua` and its texts to the locale.
--- See `docs/onderhoud.md` for the list of texts.
---
--- @class StatsGroup
--- @field name string Used in the setting `statsgui-show-group-<name>` and the locale key `statsgui.group-<name>`
--- @field enabled boolean Default value of the setting
--- @field header_width uint? Width of the name in the horizontal layout, for a name longer than about 11 characters
--- @field external boolean? Whether the stats of other mods are shown in this group
--- @field electric_network boolean? Whether the stats are about an electric network instead of the player
--- @field stats StatsGroupStat[]
---
--- @class StatsGroupStat
--- @field name string Used in the setting `statsgui-show-sensor-<name>`
--- @field enabled boolean Default value of the setting
--- @field label string Locale key of the name
--- @field icon SpritePath
--- @field alert_icon SpritePath? Replaces the icon while there is something wrong
--- @field width uint Width of the value in the horizontal layout, fixed so that the panel keeps its size

--- @type StatsGroup[]
return {
  {
    name = "general",
    enabled = true,
    external = true,
    stats = {
      {
        name = "research",
        enabled = true,
        label = "statsgui.research-finished",
        icon = "virtual-signal/signal-science-pack",
        width = 64,
      },
      {
        name = "position",
        enabled = false,
        label = "statsgui.position",
        icon = "virtual-signal/signal-map-marker",
        width = 88,
      },
      { name = "evolution", enabled = true, label = "statsgui.evolution", icon = "entity/small-biter", width = 52 },
      {
        name = "pollution",
        enabled = false,
        label = "statsgui.pollution",
        icon = "airborne-pollutant/pollution",
        width = 76,
      },
      {
        name = "playtime",
        enabled = true,
        label = "statsgui.playtime",
        icon = "virtual-signal/signal-hourglass",
        width = 68,
      },
      { name = "daytime", enabled = true, label = "statsgui.time", icon = "virtual-signal/signal-sun", width = 96 },
    },
  },
  {
    name = "electricity",
    enabled = false,
    electric_network = true,
    stats = {
      {
        name = "power-consumption",
        enabled = true,
        label = "statsgui.power-consumption",
        icon = "virtual-signal/signal-lightning",
        width = 60,
      },
      {
        name = "available-power",
        enabled = true,
        label = "statsgui.available-power",
        icon = "entity/steam-engine",
        width = 60,
      },
      {
        name = "power-satisfaction",
        enabled = true,
        label = "statsgui.power-satisfaction",
        icon = "utility/check_mark_white",
        alert_icon = "utility/warning_white",
        width = 46,
      },
      {
        name = "power-utilization",
        enabled = true,
        label = "statsgui.power-utilization",
        icon = "virtual-signal/signal-speed",
        width = 46,
      },
      {
        name = "accumulator-charge",
        enabled = true,
        label = "statsgui.accumulator-charge",
        icon = "virtual-signal/signal-battery-mid-level",
        width = 46,
      },
    },
  },
}
