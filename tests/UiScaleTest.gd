extends SmokeTestBase
## How big the interface is on each kind of screen (UiScale). The canvas UiScale works from is the
## project's own (a guessed 1280x720 made every phone and tablet UI 11% too big). A landscape phone's
## UI is 600 px tall whatever the phone, within limits, so small phones stay readable and big ones
## don't grow; held upright, and on tablets and desktops, the sizes are as before. On a phone a
## powerup card too small to read its rules shows its name and a taller picture instead.
##   godot --headless --path . --audio-driver Dummy res://tests/UiScaleTest.tscn

func _ready() -> void:
	await boot()
	var project := Vector2(ProjectSettings.get_setting("display/window/size/viewport_width", 1152),
		ProjectSettings.get_setting("display/window/size/viewport_height", 648))
	check(UiScale.BASE == project, "UiScale works from the project's canvas (%s)" % project)

	for case: Array in [[Vector2(844, 390), 0.65], [Vector2(915, 412), 412.0 / 600.0], [Vector2(780, 360), 0.6],
			[Vector2(667, 375), 0.625]]:
		var css: Vector2 = case[0]
		var per_ui := UiScale.phone_css_per_ui(css)
		check(is_equal_approx(per_ui, case[1]) and is_equal_approx(css.y / per_ui, 600.0),
			"a %dx%d phone: %.3f CSS px per UI px, so a 600 px tall UI" % [css.x, css.y, per_ui])
	check(is_equal_approx(UiScale.phone_css_per_ui(Vector2(640, 320)), UiScale.PHONE_LANDSCAPE_MIN_CSS_PER_UI),
		"a very short phone keeps text readable (%.2f, a %.0f px tall UI)" % [UiScale.PHONE_LANDSCAPE_MIN_CSS_PER_UI, 320.0 / UiScale.PHONE_LANDSCAPE_MIN_CSS_PER_UI])
	check(is_equal_approx(UiScale.phone_css_per_ui(Vector2(1000, 500)), UiScale.PHONE_LANDSCAPE_MAX_CSS_PER_UI),
		"a big phone's UI doesn't grow past %.2f" % UiScale.PHONE_LANDSCAPE_MAX_CSS_PER_UI)
	check(is_equal_approx(UiScale.phone_css_per_ui(Vector2(390, 844)), UiScale.PHONE_CSS_PER_UI), "held upright, as before")
	var label_css := 16.0 * UiScale.phone_css_per_ui(Vector2(844, 390))
	var button_css := 56.0 * UiScale.phone_css_per_ui(Vector2(844, 390))
	check(label_css >= 9.0 and button_css >= 28.0, "a 16 px label is %.1f px and a 56 px button %.1f px on a phone" % [label_css, button_css])

	# Powerup cards on a phone: too small to read, they go brief; big enough, they show their rules.
	var was_kind := UiScale.kind
	var was_css := UiScale.css_per_ui
	UiScale.kind = "phone"
	UiScale.css_per_ui = 0.65
	var small := PowerupCard.new("spy_card", 150.0)
	var big := PowerupCard.new("spy_card", 280.0)
	var tiny := PowerupCard.new("spy_card", 100.0)
	check(small.brief and not small.compact, "a 150 px card on a phone is brief (rules would be %.1f px)" % (PowerupCard.rules_size(150.0) * 0.65))
	check(not big.brief, "a 280 px card shows its rules (%.1f px)" % (PowerupCard.rules_size(280.0) * 0.65))
	check(tiny.compact and not tiny.brief, "a small card stays compact, as before")
	add_child(small)
	await frames(1)
	var words := small.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return l.visible and l.text != "")
	check(words.size() == 1 and (words[0] as Label).text == PowerupLibrary.display_name("spy_card"), "a brief card shows its name and nothing it can't fit")
	UiScale.kind = "desktop"
	var desk := PowerupCard.new("spy_card", 150.0)
	check(not desk.brief, "on a desktop the same card shows its rules")
	UiScale.kind = was_kind
	UiScale.css_per_ui = was_css
	for card: PowerupCard in [small, big, tiny, desk]:
		card.queue_free()
	finish()
