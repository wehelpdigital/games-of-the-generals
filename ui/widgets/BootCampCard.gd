extends PanelContainer
## Home card (DashboardRegistry "banner", placed under the tiles) inviting players who haven't
## been through Boot Camp: a Private's badge on a mint medal, "New to the game?", a dot per drill
## showing progress, and one big button that starts (or continues) training. The rank chart is a
## tap away. Gone once they graduate or tap the x.

var _ui: UIRoot
var _medal: PanelContainer
var _title: Label
var _sub: Label
var _dots: Control
var _count: Label
var _go: Button
var _close: Button


func _init() -> void:
	visible = false
	size_flags_horizontal = Control.SIZE_FILL
	var box := AppTheme.vbox(12)
	add_child(box)
	var top := AppTheme.hbox(12)
	box.add_child(top)
	_medal = PanelContainer.new()
	_medal.custom_minimum_size = Vector2(56, 56)
	_medal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_medal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var badge := TextureRect.new()
	badge.texture = PieceIcons.icon_texture("PVT")
	badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_medal.add_child(badge)
	top.add_child(_medal)
	var words := AppTheme.vbox(2)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_child(ProfileUi.eyebrow("Boot Camp", AppTheme.MINT))
	_title = AppTheme.label("", "HeadingLabel", 22)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.custom_minimum_size.x = 100
	words.add_child(_title)
	_sub = ProfileUi.wrap("", 15, AppTheme.MUTED)
	words.add_child(_sub)
	top.add_child(words)
	_close = ProfileUi.small_button("x", "Ghost", _dismiss, 36)
	_close.custom_minimum_size.x = 36
	_close.tooltip_text = "Hide this"
	_close.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.add_child(_close)
	var progress := AppTheme.hbox(10)
	_dots = Control.new()
	_dots.custom_minimum_size = Vector2(0, 16)
	_dots.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dots.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dots.draw.connect(_draw_dots)
	progress.add_child(_dots)
	_count = AppTheme.label("", "MutedLabel", 14)
	_count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	progress.add_child(_count)
	box.add_child(progress)
	var actions := AppTheme.hbox(8)
	_go = ProfileUi.play_button("Start training", "", AppTheme.MINT, _open, 56, "swords")
	_go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(_go)
	var chart := ProfileUi.small_button("Rank chart", "Ghost", _open_chart, 56)
	chart.tooltip_text = "Every rank and who beats who"
	ProfileUi.slim_sides(chart, 12)
	actions.add_child(chart)
	box.add_child(actions)


func setup(dashboard: Screen) -> void:
	_ui = dashboard.ui
	refresh()


## The home's card look (DashboardThemes), with a mint medal behind the badge.
func set_colors(theme: Dictionary) -> void:
	var style := DashboardThemes.card_style(theme)
	style.set_content_margin_all(14)
	add_theme_stylebox_override("panel", style)
	var medal := ProfileUi.box(AppTheme.MINT, 999, 3)
	medal.set_content_margin_all(10)
	_medal.add_theme_stylebox_override("panel", medal)


func refresh() -> void:
	visible = TutorialProgress.should_nudge()
	var done := TutorialProgress.done_count()
	var total := TutorialLessons.LESSONS.size()
	if done == 0:
		_title.text = "New to the game?"
		_sub.text = "Learn it in 5 minutes."
		_set_go("Start training")
	else:
		var next := TutorialProgress.next_lesson()
		_title.text = "Keep training!"
		if next == TutorialLessons.GRADUATION_ID:
			_sub.text = "Every drill done. One game against the Rookie AI to graduate."
			_set_go("Take the final exam")
		else:
			_sub.text = Lang.t("Next drill: %s.") % str(TutorialLessons.get_lesson(next).get("title", ""))
			_set_go("Continue")
	_count.text = Lang.t("%d / %d drills") % [done, total]
	_dots.queue_redraw()


## The big button's title (play_button keeps it in its first label).
func _set_go(text: String) -> void:
	var labels := _go.find_children("*", "Label", true, false)
	if not labels.is_empty():
		(labels[0] as Label).text = text


## A dot per drill: filled for done, a ring for still to do.
func _draw_dots() -> void:
	var total := TutorialLessons.LESSONS.size()
	var r := 6.0
	var step := minf(22.0, (_dots.size.x - r * 2.0) / maxf(1.0, total - 1))
	for i in total:
		var center := Vector2(r + i * step, _dots.size.y * 0.5)
		if TutorialProgress.is_done(str(TutorialLessons.LESSONS[i]["id"])):
			_dots.draw_circle(center, r, AppTheme.MINT, true, -1.0, true)
			_dots.draw_circle(center, r, AppTheme.INK, false, 2.0, true)
		else:
			_dots.draw_circle(center, r - 1.0, Color(AppTheme.INK, 0.25), false, 2.0, true)


func _open() -> void:
	if _ui:
		_ui.show_screen("boot_camp", {"back": "dashboard"})


func _open_chart() -> void:
	if _ui:
		_ui.show_screen("rank_chart", {"back": "dashboard"})


func _dismiss() -> void:
	TutorialProgress.dismiss_nudge()
	visible = false
