class_name ArtAudit
extends RefCounted
## 美术像素审计 — 分析生成的纹理与场景树，验证美术是否正确产出

const MAGENTA := Color(1, 0, 1)
const PALETTE := {
	"floor": Color(0.22, 0.24, 0.29),
	"wall": Color(0.35, 0.33, 0.30),
	"platform": Color(0.42, 0.32, 0.20),
	"coin": Color(1.0, 0.85, 0.2),
	"potion": Color(0.95, 0.3, 0.35),
	"portal": Color(0.55, 0.25, 1.0),
	"shrine_shop": Color(1.0, 0.8, 0.2),
	"shrine_rest": Color(0.2, 0.75, 0.45),
	"shrine_event": Color(0.55, 0.3, 0.85),
	"ninja": Color(0.13, 0.19, 0.40),
}


static func analyze_image(img: Image) -> Dictionary:
	var result := {
		"width": img.get_width(),
		"height": img.get_height(),
		"unique_colors": 0,
		"transparent_pixels": 0,
		"magenta_pixels": 0,
		"opaque_ratio": 0.0,
		"dominant_colors": [],
		"palette_hits": [],
	}
	var counts := {}
	var total := maxi(img.get_width() * img.get_height(), 1)
	var opaque := 0
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var c := img.get_pixel(x, y)
			if c.a < 0.05:
				result["transparent_pixels"] += 1
				continue
			opaque += 1
			if c.r > 0.95 and c.g < 0.1 and c.b > 0.95:
				result["magenta_pixels"] += 1
			var key := "%d,%d,%d" % [int(c.r * 255), int(c.g * 255), int(c.b * 255)]
			counts[key] = counts.get(key, 0) + 1
	result["unique_colors"] = counts.size()
	result["opaque_ratio"] = float(opaque) / float(total)
	var keys := counts.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return counts[a] > counts[b])
	for key in keys.slice(0, 8):
		result["dominant_colors"].append({"rgb": key, "count": counts[key]})
	for palette_name in PALETTE:
		if _has_color_near(counts, PALETTE[palette_name], 0.06):
			result["palette_hits"].append(palette_name)
	return result


static func _has_color_near(counts: Dictionary, target: Color, tolerance: float) -> bool:
	for key in counts:
		var parts := String(key).split(",")
		if parts.size() != 3:
			continue
		var c := Color(int(parts[0]) / 255.0, int(parts[1]) / 255.0, int(parts[2]) / 255.0)
		var dr := c.r - target.r
		var dg := c.g - target.g
		var db := c.b - target.b
		if sqrt(dr * dr + dg * dg + db * db) <= tolerance:
			return true
	return false


static func analyze_texture(tex: ImageTexture) -> Dictionary:
	if tex == null:
		return {"error": "texture_null"}
	var img := tex.get_image()
	if img == null:
		return {"error": "image_null"}
	return analyze_image(img)


static func scene_audit(root: Node) -> Dictionary:
	var stats := {
		"sprites": 0,
		"sprites_with_texture": 0,
		"color_rects": 0,
		"texture_rects": 0,
		"issues": [],
	}
	var cache := {}
	_scan_node(root, stats, cache)
	return stats


static func _scan_node(node: Node, stats: Dictionary, cache: Dictionary) -> void:
	if node is Sprite2D:
		stats["sprites"] += 1
		if node.texture != null:
			stats["sprites_with_texture"] += 1
			_audit_texture(node.texture, node.get_path(), stats, cache)
		else:
			stats["issues"].append("Sprite2D 无纹理: %s" % node.get_path())
	elif node is ColorRect:
		stats["color_rects"] += 1
	elif node is TextureRect:
		stats["texture_rects"] += 1
	for child in node.get_children():
		_scan_node(child, stats, cache)


static func _audit_texture(tex: Texture2D, path: NodePath, stats: Dictionary, cache: Dictionary) -> void:
	if not tex is ImageTexture:
		return
	if cache.has(tex):
		return
	cache[tex] = true
	var img := (tex as ImageTexture).get_image()
	if img == null:
		return
	var report := analyze_image(img)
	if report["magenta_pixels"] > 0:
		stats["issues"].append("纹理含品红哨兵色: %s (%d px)" % [path, report["magenta_pixels"]])
	if report["unique_colors"] <= 1:
		stats["issues"].append("纹理近乎纯色: %s (%d colors)" % [path, report["unique_colors"]])
