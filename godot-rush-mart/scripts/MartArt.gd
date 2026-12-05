extends RefCounted

static var textures := {}
static var thumbnails := {}

static func texture(path: String) -> Texture2D:
	if not textures.has(path):
		if ResourceLoader.exists(path):
			textures[path] = load(path)
		else:
			# Also support running the local source checkout before an editor import.
			var png := Image.new()
			var err := png.load(path)
			if err != OK:
				push_error("Could not load art: " + path)
				return null
			textures[path] = ImageTexture.create_from_image(png)
	return textures[path]

static func thumbnail(path: String) -> Texture2D:
	if not thumbnails.has(path):
		var atlas := AtlasTexture.new()
		atlas.atlas = texture(path)
		atlas.region = atlas.atlas.get_image().get_used_rect()
		thumbnails[path] = atlas
	return thumbnails[path]
