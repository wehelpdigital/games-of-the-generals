extends SmokeTestBase
## Credits show as the coin: the coin picture, coin text (rich text with the coin where it says
## EconomyUi.COIN), the wallet pill, coin words on a button, toasts and confirm dialogs.
##   godot --headless --path . res://tests/CoinTest.tscn


func _ready() -> void:
	await boot()
	var ui: UIRoot = main.get_node("UI")
	_picture()
	_text()
	await _pill_and_button()
	await _toast_and_confirm(ui)
	finish()


func _picture() -> void:
	var picture := CoinIcon.texture(48)
	check(picture.get_width() == 48 and picture.get_height() == 48, "the coin picture is 48 px")
	check(CoinIcon.texture(48) == picture, "the picture is made once per size")
	var image := picture.get_image()
	check(image.get_pixel(0, 0).a < 0.1, "its corners are clear")
	var face := image.get_pixel(24, 10)
	check(face.a > 0.9 and face.r > 0.8 and face.b < 0.5, "its face is gold (%s)" % face)


func _text() -> void:
	var rich := EconomyUi.coin_text("Send it for %s 300?" % EconomyUi.COIN, 18)
	check(not rich.get_parsed_text().contains(EconomyUi.COIN), "coin text never shows the placeholder")
	check(rich.get_parsed_text().contains("300?"), "coin text keeps the words")
	check(rich.get_theme_color("default_color") == AppTheme.INK, "coin text is ink by default")
	var label := AppTheme.label("", "TitleLabel", 34)
	label.add_theme_color_override("font_color", AppTheme.GOLD)
	var like := EconomyUi.coin_text_like(label, "%s +50!" % EconomyUi.COIN)
	check(like.get_theme_color("default_color") == AppTheme.GOLD, "coin text takes the label's colour")
	check(like.get_theme_font_size("normal_font_size") == label.get_theme_font_size("font_size"), "and its size")
	label.free()
	rich.free()
	like.free()


func _pill_and_button() -> void:
	var holder := VBoxContainer.new()
	add_child(holder)
	var pill := EconomyUi.coin_pill(1200)
	holder.add_child(pill)
	EconomyUi.set_coin_pill(pill, 34500)
	var number := pill.get_child(0).get_child(1) as Label
	check(number.text == "34,500", "the wallet pill shows the new amount (%s)" % number.text)
	check(pill.get_child(0).get_child(0) is CoinIcon, "the wallet pill leads with the coin")
	var button := AppTheme.button("", "Primary", Callable(), 48)
	EconomyUi.coin_button_text(button, "Buy  ·  %s 900" % EconomyUi.COIN)  # Before it's shown.
	check(button.text == "Buy  ·   900", "before it shows, the button has the words")
	holder.add_child(button)
	await frames(2)
	var face := button.get_node_or_null("CoinText") as RichTextLabel
	check(face != null and button.text == "", "once shown, the coin words sit on its face")
	check(face != null and face.get_parsed_text().contains("900"), "with the price")
	check(button.get_combined_minimum_size().x > 100.0, "the button is wide enough for them (%d)" % button.get_combined_minimum_size().x)
	EconomyUi.coin_button_text(button, "Keep it")
	await frames(1)
	check(button.get_node_or_null("CoinText") == null and button.text == "Keep it", "plain words go back to the button")
	var credits := AppTheme.button("0", "Primary", Callable(), 44)
	EconomyUi.coin_button(credits, 22)
	check(credits.icon != null and credits.get_theme_constant("icon_max_width") == 22, "the credits button wears the coin")
	holder.queue_free()


func _toast_and_confirm(ui: UIRoot) -> void:
	ui.toast("%s +120  -  Win a match" % EconomyUi.COIN, AppTheme.MINT)
	await frames(2)
	check(not ui.find_children("*", "RichTextLabel", true, false).filter(
		func(n: Node) -> bool: return (n as RichTextLabel).get_parsed_text().contains("+120")).is_empty(), "a toast shows the coin")
	ui.confirm("Send this shoutout for %s 300?" % EconomyUi.COIN, "Send it!", func() -> void: pass, false)
	await frames(2)
	check(not ui.find_children("*", "RichTextLabel", true, false).filter(
		func(n: Node) -> bool: return (n as RichTextLabel).get_parsed_text().contains("300?")).is_empty(), "a confirm dialog shows the coin")
	ui.close_dialog()
