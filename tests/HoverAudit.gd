extends SmokeTestBase
## Hover audit: on the menu screens (and every shop tab), each button that grows on hover must stay
## inside whatever clips it (scroll boxes, clipped panels, the window), so no hovered button is cut
## off. Hovers every fully visible button, samples the grow animation and reports overflows.
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/HoverAudit.tscn
## Phone: add --resolution 390x844. Headless works too (layout only).

const SCREENS := ["title", "dashboard", "shop", "my_board", "powerups", "settings", "leaderboard", "ranks", "profile",
	"credits", "friends", "achievements", "guilds", "rooms", "ranked", "how_to_play", "lobby", "ai_setup"]
const SHOP_TABS := ["featured", "themes", "seasonal", "shape", "kill", "ambience", "topper", "clip"]

var _overflows := 0
var _hovered := 0


func _ready() -> void:
	ApiManager.base_url = "http://127.0.0.1:9"  # Offline: every request fails fast.
	await boot()
	ApiManager.token = "offline-test"
	ApiManager.user = {"id": 7, "username": "tester", "credits": 1200}
	var ui: UIRoot = main.get_node("UI")
	for screen_name: String in SCREENS:
		if not ui.has_screen(screen_name):
			continue
		ui.show_screen(screen_name)
		await _settle()
		await _audit(ui.screen(screen_name), screen_name)
		if screen_name == "shop":
			var shop := ui.screen("shop")
			for tab: String in SHOP_TABS:
				shop.call("_switch", tab)
				await _settle()
				await _audit(shop, "shop/" + tab)
	check(_hovered > 50, "hovered %d buttons" % _hovered)
	check(_overflows == 0, "no hovered button grows past its clip edge (%d did)" % _overflows)
	finish()


func _settle() -> void:
	await get_tree().create_timer(0.9).timeout


func _audit(root: Control, where: String) -> void:
	var buttons: Array[Button] = []
	var inside_before := {}
	for node: Node in root.find_children("*", "Button", true, false):
		var b := node as Button
		if b.is_visible_in_tree() and b.mouse_filter != Control.MOUSE_FILTER_IGNORE and _overflow(b) <= 0.5:
			buttons.append(b)
	for b: Button in buttons:
		b.mouse_entered.emit()
	_hovered += buttons.size()
	var worst := {}
	var grew := {}
	for i in 24:  # About 0.4 s: the whole grow, overshoot included.
		await get_tree().process_frame
		for b: Button in buttons:
			if is_instance_valid(b):
				worst[b] = maxf(float(worst.get(b, 0.0)), _overflow(b))
				grew[b] = maxf(float(grew.get(b, 1.0)), b.scale.x)
	var flat: Array[String] = []
	for b: Button in buttons:
		if is_instance_valid(b) and float(grew.get(b, 1.0)) < 1.005:
			flat.append(b.text if b.text != "" else b.tooltip_text if b.tooltip_text != "" else str(b.get_path()).get_file())
	if not flat.is_empty():
		print("  flat  %s: %d of %d have no room to grow: %s" % [where, flat.size(), buttons.size(), ", ".join(flat.slice(0, 8))])
	for b: Button in buttons:
		if is_instance_valid(b):
			b.mouse_exited.emit()
			if float(worst.get(b, 0.0)) > 0.75:
				_overflows += 1
				print("  cut   %s: \"%s\" by %.1f px (scale %.3f)" % [where, b.text, worst[b], b.scale.x])
	await get_tree().create_timer(0.25).timeout


## How far (px) the control's drawn rect pokes past the window or a clipping ancestor.
func _overflow(control: Control) -> float:
	var rect := control.get_global_rect()
	var limits: Array[Rect2] = [control.get_viewport_rect()]
	var node := control.get_parent()
	while node is CanvasItem:
		var clipper := node as Control
		if clipper != null and (clipper.clip_contents or clipper.clip_children != CanvasItem.CLIP_CHILDREN_DISABLED):
			limits.append(clipper.get_global_rect())
		node = node.get_parent()
	var out := 0.0
	for r: Rect2 in limits:
		out = maxf(out, maxf(maxf(r.position.x - rect.position.x, rect.end.x - r.end.x),
			maxf(r.position.y - rect.position.y, rect.end.y - r.end.y)))
	return out
