extends Screen
## Pick an AI difficulty, then the powerup rules (GameOptions), and start an offline practice game.

const LEVELS := [
	{"level": SalpakanAI.Difficulty.EASY, "title": "Rookie", "kind": "Success", "badge": "PVT",
		"blurb": "Makes mistakes. Great for learning the ranks."},
	{"level": SalpakanAI.Difficulty.MEDIUM, "title": "Officer", "kind": "Secondary", "badge": "CPT",
		"blurb": "Plays solid and punishes careless moves."},
	{"level": SalpakanAI.Difficulty.HARD, "title": "General", "kind": "Primary", "badge": "G5",
		"blurb": "Reads clashes, hunts your flag, thinks ahead."},
]

const SHORT := 520.0  ## Screens shorter than this (landscape phones) put the three AIs side by side.

var _card: PanelContainer
var _holder: Control
var _buttons: Dictionary = {}  # level -> Button
var _short := false


func _ready() -> void:
	_build()
	get_viewport().size_changed.connect(_on_resized)


## The card: one AI per row (badge, button, blurb) on tall screens; on short ones (landscape phones)
## the three stand side by side as columns under a smaller heading, so the card fits without
## scrolling.
func _build() -> void:
	_short = get_viewport().get_visible_rect().size.y < SHORT
	if _holder:
		_holder.queue_free()
	_buttons.clear()
	_card = AppTheme.card()
	var box := AppTheme.vbox(10 if _short else 14)
	_card.add_child(box)
	var heading := AppTheme.label("Play vs AI", "HeadingLabel", 24 if _short else 0)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(heading)
	var sub := AppTheme.label("Offline practice. You play white and move first.", "MutedLabel", 15 if _short else 0)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(sub)
	var options: BoxContainer = AppTheme.hbox(12) if _short else AppTheme.vbox(14)
	for entry: Dictionary in LEVELS:
		options.add_child(_option(entry))
	box.add_child(options)
	box.add_child(AppTheme.button("Back", "Ghost", func() -> void: ui.home(), 44 if _short else 48))
	_holder = AppTheme.centered(_card, 760 if _short else 500)
	add_child(_holder)


func _option(entry: Dictionary) -> Control:
	var level: int = entry["level"]
	var badge := TextureRect.new()
	badge.texture = PieceIcons.icon_texture(entry["badge"])
	badge.custom_minimum_size = Vector2.ONE * (52 if _short else 76)
	badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var b := AppTheme.button(entry["title"], entry["kind"], func() -> void: _start(level), 48 if _short else 56)
	_buttons[level] = b
	var blurb := AppTheme.label(entry["blurb"], "MutedLabel", 14 if _short else 17)
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _short:  # A column: badge over button over blurb, all centred.
		var column := AppTheme.vbox(6)
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		blurb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(badge)
		column.add_child(b)
		column.add_child(blurb)
		return column
	var row := AppTheme.hbox(12)
	row.add_child(badge)
	var option := AppTheme.vbox(4)
	option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	option.add_child(b)
	option.add_child(blurb)
	row.add_child(option)
	return row


func _on_resized() -> void:
	if (get_viewport().get_visible_rect().size.y < SHORT) != _short:
		_build()
		_label_buttons()


func open(_args: Dictionary) -> void:
	_label_buttons()
	AppTheme.pop_in(_card)


## Rookie is free for everyone; the tougher AIs need an account.
func _label_buttons() -> void:
	for level: int in _buttons:
		var title: String = LEVELS.filter(func(e: Dictionary) -> bool: return e["level"] == level)[0]["title"]
		var locked := level != SalpakanAI.Difficulty.EASY and not ApiManager.is_logged_in()
		_buttons[level].text = title + (" (log in)" if locked else "")


func _start(level: int) -> void:
	if level != SalpakanAI.Difficulty.EASY and not ApiManager.is_logged_in():
		ui.toast("Log in to challenge the Officer and General AIs.", AppTheme.BLUE)
		ui.show_screen("auth", {"next": "ai_setup"})
		return
	var title: String = LEVELS.filter(func(e: Dictionary) -> bool: return e["level"] == level)[0]["title"]
	GameOptions.ask(ui, {
		"title": "Play vs %s" % title,
		"subtitle": "With powerups on, the AI gets 5 random ones too.",
		"confirm": "Start",
	}, func(mode: String) -> void: AiIntroCard.start(ui, level, mode))  # The AI's look first, then the match.
