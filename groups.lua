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
--- @field scope "player"|"electric"|"logistic"|"planet"|"force"|"world" What the value is about
--- @field private boolean? Whether the value can be different for every player, although the scope is larger
--- @field team boolean? Whether the value is only about the team of the player, although the scope is a planet
--- @field rate uint? Seconds between two updates, 1 by default
--- @field mark "estimate"|"installed"|nil What the player has to know about how exact the value is
--- @field scan string? The kind of scan in `scripts/scan.lua` that counts the value
--- @field period string? Name of the fixed period in `scripts/production-flow.lua` over which the value is an average
--- @field selection string? The list in `scripts/selections.lua`. Every selected product has its own cell
--- @field needs_amount boolean? Whether only products with an amount have a cell
--- @field suffix string? Locale key of a word behind the name of the product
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
      { name = "current-planet", scope = "planet", icon = "space-location/nauvis", width = 84 },
      { name = "session-duration", scope = "player", icon = "virtual-signal/signal-clock", width = 68 },
      { name = "game-speed", scope = "world", rate = 5, icon = "virtual-signal/signal-speed", width = 44 },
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
      { name = "power-reserve", scope = "electric", icon = "entity/steam-turbine", width = 60 },
      {
        name = "battery-runtime",
        scope = "electric",
        mark = "estimate",
        icon = "virtual-signal/signal-hourglass",
        width = 72,
        name_width = 184,
      },
      { name = "stored-energy", scope = "electric", icon = "entity/accumulator", width = 60 },
      {
        name = "charging-rate",
        scope = "electric",
        icon = "virtual-signal/signal-battery-full",
        width = 60,
        name_width = 184,
      },
      {
        name = "discharging-rate",
        scope = "electric",
        icon = "virtual-signal/signal-battery-low",
        width = 60,
        name_width = 204,
      },
      { name = "solar-contribution", scope = "electric", icon = "entity/solar-panel", width = 46 },
      {
        name = "connected-networks",
        scope = "electric",
        rate = 5,
        icon = "item/power-switch",
        width = 30,
        name_width = 200,
      },
    },
  },
  {
    name = "research",
    enabled = false,
    stats = {
      { name = "current-research", scope = "force", icon = "utility/technology_white", width = 150 },
      { name = "research-progress", scope = "force", icon = "utility/technology_white", width = 46 },
      {
        name = "research-time-left",
        label = "statsgui.research-finished",
        value = "research",
        scope = "force",
        mark = "estimate",
        icon = "virtual-signal/signal-hourglass",
        width = 64,
      },
      {
        name = "science-produced",
        value = "product-flow",
        scope = "planet",
        team = true,
        rate = 5,
        selection = "science",
        icon = "virtual-signal/signal-science-pack",
        width = 66,
        name_width = 246,
      },
      {
        name = "science-consumed",
        value = "product-flow",
        scope = "planet",
        team = true,
        rate = 5,
        selection = "science",
        icon = "virtual-signal/signal-science-pack",
        width = 66,
        name_width = 252,
      },
      { name = "active-labs", scope = "planet", team = true, scan = "labs", icon = "entity/lab", width = 82 },
      {
        name = "lab-utilization",
        scope = "planet",
        team = true,
        scan = "labs",
        icon = "virtual-signal/signal-speed",
        width = 46,
      },
      { name = "research-queue", scope = "force", rate = 5, icon = "virtual-signal/signal-stack-size", width = 30 },
      {
        name = "lab-productivity",
        scope = "force",
        rate = 30,
        icon = "item/productivity-module",
        width = 50,
        name_width = 212,
      },
      { name = "lab-speed", scope = "force", rate = 30, icon = "item/speed-module", width = 56, name_width = 170 },
      {
        name = "technologies",
        scope = "force",
        rate = 5,
        icon = "virtual-signal/signal-check",
        width = 76,
        name_width = 170,
      },
    },
  },
  {
    name = "production",
    enabled = false,
    header_width = 100,
    stats = {
      {
        name = "item-production",
        value = "product-flow",
        scope = "planet",
        team = true,
        rate = 5,
        selection = "items",
        icon = "item/iron-plate",
        width = 66,
      },
      {
        name = "item-consumption",
        value = "product-flow",
        scope = "planet",
        team = true,
        rate = 5,
        selection = "items",
        icon = "item/iron-plate",
        width = 66,
      },
      {
        name = "item-balance",
        value = "product-flow",
        scope = "planet",
        team = true,
        rate = 5,
        selection = "items",
        icon = "item/iron-plate",
        width = 66,
        name_width = 158,
      },
      {
        name = "production-target",
        scope = "planet",
        team = true,
        rate = 5,
        selection = "items",
        needs_amount = true,
        suffix = "statsgui.suffix-target",
        icon = "item/iron-plate",
        width = 110,
      },
      {
        name = "fluid-production",
        value = "product-flow",
        scope = "planet",
        team = true,
        rate = 5,
        selection = "fluids",
        icon = "fluid/water",
        width = 66,
      },
      {
        name = "fluid-consumption",
        value = "product-flow",
        scope = "planet",
        team = true,
        rate = 5,
        selection = "fluids",
        icon = "fluid/water",
        width = 66,
      },
      {
        name = "mining-productivity",
        scope = "force",
        rate = 30,
        icon = "utility/mining_drill_productivity_bonus_modifier_icon",
        width = 56,
        name_width = 170,
      },
      {
        name = "active-assemblers",
        scope = "planet",
        team = true,
        scan = "machines",
        icon = "entity/assembling-machine-2",
        width = 82,
        name_width = 186,
      },
      {
        name = "lacking-ingredients",
        scope = "planet",
        team = true,
        scan = "machines",
        icon = "virtual-signal/signal-input",
        alert_icon = "utility/no_building_material_icon",
        width = 36,
        name_width = 200,
      },
      {
        name = "full-output",
        scope = "planet",
        team = true,
        scan = "machines",
        icon = "virtual-signal/signal-output",
        alert_icon = "utility/destination_full_icon",
        width = 36,
        name_width = 172,
      },
      {
        name = "belt-stack-size",
        scope = "force",
        rate = 30,
        icon = "utility/belt_stack_size_bonus_modifier_icon",
        width = 30,
      },
      {
        name = "recipe-productivity",
        scope = "force",
        rate = 30,
        selection = "recipes",
        suffix = "statsgui.suffix-productivity",
        icon = "item/productivity-module",
        width = 50,
        name_width = 180,
      },
      { name = "rockets-launched", scope = "force", rate = 5, icon = "item/rocket-silo", width = 52 },
      {
        name = "rockets-per-hour",
        scope = "force",
        rate = 5,
        mark = "installed",
        icon = "item/rocket-part",
        width = 50,
        name_width = 180,
      },
    },
  },
  {
    name = "logistics",
    enabled = false,
    stats = {
      { name = "logistic-robots-total", scope = "logistic", rate = 5, icon = "item/logistic-robot", width = 56 },
      {
        name = "logistic-robots-available",
        scope = "logistic",
        icon = "item/logistic-robot",
        width = 56,
        name_width = 166,
      },
      {
        name = "logistic-robots-utilization",
        scope = "logistic",
        icon = "item/logistic-robot",
        width = 46,
        name_width = 166,
      },
      {
        name = "construction-robots-total",
        scope = "logistic",
        rate = 5,
        icon = "item/construction-robot",
        width = 56,
        name_width = 166,
      },
      {
        name = "construction-robots-available",
        scope = "logistic",
        icon = "item/construction-robot",
        width = 56,
        name_width = 194,
      },
      {
        name = "construction-robots-utilization",
        scope = "logistic",
        icon = "item/construction-robot",
        width = 46,
        name_width = 194,
      },
      {
        name = "construction-jobs",
        scope = "planet",
        team = true,
        scan = "construction",
        icon = "virtual-signal/signal-ghost",
        width = 44,
        name_width = 172,
      },
      {
        name = "missing-items",
        scope = "logistic",
        mark = "estimate",
        scan = "missing",
        icon = "virtual-signal/signal-question-mark",
        alert_icon = "utility/no_building_material_icon",
        width = 54,
        name_width = 172,
      },
      {
        name = "tracked-stock",
        scope = "logistic",
        rate = 5,
        selection = "stock",
        suffix = "statsgui.suffix-stock",
        icon = "item/iron-plate",
        width = 52,
      },
      {
        name = "low-stock",
        scope = "logistic",
        private = true,
        icon = "virtual-signal/signal-less-than",
        alert_icon = "utility/warning_icon",
        width = 30,
      },
      { name = "storage-utilization", scope = "logistic", scan = "storage", icon = "item/storage-chest", width = 46 },
      {
        name = "trains-no-path",
        scope = "planet",
        team = true,
        rate = 5,
        icon = "item/train-stop",
        alert_icon = "utility/no_path_icon",
        width = 30,
      },
      {
        name = "trains-no-fuel",
        scope = "planet",
        team = true,
        rate = 5,
        icon = "virtual-signal/signal-fuel",
        alert_icon = "utility/fuel_icon",
        width = 30,
      },
      { name = "trains-total", scope = "planet", team = true, rate = 5, icon = "item/locomotive", width = 40 },
      {
        name = "robot-speed",
        scope = "force",
        rate = 30,
        icon = "technology/worker-robots-speed-1",
        width = 56,
        name_width = 180,
      },
      {
        name = "robot-cargo",
        scope = "force",
        rate = 30,
        icon = "technology/worker-robots-storage-1",
        width = 30,
        name_width = 180,
      },
      {
        name = "networks-total",
        scope = "planet",
        team = true,
        rate = 5,
        icon = "item/roboport",
        width = 30,
        name_width = 152,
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
