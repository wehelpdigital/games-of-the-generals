extends SmokeTestBase
## Sharing the game, offline (Profile.mock answers): the dashboard's header has a Share button that
## opens the share dialog, which shows what the link looks like (the share card); the Invite friends
## card has a button per app, and sharing from it earns the daily XP (a toast says so); the app links
## carry the game's link; and the web page tells Facebook, Messenger, WhatsApp and X to show the
## share card (web/shell.html: Open Graph and X card tags).
##   godot --headless --path . --audio-driver Dummy res://tests/ShareTest.tscn

var shares: Array = []
var _auth_backup: Variant = null


func _ready() -> void:
	if FileAccess.file_exists(ApiManager.AUTH_FILE):
		_auth_backup = FileAccess.get_file_as_string(ApiManager.AUTH_FILE)
	ApiManager.base_url = "http://127.0.0.1:9"  # Never the real server, even if the mock misses.
	await boot()
	var ui: UIRoot = main.get_node("UI")
	ApiManager.token = "fake-token"
	ApiManager.user = {"id": 7, "username": "KapitanTikbalang", "credits": 4850}
	Profile.mock = _mock
	ui.show_screen("dashboard")
	await frames(5)

	_links()
	_page_tags()
	await _header_button(ui)
	await _invite_card(ui)

	Profile.mock = Callable()
	ApiManager.token = ""
	ApiManager.user = {}
	if _auth_backup is String:
		FileAccess.open(ApiManager.AUTH_FILE, FileAccess.WRITE).store_string(_auth_backup)
	finish()


func _mock(method: int, path: String, body: Variant) -> Dictionary:
	if path == "/api/tasks/share" and method == HTTPClient.METHOD_POST:
		shares.append((body as Dictionary).get("platform"))
		return {"ok": true, "status": 200, "data": {"xp_awarded": 25 if shares.size() == 1 else 0,
			"credits_awarded": 25 if shares.size() == 1 else 0}, "error": ""}
	return {"ok": false, "status": 404, "data": {}, "error": "Not found (mock)."}


func _links() -> void:
	var link := Share.URL.uri_encode()
	check(Share.url_for("facebook", "hi").contains("u=" + link), "Facebook gets the game's link")
	check(Share.url_for("x", "hi there").contains("url=" + link) and Share.url_for("x", "hi there").contains("text=hi%20there"), "X gets the line and the link")
	check(Share.url_for("whatsapp", "hi").contains(("hi " + Share.URL).uri_encode()), "WhatsApp gets the line with the link")
	check(Share.CARD != null and Share.CARD.get_width() == 600 and Share.CARD.get_height() == 315, "the game has the share card (1200x630, at half size)")


func _page_tags() -> void:
	var page := FileAccess.get_file_as_string("res://web/shell.html")
	var card := Share.URL + "brand/social-card-2.jpg"
	check(page.contains('<meta property="og:image" content="%s">' % card), "the page's og:image is the share card, on the site the links point to")
	check(page.contains('<meta property="og:url" content="%s">' % Share.URL), "and og:url is that link")
	check(page.contains('og:image:width" content="1200"') and page.contains('og:image:height" content="630"'), "with its size, so feeds show it at once")
	check(page.contains('<meta name="twitter:card" content="summary_large_image">') and page.contains('<meta name="twitter:image" content="%s">' % card), "X shows it as a large card")
	check(page.contains('property="og:title"') and page.contains('property="og:description"') and page.contains('name="description"'), "a title and a line under it")
	# The export adds its head_include to the page: it must not bring a second, older set of tags.
	var presets := FileAccess.get_file_as_string("res://export_presets.cfg")
	var include := presets.get_slice("html/head_include=", 1).get_slice("
html/", 0)
	check(not include.contains("og:") and not include.contains("twitter:"), "the web export adds no second og:image or X card tags")


func _header_button(ui: UIRoot) -> void:
	var dashboard := ui.screen("dashboard")
	var button := dashboard.get("_share_button") as Button
	check(button != null and button.is_visible_in_tree(), "the dashboard header has a Share button")
	button.pressed.emit()
	await frames(3)
	var sheet := _find(ui, "ShareSheet")
	check(sheet != null, "it opens the share dialog")
	if sheet:
		var previews := sheet.find_children("*", "TextureRect", true, false).filter(func(t: Node) -> bool: return (t as TextureRect).texture == Share.CARD)
		check(previews.size() == 1, "which shows what the link looks like")
		var words := _texts(sheet)
		check(words.contains("Facebook") and words.contains("Messenger") and words.contains("WhatsApp") and words.contains("Copy link"), "and a button per app")
	ui.close_dialog()
	await frames(2)


func _invite_card(ui: UIRoot) -> void:
	var card: Control = null
	for node: Node in ui.screen("dashboard").find_children("*", "PanelContainer", true, false):
		if (node.get_script() as Script) != null and (node.get_script() as Script).resource_path.ends_with("SharePanel.gd"):
			card = node
	check(card != null and card.is_visible_in_tree(), "the dashboard has the Invite friends card")
	if card == null:
		return
	var buttons := card.find_children("*", "Button", true, false)
	var labels: Array = buttons.map(func(b: Node) -> String: return (b as Button).text)
	check(labels.has("Facebook") and labels.has("Messenger") and labels.has("X") and labels.has("WhatsApp") and labels.has("Copy link"), "with a button per app (%s)" % ", ".join(labels))
	var copy: Button = buttons.filter(func(b: Node) -> bool: return (b as Button).text == "Copy link")[0]
	copy.pressed.emit()
	check(await wait_until(func() -> bool: return shares.size() == 1, 3.0), "Copy link counts as a share")
	await frames(3)
	check(shares == ["copy_link"] and _toast_has(ui, "Link copied") and _toast_has(ui, "+25 XP") and _toast_has(ui, "+25 for sharing!"),
		"the link is copied and the day's XP and credits are shown")


func _find(ui: UIRoot, script_class: String) -> Control:
	for node: Node in ui.find_children("*", "PanelContainer", true, false):
		if node.get_class() == script_class or (node.get_script() and (node.get_script() as Script).get_global_name() == script_class):
			if not node.is_queued_for_deletion():
				return node
	return null


func _texts(node: Node) -> String:
	var out := ""
	for child: Node in node.find_children("*", "", true, false):
		if child is Label:
			out += (child as Label).text + "\n"
		elif child is Button:
			out += (child as Button).text + "\n"
	return out


func _toast_has(ui: UIRoot, text: String) -> bool:
	var box := ui.get("_toast_box") as Node
	for label: Node in box.find_children("*", "Label", true, false):
		if (label as Label).text.contains(text):
			return true
	for node: Node in box.find_children("*", "RichTextLabel", true, false):
		var rich := node as RichTextLabel
		if rich.text.contains(text) or rich.get_parsed_text().contains(text):  # Coins are pictures in rich text.
			return true
	return false
