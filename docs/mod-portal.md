# Mod Portal page

The texts and choices for the page of this mod on the Factorio Mod Portal.

| Field | Value |
|---|---|
| File | `build/StatsGui-Integrated_1.1.0.zip` |
| Title | Stats GUI Integrated |
| Category | Utilities |
| Tags | None, no existing tag fits |
| License | MIT |
| Source URL | https://github.com/Daandriks/StatsGui-Integrated |
| Homepage | https://github.com/Daandriks/StatsGui-Integrated |
| Images | The files in `docs/screenshots`, in order. These replace the six images of 1.0.0 |

## Summary

Displays various statistics, such as evolution, playtime, electricity, and more, in a movable dashboard that uses Factorio's own interface style. Fork of Stats GUI by raiguard.

## Description

Everything below this line is the description.

---

Shows various statistics in a movable dashboard that uses Factorio's own interface style.

This is a fork of [Stats GUI](https://mods.factorio.com/mod/StatsGui) by raiguard. The statistics, their calculations and the translations come from the original mod. This fork is maintained separately, so please report problems with it [here](https://github.com/Daandriks/StatsGui-Integrated/issues) and not to raiguard.

## Statistics

The statistics are divided into groups. Each group and each statistic can be turned on or off per player.

**General**

- Estimated remaining research time
- Position (off by default)
- Evolution
- Nearby pollution (off by default)
- Playtime
- Time of day and day number

**Electricity** (off by default)

- Power consumption: the power delivered right now, including power used to charge accumulators
- Available power: the power that can be produced right now, including power from discharging accumulators
- Power satisfaction: delivered power compared to the requested power, red below 100%
- Power utilization: delivered power compared to the available power
- Accumulator charge

## Quick settings

The button with the bar chart in the mod button bar opens Quick settings. It changes the same settings as Factorio's own mod settings window. "Reset layout" restores the default layout and position, and does not change the selected statistics.

## Electric networks

The electricity stats are about the planet or space platform that you are viewing, also in remote view.

- **Automatic** (default): the mod monitors the network with the highest power consumption. It keeps that network during outages and production stops, and only changes it if the network disappears or if another network becomes more than twice as large.
- **Selected by you**: click "Select network" in Quick settings and then an electric pole. On a space platform, open the electric network from the hub. The mod never replaces a network that you selected. If it no longer exists, the dashboard shows "Network not found".

Your choice is remembered for each surface. Turn on "Select automatically" in Quick settings to go back. The tooltips of the electricity stats show which network is monitored.

## Settings

All settings are per player.

- **Show dashboard**
- **Position**: `Right` (default) puts the dashboard at the top right, next to the minimap. `Left` puts it at the top left, below the mod button bar.
- **Lock position**: turn this off to move the dashboard by its handle. The position is stored in the save.
- **Layout**: `Horizontal` (default) or `Vertical`. Groups that do not fit next to each other are placed below each other.
- **Show group headers**: only used when more than one group is visible.
- **Adjust for FPS/UPS indicator**: leaves room for Factorio's FPS/UPS indicator above the stats. Only used at the default position at the top right, off by default.
- **Adjust for clock**: the same for Factorio's clock, off by default.
- **Show playtime in days**

## Factorio's FPS/UPS indicator

This mod never changes Factorio's own FPS/UPS indicator. At the top right, the stats cover it by default. You can choose:

- **Hide it** for a calmer interface: press F4 to open Factorio's debug settings, uncheck `show-fps` on the `Always` tab, and press F4 again to close them.
- **Keep it visible**: turn on "Adjust for FPS/UPS indicator" in the settings of this mod.

## Switching from Stats GUI

The two mods cannot be enabled at the same time, so disable Stats GUI first. The old "single line" setting is carried over to the new layout setting in existing saves.

Mods that add their own statistics to Stats GUI through its `StatsGui` remote interface can do the same with this mod.

## Known limitations

- Settings that you change in Quick settings are stored in the save, not in the settings of new games.
- The mod checks for a larger network every five minutes, so a change of the main network can take a while.
- The dashboard can cover a window of another mod that was already open.
- The new texts of this fork are only available in English.
- Multiplayer was tested on a local server with one connected player, not yet with several real players at once.

## Credits and development

- **raiguard** is the original developer of Stats GUI, the mod that this fork is based on.
- **Daandriks** maintains this fork, and decides on its functionality and design and on the approval of every release.
- This fork is developed with the help of the AI tools Claude Code and ChatGPT.

## License

MIT, copyright (c) 2019 raiguard.
