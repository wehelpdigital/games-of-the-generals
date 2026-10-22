class_name AiIntroCard
extends RefCounted
## The practice AI's entrance before the match: a card that names the AI and the themed set it wears
## (with the set's picture and a few of its highlights), up while the look warms up in browsers
## (Game3D.prewarm_look), so the match starts fully dressed without freezing. Then the match starts.
##
##     AiIntroCard.start(ui, SalpakanAI.Difficulty.HARD, PowerupLibrary.MODE_SELECT)

const MIN_SHOW := 1.6  ## Seconds the card stays up even when nothing needs warming.
const HIGHLIGHTS := ["shape", "kill", "finale"]  ## The look's items named on the card.
const SHORT := 520.0  ## Screens shorter than this (landscape phones) put the picture beside the words.


static func start(ui: UIRoot, level: int, mode: String) -> void:
	var look := GameSession.prepare_practice(level as SalpakanAI.Difficulty)
	var bar := XpBar.new(16, AppTheme.PINK)
	var short := ui.get_viewport().get_visible_rect().size.y < SHORT
	var card := _card(level, look, bar, short)
	var holder := AppTheme.centered(card, 640 if short else 480)
	holder.set_meta("live_board", true)  # The look warms up by being drawn behind the card.
	ui.show_overlay(holder)
	AppTheme.pop_in(card)
	var started := Time.get_ticks_msec()
	bar.set_progress(0.0, 1.0, "Getting ready...", false)
	await ui.game.prewarm_look(look, Ranks.BLACK, func(done: int, total: int) -> void:
		if is_instance_valid(bar):
			bar.set_progress(done, total, "Getting ready...", false))
	if is_instance_valid(bar):
		bar.set_progress(1.0, 1.0, "Ready!")
	var left := MIN_SHOW - (Time.get_ticks_msec() - started) / 1000.0
	if left > 0.0:
		await ui.get_tree().create_timer(left).timeout
	if not is_instance_valid(card):
		return  # Closed some other way (the player left).
	ui.close_dialog()
	GameSession.start_practice(level as SalpakanAI.Difficulty, mode)


## Tall screens: everything in one column. Short ones: the set's picture on the left, the words,
## highlights and progress on the right, so the card fits a landscape phone.
static func _card(level: int, look: Dictionary, bar: XpBar, short := false) -> PanelContainer:
	var card := AppTheme.card()
	var box := AppTheme.vbox(8 if short else 12)
	var set_slug := str(look.get("look_set", ""))
	var picture: Control = null
	if set_slug != "" and ShopThumbs.exists("featured", set_slug):
		picture = ThumbView.new("featured", set_slug, 120.0 if short else 150.0, [Collections.color_of(FeaturedBoards.theme_of(set_slug))])
	if short and picture:
		var row := AppTheme.hbox(14)
		picture.custom_minimum_size.x = 240.0
		picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(picture)
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(box)
		card.add_child(row)
	else:
		card.add_child(box)
	var eyebrow := ProfileUi.eyebrow("YOUR OPPONENT")
	eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(eyebrow)
	var title := AppTheme.label("AI (%s)" % SalpakanAI.label(level as SalpakanAI.Difficulty), "HeadingLabel", 24 if short else 30)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	if picture and not short:
		box.add_child(picture)
	var wears := ProfileUi.wrap("Wearing %s" % AiLooks.set_name_of(look), 16 if short else 19)
	wears.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(wears)
	var chips := HFlowContainer.new()
	chips.alignment = FlowContainer.ALIGNMENT_CENTER
	chips.add_theme_constant_override("h_separation", 6)
	chips.add_theme_constant_override("v_separation", 6)
	for category: String in HIGHLIGHTS:
		var item := CosmeticCatalog.info(category, str(look.get(category, "")))
		if not item.is_empty():
			chips.add_child(AppTheme.pill(str(item.get("name", "")), AppTheme.PURPLE.darkened(0.15), Color.WHITE, 14))
	box.add_child(chips)
	box.add_child(bar)
	return card
