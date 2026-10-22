class_name BoardTiles
extends RefCounted
## Edge tiles for the board glows: small SVG pictures repeated along the glow ribbon (a picket, a
## pennant on its string, a light bulb...), drawn here and rasterised by FxSprites.

const TILES := {}


static func has(name: String) -> bool:
	return TILES.has(name)


## [view-box size, SVG body] of a tile.
static func svg(name: String) -> Array:
	return [Vector2(64, 64), ""]
