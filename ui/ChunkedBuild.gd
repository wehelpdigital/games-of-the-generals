class_name ChunkedBuild
extends RefCounted
## Fills a long list without blocking the game: the first rows now, so the page has something to show,
## and the rest a little each frame. A list that gets cleared or freed stops by itself, and one on a
## hidden page waits until it's back. Headless runs build it all at once, so tests see the whole list.

const BUDGET_USEC := 5000  ## A frame's share: one item at least, then until this is spent.

static var all_at_once := DisplayServer.get_name() == "headless"


## `make` turns an item into its control. Returns to the caller after the first `first` items, which
## may be before `parent` joins the tree.
static func fill(parent: Control, items: Array, make: Callable, first: int) -> void:
	var total := items.size()
	var next := total if all_at_once else mini(first, total)
	for i in next:
		parent.add_child(make.call(items[i]))
	while next < total:
		await (Engine.get_main_loop() as SceneTree).process_frame
		if not is_instance_valid(parent) or parent.is_queued_for_deletion():
			return
		if not parent.is_visible_in_tree():
			continue
		var start := Time.get_ticks_usec()
		while next < total:
			parent.add_child(make.call(items[next]))
			next += 1
			if Time.get_ticks_usec() - start >= BUDGET_USEC:
				break
