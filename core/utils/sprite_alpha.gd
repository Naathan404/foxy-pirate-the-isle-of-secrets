extends RefCounted
## Where a picture is see-through, for code that asks about single points of a sprite. Reading a
## picture back from the graphics card stops the game for milliseconds, so each one is read once,
## behind the loading screen where possible, and only a small copy is kept for the session.

## Scenery is drawn at about a third of its size, so a point of the copy is a pixel of the screen.
const SHRINK := 4
## Pictures with a shorter side are drawn larger and are kept whole.
const SHRINK_FROM_PIXELS := 512

static var _copies: Dictionary[Texture2D, Image] = {}


static func is_read(texture: Texture2D) -> bool:
	return _copies.has(texture)


## Reads the picture unless that was done before. An AtlasTexture has no picture of its own: ask
## about its atlas instead. Returns false if the picture cannot be read.
static func read(texture: Texture2D) -> bool:
	if _copies.has(texture):
		return true
	var image := texture.get_image()
	if image == null or image.is_empty():
		return false
	if image.is_compressed() and image.decompress() != OK:
		push_warning("SpriteAlpha: cannot decompress '%s'" % texture.resource_path)
		return false
	image.clear_mipmaps()
	var size := image.get_size()
	if mini(size.x, size.y) >= SHRINK_FROM_PIXELS:
		image.resize(size.x / SHRINK, size.y / SHRINK, Image.INTERPOLATE_NEAREST)
	image.convert(Image.FORMAT_LA8)
	_copies[texture] = image
	return true


## Opacity of the picture at `pixel`, from 0 to 1; 0 for a picture that cannot be read.
static func get_alpha(texture: Texture2D, pixel: Vector2i) -> float:
	if not read(texture):
		return 0.0
	var copy := _copies[texture]
	var point := Vector2i(Vector2(pixel) * Vector2(copy.get_size()) / texture.get_size())
	return copy.get_pixelv(point.clamp(Vector2i.ZERO, copy.get_size() - Vector2i.ONE)).a
