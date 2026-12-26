extends RefCounted
class_name McIcons

static var _icon_cache: Dictionary = {}


static func get_icon(key: String) -> ImageTexture:
	if _icon_cache.has(key):
		return _icon_cache[key]

	var is_small := key.begins_with("heart_") or key.begins_with("hud_") or key.begins_with("buff_")
	var sz := 16 if is_small else 24
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	if is_small:
		_draw_small_status_icon(img, key)
	else:
		_draw_item_icon_24(img, key)

	var tex := ImageTexture.create_from_image(img)
	_icon_cache[key] = tex
	return tex


static func _rect(img: Image, x0: int, y0: int, w: int, h: int, col: Color) -> void:
	var mw := img.get_width()
	var mh := img.get_height()
	for y in range(maxi(0, y0), mini(mh, y0 + h)):
		for x in range(maxi(0, x0), mini(mw, x0 + w)):
			img.set_pixel(x, y, col)


static func _px(img: Image, x: int, y: int, col: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, col)


static func _add_pixel_outline(img: Image, outline_col: Color = Color(0.08, 0.09, 0.11, 0.95)) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var src := img.duplicate() as Image
	for y in range(h):
		for x in range(w):
			if src.get_pixel(x, y).a > 0.1:
				continue
			var near_opaque := false
			for off in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
				var nx: int = x + off.x
				var ny: int = y + off.y
				if nx >= 0 and ny >= 0 and nx < w and ny < h and src.get_pixel(nx, ny).a > 0.5:
					near_opaque = true
					break
			if near_opaque:
				img.set_pixel(x, y, outline_col)


# ---------------------------------------------------------------------------
# 16x16 Classic MC Hearts & Status Micro-Icons
# ---------------------------------------------------------------------------
static func _draw_small_status_icon(img: Image, key: String) -> void:
	match key:
		"heart_full", "heart_half", "heart_empty":
			# Classic 13x12 Minecraft Pixel Heart Mask
			var rows: Array[String] = [
				"  ###   ###  ",
				" ##### ##### ",
				"#############",
				"#############",
				"#############",
				" ########### ",
				"  #########  ",
				"   #######   ",
				"    #####    ",
				"     ###     ",
				"      #      "
			]
			for ry in range(rows.size()):
				var line: String = rows[ry]
				for rx in range(line.length()):
					if line[rx] != "#":
						continue
					var px_x := rx + 1
					var px_y := ry + 2
					var is_border := (
						ry == 0 or ry == rows.size() - 1
						or rx == 0 or rx == line.length() - 1
						or line[maxi(0, rx - 1)] != "#"
						or line[mini(line.length() - 1, rx + 1)] != "#"
						or (ry > 0 and rows[ry - 1][rx] != "#")
						or (ry < rows.size() - 1 and rows[ry + 1][rx] != "#")
					)
					if is_border:
						_px(img, px_x, px_y, Color(0.10, 0.04, 0.05))
					else:
						var fill_red := (key == "heart_full") or (key == "heart_half" and rx <= 6)
						if fill_red:
							var hi := (rx in [2, 3] and ry in [2, 3])
							var sh := (ry >= 7)
							var c := Color(1.0, 0.72, 0.72) if hi else (Color(0.74, 0.10, 0.12) if sh else Color(0.95, 0.18, 0.20))
							_px(img, px_x, px_y, c)
						else:
							_px(img, px_x, px_y, Color(0.22, 0.18, 0.20, 0.88))

		"hud_coin":
			# Crisp Golden Campus Coin / Card Emblem
			_rect(img, 4, 2, 8, 12, Color(0.96, 0.78, 0.18))
			_rect(img, 2, 4, 12, 8, Color(0.96, 0.78, 0.18))
			_rect(img, 4, 3, 6, 2, Color(1.0, 0.94, 0.55))
			_rect(img, 7, 5, 2, 6, Color(0.72, 0.50, 0.08))
			_add_pixel_outline(img)

		"hud_ammo":
			# Two Brass Rifle/Pistol Cartridges
			for ox in [3, 9]:
				_rect(img, ox, 3, 3, 3, Color(0.84, 0.48, 0.20)) # Copper tip
				_rect(img, ox, 6, 3, 7, Color(0.94, 0.78, 0.26)) # Brass casing
				_rect(img, ox, 12, 3, 1, Color(0.68, 0.52, 0.14))
			_add_pixel_outline(img)

		"buff_speed":
			_rect(img, 3, 8, 9, 4, Color(0.24, 0.76, 1.0))
			_rect(img, 4, 4, 4, 5, Color(0.24, 0.76, 1.0))
			_rect(img, 3, 12, 10, 2, Color(0.96, 0.96, 0.98))
			_add_pixel_outline(img)

		"buff_tough":
			_rect(img, 3, 2, 10, 8, Color(0.32, 0.88, 0.52))
			_rect(img, 5, 10, 6, 3, Color(0.24, 0.72, 0.42))
			_rect(img, 7, 4, 2, 6, Color(0.92, 1.0, 0.94))
			_add_pixel_outline(img)

		"buff_haste":
			_rect(img, 7, 2, 4, 5, Color(1.0, 0.84, 0.22))
			_rect(img, 5, 6, 6, 3, Color(1.0, 0.90, 0.35))
			_rect(img, 6, 9, 3, 5, Color(1.0, 0.76, 0.16))
			_add_pixel_outline(img)


# ---------------------------------------------------------------------------
# 24x24 Isometric Cube & Modern Weapon / Dish Pixel Icons for 9-Slot Hotbar!
# ---------------------------------------------------------------------------
static func _draw_iso_cube(img: Image, top_c: Color, left_c: Color, right_c: Color, detail_mode: String = "") -> void:
	# Authentic 24x24 Minecraft Isometric Block Icon!
	# Top diamond (y = 3..9), Left face (x = 4..11), Right face (x = 12..19)
	for dx in range(-8, 9):
		var span := 8 - absi(dx)
		var x := 12 + dx
		var y_top := 3 + absi(dx) / 2
		var h_top := maxi(1, (span + 1) / 2 + 1)
		for yy in range(y_top, y_top + h_top):
			_px(img, x, yy, top_c)

	for dx in range(0, 8):
		var x_l := 4 + dx
		var y0_l := 7 + dx / 2
		for yy in range(y0_l, y0_l + 10):
			var c := left_c
			if detail_mode == "brick" and ((yy % 3 == 0) or ((dx + (yy / 3) * 2) % 4 == 0)):
				c = Color(0.80, 0.77, 0.72)
			elif detail_mode == "crate" and (dx == 0 or dx == 7 or yy == y0_l or yy == y0_l + 9 or dx == (yy - y0_l)):
				c = left_c.darkened(0.22)
			_px(img, x_l, yy, c)

		var x_r := 12 + dx
		var y0_r := 10 - dx / 2
		for yy in range(y0_r, y0_r + 10):
			var cr := right_c
			if detail_mode == "brick" and ((yy % 3 == 0) or ((dx + (yy / 3) * 2) % 4 == 0)):
				cr = Color(0.72, 0.69, 0.64)
			elif detail_mode == "crate" and (dx == 0 or dx == 7 or yy == y0_r or yy == y0_r + 9):
				cr = right_c.darkened(0.22)
			elif detail_mode == "steel" and dx in [2, 5] and (yy - y0_r) in [2, 7]:
				cr = right_c.lightened(0.25)
			_px(img, x_r, yy, cr)

	_add_pixel_outline(img)


static func _draw_item_icon_24(img: Image, key: String) -> void:
	match key:
		"red_brick":
			_draw_iso_cube(img, Color(0.74, 0.30, 0.24), Color(0.66, 0.24, 0.19), Color(0.52, 0.18, 0.14), "brick")
		"wood_crate":
			_draw_iso_cube(img, Color(0.76, 0.57, 0.34), Color(0.68, 0.49, 0.28), Color(0.54, 0.38, 0.21), "crate")
		"concrete":
			_draw_iso_cube(img, Color(0.72, 0.74, 0.77), Color(0.61, 0.63, 0.66), Color(0.49, 0.51, 0.54), "steel")
		"steel_block":
			_draw_iso_cube(img, Color(0.50, 0.55, 0.62), Color(0.39, 0.44, 0.50), Color(0.30, 0.34, 0.40), "steel")

		"wire_trap":
			_rect(img, 4, 17, 16, 3, Color(0.28, 0.30, 0.35))
			for i in range(12):
				_rect(img, 5 + i, 6 + i, 2, 2, Color(0.34, 0.88, 1.0))
				_rect(img, 17 - i, 6 + i, 2, 2, Color(0.34, 0.88, 1.0))
			_rect(img, 5, 8, 2, 10, Color(0.45, 0.48, 0.54))
			_rect(img, 17, 8, 2, 10, Color(0.45, 0.48, 0.54))
			_add_pixel_outline(img)

		"c4_bomb":
			_rect(img, 4, 8, 16, 11, Color(0.28, 0.34, 0.24))
			_rect(img, 4, 12, 16, 3, Color(0.16, 0.17, 0.19))
			_rect(img, 9, 11, 6, 5, Color(0.14, 0.15, 0.17))
			_rect(img, 10, 12, 4, 3, Color(1.0, 0.20, 0.18)) # Red digital screen
			_rect(img, 15, 4, 2, 4, Color(0.22, 0.24, 0.26))
			_px(img, 15, 3, Color(1.0, 0.22, 0.20))
			_add_pixel_outline(img)

		"bat":
			# Diagonal Brushed Aluminum Baseball Bat
			for i in range(16):
				var bx := 4 + i
				var by := 19 - i
				var w := 2 if i < 6 else 3
				var col := Color(0.18, 0.19, 0.22) if i < 5 else (Color(0.86, 0.20, 0.18) if i in [10, 11] else Color(0.80, 0.84, 0.90))
				_rect(img, bx, by, w, w, col)
			_rect(img, 3, 19, 3, 3, Color(0.26, 0.28, 0.32))
			_add_pixel_outline(img)

		"pistol":
			# Crisp 9mm Tactical Pistol Icon (High-contrast brushed steel slide + polymer grip)
			_rect(img, 5, 7, 14, 5, Color(0.60, 0.66, 0.74)) # Brushed steel slide
			_rect(img, 6, 7, 12, 2, Color(0.80, 0.85, 0.92)) # Top bevel highlight
			_px(img, 6, 6, Color(0.35, 0.95, 0.55)) # Tritium rear sight
			_px(img, 17, 6, Color(0.35, 0.95, 0.55)) # Tritium front sight
			_rect(img, 13, 12, 5, 2, Color(0.36, 0.40, 0.46)) # Rail tac-light
			_px(img, 18, 12, Color(1.0, 0.94, 0.58))
			_rect(img, 6, 12, 5, 7, Color(0.30, 0.33, 0.38)) # Grip
			_rect(img, 7, 13, 3, 5, Color(0.22, 0.24, 0.28)) # Grip stipple
			_rect(img, 11, 12, 2, 3, Color(0.46, 0.50, 0.56)) # Trigger guard
			_add_pixel_outline(img)

		"shotgun":
			# 12ga Riot Pump Shotgun Icon (Chrome barrel/receiver + walnut/tactical pump + red shells)
			_rect(img, 2, 13, 5, 5, Color(0.34, 0.36, 0.42)) # Buttstock
			_rect(img, 7, 10, 7, 4, Color(0.62, 0.68, 0.76)) # Steel receiver
			_rect(img, 8, 10, 5, 1, Color(0.82, 0.86, 0.92))
			_rect(img, 9, 11, 3, 2, Color(0.95, 0.24, 0.20)) # Side-saddle red 12ga shells!
			_rect(img, 14, 9, 8, 2, Color(0.74, 0.80, 0.88)) # Bright barrel
			_rect(img, 14, 12, 6, 2, Color(0.72, 0.48, 0.24)) # Ribbed pump forend
			_add_pixel_outline(img)

		"rifle":
			# Modern Assault Carbine with Holo Sight, Silver-Steel Upper & Tan Tactical PMAG!
			_rect(img, 2, 10, 4, 5, Color(0.36, 0.40, 0.46)) # Tactical stock
			_rect(img, 6, 9, 9, 4, Color(0.58, 0.64, 0.72)) # Alloy upper receiver & rail
			_rect(img, 6, 9, 9, 1, Color(0.80, 0.85, 0.92)) # Picatinny top highlight
			_rect(img, 9, 6, 4, 3, Color(0.34, 0.38, 0.44)) # Holo sight housing
			_px(img, 10, 7, Color(1.0, 0.26, 0.24)) # Red holo reticle
			_rect(img, 15, 10, 7, 2, Color(0.74, 0.80, 0.88)) # Barrel
			_rect(img, 7, 13, 3, 5, Color(0.32, 0.35, 0.40)) # Pistol grip
			_rect(img, 11, 13, 3, 6, Color(0.78, 0.64, 0.40)) # Desert-tan curved PMAG
			_add_pixel_outline(img)

		"meal_drumstick":
			# Crispy Golden Roasted Drumstick on Bone
			_rect(img, 4, 15, 5, 3, Color(0.96, 0.95, 0.90)) # Bone
			_rect(img, 3, 14, 2, 5, Color(0.96, 0.95, 0.90))
			_rect(img, 8, 7, 11, 9, Color(0.82, 0.42, 0.14)) # Roasted meat
			_rect(img, 10, 6, 7, 3, Color(0.94, 0.56, 0.20)) # Glaze highlight
			_add_pixel_outline(img)

		"meal_noodles":
			# Braised Beef Noodle Bowl + Chopsticks!
			_rect(img, 5, 4, 15, 2, Color(0.56, 0.36, 0.18)) # Chopsticks
			_rect(img, 4, 11, 16, 6, Color(0.95, 0.96, 0.98)) # White bowl
			_rect(img, 6, 17, 12, 3, Color(0.84, 0.86, 0.90))
			_rect(img, 5, 9, 14, 3, Color(0.96, 0.84, 0.46)) # Noodles
			_rect(img, 7, 8, 3, 2, Color(0.44, 0.20, 0.10)) # Beef cube
			_rect(img, 13, 8, 3, 2, Color(0.24, 0.76, 0.28)) # Green scallions
			_add_pixel_outline(img)

		"drink_americano":
			# Iced Americano Coffee Cup + Kraft Sleeve + Green Straw!
			_rect(img, 12, 3, 2, 5, Color(0.18, 0.72, 0.38)) # Green straw
			_rect(img, 6, 7, 12, 2, Color(0.96, 0.97, 0.99)) # White lid
			_rect(img, 7, 9, 10, 11, Color(0.26, 0.15, 0.10)) # Dark espresso
			_rect(img, 7, 12, 10, 5, Color(0.78, 0.58, 0.36)) # Kraft cup sleeve
			_add_pixel_outline(img)

		_:
			_draw_iso_cube(img, Color(0.75, 0.75, 0.78), Color(0.60, 0.60, 0.64), Color(0.48, 0.48, 0.52))
