class_name LevelPill
extends RefCounted
## A player's level at a glance, for rooms, the lobby and player lists: their insignia and level
## name ("Brigadier General") on a pill in the level's colour band.
##
##     line.add_child(LevelPill.make(host["rank_tier"]))


static func make(tier: Variant, short := false, font_size := 14) -> PanelContainer:
	var t := PlayerRanks.clamp_tier(tier)
	var band := PlayerRanks.color_of(t)
	var pill := PanelContainer.new()
	var style := ProfileUi.box(band.lerp(AppTheme.PAPER, 0.55), 999, 2, band.darkened(0.3))
	style.content_margin_left = 4
	style.content_margin_right = 10
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	pill.add_theme_stylebox_override("panel", style)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.tooltip_text = PlayerRanks.name_of(t)
	var row := AppTheme.hbox(5)
	pill.add_child(row)
	var badge := RankInsignia.new(t, font_size + 8)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(badge)
	var label := AppTheme.label(PlayerRanks.short_of(t) if short else PlayerRanks.name_of(t), "", font_size, AppTheme.readable_text(band.darkened(0.45), band.lerp(AppTheme.PAPER, 0.55)))
	label.add_theme_font_override("font", AppTheme.heading_font())
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	return pill
