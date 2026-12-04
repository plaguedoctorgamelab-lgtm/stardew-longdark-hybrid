class_name Art
extends RefCounted
## Loads pictures by name. Uses art/final/<name>.png if it exists, otherwise
## the stand-in art/placeholder/<name>.png, so finished art drops in with no
## change to code or data.

const FINAL_DIR := "res://art/final/"
const PLACEHOLDER_DIR := "res://art/placeholder/"

static var _cache: Dictionary = {}
## Ranger bake-off (4 Dec 2026), debug only: picture name -> [file, rows to
## lift]. Empty unless the F1 panel's "Ranger art" switch picks B or C.
## Remove with the switch once a winner is picked.
static var overrides: Dictionary = {}


static func path_for(art_name: String) -> String:
	var final_path := FINAL_DIR + art_name + ".png"
	if ResourceLoader.exists(final_path):
		return final_path
	return PLACEHOLDER_DIR + art_name + ".png"


## True when a finished or stand-in picture of this name exists.
static func has_picture(art_name: String) -> bool:
	return ResourceLoader.exists(path_for(art_name))


static func texture(art_name: String) -> Texture2D:
	if _cache.has(art_name):
		return _cache[art_name]
	if overrides.has(art_name):
		var o: Array = overrides[art_name]
		var src: Texture2D = load(str(o[0]))
		if src != null:
			# Lifted so the feet stand where today's ranger's do.
			var im := src.get_image()
			im.convert(Image.FORMAT_RGBA8)
			var lifted := Image.create(im.get_width(), im.get_height(), false, Image.FORMAT_RGBA8)
			var lift := int(o[1])
			for row in range(4):
				lifted.blit_rect(im, Rect2i(0, row * 32 + lift, im.get_width(), 32 - lift), Vector2i(0, row * 32))
			var t := ImageTexture.create_from_image(lifted)
			_cache[art_name] = t
			return t
	var p := path_for(art_name)
	var tex: Texture2D = null
	if ResourceLoader.exists(p):
		tex = load(p)
	if tex == null:
		push_warning("Art: missing picture %s" % art_name)
		var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
		img.fill(Color.MAGENTA)
		tex = ImageTexture.create_from_image(img)
	_cache[art_name] = tex
	return tex


static func image(art_name: String) -> Image:
	return texture(art_name).get_image()


static func clear_cache() -> void:
	_cache.clear()
