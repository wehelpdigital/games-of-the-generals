class_name PowerupReels
extends PanelContainer
## The random hand's reveal, like a slot machine: five reels spin powerup card faces and stop one
## after another, each with a bounce and a clack, on the cards dealt for the match. A tap while
## they spin lands them all at once; then a tap (or Let's go!) closes it. Practice games with
## random powerups show it as the match starts (GameHUD), so the hand is revealed as it appears.
## Landscape phones: the five side by side, sized to the screen's height; portrait: three and two.
##
##     PowerupReels.open(ui, ["freeze", "spy_card", "insight", "fortify", "smoke_screen"])

signal finished

const SPIN := 0.95  ## Seconds the first reel spins; each next one STAGGER longer.
const STAGGER := 0.32
const FACES := 7  ## Cards on each reel (the dealt one last), plus one under it for the bounce.
const OVERSHOOT := 0.16  ## How far past its card a reel runs before settling back (of a card).

var ui: UIRoot
var hand: Array[String] = []

var _strips: Array[Control] = []  # Each reel's column of cards, moved up through its window.
var _finals: Array[PowerupCard] = []
var _step := 0.0  # A card's height plus the gap between cards on a strip.
var _tweens: Array[Tween] = []
var _landed := 0
var _done := false
var _button: Button
var _note: Label


static func open(root: UIRoot, ids: Array) -> PowerupReels:
	var reels := PowerupReels.new()
	reels.ui = root
	for id: Variant in ids:
		reels.hand.append(str(id))
	ProfileUi.overlay(root, reels, 760.0)
	return reels


func _init() -> void:
	theme_type_variation = "CardPanel"


func _ready() -> void:
	var view := get_viewport().get_visible_rect().size
	var short := AppTheme.short_screen(self)
	AppTheme.set_card_padding(self, true)
	var box := AppTheme.vbox(8 if short else 12)
	add_child(box)
	var title := AppTheme.label("Your powerups!", "HeadingLabel", 24 if short else 30)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	_note = AppTheme.label("Dealt at random for this battle...", "MutedLabel", 15)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_note)

	# Five across when they can be a readable size, else three and two.
	var room := minf(760.0, view.x - AppTheme.DIALOG_MARGIN * 2.0) - 28.0
	var columns := 5 if (room - 4 * 10.0) / 5.0 >= 76.0 else 3
	var gap := 10.0 if columns == 5 else 8.0
	var rows := 1 if columns == 5 else 2
	var tall := view.y - AppTheme.DIALOG_MARGIN * 2.0 - 28.0 - (34.0 + 22.0 + 46.0 + 8.0 * 3.0) - gap * (rows - 1)
	var width := floorf(minf(minf((room - gap * (columns - 1)) / columns, 128.0), tall / rows / PowerupCard.ASPECT))
	var face := Vector2(width, roundf(width * PowerupCard.ASPECT))
	_step = face.y + 8.0
	var rows_box := AppTheme.vbox(int(gap))
	box.add_child(rows_box)
	var pool := PowerupLibrary.ids()
	var row: HBoxContainer = null
	for i in hand.size():
		if i % columns == 0:  # Each row centred (portrait: three, then two under them).
			row = AppTheme.hbox(int(gap))
			row.alignment = BoxContainer.ALIGNMENT_CENTER
			rows_box.add_child(row)
		row.add_child(_reel(hand[i], pool, face))

	_button = AppTheme.button("Skip", "Ghost", _on_button, 42 if short else 48)
	_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_button.custom_minimum_size.x = 180.0
	box.add_child(_button)
	_spin.call_deferred()


## A reel: a window one card tall, with a strip of random faces ending on the dealt card.
func _reel(id: String, pool: Array, face: Vector2) -> Control:
	var window := Control.new()
	window.custom_minimum_size = face
	window.clip_contents = true
	window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var strip := Control.new()
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	window.add_child(strip)
	for f in FACES + 1:
		var face_id := id if f == FACES - 1 else str(pool.pick_random())
		var card := PowerupCard.new(face_id, face.x)
		card.interactive = false
		card.hover_lift = false
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.position = Vector2(0.0, f * _step)
		strip.add_child(card)
		if f == FACES - 1:
			_finals.append(card)
	_strips.append(strip)
	return window


func _spin() -> void:
	Audio.play("card_draw")
	var end := -(FACES - 1) * _step
	for i in _strips.size():
		var strip := _strips[i]
		var t := strip.create_tween()
		t.tween_property(strip, "position:y", end - _step * OVERSHOOT, SPIN + STAGGER * i) \
			.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		t.tween_property(strip, "position:y", end, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_callback(_land.bind(i))
		_tweens.append(t)


## Reel `i` stopped on its card: a clack (a little higher each time) and the card jumps.
func _land(i: int) -> void:
	if _done:
		return
	_landed += 1
	Audio.play("card_reveal", 0.0, 0.94 + 0.05 * i)
	_finals[i].slam()
	if _landed == _strips.size():
		_finish()


## Lands every reel at once (a tap while they spin).
func _land_all() -> void:
	for t: Tween in _tweens:
		if t.is_valid():
			t.kill()
	var end := -(FACES - 1) * _step
	for strip: Control in _strips:
		strip.position.y = end
	Audio.play("card_reveal")
	for card: PowerupCard in _finals:
		card.slam()
	_finish()


func _finish() -> void:
	_done = true
	Audio.play("coins", -6.0)
	_note.text = "Tap a card in your hand on your turn to play it."
	_button.text = "Let's go!"
	_button.theme_type_variation = "PrimaryButton"


func _on_button() -> void:
	if _done:
		_close()
	else:
		_land_all()


## A tap anywhere on the card: lands the reels, then closes.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		_on_button()


func _close() -> void:
	if is_queued_for_deletion():
		return
	finished.emit()
	ui.close_dialog()
