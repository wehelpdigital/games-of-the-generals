class_name ShareSheet
extends PanelContainer
## "Share & earn" dialog (XP and credits for the first share of the day): the brag line, the preview a shared link shows (the share card), one
## button per app, and the device's share sheet when the browser has one. Sharing counts toward rank
## tasks and earns a daily XP bonus (Share.share_to).
##
## Settings → Share the game opens it with `game` on: the game's page on the studio website
## (Share.game_page) and a line about the game instead of the brag line.
##
##     ShareSheet.open(ui)
##     ShareSheet.open(ui, true)

var ui: UIRoot
var game := false
var _busy := false


static func open(root: UIRoot, about_game := false) -> void:
	var sheet := ShareSheet.new()
	sheet.ui = root
	sheet.game = about_game
	ProfileUi.overlay(root, sheet, 820.0 if AppTheme.short_screen(root) else 460.0)


func _init() -> void:
	theme_type_variation = "CardPanel"


## The title across the top with the X at its end; then, on landscape phones, the brag line on the
## left and the app buttons on the right.
func _ready() -> void:
	var short := AppTheme.short_screen(self)
	AppTheme.set_card_padding(self, short or UiScale.narrow(self))
	var outer := AppTheme.vbox(10 if short else 12)
	add_child(outer)
	var head := AppTheme.hbox(10)
	head.add_child(TileIcon.new("share", Vector2(34, 34) if short else Vector2(40, 40)))
	var title := ProfileUi.heading("Share the game" if game else "Share & earn", 26 if short else 30)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(ProfileUi.close_x(func() -> void: ui.close_dialog(), 40 if short else 44))
	outer.add_child(head)
	var columns := BoxContainer.new()
	columns.vertical = not short
	columns.add_theme_constant_override("separation", 18 if short else 12)
	outer.add_child(columns)
	var box := AppTheme.vbox(10 if short else 12)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	columns.add_child(box)
	var why := "Bring your friends to the battlefield. Sharing counts for level tasks, and your first share each day earns XP and credits."
	if game and not ApiManager.is_logged_in():
		why = "Know someone who likes strategy board games? Send them the game, with a message ready to go."
	box.add_child(ProfileUi.wrap(why, 16 if short else 17, AppTheme.MUTED))
	var quote := AppTheme.card("Row")
	quote.add_child(ProfileUi.wrap(Share.game_message() if game else Share.message(Profile.data), 17 if short else 18))
	box.add_child(quote)
	box.add_child(link_preview(92.0 if short else 150.0, _link()))

	var side := AppTheme.vbox(10 if short else 12)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	columns.add_child(side)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	var height := 46.0 if short else 52.0
	for entry: Dictionary in Share.PLATFORMS:
		var b := app_button(entry, _share.bind(str(entry["key"])), height)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(b)
	if Share.can_device_share():
		var more := AppTheme.button("More apps...", "Ghost", _share.bind("other"), height)
		more.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(more)
	side.add_child(grid)


func _share(platform: String) -> void:
	if _busy:
		return
	_busy = true
	if not await Share.share_to(ui, platform, ui.close_dialog, _link(), Share.game_message() if game else ""):
		_busy = false


func _link() -> String:
	return Share.game_page() if game else Share.URL


## An app's button in its own colour (Share.PLATFORMS), ink or white words to suit.
static func app_button(entry: Dictionary, action: Callable, height: float) -> Button:
	var color: Color = entry["color"]
	var fg := AppTheme.INK if color.get_luminance() > 0.6 else Color.WHITE
	return ProfileUi.colored_button(entry["label"], color, fg, action, height)


## What a shared link looks like in a feed: the share card, the site and the page's title.
static func link_preview(picture_height: float, link := Share.URL) -> PanelContainer:
	var card := PanelContainer.new()
	var style := ProfileUi.box(AppTheme.PAPER, 14, 3)
	style.set_content_margin_all(6)
	card.add_theme_stylebox_override("panel", style)
	var box := AppTheme.vbox(4)
	card.add_child(box)
	var picture := TextureRect.new()
	picture.texture = Share.CARD
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2(picture_height * 1200.0 / 630.0, picture_height)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(picture)
	var words := AppTheme.vbox(0)
	var host := link.trim_prefix("https://").get_slice("/", 0).split(".")
	var domain := ".".join(host.slice(maxi(host.size() - 2, 0)))  # As feeds show it: "LARAVEL.CLOUD".
	var site := AppTheme.label(domain.to_upper(), "MutedLabel", 12)
	site.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	site.custom_minimum_size.x = 40
	words.add_child(site)
	var title := AppTheme.label("Salpakan Tactics! The classic board game, in 3D", "", 14)
	title.add_theme_font_override("font", AppTheme.heading_font())
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.custom_minimum_size.x = 40
	words.add_child(title)
	box.add_child(words)
	return card
