local constants = {}

-- Same height as mod-gui buttons
constants.cell_height = 40

-- Unscaled dimensions of the vanilla interface
-- Width of the panel with the minimap: `8 + right_menu_width + 8` in core/prototypes/style.lua
constants.side_panel_width = 256
-- The FPS/UPS indicator and the clock are lines of text below each other
constants.indicator_margin = 20
constants.indicator_line_height = 20
constants.remote_view_top = 40
constants.remote_view_border = 12
-- The list of surfaces moves the mod button bar in remote view
constants.remote_view_left = 268
-- Height of the mod button bar, including the space below it, and the width of one button
constants.button_bar_height = 56
constants.button_width = 42

-- Unscaled dimensions of the dashboard. The size of a GUI element cannot be read, so it is calculated to keep the
-- dashboard within the screen.
constants.default_left_top = 64
constants.handle_size = 8
constants.header_width = 84
constants.vertical_width = 322
constants.vertical_name_width = 140
constants.vertical_value_width = 110
-- Width of a value of another mod in the horizontal layout
constants.external_width = 160

-- ELECTRIC NETWORKS, in ticks

-- Time between two searches on a surface without a network
constants.network_search_interval = 10 * 60
-- Time between two checks for a larger network
constants.network_check_interval = 5 * 60 * 60
-- Time until a larger network is checked again, before it becomes the main network
constants.network_confirm_interval = 60 * 60
-- Width of the part of the surface that is checked per second, in tiles
constants.network_check_width = 128
-- Another network has to be this much larger before the main network changes
constants.network_switch_factor = 2
-- Part of the remembered consumption that is kept at every check: it halves in about half an hour
constants.network_consumption_decay = 0.9

constants.interface_version = 1

constants.research_progress_samples_count = 3

return constants
