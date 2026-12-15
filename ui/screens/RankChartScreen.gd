extends Screen
## Rank Chart: the piece ladder from the General of the Army down to the Private, grouped by
## insignia (stars, suns, triangles, chevrons) with how many of each an army fields and who each
## one loses to, then "who beats who": a chart of every clash, with the result spelled out for the
## square you pick. Opened from Boot Camp and How to Play.

const FAMILIES := [
	["GENERALS", "Stars", ["G5", "G4", "G3", "G2", "G1"], Color("3d5ad6")],
	["FIELD OFFICERS", "Suns", ["COL", "LTC", "MAJ"], Color("c8342d")],
	["COMPANY OFFICERS", "Triangles", ["CPT", "1LT", "2LT"], Color("1f8fb8")],
	["ENLISTED", "Chevrons", ["SGT", "PVT"], Color("2f9e5a")],
	["SPECIAL PIECES", "Their own rules", ["SPY", "FLG"], Color("6e4fc4")],
]
## Plain-words notes for pieces whose result list doesn't tell the whole story.
const NOTES := {
	"G5": "The strongest rank, but a Spy takes it down.",
	"PVT": "The weakest rank, yet the only piece that beats the Spy.",
	"SPY": "Beats every rank, even the 5-star General, except the Private. Two Spies both leave.",
	"FLG": "Any piece that reaches it captures it, and that ends the game. March it to the far row to win.",
}

var _page: Dictionary
var _body: VBoxContainer
var _back_to := ""
var _matrix: RankMatrix
var _verdict: Label
var _verdict_icons: HBoxContainer


func _ready() -> void:
	_page = ProfileUi.page(self, "Rank Chart", _back, 860)
	_body = _page["body"]
	get_viewport().size_changed.connect(_on_resized)


func open(args: Dictionary) -> void:
	_back_to = str(args.get("back", ""))
	_layout()
	_render()
	AppTheme.pop_in(_page["card"])


func _on_resized() -> void:
	_layout()
	if visible:
		_render()


func _layout() -> void:
	ProfileUi.fit_page(_page, SafeArea.size(self))


func _back() -> void:
	if _back_to != "" and ui.has_screen(_back_to):
		ui.show_screen(_back_to)
	else:
		ui.home()


func _render() -> void:
	ProfileUi.clear(_body)
	_body.add_child(ProfileUi.wrap("The higher rank wins a clash and the loser leaves the board; equal ranks both leave. "
		+ "Two pieces bend the rules: the Spy and the Flag.", 17, AppTheme.MUTED))
	_body.add_child(_heading("THE LADDER  ·  STRONGEST FIRST"))
	for family: Array in FAMILIES:
		_body.add_child(_family(family))
	_body.add_child(_heading("WHO BEATS WHO"))
	_body.add_child(_chart())


## A section's caps heading, wrapping in long languages on a narrow screen.
func _heading(text: String) -> Label:
	var l := ProfileUi.eyebrow(text)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## A family of ranks: a coloured header strip, then a row per piece.
func _family(family: Array) -> Control:
	var box := AppTheme.vbox(6)
	var head := AppTheme.hbox(8)
	var tag := AppTheme.pill(family[0], family[3], Color.WHITE, 14)
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(tag)
	var about := AppTheme.label(family[1], "MutedLabel", 15)
	about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # Long languages wrap beside the tag.
	head.add_child(about)
	box.add_child(head)
	for rank: String in family[2]:
		box.add_child(_piece_row(rank, family[3]))
	return box


func _piece_row(rank: String, accent: Color) -> Control:
	var info := Ranks.info(rank)
	var row := AppTheme.card("Row")
	var narrow := ProfileUi.narrow
	var line := AppTheme.hbox(12)
	row.add_child(line)
	var badge := _badge(rank, 44.0 if narrow else 56.0)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(badge)
	var words := AppTheme.vbox(3)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title := AppTheme.label(str(info["name"]), "", 19 if narrow else 21)
	title.add_theme_font_override("font", AppTheme.heading_font())
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size.x = 80
	words.add_child(title)
	var count := int(info["count"])
	var sub := HFlowContainer.new()  # Wraps on phones.
	sub.add_theme_constant_override("h_separation", 8)
	sub.add_theme_constant_override("v_separation", 4)
	sub.add_child(AppTheme.pill(str(info["label"]), accent.lightened(0.15), Color.WHITE, 13))
	sub.add_child(AppTheme.label(Lang.t("%d per army") % count if count > 1 else Lang.t("1 per army"), "MutedLabel", 15))
	words.add_child(sub)
	words.add_child(ProfileUi.wrap(_summary(rank), 15, AppTheme.MUTED))
	line.add_child(words)
	var losers := _who(rank, "defender")
	if not losers.is_empty() and rank != "FLG":
		# Beside the words on wide screens; under them on phones.
		var side: BoxContainer = AppTheme.hbox(6) if narrow else AppTheme.vbox(4)
		side.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var caption := AppTheme.label("Loses to", "MutedLabel", 13)
		caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		side.add_child(caption)
		var icons := HFlowContainer.new()
		icons.add_theme_constant_override("h_separation", 2)
		icons.add_theme_constant_override("v_separation", 2)
		icons.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if not narrow:
			icons.custom_minimum_size.x = 30.0 * mini(losers.size(), 4)
		for other: String in losers:
			var small := _badge(other, 26.0 if narrow else 28.0)
			small.tooltip_text = Ranks.display_name(other)
			icons.add_child(small)
		side.add_child(icons)
		(words if narrow else line).add_child(side)
	return row


## "Beats 10 ranks: Lieutenant General down to Private. Against its equal, both leave.", or the
## note for the special cases.
func _summary(rank: String) -> String:
	if NOTES.has(rank):
		return NOTES[rank]
	var beats := _who(rank, "attacker").filter(func(r: String) -> bool: return r != "FLG")
	var lowest := ""
	for r: String in beats:
		if r != "SPY":
			lowest = r  # INFO is strongest first, so the last one is the weakest.
	var text := Lang.t("Beats 1 rank") if beats.size() == 1 else Lang.t("Beats %d ranks") % beats.size()
	if beats.size() > 0 and lowest != "":
		var top := ""
		for r: String in beats:
			if r != "SPY":
				top = r
				break
		text += Lang.t(": %s down to %s") % [Ranks.display_name(top), Ranks.display_name(lowest)] if top != lowest else Lang.t(": the %s") % Ranks.display_name(top)
	if "SPY" in beats:
		text += Lang.t(", and the Spy")
	return text + Lang.t(". Against its equal, both leave.")


## Every rank (strongest first) that `rank`, attacking, meets with `outcome`.
func _who(rank: String, outcome: String) -> Array[String]:
	var found: Array[String] = []
	for other: String in Ranks.INFO:
		if Ranks.resolve_clash(rank, other) == outcome:
			found.append(other)
	return found


func _badge(rank: String, side: float) -> TextureRect:
	var picture := TextureRect.new()
	picture.texture = PieceIcons.icon_texture(rank)
	picture.custom_minimum_size = Vector2(side, side)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_PASS
	return picture


## The chart card: a legend, the verdict for the picked square, and the grid (scrolling sideways
## on narrow phones).
func _chart() -> Control:
	var card := AppTheme.card("Row")
	var box := AppTheme.vbox(10)
	card.add_child(box)
	box.add_child(ProfileUi.wrap("Down the side: the attacker. Across the top: the piece it attacks. Tap a square.", 15, AppTheme.MUTED))
	var legend := HFlowContainer.new()
	legend.add_theme_constant_override("h_separation", 14)
	for entry: Array in [[RankMatrix.WIN, "Attacker wins"], [RankMatrix.LOSE, "Attacker loses"], [RankMatrix.BOTH, "Both leave"]]:
		var item := AppTheme.hbox(6)
		var swatch := Panel.new()
		swatch.custom_minimum_size = Vector2(16, 16)
		swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		swatch.add_theme_stylebox_override("panel", ProfileUi.box(entry[0], 4, 2))
		swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item.add_child(swatch)
		item.add_child(AppTheme.label(entry[1], "", 15))
		legend.add_child(item)
	box.add_child(legend)
	var verdict := AppTheme.card("Row")
	verdict.add_theme_stylebox_override("panel", ProfileUi.highlight_style())
	var verdict_line := AppTheme.hbox(10)
	verdict.add_child(verdict_line)
	_verdict_icons = AppTheme.hbox(4)
	_verdict_icons.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	verdict_line.add_child(_verdict_icons)
	_verdict = AppTheme.label("", "", 18)
	_verdict.add_theme_font_override("font", AppTheme.heading_font())
	_verdict.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_verdict.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_verdict.custom_minimum_size.x = 120
	verdict_line.add_child(_verdict)
	box.add_child(verdict)
	# The grid's room: the page's card (fit_page) less its padding, the scroll bar, the body's
	# margins (page()) and this card's own padding. (The frame less a guess cut the grid's side off
	# on an upright tablet: the page's scroll box doesn't widen or scroll sideways.)
	var page_card := _page["card"] as Control
	var width := page_card.custom_minimum_size.x - page_card.get_theme_stylebox("panel").get_minimum_size().x - 16.0 - 12.0 - 30.0
	var cell := clampf(floorf(width / 16.0), 24.0, 40.0)
	_matrix = RankMatrix.new(cell)
	_matrix.picked.connect(_on_picked)
	if cell * 16.0 > width:
		var scroll := ScrollContainer.new()
		scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.custom_minimum_size.y = cell * 16.0 + 14.0
		scroll.add_child(_matrix)
		box.add_child(scroll)
	else:
		var center := CenterContainer.new()
		center.add_child(_matrix)
		box.add_child(center)
	_matrix.choose.call_deferred("SPY", "G5")  # An example to start with: the famous upset.
	return card


func _on_picked(attacker: String, defender: String) -> void:
	ProfileUi.clear(_verdict_icons)
	_verdict_icons.add_child(_badge(attacker, 36.0))
	_verdict_icons.add_child(AppTheme.label("vs", "MutedLabel", 15))
	_verdict_icons.add_child(_badge(defender, 36.0))
	var a := Ranks.display_name(attacker)
	var d := Ranks.display_name(defender)
	match Ranks.resolve_clash(attacker, defender):
		"attacker":
			_verdict.text = (Lang.t("%s captures the Flag. Game over!") % a) if defender == "FLG" else Lang.t("%s attacks %s: %s wins.") % [a, d, a]
		"defender":
			_verdict.text = Lang.t("%s attacks %s: %s wins.") % [a, d, d]
		_:
			_verdict.text = Lang.t("%s attacks %s: both leave the board.") % [a, d]
