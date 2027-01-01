# Stats GUI Integrated

A mod for Factorio 2.1 that shows various statistics in movable panels that use Factorio's own interface style.

This is a fork of [Stats GUI](https://codeberg.org/raiguard/StatsGui) by raiguard. The statistics, their calculations and the translations come from the original mod. The two mods cannot be enabled at the same time.

## Statistics

The statistics are divided into groups. Each group has its own panel, which can be moved, laid out and hidden without affecting the others. Each group and each statistic can be turned on or off per player.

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

The button with the bar chart in the mod button bar opens Quick settings. It changes the same settings as Factorio's own mod settings window.

- **Dashboard**: the settings for all panels, and "Reset all layouts".
- **General, Electricity**: the statistics and the layout of that group, and "Reset layout" for only that group.

Resetting restores the default layout and position. It does not change the selected statistics or "Lock position".

## Electric networks

The electricity stats are about the planet or space platform that you are viewing, also in remote view.

- **Automatic** (default): the mod monitors the network with the highest power consumption. It keeps that network during outages and production stops, and only changes it if the network disappears or if another network becomes more than twice as large.
- **Selected by you**: click "Select network" in Quick settings and then an electric pole. On a space platform, open the electric network from the hub. The mod never replaces a network that you selected. If it no longer exists, the panel shows "Network not found".

Your choice is remembered for each surface. Turn on "Select automatically" in Quick settings to go back. The tooltips of the electricity stats show which network is monitored.

## Settings

All settings are per player.

- **Show dashboard**
- **Position**: the place of panels that you have not moved. `Right` (default) is at the top right, next to the minimap. `Left` is at the top left, below the mod button bar.
- **Lock position**: turn this off to move each panel by its handle. The positions are stored in the save.
- **Default layout**: `Horizontal` (default) or `Vertical`, for every group that does not have its own layout.
- **General layout, Electricity layout**: the layout of one group.
- **Show group headers**: shows the name of the group in each panel.
- **Adjust for FPS/UPS indicator**: leaves room for Factorio's FPS/UPS indicator above the stats. Only used at the default position at the top right, off by default.
- **Adjust for clock**: the same for Factorio's clock, off by default.
- **Show playtime in days**

## Factorio's FPS/UPS indicator

This mod never changes Factorio's own FPS/UPS indicator. At the top right, the stats cover it by default. You can choose:

- **Hide it** for a calmer interface: press F4 to open Factorio's debug settings, uncheck `show-fps` on the `Always` tab, and press F4 again to close them.
- **Keep it visible**: turn on "Adjust for FPS/UPS indicator" in the settings of this mod.

## Compatibility

Other mods can add custom sensors via the same `StatsGui` remote interface as the original mod. See the [interface documentation](https://github.com/raiguard/Factorio-SmallMods/wiki/Stats-GUI-Remote-Interface-Documentation).

## Known limitations

- Settings that you change in Quick settings are stored in the save, not in the settings of new games.
- The mod checks for a larger network every five minutes, so a change of the main network can take a while.
- A panel can cover a window of another mod that was already open.
- Moving, hiding or changing a panel never moves the others, so this can leave a gap. "Reset all layouts" closes it.
- On a small screen or with a high GUI scale, panels can overlap if there is not enough space. They can still be moved.
- A save that was saved with version 1.2.0 cannot be used with an older version of this mod.
- The new texts of this fork are only available in English.

## Credits and development

- **raiguard** is the original developer of Stats GUI, the mod that this fork is based on.
- **Daandriks** maintains this fork, and decides on its functionality and design and on the approval of every release.
- This fork is developed with the help of the AI tools Claude Code and ChatGPT.

## License

[MIT](LICENSE), copyright (c) 2019 raiguard.
