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
-- Heights of the parts of the block with the minimap
constants.block_padding = 7
constants.block_research = 48
constants.block_buttons = 88
constants.block_minimap = 248
constants.block_map_options = 36
constants.block_pin = 28
constants.block_pins_padding = 8
constants.block_pins_max = 10
-- Dimensions of the mod button bar and of one button
constants.button_bar_height = 57
constants.button_bar_padding = 16
constants.button_width = 42
-- Estimated dimensions of the text on a button of another mod, a bit wider than it really is
constants.button_text_padding = 18
constants.narrow_character_width = 4
constants.character_width = 8
constants.wide_character_width = 11
-- Used until the text is known
constants.unknown_text_width = 112

-- Height of the quickbar with four rows
constants.quickbar_height = 180

-- Unscaled dimensions of the panels. The size of a GUI element cannot be read, so it is calculated to keep the panels
-- within the screen and next to each other.
constants.handle_size = 8
-- Space for a handle outside of a panel, at least its real size
constants.handle_space = 20
-- Width of the cell with the name of a group in the horizontal layout, unless the group has its own `header_width`
constants.header_width = 84
-- Height of a line in the horizontal layout: the cells with the frames around them
constants.line_height = constants.cell_height + 18
constants.vertical_width = 322
constants.vertical_name_width = 140
constants.vertical_value_width = 110
constants.vertical_padding = 24
constants.vertical_header_height = 36
constants.row_height = 32
-- A cell with a product: the width around the amounts, and the width of every amount
constants.flow_padding = 12
constants.flow_widths = { produced = 58, consumed = 58, net = 52 }
-- Width of the name of a product in the vertical layout
constants.product_name_width = 190
constants.product_suffix_name_width = 226
-- Width of a cell without a selected product
constants.empty_width = 30
-- Rows in the vertical layout that are always below each other, also if the screen is not high enough
constants.vertical_min_rows = 8
-- Width of a value of another mod in the horizontal layout
constants.external_width = 160
-- The window of a panel is a multiple of this size, which is a whole number of pixels with every GUI scale of Factorio
constants.window_step = 20
-- Part of a panel that stays visible if there is not enough space
constants.handle_reach = 60
constants.cascade_step = 20
--- @type string[] The default positions, in the order of Quick settings
constants.positions = { "top-left", "top-right", "left-side", "right-side" }
-- Ticks between pointing at the last entity and showing the panels again, so that they do not flicker while the mouse
-- moves from one entity to the next
constants.hover_delay = 20

-- Unscaled dimensions of Quick settings. Every category has the same size, longer categories can be scrolled.
constants.quick_settings_list_width = 160
constants.quick_settings_details_width = 300
constants.quick_settings_drop_down_width = 104
constants.quick_settings_wide_drop_down_width = 120
constants.quick_settings_slot_columns = 6
constants.quick_settings_height = 430
-- Size of the window around its contents
constants.quick_settings_frame_width = 32
constants.quick_settings_frame_height = 64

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

-- Time between two checks for a larger logistic network
constants.logistic_network_check_interval = 60 * 60

-- COUNTING, see `scripts/scan.lua`

-- Size of a block of the surface in tiles, a power of 2. Blocks with many entities are split until they have the minimum size
constants.scan_block_size = 256
constants.scan_min_block_size = 16
-- A block with this many entities of any kind is also split
constants.scan_crowded_block = 6000
-- Rounds until the sizes of the blocks are determined again, because the factory changes
constants.scan_known_rounds = 20
-- Ticks for which a result is kept after the last player stopped looking at it
constants.scan_result_lifetime = 2 * 60 * 60

-- Most products in one selection
constants.selection_limit = 20

constants.interface_version = 1

constants.research_progress_samples_count = 3

return constants
