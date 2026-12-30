# Stats GUI Integrated

A mod for Factorio 2.1 that shows various statistics in a panel that uses Factorio's own interface style.

This is a fork of [Stats GUI](https://codeberg.org/raiguard/StatsGui) by raiguard. The statistics, their calculations and the translations come from the original mod. The two mods cannot be enabled at the same time.

## Statistics

Each of these can be turned on or off per player:

- Estimated remaining research time
- Position
- Evolution
- Nearby pollution
- Playtime
- Time of day and day number

## Settings

All settings are per player.

- **Position**: `Left` (default) puts the stats at the top left, together with the buttons of other mods. `Right` puts them at the top right, next to the minimap.
- **Layout**: `Horizontal` (default) or `Vertical`.
- **Adjust for FPS/UPS indicator**: leaves room for Factorio's FPS/UPS indicator above the stats. Only used when the position is set to right, off by default.
- **Adjust for clock**: the same for Factorio's clock.
- **Show playtime in days**

## Why are FPS and UPS not included?

This is a deliberate choice. Factorio's modding API has no supported way to read the FPS or UPS, and this mod does not show estimates or rely on undocumented behaviour.

You can keep using Factorio's own indicator: press F4 and enable `show-fps`. With the position set to right, the stats cover that indicator by default. Turn on "Adjust for FPS/UPS indicator" to keep it visible.

## Compatibility

Other mods can add custom sensors via the same `StatsGui` remote interface as the original mod. See the [interface documentation](https://github.com/raiguard/Factorio-SmallMods/wiki/Stats-GUI-Remote-Interface-Documentation).

## License

[MIT](LICENSE), copyright (c) 2019 raiguard.
