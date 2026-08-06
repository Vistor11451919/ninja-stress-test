class_name PixelArt
extends RefCounted
## 程序化像素美术工具 — 轻量、无外部依赖，运行时生成纹理

const TILE := 16


static func tile_texture(kind: String) -> ImageTexture:
	var img := Image.create(TILE, TILE, false, Image.FORMAT_RGBA8)
	for y in range(TILE):
		for x in range(TILE):
			img.set_pixel(x, y, _tile_color(kind, x, y))
	return ImageTexture.create_from_image(img)


static func _tile_color(kind: String, x: int, y: int) -> Color:
	match kind:
		"floor":
			var base := Color(0.22, 0.24, 0.29)
			var n := (x * 31 + y * 17) % 7
			if n == 0:
				return base.lightened(0.12)
			if n == 3:
				return base.darkened(0.10)
			return base
		"wall":
			var row := y / 4
			var offset := (row % 2) * 4
			var brick := (x + offset) / 8
			var mortar := y % 4 == 3 or (x + offset) % 8 == 7
			var base := Color(0.35, 0.33, 0.30)
			if mortar:
				return Color(0.20, 0.19, 0.18)
			return base.lightened(0.04 * (brick % 3))
		"platform":
			var base := Color(0.42, 0.32, 0.20)
			if y == 0:
				return Color(0.55, 0.42, 0.24)
			if y == 15:
				return Color(0.30, 0.22, 0.13)
			if (x % 8) == 0 or (y % 4) == 0:
				return base.darkened(0.08)
			return base
	return Color.MAGENTA


static func potion_texture(color: Color) -> ImageTexture:
	var img := Image.create(12, 14, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	# 瓶身
	for y in range(4, 12):
		for x in range(2, 10):
			var edge := x <= 2 or x >= 9 or y <= 4 or y >= 11
			img.set_pixel(x, y, Color(0.9, 0.9, 0.9, 1) if edge else color)
	# 瓶颈
	for y in range(2, 5):
		img.set_pixel(5, y, Color(0.9, 0.9, 0.9, 1))
		img.set_pixel(6, y, Color(0.9, 0.9, 0.9, 1))
	# 瓶塞
	img.set_pixel(5, 1, Color(0.5, 0.3, 0.2, 1))
	img.set_pixel(6, 1, Color(0.5, 0.3, 0.2, 1))
	# 高光
	img.set_pixel(3, 6, Color(1, 1, 1, 0.7))
	return ImageTexture.create_from_image(img)


static func portal_texture() -> ImageTexture:
	var size := 32
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var center := Vector2(size / 2.0, size / 2.0)
	for y in range(size):
		for x in range(size):
			var d := Vector2(x + 0.5, y + 0.5).distance_to(center)
			if d > 14.0:
				continue
			var ring := int(d / 3.0) % 2
			var c := Color(0.55, 0.25, 1.0) if ring == 0 else Color(0.25, 0.1, 0.55)
			var alpha := 1.0 - (d / 15.0) * 0.6
			img.set_pixel(x, y, Color(c.r, c.g, c.b, alpha))
	return ImageTexture.create_from_image(img)


static func shrine_icon(shrine_type: int) -> ImageTexture:
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	match shrine_type:
		0:  # SHOP
			_draw_circle(img, 8, 8, 6, Color(1, 0.8, 0.2))
			_draw_circle(img, 8, 8, 4, Color(0.85, 0.6, 0.1))
			_draw_circle(img, 8, 8, 2, Color(1, 0.9, 0.5))
		1:  # REST
			_draw_circle(img, 8, 8, 6, Color(0.2, 0.75, 0.45))
			for i in range(8, 12):
				img.set_pixel(6, i, Color.WHITE)
				img.set_pixel(7, i, Color.WHITE)
				img.set_pixel(8, i, Color.WHITE)
				img.set_pixel(9, i, Color.WHITE)
			for i in range(5, 11):
				img.set_pixel(i, 9, Color.WHITE)
				img.set_pixel(i, 10, Color.WHITE)
		2:  # EVENT
			_draw_circle(img, 8, 8, 6, Color(0.55, 0.3, 0.85))
			for i in range(4, 9):
				img.set_pixel(i, 3, Color.WHITE)
			for y in range(4, 7):
				img.set_pixel(8, y, Color.WHITE)
			img.set_pixel(5, 7, Color.WHITE)
			img.set_pixel(6, 7, Color.WHITE)
			img.set_pixel(6, 9, Color.WHITE)
			img.set_pixel(7, 9, Color.WHITE)
			img.set_pixel(6, 12, Color.WHITE)
	return ImageTexture.create_from_image(img)


static func _draw_circle(img: Image, cx: int, cy: int, radius: float, color: Color) -> void:
	for y in range(cy - int(radius), cy + int(radius) + 1):
		for x in range(cx - int(radius), cx + int(radius) + 1):
			if Vector2(x + 0.5, y + 0.5).distance_to(Vector2(cx, cy)) <= radius:
				if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
					img.set_pixel(x, y, color)


static func ninja_texture() -> ImageTexture:
	## 玩家忍者：16x24 剪影（藏青 + 红头带 + 围巾）
	var img := Image.create(16, 24, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var navy := Color(0.13, 0.19, 0.40)
	var dark := Color(0.06, 0.08, 0.15)
	var band := Color(0.85, 0.20, 0.20)
	var skin := Color(0.96, 0.83, 0.70)
	for y in range(1, 8):
		for x in range(4, 12):
			var outline := x in [4, 11] or y in [1, 7]
			img.set_pixel(x, y, dark if outline else navy)
	for x in range(4, 12):
		img.set_pixel(x, 3, band)
	img.set_pixel(6, 5, skin)
	img.set_pixel(9, 5, skin)
	for y in range(8, 17):
		for x in range(3, 13):
			var outline := x in [3, 12] or y == 16
			img.set_pixel(x, y, dark if outline else navy)
	for x in range(3, 13):
		img.set_pixel(x, 12, dark)
	for y in range(17, 23):
		for x in range(4, 12):
			var outline := x in [4, 11] or y == 22
			img.set_pixel(x, y, dark if outline else navy)
	for y in range(8, 12):
		img.set_pixel(13, y, band)
	return ImageTexture.create_from_image(img)


static func creature_texture(color: Color) -> ImageTexture:
	## 敌人占位怪：16x16 圆身 + 白眼黑瞳
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var body := color
	var dark := color.darkened(0.45)
	var center := Vector2(8, 8)
	for y in range(2, 14):
		for x in range(1, 15):
			var d := Vector2(x + 0.5, y + 0.5).distance_to(center)
			if d <= 6.5:
				img.set_pixel(x, y, dark if d > 5.5 else body)
	for eye_x in [4, 8]:
		for dy in range(4, 7):
			for dx in range(3):
				img.set_pixel(eye_x + dx, dy, Color.WHITE)
		img.set_pixel(eye_x + 1, 5, Color(0.08, 0.08, 0.08))
	return ImageTexture.create_from_image(img)
