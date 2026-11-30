class_name TauntTile
extends RefCounted
## A taunt to pick, as a button: its picture (the shop's little clip, ThumbView: it loads from the
## website and shows the taunt's colours until then), its name and, but on phones, what it does
## (wrapped: the tile grows to show all of it). Taunt pickers (the match's Taunt menu) lay these out in a grid.
##
##     grid.add_child(TauntTile.make("cream_pie", _throw.bind("cream_pie")))

const PICTURE := 44.0  ## The picture's height (it's twice as wide).


static func make(slug: String, action: Callable, picture := PICTURE) -> Button:
	var item := CosmeticCatalog.info("taunt", slug)
	var title := str(item.get("name", slug.capitalize()))
	var desc := str(item.get("desc", ""))
	var b := AppTheme.button("", "Ghost", action, picture + 18.0)
	b.tooltip_text = "%s: %s" % [title, desc] if desc != "" else title
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := AppTheme.hbox(10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	var view := ThumbView.new("taunt", slug, picture, item.get("swatch", []))
	view.custom_minimum_size.x = picture * 2.0  # The pictures are 2:1.
	view.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(view)
	var words := AppTheme.vbox(0)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var name_label := AppTheme.label(title, "", 16)
	name_label.add_theme_font_override("font", AppTheme.heading_font())
	AppTheme.fit_label(name_label, 15)  # Long names step down before they end in "...".
	words.add_child(name_label)
	if desc != "" and not UiScale.is_phone():  # Phones: no room for a readable line (the name says it).
		var line := AppTheme.label(desc, "MutedLabel", 13)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # ProfileUi.on_face grows the tile to fit.
		words.add_child(line)
	row.add_child(words)
	b.custom_minimum_size.x = picture * 2.0 + 120.0  # Room for a few words beside the picture.
	# Over the button's face (inside its border, above its lip), once the button has its theme.
	b.ready.connect(func() -> void: ProfileUi.on_face(b, row, 8.0, 10.0, 0.0))
	return b
