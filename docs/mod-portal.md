# Mod Portal page

The texts and choices for the page of this mod on the Factorio Mod Portal.

| Field | Value |
|---|---|
| File | `build/StatsGui-Integrated_1.0.0.zip` |
| Title | Stats GUI Integrated |
| Category | Utilities |
| Tags | None, no existing tag fits |
| License | MIT |
| Source URL | https://github.com/Daandriks/StatsGui-Integrated |
| Homepage | https://github.com/Daandriks/StatsGui-Integrated |
| Images | The files in `docs/screenshots`, in order |

## Summary

Displays various statistics, such as evolution, playtime, and more, in a panel that uses Factorio's own interface style. Fork of Stats GUI by raiguard.

## Description

Everything below this line is the description.

---

Shows various statistics in a panel that uses Factorio's own interface style.

This is a fork of [Stats GUI](https://mods.factorio.com/mod/StatsGui) by raiguard. The statistics, their calculations and the translations come from the original mod. This fork is maintained separately, so please report problems with it [here](https://github.com/Daandriks/StatsGui-Integrated/issues) and not to raiguard.

## Statistics

Each of these can be turned on or off per player:

- Estimated remaining research time
- Position (off by default)
- Evolution
- Nearby pollution (off by default)
- Playtime
- Time of day and day number

## Settings

All settings are per player.

- **Position**: at the top right next to the minimap (default), or at the top left. With the horizontal layout, the stats at the top left are in front of the buttons of other mods.
- **Layout**: horizontal (default) or vertical.
- **Adjust for FPS/UPS indicator** and **Adjust for clock**: leave room for these Factorio indicators above the stats. Only used at the top right, off by default.
- **Show playtime in days**

## Why are FPS and UPS not included?

This is a deliberate choice. Factorio's modding API has no supported way to read the FPS or UPS, and this mod does not show estimates or rely on undocumented behaviour.

Factorio's own FPS/UPS indicator is not part of this mod, and this mod never changes it. At the top right, the stats cover it by default. You can choose:

- **Hide it** for a calmer interface: press F4 to open Factorio's debug settings, uncheck `show-fps` on the `Always` tab, and press F4 again to close them.
- **Keep it visible**: turn on "Adjust for FPS/UPS indicator" in the settings of this mod.

## Switching from Stats GUI

The two mods cannot be enabled at the same time, so disable Stats GUI first. The old "single line" setting is carried over to the new layout setting in existing saves.

Mods that add their own statistics to Stats GUI through its `StatsGui` remote interface can do the same with this mod.

## Known limitations

- The panel at the top right can cover a window of another mod that was already open.
- With many statistics on a small screen, the panel at the top right can touch the buttons of other mods.
- The names of the position and layout settings are only available in English.
- Multiplayer was tested on a local server with one player, not yet with several players at once.

## License

MIT, copyright (c) 2019 raiguard.
