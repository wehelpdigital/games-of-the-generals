extends Screen
## Home after login, over the orbiting 3D board: who you are (photo, rank, XP, credits, guild,
## the daily-reward gift), the ways to play, icon shortcuts, the season's shop offer, and panels
## from other modules (DashboardRegistry: the Shop Spotlight, missions...). Themed by the admin's
## dashboard_theme setting. Wide screens: play and shortcuts left, the season offer and the side
## panel (the Shop Spotlight; the global chat when it's on) in the middle, missions right. Portrait:
## one scrolling column. Landscape phones: the shortcuts and the cards as small icons in the top bar
## (the cards open in a dialog), then the season's offer and play on the left and the side panel on
## the right.

const LOGO_PATH := "res://ui/widgets/GameLogo.gd"
const LEFT_WIDTH := 372.0
const WIDE_MIN := 1100.0  ## Below this width the dashboard is one scrolling column.
const HEADER_BUTTON := 46.0  ## Header buttons' height, lip included (desktops).
const HEADER_BUTTON_COMPACT := 40.0  ## On phones and in the one-column layout.
const HEADER_BUTTON_PHONE := 48.0  ## Landscape phones: the top bar's icons, the home's shortcuts among them.
const HEADER_ICON_PHONE := 26.0
## Shortcuts that live in the profile on a landscape phone, not in the top bar.
const IN_PROFILE := ["ranks", "achievements"]
const HEADER_ICON := 24.0  ## The icon on a header icon button (desktops); the rest of the face is padding.
const HEADER_ICON_COMPACT := 20.0
const GUILD_ICON_GAP := 5.0  ## Between the guild button's shield and its words.
const COLUMN_MAX := 680.0
const SIDE_WIDTH := 310.0
const MENU_GAP := 4  ## Between the top bar's shortcut icons on landscape phones.
const PEEK_MIN := 96.0  ## Landscape phones: the season's film (a square) is at least this big, or isn't shown.
const FILM_WORDS_MIN := 200.0  ## Beside the film, the offer's name and button keep this much width.
## A film that shows stays while it's at most this much under what it needs: the card's measures
## move by a pixel or two with the film, and must not turn it off and on again (_fill_column).
const FILM_KEEP := 4.0
## The cards from other modules the top bar's icons open in a dialog on landscape phones: [name,
## icon, colour (Cartoon Candy), colour (other themes), dialog width].
const CARD_ICONS := {
	"res://ui/dashboard/SharePanel.gd": ["Invite", "share", "pink", "accent", 520.0],
}  # Missions: in the profile (the photo's badge counts rewards waiting).
## Registry panels the home keeps as icons instead: the daily reward is the gift in the top bar,
## the powerup hand is the Powerups tile.
const HIDDEN_PANELS := ["res://ui/dashboard/DailyRewardBanner.gd", "res://ui/dashboard/PowerupLoadoutCard.gd"]

var _theme: Dictionary = DashboardThemes.get_theme("classic")
var _tint: TextureRect
var _ambient: DashboardAmbient
var _frame: Control
var _portrait := false
var _has_side := false

# Building blocks, moved between the wide and portrait layouts.
var _header: PanelContainer
var _row1: HBoxContainer
var _row2: HBoxContainer
var _row3: HBoxContainer  # One column: the credits, gift, share and guild under the XP bar.
var _avatar_button: Button
var _avatar: AvatarView
var _names: VBoxContainer
var _name_label: Label
var _insignia: RankInsignia
var _rank_label: Label
var _xp_bar: XpBar
var _xp_slot: MarginContainer  # Holds the XP bar level with the buttons' faces (above their lip).
var _guild_button: Button
var _guild_icon: TileIcon  # The shield before the guild's tag (or "Guilds").
var _credits_button: Button
var _reward_button: Button  # Daily login reward: a gift with a badge when today's is waiting.
var _reward_badge: UnreadBadge
var _bell_button: Button  # Notifications and announcements, with an unread badge.
var _share_button: Button  # Share & earn XP (ShareSheet): every app, and how the link looks.
var _bell_badge: UnreadBadge
var _friends_badge: UnreadBadge
var _logout_button: Button
var _settings_button: Button
var _play_row: BoxContainer  # Quick Match + Rooms.
var _logo_holder: Control
var _logo: Control
var _banners: VBoxContainer
var _season_banner: Control
var _play_card: PanelContainer
var _play_box: VBoxContainer
var _tiles_card: PanelContainer
var _tile_grid: GridContainer
var _season_card: SeasonOfferCard
var _main_box: VBoxContainer
var _side_box: VBoxContainer
var _panels: Array[Control] = []
var _boot_camp: Control  # The Boot Camp strip: under the tiles, not with the other banners.
var _menu: HBoxContainer  # Landscape phones: the shortcuts and cards as icons in the top bar.
var _missions_badge: UnreadBadge  # On the photo: missions' rewards waiting to be claimed (in the profile).
var _filling := false  # _fill_column() at work (its own changes don't call it again).
var _phone_landscape := false  # Phones play in landscape: two columns, everything a swipe away.
var _fit_header_queued := false

# Layout containers.
var _wide: MarginContainer
var _wide_top: VBoxContainer
var _left_list: VBoxContainer
var _center_col: VBoxContainer
var _right_scroll: ScrollContainer
var _right_list: VBoxContainer
var _right_col: VBoxContainer
var _tall: MarginContainer
var _tall_top: VBoxContainer
var _tall_list: VBoxContainer


func _ready() -> void:
	_tint = TextureRect.new()
	_tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tint.stretch_mode = TextureRect.STRETCH_SCALE
	_tint.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tint)
	SafeArea.bleed(_tint)  # Backgrounds reach the display's edges, past a camera cutout.
	_ambient = DashboardAmbient.new()
	add_child(_ambient)
	SafeArea.bleed(_ambient)
	_frame = Control.new()
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)

	_build_header()
	_header.minimum_size_changed.connect(_queue_fit_header)  # A button came or went: fit again.
	_banners = AppTheme.vbox(8)
	_play_card = AppTheme.card()
	_play_box = AppTheme.vbox(10)
	_play_card.add_child(_play_box)
	_build_tiles()
	_season_card = SeasonOfferCard.new()
	_season_card.setup(ui)
	_menu = AppTheme.hbox(MENU_GAP)
	_menu.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_main_box = AppTheme.vbox(12)
	_side_box = AppTheme.vbox(12)
	_side_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_build_layouts()
	_add_registry_panels()

	get_viewport().size_changed.connect(_layout)
	for watched: Control in [_left_list.get_parent() as Control, _play_card]:  # A new height, or play's text settling.
		var signal_name := "resized" if watched != _play_card else "minimum_size_changed"
		watched.connect(signal_name, func() -> void:
			if _phone_landscape and not _filling:
				_fill_column.call_deferred())
	Profile.changed.connect(func() -> void:
		if visible:
			_refresh_profile())
	Profile.promoted.connect(func(tier: int) -> void:
		if visible:
			_celebrate(tier))
	ServerConfig.changed.connect(func() -> void:
		if visible:
			_apply_theme()
			_season_card.refresh()
			_fill_menu()
			_fill_column.call_deferred())
	Economy.daily_changed.connect(_paint_reward)
	Social.friends_changed.connect(_paint_friends)
	Social.dms_changed.connect(_paint_friends)
	Economy.missions_changed.connect(_paint_missions)
	Social.notifications_changed.connect(_paint_bell)
	ApiManager.auth_changed.connect(func(logged_in: bool) -> void:
		if visible and not logged_in:
			ui.home())


func open(_args: Dictionary) -> void:
	_layout()  # Decides wide or portrait first: the play buttons are sized for it.
	_apply_theme()
	_layout()
	_refresh_profile()
	for panel in _panels:
		if panel.has_method("refresh"):
			panel.call("refresh")
	var delay := 0.0
	_season_card.refresh()
	_fill_menu()  # Boot Camp's icon shows while its card does.
	_show_banners()
	_fill_column.call_deferred()
	for card: Control in [_header, _play_card, _tiles_card, _season_card]:
		AppTheme.pop_in(card, delay)
		delay += 0.05
	_refresh_daily()
	_paint_bell()
	if ui.has_screen("friends"):
		Social.load_friends()
	if _logo and _logo.has_method("intro"):
		_logo.call("intro")
	Profile.refresh(4.0)
	if Profile.pending_promotion >= 0:
		_celebrate.call_deferred(Profile.pending_promotion)


# --- Building -----------------------------------------------------------------------------------

func _build_header() -> void:
	_header = AppTheme.card("Bar")
	var column := AppTheme.vbox(8)
	_header.add_child(column)
	_row1 = AppTheme.hbox(12)
	_row2 = AppTheme.hbox(10)
	_row3 = AppTheme.hbox(8)
	column.add_child(_row1)
	column.add_child(_row2)
	column.add_child(_row3)

	_avatar_button = _bare_button(func() -> void: ui.show_screen("profile"))
	_avatar_button.custom_minimum_size = Vector2(60, 60)
	_avatar_button.tooltip_text = "Your profile"
	_avatar = AvatarView.new(60)
	_avatar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_avatar_button.add_child(_avatar)
	_missions_badge = UnreadBadge.new()
	_avatar_button.add_child(_missions_badge)

	_names = AppTheme.vbox(0)
	_names.custom_minimum_size.x = 190
	_names.alignment = BoxContainer.ALIGNMENT_CENTER
	_name_label = AppTheme.label("", "", 24)
	_name_label.add_theme_font_override("font", AppTheme.heading_font())
	AppTheme.fit_label(_name_label, 17)  # A long name steps down first, then ends in "...".
	_names.add_child(_name_label)
	var rank_row := AppTheme.hbox(6)
	_insignia = RankInsignia.new(0, 24)
	_insignia.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rank_row.add_child(_insignia)
	_rank_label = AppTheme.label("", "MutedLabel", 16)
	_rank_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS  # Rank and title can be long; the header must fit a phone.
	_rank_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rank_row.add_child(_rank_label)
	_names.add_child(rank_row)

	_xp_bar = XpBar.new(26)
	_xp_bar.custom_minimum_size.x = 190
	_xp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_xp_slot = MarginContainer.new()
	_xp_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_xp_slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for side: String in ["left", "top", "right", "bottom"]:
		_xp_slot.add_theme_constant_override("margin_" + side, 0)
	_xp_slot.add_child(_xp_bar)
	# Tap the bar for the Levels page: what the next level needs (XP and tasks).
	_xp_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	_xp_bar.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_xp_bar.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			ui.show_screen("ranks"))

	_guild_button = ProfileUi.small_button("Guild", "Success", _open_guild, 44)
	_guild_icon = TileIcon.new("shield", Vector2(HEADER_ICON, HEADER_ICON))  # Like the Guild tile's.
	_guild_button.add_child(_guild_icon)
	_credits_button = ProfileUi.colored_button("0", AppTheme.GOLD, AppTheme.INK, func() -> void: ui.show_screen("powerups"), 44)
	_credits_button.add_theme_font_size_override("font_size", 18)
	EconomyUi.coin_button(_credits_button, 22)
	_credits_button.tooltip_text = "Credits - buy powerups"
	for state: String in ["normal", "hover", "pressed", "disabled"]:  # Its gold styles, for _slim().
		_credits_button.set_meta("wide_" + state, _credits_button.get_theme_stylebox(state))
	_settings_button = ui.gear_button("dashboard") if ui else Button.new()
	_reward_button = ProfileUi.colored_button("", AppTheme.PAPER, AppTheme.INK, _open_daily, 44)
	_reward_button.custom_minimum_size.x = 52
	_reward_button.tooltip_text = "Daily reward"
	var gift := TileIcon.new("gift", Vector2(26, 26))  # The theme's own gift (stocking, pumpkin, red envelope...).
	ProfileUi.on_face(_reward_button, gift, 12, 12, 0.0)
	_reward_button.add_child(gift)
	_reward_badge = UnreadBadge.new()
	_reward_button.add_child(_reward_badge)
	_bell_button = ProfileUi.colored_button("", AppTheme.PAPER, AppTheme.INK, Social.open_notices, 44)
	_bell_button.custom_minimum_size.x = 52
	_bell_button.tooltip_text = "Notifications"
	var bell := TileIcon.new("alert", Vector2(26, 26))  # The theme's bell (a Christmas bell in Holly Jolly).
	ProfileUi.on_face(_bell_button, bell, 12, 12, 0.0)
	_bell_button.add_child(bell)
	_bell_badge = UnreadBadge.new()
	_bell_button.add_child(_bell_badge)
	_paint_bell()
	_share_button = ProfileUi.colored_button("", AppTheme.PINK, Color.WHITE, func() -> void: ShareSheet.open(ui), 44)
	_share_button.custom_minimum_size.x = 52
	_share_button.tooltip_text = "Share & earn XP and credits"
	var share := TileIcon.new("share", Vector2(26, 26))
	ProfileUi.on_face(_share_button, share, 12, 12, 0.0)
	_share_button.add_child(share)
	_logout_button = ProfileUi.colored_button("", AppTheme.PAPER, AppTheme.INK, _confirm_logout, 44)
	_logout_button.custom_minimum_size.x = 52
	_logout_button.tooltip_text = "Log out"
	var door := TileIcon.new("logout", Vector2(26, 26))
	ProfileUi.on_face(_logout_button, door, 12, 12, 0.0)
	_logout_button.add_child(door)

	_logo_holder = Control.new()
	_logo_holder.custom_minimum_size = Vector2(110, 64)
	_logo_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_logo_holder.clip_contents = false
	_logo_holder.resized.connect(_fit_logo)
	_build_logo()


func _build_logo() -> void:
	if ResourceLoader.exists(LOGO_PATH):
		var script: Script = load(LOGO_PATH)
		if script and script.can_instantiate():
			var instance: Object = script.new()
			if instance is Control:
				_logo = instance
				_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
				_logo_holder.add_child(_logo)
				_fit_logo.call_deferred()
				return
			if instance is Node:
				(instance as Node).queue_free()
	# Fallback wordmark.
	var words := AppTheme.vbox(-10)
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var top := AppTheme.label("SALPAK", "TitleLabel", 34)
	top.add_theme_color_override("font_color", AppTheme.YELLOW)
	top.add_theme_constant_override("outline_size", 9)
	top.add_theme_constant_override("shadow_offset_y", 3)
	top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var bottom := AppTheme.label("GENERALS!", "TitleLabel", 24)
	bottom.add_theme_color_override("font_color", AppTheme.PINK)
	bottom.add_theme_constant_override("outline_size", 8)
	bottom.add_theme_constant_override("shadow_offset_y", 3)
	bottom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bottom.rotation = deg_to_rad(-3.0)
	bottom.resized.connect(func() -> void: bottom.pivot_offset = bottom.size * 0.5)
	words.add_child(top)
	words.add_child(bottom)
	_logo_holder.add_child(words)


## Fits the brand logo into its slot in the header, whatever its natural size.
func _fit_logo() -> void:
	if _logo == null or not is_instance_valid(_logo):
		return
	var room := _logo_holder.size
	if _logo.has_method("set_height"):
		# GameLogo keeps its own aspect inside whatever rect it gets.
		_logo.call("set_height", minf(room.y, room.x * 0.72))
		_logo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		return
	var natural := _logo.get_combined_minimum_size()
	if natural.x < 1.0 or natural.y < 1.0:
		_logo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		return
	var k := minf(room.x / natural.x, room.y / natural.y)
	_logo.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_logo.size = natural
	_logo.scale = Vector2(k, k)
	_logo.position = (room - natural * k) / 2.0


func _build_tiles() -> void:
	_tiles_card = AppTheme.card()
	_tile_grid = GridContainer.new()
	_tile_grid.columns = 3
	_tile_grid.add_theme_constant_override("h_separation", 10)
	_tile_grid.add_theme_constant_override("v_separation", 10)
	_tiles_card.add_child(_tile_grid)


## Tiles depend on which screens exist (other modules register theirs), so they are rebuilt on open.
## Landscape phones get the menu row instead.
func _fill_tiles() -> void:
	ProfileUi.clear(_tile_grid)
	if _phone_landscape:
		_fill_menu()
		return
	ProfileUi.clear(_menu)
	for spec: Array in _tile_specs():
		var t := ProfileUi.tile(spec[0], spec[1], spec[2], spec[3])
		t.custom_minimum_size.y = 80
		_tile_grid.add_child(t)
		if spec[4] == "friends":
			_friends_badge = UnreadBadge.new()  # Friend requests waiting.
			t.add_child(_friends_badge)
			_paint_friends()
	_fit_tiles()


## The shortcuts to other pages: [name, icon, colour, action, screen], for the screens that exist.
func _tile_specs() -> Array:
	# Cartoon Candy keeps its rainbow; other interface themes colour the tiles from their palette.
	var candy := AppTheme.theme_id == UiThemes.DEFAULT
	var specs := [
		["My Board", "board", AppTheme.PINK if candy else AppTheme.PRIMARY, "my_board"],
		["Shop", "cart", AppTheme.GOLD if candy else AppTheme.ACCENT, "shop"],
		["Powerups", "bolt", AppTheme.PURPLE if candy else AppTheme.SECONDARY, "powerups"],
		["Next Level", "ranks", AppTheme.BRONZE if candy else AppTheme.SUCCESS, "ranks"],
		["Rankings", "trophy", AppTheme.BLUE if candy else AppTheme.SECONDARY, "leaderboard"],
		["Friends", "users", AppTheme.PINK if candy else AppTheme.PRIMARY, "friends"],
		["Guild", "shield", AppTheme.MINT if candy else AppTheme.SUCCESS, "guilds"],
		["Awards", "crown", AppTheme.PURPLE if candy else AppTheme.ACCENT, "achievements"],
	]  # Your profile is the photo in the top bar.
	var found := []
	for spec: Array in specs:
		var target: String = spec[3]
		if ui.has_screen(target):
			var action := _open_guild if target == "guilds" else func() -> void: ui.show_screen(target, {"back": "dashboard"})
			found.append([spec[0], spec[1], spec[2], action, target])
	return found


## Landscape phones: the shortcuts, then the cards (missions, inviting friends, Boot Camp until
## it's done), as small icons in the top bar. The shortcuts open their pages; the cards open in a
## dialog. The season's offer stays on the home, above play.
func _fill_menu() -> void:
	if not _phone_landscape:
		return
	ProfileUi.clear(_menu)
	_friends_badge = null
	for spec: Array in _tile_specs():
		if spec[4] in IN_PROFILE:
			continue
		var icon := _menu_icon(spec[0], spec[1], spec[2], spec[3])
		if spec[4] == "friends":
			_friends_badge = UnreadBadge.new()
			icon.add_child(_friends_badge)
	var candy := AppTheme.theme_id == UiThemes.DEFAULT
	var colours := {"mint": AppTheme.MINT, "pink": AppTheme.PINK, "success": AppTheme.SUCCESS, "accent": AppTheme.ACCENT}
	for panel: Control in _main_box.get_children():
		var spec: Array = CARD_ICONS.get((panel.get_script() as Script).resource_path, [])
		if spec.is_empty() or not panel.visible:  # Missions: hidden until you log in.
			continue
		_menu_icon(spec[0], spec[1], colours[spec[2] if candy else spec[3]], _open_card.bind(panel.get_script(), spec[4]))
	if _boot_camp and _boot_camp.visible:
		_menu_icon("Boot Camp", "topper", AppTheme.MINT if candy else AppTheme.SUCCESS, _open_card.bind(_boot_camp.get_script(), 480.0))
	_paint_friends()
	_paint_missions()


## Landscape phones: the season's offer and play fill the left column, top to bottom. The offer
## shows its collection as a square film beside its badge, as big as the column has room for (none
## when it's too short for the name and button beside it), and the play card stretches over what's
## left, its buttons sharing it, so no gap is left under it.
func _fill_column() -> void:
	var scroll := _left_list.get_parent() as ScrollContainer
	var phone := _phone_landscape and _wide.visible
	_left_list.size_flags_vertical = Control.SIZE_EXPAND_FILL if phone else Control.SIZE_FILL
	_play_card.size_flags_vertical = Control.SIZE_EXPAND_FILL if phone else Control.SIZE_FILL
	for part: Node in _play_box.get_children():
		if part is Button or part is BoxContainer and not part is HBoxContainer:  # The play buttons and Quick Match's row.
			(part as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL if phone else Control.SIZE_FILL
	if not phone or scroll.size.y <= 0.0 or not _season_card.visible:
		return
	_filling = true
	var gap := float(_left_list.get_theme_constant("separation"))
	var room := scroll.size.y - _play_card.get_combined_minimum_size().y - gap - 4.0  # The offer card's height.
	var padding := _season_card.card_padding()
	var side := floorf(room - padding.y)
	# Across: the badge, the square, and the name and button keep at least their width.
	var top_gap := float((_season_card.get_child(0).get_child(0) as BoxContainer).get_theme_constant("separation"))
	var across := _season_card.size.x - padding.x - 68.0 - 2.0 * top_gap - FILM_WORDS_MIN
	side = minf(side, floorf(across))
	var need := maxf(PEEK_MIN, _season_card.film_words_height()) - (FILM_KEEP if _season_card.has_film() else 0.0)
	_season_card.set_film(side if side >= need else 0.0)
	_filling = false


## A shortcut in the top bar: a square in the tile's colour with its icon, shaped like the bar's
## other icon buttons (_shape_header_buttons).
func _menu_icon(title: String, glyph: String, colour: Color, action: Callable) -> Button:
	var b := ProfileUi.colored_button("", colour, Color.WHITE, action, HEADER_BUTTON_PHONE)
	b.tooltip_text = title
	b.add_child(TileIcon.new(glyph, Vector2(HEADER_ICON_PHONE, HEADER_ICON_PHONE)))
	_shape_icon_button(b, HEADER_BUTTON_PHONE, HEADER_ICON_PHONE)
	_menu.add_child(b)
	return b


## A home card in a dialog (landscape phones show the cards as icons in the top bar): a fresh copy
## of it, as the dialog frees what it shows when it closes.
func _open_card(script: Script, width: float) -> void:
	ProfileUi.card_dialog(ui, script, self, width, _theme)  # The cards fill themselves in setup(), from what the home has.


## Seven or more tiles go four wide on wide screens so the column stays short.
func _fit_tiles() -> void:
	var columns := 4 if _tile_grid.get_child_count() > 6 and not _portrait else 3
	var small := columns == 4
	_tile_grid.columns = columns
	var width := 76.0 if small else 96.0
	if _portrait:  # 360 px phones: three tiles a little narrower, so the card stays on the screen.
		width = clampf(floorf((_frame.size.x - 56.0 - (columns - 1) * 10.0) / columns), 80.0, 96.0)
	for t: Control in _tile_grid.get_children():
		t.custom_minimum_size.x = width
		for label: Node in t.find_children("*", "Label", true, false):
			(label as Label).add_theme_font_size_override("font_size", 13 if small else 15)


func _fill_play() -> void:
	ProfileUi.fit(_frame, SafeArea.size(self))  # Sets ProfileUi.narrow for flex().
	ProfileUi.clear(_play_box)
	var head := AppTheme.hbox(8)
	head.add_child(ProfileUi.eyebrow("Play", Color(_theme["accent"]).darkened(0.15)))
	var greeting := AppTheme.label(_greeting(), "MutedLabel", 15)
	greeting.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	greeting.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_child(greeting)
	AppTheme.fit_label(greeting, 12)  # Long names and languages step down, then end in "...", never widening the card.
	_play_box.add_child(head)
	if ui.has_screen("ranked"):
		var ranked := ProfileUi.play_button("Ranked Match", "Your level only - win +60 XP",
			_theme["accent"], _open_ranked, 74 if _portrait else (52 if _phone_landscape else 62), "swords")
		_play_box.add_child(ranked)
	var row := ProfileUi.flex(10)  # Side by side, or stacked (phones, and the narrow left column).
	_play_row = row
	row.vertical = _stack_play_row()
	var quick := ProfileUi.play_button("Quick Match", "Anyone online", _theme["accent2"],
		_open_quick, 64 if _portrait else (48 if _phone_landscape else 54), "globe")
	quick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(quick)
	if ui.has_screen("rooms"):
		var rooms := ProfileUi.play_button("Rooms", "Host or join", AppTheme.PURPLE if AppTheme.theme_id == UiThemes.DEFAULT else AppTheme.PRIMARY, func() -> void: ui.show_screen("rooms"), 64 if _portrait else (48 if _phone_landscape else 54), "users")
		rooms.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(rooms)
	_play_box.add_child(row)
	_play_box.add_child(ProfileUi.play_button("Play vs AI", "Practice offline", AppTheme.MINT if AppTheme.theme_id == UiThemes.DEFAULT else AppTheme.SUCCESS,
		func() -> void: ui.show_screen("ai_setup"), 58 if _portrait else (48 if _phone_landscape else 50), "robot"))


## Ranked and Quick Match: no limits, they open straight away.
func _open_ranked() -> void:
	ui.show_screen("ranked")


func _open_quick() -> void:
	ui.require_login("lobby")


## Quick Match and Rooms stack in narrow columns (phones upright, the desktop's left column, and
## small landscape phones); they sit side by side otherwise.
func _stack_play_row() -> bool:
	if ProfileUi.narrow:
		return true
	if _phone_landscape:
		return _frame.size.x < 800.0
	return not _portrait


func _add_registry_panels() -> void:
	for slot: String in ["banner", "main", "side"]:
		for entry: Dictionary in DashboardRegistry.in_slot(slot):
			if (entry["script"] as Script).resource_path in HIDDEN_PANELS:
				continue
			var panel: Control = (entry["script"] as Script).new()
			var parent: Control = {"banner": _banners, "main": _main_box, "side": _side_box}[slot]
			if (entry["script"] as Script).resource_path == "res://ui/widgets/BootCampCard.gd":
				_boot_camp = panel
				parent = _left_list  # Placed for real by _layout().
			parent.add_child(panel)
			_panels.append(panel)
			if slot == "side":
				_has_side = true
				panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
			if panel.has_method("setup"):
				panel.call("setup", self)


func _build_layouts() -> void:
	# Wide: header, banners, then [play + tiles | season offer + side panel | module cards].
	_wide = _margin(10)
	_frame.add_child(_wide)
	_wide_top = AppTheme.vbox(12)
	_wide.add_child(_wide_top)
	var body := AppTheme.hbox(14)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_wide_top.add_child(body)
	var left := _scroll()
	left.custom_minimum_size.x = LEFT_WIDTH
	_left_list = AppTheme.vbox(12)
	_left_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_child(_left_list)
	body.add_child(left)
	_center_col = AppTheme.vbox(12)
	_center_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_center_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_center_col)
	_right_col = AppTheme.vbox(12)
	_right_col.custom_minimum_size.x = SIDE_WIDTH
	_right_scroll = _scroll()
	_right_list = AppTheme.vbox(12)
	_right_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right_scroll.add_child(_right_list)
	_right_col.add_child(_right_scroll)
	body.add_child(_right_col)

	# Portrait: logo, header, then one scrolling column.
	_tall = _margin(8)
	_frame.add_child(_tall)
	_tall_top = AppTheme.vbox(10)
	_tall.add_child(_tall_top)
	var tall_scroll := _scroll()
	tall_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tall_list = AppTheme.vbox(14)
	_tall_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tall_scroll.add_child(_tall_list)
	_tall_top.add_child(tall_scroll)


# --- Layout -------------------------------------------------------------------------------------

func _layout() -> void:
	if not is_inside_tree():
		return
	var phone_portrait := ProfileUi.fit(_frame, SafeArea.size(self))
	var view := _frame.size
	# The three-column layout needs about 1100 px; narrower screens (landscape phones, tablets)
	# get the single scrolling column too, centred and at most COLUMN_MAX wide.
	var was_portrait := _portrait
	var was_compact := _phone_landscape
	_phone_landscape = UiScale.is_phone() and view.x > view.y
	_portrait = phone_portrait or (view.x < WIDE_MIN and not _phone_landscape)
	if (was_portrait != _portrait or was_compact != _phone_landscape) and _play_box.get_child_count() > 0:
		_fill_play()
		_fill_tiles()
	var short := view.y < 560.0  # Landscape phones: the logo is dropped and the header scrolls too.
	_wide.visible = not _portrait
	_tall.visible = _portrait
	var side_margin := maxf(8.0, (view.x - COLUMN_MAX) / 2.0)
	_tall.add_theme_constant_override("margin_left", int(side_margin))
	_tall.add_theme_constant_override("margin_right", int(side_margin))
	_fit_tiles()
	_arrange_header()
	if _play_row:
		_play_row.vertical = _stack_play_row()
	if _portrait:
		_logo_holder.visible = not short
		_put(_logo_holder, _tall_top, 0)
		if short:
			_put(_header, _tall_list, 0)
		else:
			_put(_header, _tall_top, 1)
		_season_card.set_compact(false)
		for part: Control in [_banners, _play_card, _tiles_card, _boot_camp, _season_card, _main_box, _side_box]:
			if part:
				_put(part, _tall_list)
		_side_box.custom_minimum_size.y = 460.0 if _has_side else 0.0
	elif _phone_landscape:
		# Landscape phones: the top bar (the shortcuts and the cards as small icons in it), then two
		# columns: the season's offer and play on the left, the side panel on the right, level
		# with them.
		_logo_holder.visible = false
		_put(_header, _wide_top, 0)
		(_left_list.get_parent() as Control).custom_minimum_size.x = roundf(view.x * (0.5 if view.x < 800.0 else 0.52))
		_right_col.visible = false
		_put(_banners, _center_col, 0)
		_put(_season_card, _left_list)
		_put(_play_card, _left_list)
		_fill_column.call_deferred()  # Once the column has its height.
		for part: Control in [_tiles_card, _boot_camp, _main_box]:
			if part:  # Kept in the hidden right column: their icons open copies of them.
				_put(part, _right_list)
		_season_card.set_compact(true)
		_side_box.custom_minimum_size.y = 0.0
		_put(_side_box, _center_col)
		for panel: Control in _side_box.get_children():  # The side column gives a little on small phones.
			panel.custom_minimum_size.x = 220.0
	else:
		_logo_holder.visible = true
		_right_col.visible = true
		(_left_list.get_parent() as Control).custom_minimum_size.x = LEFT_WIDTH
		_put(_header, _wide_top, 0)
		_put(_banners, _center_col, 0)  # Above the side panel, so the play column keeps its height.
		_put(_play_card, _left_list)
		_put(_tiles_card, _left_list)
		if _boot_camp:
			_put(_boot_camp, _left_list)  # "New to the game?" under the tiles.
			_boot_camp.size_flags_horizontal = Control.SIZE_FILL
		_side_box.custom_minimum_size.y = 0.0
		# The middle: the season offer as wide as the side panel under it. Module cards (missions)
		# on the right.
		_put(_season_card, _center_col)
		_season_card.set_compact(view.y < 860.0)  # 720 px desktops: the side panel keeps its room.
		_put(_side_box, _center_col)
		_put(_main_box, _right_list)
		_right_scroll.visible = true
		_right_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_fit_logo.call_deferred()
	_fit_header()
	_show_banners()


func _arrange_header() -> void:
	_row1.remove_theme_constant_override("separation")  # _fit_header() may tighten it again.
	_menu.add_theme_constant_override("separation", MENU_GAP)
	if _phone_landscape:  # The shortcut icons share the bar: closer gaps and a smaller photo leave the name its room.
		_row1.add_theme_constant_override("separation", 8)
	_avatar_button.custom_minimum_size = Vector2.ONE * (50.0 if _phone_landscape else 60.0)
	_row3.add_theme_constant_override("separation", 8)  # And this (_fit_tall_header).
	for row: HBoxContainer in [_row1, _row2, _row3]:
		for child in row.get_children():
			row.remove_child(child)
			if child.has_meta("spacer"):
				child.queue_free()
	_put(_avatar_button, _row1)
	if _phone_landscape:  # The name off the photo's ring.
		var gap := Control.new()
		gap.custom_minimum_size.x = 6.0
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		gap.set_meta("spacer", true)
		_row1.add_child(gap)
	_put(_names, _row1)
	_names.size_flags_horizontal = Control.SIZE_EXPAND_FILL if _portrait else Control.SIZE_FILL
	_names.custom_minimum_size.x = 84.0 if _portrait else (100.0 if _phone_landscape else 190.0)
	# SE-sized landscape phones: a shorter XP bar, so the coin credits button fits the row.
	var landscape_xp := 110.0 if _frame.size.x < 800.0 else 150.0
	_xp_bar.custom_minimum_size.x = 72.0 if _portrait else (landscape_xp if _phone_landscape else 190.0)
	# Phones: slimmer side padding on the credits and guild buttons, so the XP bar beside them
	# keeps its room (wide theme fonts too).
	for b: Button in [_credits_button, _guild_button]:
		_slim(b, _portrait or _phone_landscape)
	_shape_header_buttons()
	if _portrait:
		# One column: name, bell, settings and log-out on the first row; the XP bar across the
		# second, roomy enough to read; credits, gift, share and guild on the third.
		_put(_bell_button, _row1)
		_put(_settings_button, _row1)
		_put(_logout_button, _row1)
		_xp_slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_xp_bar.custom_minimum_size.x = 120.0
		_put(_xp_slot, _row2)
		_put(_credits_button, _row3)
		_row3.add_child(_header_spacer())  # Credits on the left, the other buttons on the right.
		_put(_reward_button, _row3)
		_put(_share_button, _row3)
		# The narrowest phones (320 px) drop the guild chip: the Guild tile is below.
		if _frame.size.x >= 340.0:
			_put(_guild_button, _row3)
		elif _guild_button.get_parent():
			_guild_button.get_parent().remove_child(_guild_button)
		_row2.visible = true
		_row3.visible = true
		_logo_holder.custom_minimum_size = Vector2(240, 150)
		_logo_holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	else:
		_xp_slot.size_flags_horizontal = Control.SIZE_FILL
		if _phone_landscape:
			# No logo on landscape phones: the name, the XP bar across the room up to the credits,
			# the shortcut icons, then the bar's own buttons. The guild chip and the share button
			# make way for the Guild and Invite icons; they wait in the hidden second row.
			_xp_slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_xp_bar.custom_minimum_size.x = 64.0
			_xp_slot.visible = true  # (_fit_header() may put it away on the narrowest phones.)
			_put(_xp_slot, _row1)
			_fit_names()
			for part: Control in [_guild_button, _share_button]:
				_put(part, _row2)
			_put(_credits_button, _row1)
			_put(_menu, _row1)
			_put(_reward_button, _row1)
			_put(_bell_button, _row1)
			_put(_settings_button, _row1)
			_put(_logout_button, _row1)
		else:
			_put(_xp_slot, _row1)
			_row1.add_child(_header_spacer())
			_put(_logo_holder, _row1)
			_row1.add_child(_header_spacer())
			_put(_guild_button, _row1)
			_put(_credits_button, _row1)
			_put(_reward_button, _row1)
			_put(_share_button, _row1)
			_put(_bell_button, _row1)
			_put(_settings_button, _row1)
			_put(_logout_button, _row1)
			if _menu.get_parent():
				_menu.get_parent().remove_child(_menu)
		_row2.visible = false
		_row3.visible = false
		_logo_holder.custom_minimum_size = Vector2(110, 64)


## Landscape phones: the name block as wide as the name and the rank line need (the XP bar takes
## the rest), within limits.
func _fit_names() -> void:
	if not _phone_landscape:
		return
	var name_font := _name_label.get_theme_font("font")
	var name_w := name_font.get_string_size(Lang.t(_name_label.text), HORIZONTAL_ALIGNMENT_LEFT, -1, _name_label.get_theme_font_size("font_size")).x
	var rank_font := _rank_label.get_theme_font("font")
	var rank_w := rank_font.get_string_size(Lang.t(_rank_label.text), HORIZONTAL_ALIGNMENT_LEFT, -1, _rank_label.get_theme_font_size("font_size")).x \
		+ _insignia.custom_minimum_size.x + 6.0
	_names.custom_minimum_size.x = clampf(ceilf(maxf(name_w, rank_w)) + 4.0, 90.0, 240.0)


## Landscape: when the header row is wider than the screen (a 16:9 phone, a wide theme font), its
## gaps close up and the name and the XP bar give up width, a step at a time, until it fits. Runs
## after each layout (which puts the full sizes back) and whenever the header's content changes
## (the daily reward button appears, the credits grow); it only ever tightens, so it settles.
func _fit_header() -> void:
	_fit_header_queued = false
	if not is_inside_tree() or _frame.size.x <= 0.0:
		return
	if _portrait:
		_fit_tall_header()
		return
	var room := _frame.size.x - 20.0  # _wide's margins.
	var gap := _row1.get_theme_constant("separation")
	if _phone_landscape:
		# Landscape phones: the XP bar gives way first (the profile has it), the name last.
		for step in 4:
			if _header.get_combined_minimum_size().x <= room:
				return
			match step:
				0:
					_xp_slot.visible = false
					_names.size_flags_horizontal = Control.SIZE_EXPAND_FILL  # The name takes the room the bar had.
				1:
					_row1.add_theme_constant_override("separation", mini(gap, 4))
				2:
					_names.custom_minimum_size.x = minf(_names.custom_minimum_size.x, 72.0)
				3:
					_names.custom_minimum_size.x = minf(_names.custom_minimum_size.x, 48.0)
		return
	for step in 5:
		if _header.get_combined_minimum_size().x <= room:
			return
		match step:
			0:
				_row1.add_theme_constant_override("separation", mini(gap, 8))
			1:
				_names.custom_minimum_size.x = minf(_names.custom_minimum_size.x, 72.0)
			2:
				_xp_bar.custom_minimum_size.x = minf(_xp_bar.custom_minimum_size.x, 72.0)
			3:
				_row1.add_theme_constant_override("separation", mini(gap, 4))
				_menu.add_theme_constant_override("separation", 3)
			4:
				_names.custom_minimum_size.x = minf(_names.custom_minimum_size.x, 48.0)


## Portrait: the credits, gift, share and guild row on a 360 px phone (3 px too wide with "Guilds"),
## or with a wide theme font: the buttons close up, then the guild chip goes (the Guild tile is below).
func _fit_tall_header() -> void:
	var room := _frame.size.x - 2.0 * float(_tall.get_theme_constant("margin_left"))
	for step in 2:
		if _header.get_combined_minimum_size().x <= room:
			return
		if step == 0:
			_row3.add_theme_constant_override("separation", 4)
		elif _guild_button.get_parent() == _row3:
			_row3.remove_child(_guild_button)


func _queue_fit_header() -> void:
	if not _fit_header_queued:
		_fit_header_queued = true
		_fit_header.call_deferred()


## The header's buttons, one height for the row (smaller on phones): the icon buttons are squares
## (their face: the theme's thicker bottom lip doesn't count) with the icon in the middle, the
## credits and guild buttons are as tall, all are centred on the row, and the XP bar sits level with
## the buttons' faces rather than with their lips.
func _shape_header_buttons() -> void:
	var compact := _portrait or _phone_landscape
	var height := HEADER_BUTTON_PHONE if _phone_landscape else (HEADER_BUTTON_COMPACT if compact else HEADER_BUTTON)
	var icon := HEADER_ICON_PHONE if _phone_landscape else (HEADER_ICON_COMPACT if compact else HEADER_ICON)
	var lip := 0.0
	for b: Button in [_share_button, _bell_button, _settings_button, _logout_button, _reward_button]:
		lip = _shape_icon_button(b, height, icon)
	for b: Node in _menu.get_children():
		_shape_icon_button(b, height, icon)
	for b: Button in [_credits_button, _guild_button]:
		b.custom_minimum_size.y = height
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_guild_icon.custom_minimum_size = Vector2(icon, icon)
	_place_guild_icon()
	_xp_slot.add_theme_constant_override("margin_bottom", roundi(lip))


## A square icon button for the top bar (its face square: the lip under it doesn't count), the icon
## in the middle. Returns the lip.
func _shape_icon_button(b: Button, height: float, icon: float) -> float:
	var lip := _lip(b)
	var width := height - lip
	if not b.has_meta("square"):  # The theme's side padding is for words: without it the face can be square.
		b.set_meta("square", true)
		for state: String in ["normal", "hover", "pressed", "disabled"]:
			var style: StyleBox = b.get_theme_stylebox(state) if b.has_theme_stylebox_override(state) 				else AppTheme.get_theme().get_stylebox(state, b.theme_type_variation)  # (Before it's in the tree.)
			style = style.duplicate()
			style.content_margin_left = 0.0
			style.content_margin_right = 0.0
			b.add_theme_stylebox_override(state, style)
	b.custom_minimum_size = Vector2(width, height)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for child: Node in b.get_children():
		if child is TileIcon:
			(child as TileIcon).custom_minimum_size = Vector2(icon, icon)
			var pad := (width - icon) / 2.0
			ProfileUi.on_face(b, child, pad, pad, 0.0)
	return lip


## The guild button's shield, in the room _slim() leaves before its words, centred on the face.
func _place_guild_icon() -> void:
	var style := _guild_button.get_theme_stylebox("normal")
	if style == null:
		return
	var side := _guild_icon.custom_minimum_size.x
	var left := style.content_margin_left - side - GUILD_ICON_GAP
	var flat := style as StyleBoxFlat
	_guild_icon.anchor_left = 0.0
	_guild_icon.anchor_right = 0.0
	_guild_icon.anchor_top = 0.0
	_guild_icon.anchor_bottom = 1.0
	_guild_icon.offset_left = left
	_guild_icon.offset_right = left + side
	_guild_icon.offset_top = float(flat.border_width_top) if flat else 0.0
	_guild_icon.offset_bottom = -float(flat.border_width_bottom) if flat else 0.0


## How much thicker a button's bottom edge is than its top (the theme's lip under the face).
func _lip(b: Button) -> float:
	var style := b.get_theme_stylebox("normal") as StyleBoxFlat
	return maxf(0.0, float(style.border_width_bottom - style.border_width_top)) if style else 0.0


## Narrows a button's padding (the sides, and a little above and below), or puts the normal
## padding back. Starts from the styles kept in its "wide_<state>" meta (buttons coloured in code) or else from its theme variation.
## The guild button also keeps room before its words for its shield (_place_guild_icon).
func _slim(b: Button, slim: bool) -> void:
	var icon_room := 0.0
	if b == _guild_button:
		icon_room = (HEADER_ICON_COMPACT if slim else HEADER_ICON) + GUILD_ICON_GAP
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var key := "wide_" + state
		var style: StyleBox = b.get_meta(key) if b.has_meta(key) else AppTheme.get_theme().get_stylebox(state, b.theme_type_variation)
		style = style.duplicate()
		if slim:
			style.content_margin_left = 12
			style.content_margin_right = 12
			style.content_margin_top = maxf(2.0, style.content_margin_top - 4.0)  # The compact height (_shape_header_buttons).
			style.content_margin_bottom = maxf(2.0, style.content_margin_bottom - 4.0)
		style.content_margin_left += icon_room
		b.add_theme_stylebox_override(state, style)
	if b == _guild_button and _guild_icon:
		_place_guild_icon()


func _header_spacer() -> Control:
	var spacer := AppTheme.spacer()
	spacer.set_meta("spacer", true)
	return spacer


func _put(node: Control, parent: Control, index := -1) -> void:
	if node.get_parent() != parent:
		if node.get_parent():
			node.get_parent().remove_child(node)
		parent.add_child(node)
	if index >= 0:
		parent.move_child(node, index)
	else:
		parent.move_child(node, parent.get_child_count() - 1)


# --- Data and theme ------------------------------------------------------------------------------

func _apply_theme() -> void:
	var server_theme := str(ServerConfig.get_value("dashboard_theme", "classic"))
	_theme = DashboardThemes.resolve(server_theme, ServerConfig.get_value("dashboard_palette"))
	if server_theme == "classic" and AppTheme.theme_id != UiThemes.DEFAULT:
		_theme.merge(UiThemes.dashboard(), true)  # No event theme on: the interface theme's own tint.
	_tint.texture = DashboardThemes.tint_texture(_theme)
	_ambient.set_style(_theme["deco"], _theme["accent"], _theme["accent2"])
	for card: PanelContainer in [_play_card, _tiles_card]:
		card.add_theme_stylebox_override("panel", DashboardThemes.card_style(_theme))
	_season_card.set_colors(_theme)
	if _boot_camp and _boot_camp.has_method("set_colors"):
		_boot_camp.call("set_colors", _theme)
	var bar := ProfileUi.box(Color(_theme["card"], 0.96), 24, 3)
	bar.set_content_margin_all(10)
	bar.content_margin_left = 12
	bar.content_margin_right = 12
	_header.add_theme_stylebox_override("panel", bar)
	_show_xp()
	_fill_play()
	_fill_tiles()
	_fill_banners()


func _fill_banners() -> void:
	if _season_banner:
		_season_banner.queue_free()
		_season_banner = null
	var holder := AppTheme.vbox(6)
	var notice := str(ServerConfig.get_value("maintenance_message", ""))
	if notice != "":
		var note := PanelContainer.new()
		var style := ProfileUi.box(AppTheme.RED, 18, 3)
		style.set_content_margin_all(10)
		note.add_theme_stylebox_override("panel", style)
		var text := ProfileUi.wrap(notice, 17, Color.WHITE)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note.add_child(text)
		holder.add_child(note)
	if holder.get_child_count() == 0:
		holder.free()
		return
	_season_banner = holder
	_banners.add_child(holder)
	_banners.move_child(holder, 0)
	_show_banners()


## The banner strip only takes room (and a gap) when it shows something: above the side panel, an empty
## one would push it below the play card's top.
func _show_banners() -> void:
	_banners.visible = _banners.get_children().any(func(c: Node) -> bool:
		return not c.is_queued_for_deletion() and (c as Control).visible)


func _refresh_profile() -> void:
	var data := Profile.data
	_avatar.set_user(data)
	_name_label.text = str(data.get("username", ApiManager.user.get("username", "Player")))
	AppTheme.fit_label(_name_label, 17)  # Fitted again for the new name.
	_insignia.set_tier(Profile.tier())
	_rank_label.text = str(data.get("rank_name", PlayerRanks.name_of(Profile.tier())))
	var title := Economy.title_of(data)
	if title != "":
		_rank_label.text += "  -  " + title
	_show_xp()
	_credits_button.text = ProfileUi.grouped(Profile.credits())  # The coin on it says credits.
	var guild := Profile.my_guild()
	if guild.is_empty():
		_guild_button.text = "Guilds"
		_guild_button.theme_type_variation = "GhostButton"
	else:
		_guild_button.text = "[%s]" % str(guild.get("tag", "?"))
		_guild_button.theme_type_variation = "SuccessButton"
	_slim(_guild_button, _portrait or _phone_landscape)
	_guild_button.visible = ui.has_screen("guilds")
	_fit_names()


## The top bar's XP bar: XP toward the next level, or, once the XP is there but tasks are left,
## a full bar in mint saying how many tasks stand between the player and the next level. The
## tooltip lists them; tapping opens the Levels page.
func _show_xp() -> void:
	var progress := Profile.xp_progress()
	var next := Profile.next_rank()
	var next_name := str(next.get("name", Lang.t("the next level")))
	var left: Array[String] = []
	for task: Variant in next.get("tasks", []):
		if task is Dictionary and not bool(task.get("done", false)):
			left.append("- %s (%s/%s)" % [str(task.get("label", "")), AppTheme.num(task.get("progress", 0)), AppTheme.num(task.get("target", 1))])
	_xp_bar.set_color(_theme["accent"])
	if progress["maxed"]:
		_xp_bar.set_progress(1, 1, Lang.t("%s XP - MAX LEVEL") % ProfileUi.grouped(progress["xp"]))
		_xp_bar.tooltip_text = Lang.t("Top level reached. %s XP in all.") % ProfileUi.grouped(progress["xp"])
	elif int(progress["xp"]) >= int(progress["to"]) and not left.is_empty():
		_xp_bar.set_color(AppTheme.MINT)
		_xp_bar.set_progress(1, 1, (Lang.t("%d task to level up!") if left.size() == 1 else Lang.t("%d tasks to level up!")) % left.size())
		_xp_bar.tooltip_text = Lang.t("You have the XP for %s. Finish %s to level up:\n%s\nTap for details.") % [
			next_name, Lang.t("this task") if left.size() == 1 else Lang.t("these tasks"), "\n".join(left)]
	else:
		_xp_bar.set_progress(float(progress["xp"]) - float(progress["from"]), float(progress["to"]) - float(progress["from"]),
			Lang.t("%s / %s XP") % [ProfileUi.grouped(progress["xp"]), ProfileUi.grouped(progress["to"])])
		var tip := Lang.t("%s XP to %s.") % [ProfileUi.grouped(maxi(0, int(progress["to"]) - int(progress["xp"]))), next_name]
		if not left.is_empty():
			tip += Lang.t(" Tasks too:\n") + "\n".join(left)
		_xp_bar.tooltip_text = tip + Lang.t("\nTap for details.")


func _greeting() -> String:
	var hour: int = Time.get_datetime_dict_from_system()["hour"]
	var name_text := str(Profile.data.get("username", "General"))
	if hour < 12:
		return Lang.t("Good morning, %s!") % name_text
	if hour < 18:
		return Lang.t("Ready for battle, %s?") % name_text
	return Lang.t("Evening ops, %s!") % name_text


func _time_left(iso: String) -> String:
	if iso.length() < 19:
		return ""
	var end := Time.get_unix_time_from_datetime_string(iso.substr(0, 19))
	var left := int(end - Time.get_unix_time_from_system())
	if left <= 0:
		return "ending now"
	var days := left / 86400
	var hours := (left % 86400) / 3600
	if days > 0:
		return Lang.t("%dd %dh left") % [days, hours]
	return Lang.t("%dh %dm left") % [hours, (left % 3600) / 60]


# --- Actions ------------------------------------------------------------------------------------

## Fetches today's reward; the first visit of the day opens the calendar by itself.
func _refresh_daily() -> void:
	await Economy.refresh_daily()
	_paint_reward()
	if Economy.should_offer_daily() and is_visible_in_tree():
		Economy.mark_daily_offered()
		DailyRewardPopup.open(ui)


func _paint_reward() -> void:
	var daily := Economy.daily
	_reward_button.visible = ApiManager.is_logged_in() and not daily.is_empty()
	var waiting: bool = not daily.is_empty() and not daily.get("claimed_today", true)
	_reward_badge.set_count(1 if waiting else 0)
	var left := EconomyUi.time_left(str(daily.get("next_reset_at", "")))
	_reward_button.tooltip_text = "Daily reward - ready to claim!" if waiting else (
		Lang.t("Daily reward - next one in %s") % left if left != "" else Lang.t("Daily reward"))


func _paint_bell() -> void:
	if _bell_button and is_instance_valid(_bell_button):
		_bell_button.visible = ApiManager.is_logged_in()
		_bell_badge.set_count(Social.notices_unread)
		_bell_button.tooltip_text = Lang.t("Notifications") + (Lang.t(" (%d new)") % Social.notices_unread if Social.notices_unread > 0 else "")


## The menu row's Missions icon: how many finished missions wait to be claimed.
func _paint_missions() -> void:
	if not is_instance_valid(_missions_badge):
		return
	var count := 0
	for period: String in ["daily", "weekly"]:
		var board: Variant = Economy.missions.get(period)
		if board is Dictionary:
			for m: Variant in board.get("missions", []):
				if m is Dictionary and m.get("completed", false) and not m.get("claimed", false):
					count += 1
	_missions_badge.set_count(count)


func _paint_friends() -> void:
	if _friends_badge and is_instance_valid(_friends_badge):
		# Friend requests waiting plus unread direct messages.
		_friends_badge.set_count((Social.friends.get("incoming", []) as Array).size() + Social.dm_unread_total())


func _open_daily() -> void:
	Economy.mark_daily_offered()
	DailyRewardPopup.open(ui)


func _open_guild() -> void:
	var guild := Profile.my_guild()
	if guild.is_empty():
		ui.show_screen("guilds")
	else:
		ui.show_screen("guild", {"id": int(guild.get("id", 0))})


func _confirm_logout() -> void:
	ui.confirm(Lang.t("Log out of %s?") % str(Profile.data.get("username", Lang.t("your account"))), Lang.t("Log out"), func() -> void:
		await ApiManager.logout()
		ui.home()
		ui.toast("Logged out. See you soon!"))


## Full-screen "LEVEL UP!" moment with confetti and a share prompt.
func _celebrate(tier: int) -> void:
	Profile.pending_promotion = -1
	var short := AppTheme.short_screen(self)  # Landscape phones: the insignia beside the words.
	var card := AppTheme.card()
	AppTheme.set_card_padding(card, short)
	var columns := BoxContainer.new()
	columns.vertical = not short
	columns.alignment = BoxContainer.ALIGNMENT_CENTER
	columns.add_theme_constant_override("separation", 22 if short else 12)
	card.add_child(columns)
	var title := AppTheme.label("LEVEL UP!", "TitleLabel", 40 if short else (42 if ProfileUi.narrow else 58))
	title.add_theme_color_override("font_color", AppTheme.YELLOW)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var insignia := RankInsignia.new(tier, 116 if short else 150)
	insignia.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	insignia.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var box := AppTheme.vbox(10 if short else 12)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if short:
		columns.add_child(insignia)
		box.add_child(title)
	else:
		columns.add_child(title)
		columns.add_child(insignia)
	columns.add_child(box)
	var line := AppTheme.label(Lang.t("You're now a %s!") % PlayerRanks.name_of(tier), "HeadingLabel", 24 if short else 30)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(line)
	box.add_child(ProfileUi.note("Brag about it - sharing also counts toward your next level.", 16 if short else 18))
	var row := AppTheme.hbox(10)
	var share := AppTheme.button("Share it!", "Secondary", func() -> void: ShareSheet.open(ui), 48 if short else 54)
	var ok := AppTheme.button("Awesome!", "Primary", func() -> void: ui.close_dialog(), 48 if short else 54)
	share.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ok.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(share)
	row.add_child(ok)
	for b: Button in [share, ok]:
		AppTheme.fit_button(b)  # Long languages step down instead of widening the card.
	box.add_child(row)
	var confetti := DashboardAmbient.new()
	confetti.set_style("confetti", AppTheme.PINK, AppTheme.BLUE)
	ProfileUi.overlay(ui, card, 680.0 if short else 460.0, confetti)
	insignia.resized.connect(func() -> void: insignia.pivot_offset = insignia.size * 0.5)
	insignia.scale = Vector2.ONE * 0.2
	insignia.rotation = -0.6
	var t := insignia.create_tween().set_parallel(true)
	t.tween_property(insignia, "scale", Vector2.ONE, 0.7).set_delay(0.15).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	t.tween_property(insignia, "rotation", 0.0, 0.5).set_delay(0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# --- Helpers ------------------------------------------------------------------------------------

func _margin(amount: int) -> MarginContainer:
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, amount)
	return m


func _scroll() -> ScrollContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.mouse_filter = Control.MOUSE_FILTER_PASS
	return s


## A button with no visuals of its own (wraps the avatar).
func _bare_button(action: Callable) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.pressed.connect(action)
	return b
