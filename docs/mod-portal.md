# Mod Portal page

The texts and choices for the page of this mod on the Factorio Mod Portal.

| Field | Value |
|---|---|
| File | `build/StatsGui-Integrated_1.3.0.zip` |
| Title | Stats GUI Integrated |
| Category | Utilities |
| Tags | None, no existing tag fits |
| License | MIT |
| Source URL | https://github.com/Daandriks/StatsGui-Integrated |
| Homepage | https://github.com/Daandriks/StatsGui-Integrated |
| Images | The files in `docs/screenshots`, in order |

## Summary

Displays various statistics, such as evolution, playtime, electricity, and more, in movable panels that use Factorio's own interface style. Fork of Stats GUI by raiguard.

## Description

Everything below this line is the description.

---

Shows various statistics in movable panels that use Factorio's own interface style.

This is a fork of [Stats GUI](https://mods.factorio.com/mod/StatsGui) by raiguard. The original statistics, their calculations and the translations come from that mod. This fork is maintained separately, so please report problems with it [here](https://github.com/Daandriks/StatsGui-Integrated/issues) and not to raiguard.

## Statistics

The statistics are divided into groups. Each group has its own panel, which can be moved, laid out and hidden without affecting the others. Each group and each statistic can be turned on or off per player. Everything except the first line of General is off by default.

**General**

- Estimated remaining research time, evolution, playtime, time of day and day number (on by default)
- Position, nearby pollution, current planet, session duration, game speed

**Electricity**

- Power consumption, available power, power satisfaction, power utilization, power reserve
- Accumulator charge, estimated battery runtime, stored energy, charging rate, discharging rate
- Solar contribution, connected electric networks

**Research**

- Current research, progress, time until it is finished, research queue, completed technologies
- Science packs produced and consumed per minute, for the science packs that you select
- Active labs, lab utilization, laboratory productivity bonus, laboratory speed bonus

**Production**

- Production, consumption, net balance and production target of the items that you select
- Production and consumption of the fluids that you select
- Active assembling machines, machines lacking ingredients, machines with full output
- Mining productivity bonus, recipe productivity bonus, belt stack size
- Rockets launched, rockets launched per hour

**Logistics**

- Total, available and utilization of logistic robots and construction robots
- Pending construction jobs, missing construction items
- Stock of the items that you select, low stock warning, storage utilization
- Total trains, trains without path, trains without fuel
- Logistic robot speed bonus, logistic robot cargo bonus, total logistic networks

**Defense**

- Enemy evolution, enemies killed, enemies killed per minute, enemy nests destroyed
- Buildings under attack, buildings lost to enemies, damaged buildings, active military alerts
- Turrets without ammunition, ammunition consumption, artillery range bonus

**Environment**

- Total pollution, pollution produced, pollution absorbed, pollution absorbed by enemies, net pollution growth, local pollution
- Solar intensity, time until sunrise, time until sunset, planet gravity

**Player**

- Health, energy shield, personal battery charge, personal roboport charge, personal construction robots
- Inventory usage, free inventory slots, vehicle speed, vehicle fuel
- Running speed, movement speed bonus, distance travelled, deaths

**Multiplayer**

- Connected players, online teammates, player locations, total registered players
- Personal playtime, current session duration

## Quick settings

The button with the bar chart in the mod button bar opens Quick settings. It changes the same settings as Factorio's own mod settings window.

- **Dashboard**: the settings for all panels, and "Reset all layouts".
- **Each group**: the default position, the default layout and the statistics of that group, and "Reset layout" for only that group.

Resetting puts panels back at their own default position. It does not change any settings.

## Choosing items and networks

Some stats need a choice, which you make in Quick settings below the stats of that group:

- **Items, fluids, recipes, science packs and stocks**: up to 20 of each, including those of other mods. Choose the quality, the period, and for items and stocks a target or minimum amount.
- **Logistic network**: the network with the most robots is selected automatically. To select another one, click "Select network" and then a roboport.

## How values are measured

The tooltip of every stat shows the unit, the period and whether the value is an estimate or is counted since this version was added to the save.

To keep the game fast, buildings are counted in small steps. Such a value shows "–" until the first round is finished, after 10 seconds to a minute, or later in a very large factory. The tooltip shows how long ago the last complete count was, and how long it took. Stats that are turned off are not calculated.

## Electric networks

Most electricity stats are about the planet or space platform that you are viewing, also in remote view.

- **Automatic** (default): the mod monitors the network with the highest power consumption. It keeps that network during outages and production stops, and only changes it if the network disappears or if another network becomes more than twice as large.
- **Selected by you**: click "Select network" in Quick settings and then an electric pole. On a space platform, open the electric network from the hub. The mod never replaces a network that you selected. If it no longer exists, the stats show a red "–".

Without an electric network, the stats show "–". The tooltips explain why.

Your choice is remembered for each surface. Turn on "Select automatically" in Quick settings to go back. The tooltips of the electricity stats show which network is monitored.

## Settings

All settings are per player.

- **Show dashboard**
- **Lock position**: turn this off to move each panel by its handle. The positions are stored in the save.
- **Default position**, for each group: the place of a panel that you have not moved.
  - `Top left`: next to the mod button bar, to the right
  - `Top right` (default): next to the minimap, to the left
  - `Left side`: below the mod button bar, downwards
  - `Right side`: below the minimap, downwards
- **Default layout**, for each group: `Horizontal` (default) or `Vertical`.
- **Hide right-side panels on entity hover**: hides the panels below the minimap while the game shows information about an entity there. On by default. If you turn this off, you can prevent overlap by turning off "Entity tooltip on the side" in the interface settings of Factorio.
- **Show group headers**: shows the name of the group in each panel.
- **Adjust for FPS/UPS indicator**: leaves room for Factorio's FPS/UPS indicator above the stats. Only used for panels at the default position `Top right`, off by default.
- **Adjust for clock**: the same for Factorio's clock, off by default.
- **Show playtime in days**

## Factorio's FPS/UPS indicator

This mod never changes Factorio's own FPS/UPS indicator. At the top right, the stats cover it by default. You can choose:

- **Hide it** for a calmer interface: press F4 to open Factorio's debug settings, uncheck `show-fps` on the `Always` tab, and press F4 again to close them.
- **Keep it visible**: turn on "Adjust for FPS/UPS indicator" in the settings of this mod.

## Updating from an older version

**To 1.3.0**: your dashboard stays the same. All new groups and stats are off until you turn them on in Quick settings. Research finished, Evolution and Pollution stay in General, and can also be shown in Research, Defense and Environment.

**From 1.2.0 or older**: every group keeps the layout that it had, and panels that you moved keep their place. The old setting "Position" becomes the default position of every group: `Right` is now `Top right`, and `Left` is now `Left side`. This is done once for each existing save. New games start with the default settings. Make a copy of your save first if you may want to go back.

## Switching from Stats GUI

The two mods cannot be enabled at the same time, so disable Stats GUI first. The old "single line" setting is carried over to the new layout settings in existing saves.

Mods that add their own statistics to Stats GUI through its `StatsGui` remote interface can do the same with this mod.

## Known limitations

- Settings that you change in Quick settings are stored in the save, not in the settings of new games.
- The mod checks for a larger network every five minutes, so a change of the main network can take a while.
- A panel can cover a window of another mod that was already open.
- Moving a panel never moves the others, so this can leave a gap. "Reset all layouts" or another change in the layout closes it.
- A panel that you moved keeps its place if you add stats to it, so it can cover another panel that you moved. Move it, or use "Reset layout".
- Panels at the right side can still cover the entity information if you moved them there yourself.
- The width of buttons with a text of other mods is estimated, so there can be a small gap next to the mod button bar.
- On a small screen or with a high GUI scale, panels can overlap if there is not enough space. They can still be moved.
- Not all stats fit on one screen at the same time. Panels can overlap if you turn on almost everything.
- Counted events, such as rockets per hour, deaths, distance travelled and buildings lost, start at zero in existing saves.
- The stock of an item is the amount that Factorio reports as available in the logistic network. Items that robots are about to collect are already subtracted, so it can be below zero for a moment. Items in requester chests are not included.
- Ammunition consumption also includes ammunition that is used in recipes.
- With several teams, pending construction jobs includes trees and rocks that another team marked.
- A save that was saved with version 1.3.0 cannot be used with an older version of this mod.
- The new texts of this fork are only available in English.
- Multiplayer was tested on a local server with one connected player, not yet with several real players at once.

## Credits and development

- **raiguard** is the original developer of Stats GUI, the mod that this fork is based on.
- **Daandriks** maintains this fork, and decides on its functionality and design and on the approval of every release.
- This fork is developed with the help of the AI tools Claude Code and ChatGPT.

## License

MIT, copyright (c) 2019 raiguard.
