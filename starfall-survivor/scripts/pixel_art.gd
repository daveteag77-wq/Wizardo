class_name PixelArt
extends RefCounted

# Procedural 8-bit pixel art generator for Realm Survivor.
# Renders crisp nearest-neighbor sprites for 6 classes, enemies, bosses, chests,
# portals, weapons, pickups, and biome-themed tiles.

static var _cache: Dictionary = {}

const PALETTE := {
	".": Color(0, 0, 0, 0),
	"K": Color("#140f1c"),
	"W": Color("#fff8e7"),
	"E": Color("#e5dcc5"),
	"G": Color("#7c8799"),
	"L": Color("#c4d1e2"),
	"D": Color("#40485c"),
	"B": Color("#7a4b2a"),
	"b": Color("#4c2d1a"),
	"S": Color("#f2c299"),
	"s": Color("#cf9468"),
	"Y": Color("#f7c844"),
	"y": Color("#c9881d"),
	"O": Color("#f27d29"),
	"R": Color("#d93b44"),
	"r": Color("#8f1e29"),
	"C": Color("#44d6ff"),
	"c": Color("#1a83c4"),
	"P": Color("#9f5fff"),
	"p": Color("#5c2ea8"),
	"M": Color("#38a852"),
	"m": Color("#1d6334"),
	"N": Color("#7be05e"),
	"n": Color("#3f8c3a"),
	"T": Color("#52453b"),
	"t": Color("#322a24"),
	"F": Color("#3b6ed6"),
	"f": Color("#22408c"),
	"H": Color("#f2d06b"),
	"h": Color("#b88c34"),
	"Q": Color("#2a2f3a"), # Rogue dark cloak
	"q": Color("#1a1e26"),
	"I": Color("#ffe999"), # Paladin radiant gold
}


static func get_sprite(key: String) -> ImageTexture:
	if _cache.has(key):
		return _cache[key]
	var tex := _build_texture(_get_grid(key))
	_cache[key] = tex
	return tex


static func get_biome_tile(biome_idx: int, kind: String, variant: int = 0) -> ImageTexture:
	var key := "biome_%d_%s_%d" % [biome_idx, kind, variant]
	if _cache.has(key):
		return _cache[key]
	var tex := _build_biome_tile(biome_idx, kind, variant)
	_cache[key] = tex
	return tex


static func _build_texture(rows: PackedStringArray) -> ImageTexture:
	var h := rows.size()
	var w := 0
	for r in rows:
		w = maxi(w, r.length())
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		var row := rows[y]
		for x in range(row.length()):
			img.set_pixel(x, y, PALETTE.get(row[x], Color(0, 0, 0, 0)))
	return ImageTexture.create_from_image(img)


static func _build_biome_tile(biome_idx: int, kind: String, variant: int) -> ImageTexture:
	var size := 16
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4200 + biome_idx * 911 + variant * 131 + (50 if kind == "wall" else 0)

	# Biome palettes: 0 = Whispering Woods, 1 = Sunless Crypt, 2 = Ember Keep
	var floor_base := Color("#233b2d")
	var floor_dark := Color("#1c3125")
	var floor_light := Color("#2c4a38")
	var speck := Color("#45734d")
	var wall_top := Color("#3d4d3e")
	var wall_front := Color("#263029")
	var wall_trim := Color("#5c7356")

	if biome_idx == 1: # Sunless Crypt
		floor_base = Color("#242433")
		floor_dark = Color("#1c1c29")
		floor_light = Color("#2e2e40")
		speck = Color("#464663")
		wall_top = Color("#424259")
		wall_front = Color("#282838")
		wall_trim = Color("#636385")
	elif biome_idx == 2: # Ember Keep
		floor_base = Color("#302224")
		floor_dark = Color("#24191b")
		floor_light = Color("#3d2b2d")
		speck = Color("#d9622b")
		wall_top = Color("#4f302c")
		wall_front = Color("#2b1918")
		wall_trim = Color("#8f4d36")
	elif biome_idx == 3: # Frostfang Glacier
		floor_base = Color("#1b3144")
		floor_dark = Color("#142838")
		floor_light = Color("#2a4d66")
		speck = Color("#9ad7ff")
		wall_top = Color("#3d5d78")
		wall_front = Color("#1c3348")
		wall_trim = Color("#b7e4ff")
	elif biome_idx == 4: # Drowned Abbey
		floor_base = Color("#102824")
		floor_dark = Color("#0b1c1a")
		floor_light = Color("#1a3d38")
		speck = Color("#2ec4b6")
		wall_top = Color("#1e4540")
		wall_front = Color("#102824")
		wall_trim = Color("#67d6c8")
	elif biome_idx == 5: # Starfall Spire
		floor_base = Color("#241833")
		floor_dark = Color("#1a1026")
		floor_light = Color("#3a2454")
		speck = Color("#d7b15a")
		wall_top = Color("#3d2a58")
		wall_front = Color("#241433")
		wall_trim = Color("#e6c56a")

	if kind == "wall":
		img.fill(wall_top)
		# Top cap bevel
		for x in range(size):
			img.set_pixel(x, 0, wall_trim)
			img.set_pixel(x, 1, wall_top.lightened(0.08))
		# Front 3/4 vertical face
		for y in range(9, size):
			for x in range(size):
				var col := wall_front
				if y == 9:
					col = wall_trim.darkened(0.18)
				elif (y == 12 and x % 8 == 0) or (y == 14 and (x + 4) % 8 == 0):
					col = wall_front.darkened(0.28)
				img.set_pixel(x, y, col)
		# Brick lines on top
		for y in [4, 8]:
			for x in range(size):
				img.set_pixel(x, y, wall_top.darkened(0.22))
		for x in [3, 11]:
			for y in range(1, 4):
				img.set_pixel(x, y, wall_top.darkened(0.22))
		for x in [7, 15]:
			for y in range(5, 8):
				img.set_pixel(x, y, wall_top.darkened(0.22))
		# Biome detail on wall
		if biome_idx == 0 and variant == 1:
			# Mossy vine
			for p in [Vector2i(4, 9), Vector2i(4, 10), Vector2i(5, 10), Vector2i(5, 11), Vector2i(11, 9), Vector2i(11, 10)]:
				img.set_pixel(p.x, p.y, Color("#38a852"))
		elif biome_idx == 2 and variant == 1:
			# Glowing ember crack
			for p in [Vector2i(6, 11), Vector2i(7, 12), Vector2i(8, 12), Vector2i(8, 13)]:
				img.set_pixel(p.x, p.y, Color("#f27d29"))
		elif biome_idx == 3 and variant == 1:
			for p in [Vector2i(3, 11), Vector2i(4, 12), Vector2i(5, 12), Vector2i(12, 13)]:
				img.set_pixel(p.x, p.y, Color("#d7f4ff"))
		elif biome_idx == 4 and variant == 1:
			for p in [Vector2i(4, 10), Vector2i(5, 11), Vector2i(6, 12), Vector2i(5, 13)]:
				img.set_pixel(p.x, p.y, Color("#1d7a62"))
		elif biome_idx == 5 and variant == 1:
			for p in [Vector2i(8, 11), Vector2i(7, 12), Vector2i(9, 12), Vector2i(8, 13)]:
				img.set_pixel(p.x, p.y, Color("#f7c844"))
		return ImageTexture.create_from_image(img)

	# Floor tile
	img.fill(floor_base)
	for y in range(size):
		for x in range(size):
			var r := rng.randf()
			if r < 0.14:
				img.set_pixel(x, y, floor_dark)
			elif r < 0.23:
				img.set_pixel(x, y, floor_light)

	if biome_idx == 0:
		if variant == 1:
			for p in [Vector2i(3, 5), Vector2i(11, 11)]:
				img.set_pixel(p.x, p.y, speck)
				img.set_pixel(p.x + 1, p.y - 1, Color("#568f57"))
				img.set_pixel(p.x - 1, p.y - 1, speck)
		elif variant == 2:
			img.set_pixel(5, 6, Color("#f7d560"))
			img.set_pixel(4, 6, Color("#fff8e7"))
			img.set_pixel(6, 6, Color("#fff8e7"))
			img.set_pixel(5, 5, Color("#fff8e7"))
			img.set_pixel(12, 12, Color("#7ad8ff"))
	elif biome_idx == 1:
		# Subtle flagstone seams
		for x in range(size):
			if variant == 1:
				img.set_pixel(x, 0, floor_dark.darkened(0.2))
				img.set_pixel(x, 8, floor_dark.darkened(0.2))
		if variant == 2:
			img.set_pixel(6, 6, speck)
			img.set_pixel(7, 7, speck)
			img.set_pixel(9, 12, Color("#707094"))
	elif biome_idx == 2:
		# Ember Keep brick + glowing ash
		if variant == 1:
			for x in range(size):
				img.set_pixel(x, 7, floor_dark.darkened(0.2))
		elif variant == 2:
			img.set_pixel(4, 5, speck)
			img.set_pixel(11, 11, Color("#f7c844"))
	elif biome_idx == 3:
		if variant == 2:
			img.set_pixel(4, 5, Color("#ffffff"))
			img.set_pixel(5, 5, speck)
			img.set_pixel(11, 12, Color("#ffffff"))
	elif biome_idx == 4:
		if variant == 1:
			for x in range(size):
				img.set_pixel(x, 8, floor_dark.darkened(0.25))
		elif variant == 2:
			img.set_pixel(6, 6, speck)
			img.set_pixel(10, 11, Color("#145c4a"))
	else:
		if variant == 1:
			img.set_pixel(8, 4, speck)
			img.set_pixel(7, 5, Color("#fff8e7"))
			img.set_pixel(9, 5, Color("#fff8e7"))
			img.set_pixel(8, 6, speck)
		elif variant == 2:
			img.set_pixel(3, 12, Color("#9f7aea"))
			img.set_pixel(12, 3, speck)
	return ImageTexture.create_from_image(img)


static func _get_grid(key: String) -> PackedStringArray:
	match key:
		# === ELF RANGER ===
		"elf_0":
			return PackedStringArray([
				"......KKKK......",
				".....KMMMMK.....",
				"....KMMmMMMK....",
				"...KMMHHHMMMK...",
				"..KSHHSSSSSHSK..",
				"...KKSWSSWSKK...",
				"...KKSsSSsSKK...",
				"....KYYYYYYK..K.",
				"...KMMMBBMMMK.BK",
				"..KMMmMBBmMMK.bK",
				"..KSKMMMMMMKS.BK",
				"...KKmmYYmmK..BK",
				"....KmmmmmmK..K.",
				"....Kmm..mmK....",
				"....Kbb..bbK....",
				"....KKK..KKK....",
			])
		"elf_1":
			return PackedStringArray([
				".....KMMMMK.....",
				"....KMMmMMMK....",
				"...KMMHHHMMMK...",
				"..KSHHSSSSSHSK..",
				"...KKSWSSWSKK...",
				"...KKSsSSsSKK...",
				"....KYYYYYYK..K.",
				"...KMMMBBMMMK.BK",
				"..KMMmMBBmMMK.bK",
				"..KSKMMMMMMKS.BK",
				"...KKmmYYmmK..BK",
				"....KmmmmmmK..K.",
				"...Kmm....mmK...",
				"...Kbb....bbK...",
				"...KKK....KKK...",
				"................",
			])

		# === DWARF WARDEN ===
		"dwarf_0":
			return PackedStringArray([
				"..KW..KKKK..WK..",
				"..KLKGGGGGGKLK..",
				"...KGLGGGGLLK...",
				"...KDDDDDDDDK...",
				"...KSSWSSWSSK...",
				"..KRRRRRRRRRRK..",
				"..KRrRRYRRRrrK.K",
				"..KRRRRRRYRRK.LK",
				".KKDGGYYYYGGD.GK",
				".KDDGGBBBBGDD.BK",
				".KSDDDGGGGDDS.bK",
				"..KKDDGGGGDDK.BK",
				"...KDDb..bDDK.K.",
				"...KbbK..KbbK...",
				"...KKK....KKK...",
				"................",
			])
		"dwarf_1":
			return PackedStringArray([
				"................",
				"..KW..KKKK..WK..",
				"..KLKGGGGGGKLK..",
				"...KGLGGGGLLK...",
				"...KDDDDDDDDK...",
				"...KSSWSSWSSK...",
				"..KRRRRRRRRRRK..",
				"..KRrRRYRRRrrK.K",
				"..KRRRRRRYRRK.LK",
				".KKDGGYYYYGGD.GK",
				".KDDGGBBBBGDD.BK",
				".KSDDDGGGGDDS.bK",
				"..KKDDGGGGDDK.BK",
				"..KbbK....KbbK..",
				"..KKK......KKK..",
				"................",
			])

		# === HUMAN KNIGHT ===
		"knight_0":
			return PackedStringArray([
				"......KFFK......",
				".....KFFFFK.....",
				"....KKfFFfKK..K.",
				"...KLLGGGGLLK.LK",
				"...KGLKKKKLGK.LK",
				"...KGGWDDWGGK.LK",
				"...KGGDDDDGGK.LK",
				"..KKDDYYYYDDKKYK",
				".KFFKKLLLLKK.KBK",
				".KFYFKGLLGGK..K.",
				".KFFFKGLLGGK....",
				".KFFFKGYYGGK....",
				"..KKK.KDDDK.....",
				"......KDDDK.....",
				"......Kbb.Kbb...",
				"......KKK.KKK...",
			])
		"knight_1":
			return PackedStringArray([
				".....KFFK.......",
				"....KFFFFK......",
				"....KKfFFfKK..K.",
				"...KLLGGGGLLK.LK",
				"...KGLKKKKLGK.LK",
				"...KGGWDDWGGK.LK",
				"...KGGDDDDGGK.LK",
				"..KKDDYYYYDDKKYK",
				".KFFKKLLLLKK.KBK",
				".KFYFKGLLGGK..K.",
				".KFFFKGLLGGK....",
				".KFFFKGYYGGK....",
				"..KKK.KDDDK.....",
				".....KDD.DDK....",
				".....Kbb.bbK....",
				".....KKK.KKK....",
			])

		# === ARCANE MAGE ===
		"mage_0":
			return PackedStringArray([
				".......KK.......",
				"......KPPK......",
				".....KPPpPK...K.",
				"....KPPYYPPK.KCK",
				"..KKPPPPPPPPKKWK",
				".KPPpYYYYYYpPPcK",
				"...KKSSWSSWSKKBK",
				"...KKSsSSsSKK.BK",
				"....KPPPPPPK..BK",
				"...KPpPYYPpPK.BK",
				"..KPPpPPPPpPPKBK",
				"..KSKPPYYPPKS.K.",
				"...KKpPPPPpKK...",
				"...KpPPPPPPpK...",
				"...Kbb.KK.bbK...",
				"...KKK....KKK...",
			])
		"mage_1":
			return PackedStringArray([
				"......KK........",
				".....KPPK.......",
				"....KPPpPK...KK.",
				"...KPPYYPPK.KWWK",
				"..KKPPPPPPPPKCCK",
				".KPPpYYYYYYpPPcK",
				"...KKSSWSSWSKKBK",
				"...KKSsSSsSKK.BK",
				"....KPPPPPPK..BK",
				"...KPpPYYPpPK.BK",
				"..KPPpPPPPpPPKBK",
				"..KSKPPYYPPKS.K.",
				"...KKpPPPPpKK...",
				"..KpPP.KK.PPpK..",
				"..KbbK....KbbK..",
				"..KKK......KKK..",
			])

		# === SHADOW ROGUE ===
		"rogue_0":
			return PackedStringArray([
				".....KKKKKK.....",
				"....KQQQQQQK....",
				"...KQQqQQqQQK...",
				"...KQSSSSSSQK...",
				"...KQSWSSWSQK...",
				"...KRRRRRRRRK...",
				"...KRRrRRrRRK.K.",
				"..KKQQYYYYQQKKLK",
				".KQQKQBBBBQKK.K.",
				".KQS.KQQQQK.SK..",
				"..KK.KqQQqK..K..",
				".....Kq..qK.....",
				".....Kbb.bbK....",
				".....KKK.KKK....",
				"................",
				"................",
			])
		"rogue_1":
			return PackedStringArray([
				"................",
				".....KKKKKK.....",
				"....KQQQQQQK....",
				"...KQQqQQqQQK...",
				"...KQSSSSSSQK...",
				"...KQSWSSWSQK...",
				"...KRRRRRRRRK...",
				"...KRRrRRrRRK.K.",
				"..KKQQYYYYQQKKLK",
				".KQQKQBBBBQKK.K.",
				".KQS.KQQQQK.SK..",
				"..KK.Kq..qK..K..",
				"....Kbb..bbK....",
				"....KKK..KKK....",
				"................",
				"................",
			])

		# === SUN PALADIN ===
		"paladin_0":
			return PackedStringArray([
				".....KYYYYK.....",
				"....KYWWWWYK..K.",
				"...KYYGGGGYYK.YK",
				"...KGLKKKKLGK.YK",
				"...KGGWGGWGGK.LK",
				"...KGGDDDDGGK.BK",
				"..KKWWYYYYWWKKBK",
				".KYYKKWWWWKK.KBK",
				".KWWYKYYYYWK..K.",
				".KYYWKGWWGGK....",
				"..KKK.KYYGK.....",
				"......KGGGK.....",
				"......KGG.GGK...",
				"......Kyy.yyK...",
				"......KKK.KKK...",
				"................",
			])
		"paladin_1":
			return PackedStringArray([
				"................",
				".....KYYYYK.....",
				"....KYWWWWYK..K.",
				"...KYYGGGGYYK.YK",
				"...KGLKKKKLGK.YK",
				"...KGGWGGWGGK.LK",
				"...KGGDDDDGGK.BK",
				"..KKWWYYYYWWKKBK",
				".KYYKKWWWWKK.KBK",
				".KWWYKYYYYWK..K.",
				".KYYWKGWWGGK....",
				"..KKK.KYYGK.....",
				".....KGG.GGK....",
				".....Kyy.yyK....",
				".....KKK.KKK....",
				"................",
			])

		# === ENEMIES ===
		"goblin_0":
			return PackedStringArray([
				"................",
				"....KKKKKKK.....",
				"..KKNNNNNNNKK...",
				".KNnNNNNNNNnnK..",
				"..KKNRNNNRNKK...",
				"...KNNsKKsNNK...",
				"....KNNNNNK..K..",
				"...KBBBBBBBK.LK.",
				"..KNNKBBBBKNK.K.",
				"...KKnBBBBnKK...",
				"....Knn..nnK....",
				"....Kbb..bbK....",
				"....KKK..KKK....",
				"................",
				"................",
				"................",
			])
		"goblin_1":
			return PackedStringArray([
				"................",
				"................",
				"....KKKKKKK.....",
				"..KKNNNNNNNKK...",
				".KNnNNNNNNNnnK..",
				"..KKNRNNNRNKK...",
				"...KNNsKKsNNK...",
				"....KNNNNNK..K..",
				"...KBBBBBBBK.LK.",
				"..KNNKBBBBKNK.K.",
				"...KKnBBBBnKK...",
				"...Knn....nnK...",
				"...Kbb....bbK...",
				"...KKK....KKK...",
				"................",
				"................",
			])
		"skeleton_0":
			return PackedStringArray([
				"................",
				".....KKKKKK.....",
				"....KWWWWWWK....",
				"...KWWEEEEWWK...",
				"...KWKKWWKKWK...",
				"...KWWKWWKWWK...",
				"....KWKKKKWK....",
				".....KWKKWK.....",
				"...KWWWWWWWWK...",
				"..KWK.WKKW.KWK..",
				"...K..KEEK..K...",
				".....KW..WK.....",
				".....KE..EK.....",
				"....KKK..KKK....",
				"................",
				"................",
			])
		"skeleton_1":
			return PackedStringArray([
				".....KKKKKK.....",
				"....KWWWWWWK....",
				"...KWWEEEEWWK...",
				"...KWKKWWKKWK...",
				"...KWWKWWKWWK...",
				"....KWKKKKWK....",
				".....KWKKWK.....",
				"...KWWWWWWWWK...",
				"..KWK.WKKW.KWK..",
				"...K..KEEK..K...",
				"....KW....WK....",
				"....KE....EK....",
				"...KKK....KKK...",
				"................",
				"................",
				"................",
			])
		"orc_0":
			return PackedStringArray([
				"...KKKK..KKKK...",
				"..KDDDDKKDDDDK..",
				".KDnnNNNNNNnnDK.",
				".KDNnRNNNNRnNDK.",
				".KNNNKKKKKKNNNK.",
				".KNWKWWNNWWKWNK.",
				"KKDDGGGGGGGGDDKK",
				"KDDNGGYYYYGGNDDK",
				"KNNDDGGBBGGDDNNK",
				"KNNDDGGBBGGDDNNK",
				".KKKDDGGGGDDKKK.",
				"..KDDDnKKnDDDK..",
				"..KDDDK..KDDDK..",
				"..KbbbK..KbbbK..",
				"..KKKKK..KKKKK..",
				"................",
			])
		"orc_1":
			return PackedStringArray([
				"................",
				"...KKKK..KKKK...",
				"..KDDDDKKDDDDK..",
				".KDnnNNNNNNnnDK.",
				".KDNnRNNNNRnNDK.",
				".KNNNKKKKKKNNNK.",
				".KNWKWWNNWWKWNK.",
				"KKDDGGGGGGGGDDKK",
				"KDDNGGYYYYGGNDDK",
				"KNNDDGGBBGGDDNNK",
				"KNNDDGGBBGGDDNNK",
				".KKKDDGGGGDDKKK.",
				".KDDDn....nDDDK.",
				".KbbbK....KbbbK.",
				".KKKKK....KKKKK.",
				"................",
			])
		"wraith_0":
			return PackedStringArray([
				".....KKKKKK.....",
				"....KpPPPPpK....",
				"...KpPppppPpK...",
				"..KppPKKKKppPK..",
				"..KppKCKKCKppK..",
				"..KpppKKKKpppK..",
				"..KppppppppppK..",
				".KppPPppppPPppK.",
				".KppPPppppPPppK.",
				".KppppppppppppK.",
				"..KpppPpppPppK..",
				"..KpP.KppK.PpK..",
				"...K..KppK..K...",
				".......KK.......",
				"................",
				"................",
			])
		"wraith_1":
			return PackedStringArray([
				"................",
				".....KKKKKK.....",
				"....KpPPPPpK....",
				"...KpPppppPpK...",
				"..KppPKKKKppPK..",
				"..KppKCKKCKppK..",
				"..KpppKKKKpppK..",
				"..KppppppppppK..",
				".KppPPppppPPppK.",
				".KppPPppppPPppK.",
				"..KppppppppppK..",
				"..KpPKpPPpKpPK..",
				"..K..K.KK.K..K..",
				"................",
				"................",
				"................",
			])

		# === BOSSES ===
		"boss_goblin_0":
			return PackedStringArray([
				"..K.K.KK.K.K....",
				"..KYYKYYKYYK....",
				"..KYYYYYYYYK....",
				".KKNNNNNNNNKK...",
				"KNnNRNNNNRNnNK..",
				".KNNNKKKKNNNK...",
				".KNWKWNNWKWKNK..",
				"KKRRRRRRRRRRKKK.",
				"KRRNYYYYYYYYRRK.",
				"KNNRBBBBBBBBNNK.",
				".KKKRRRRRRRRKK..",
				"..KnnnKKKKnnnK..",
				"..KnnnK..KnnnK..",
				"..KbbbK..KbbbK..",
				"..KKKKK..KKKKK..",
				"................",
			])
		"boss_goblin_1":
			return PackedStringArray([
				"................",
				"..K.K.KK.K.K....",
				"..KYYKYYKYYK....",
				"..KYYYYYYYYK....",
				".KKNNNNNNNNKK...",
				"KNnNRNNNNRNnNK..",
				".KNNNKKKKNNNK...",
				".KNWKWNNWKWKNK..",
				"KKRRRRRRRRRRKKK.",
				"KRRNYYYYYYYYRRK.",
				"KNNRBBBBBBBBNNK.",
				".KKKRRRRRRRRKK..",
				".KnnnK....KnnnK.",
				".KbbbK....KbbbK.",
				".KKKKK....KKKKK.",
				"................",
			])
		"boss_reaper_0":
			return PackedStringArray([
				"....KKKKKK...KK.",
				"...KQQQQQQK.KLLK",
				"..KQWWWWWWQK.KLK",
				"..KQWKKWKKQK..BK",
				"..KQWWKWWQQK..BK",
				".KKQQKKKKQQKK.BK",
				"KQQQQPYYPQQQQKBK",
				"KQQQPPYYPPQQQKBK",
				"KQ.KQQPPQQK.QKBK",
				"...KQQQQQQK..KBK",
				"..KQQpPPpQQK..K.",
				"..KQQpPPpQQK....",
				"..KQQK..KQQK....",
				"..KKK....KKK....",
				"................",
				"................",
			])
		"boss_reaper_1":
			return PackedStringArray([
				".............KK.",
				"....KKKKKK..KLLK",
				"...KQQQQQQK..KLK",
				"..KQWWWWWWQK..BK",
				"..KQWKKWKKQK..BK",
				"..KQWWKWWQQK..BK",
				".KKQQKKKKQQKK.BK",
				"KQQQQPYYPQQQQKBK",
				"KQQQPPYYPPQQQKBK",
				"KQ.KQQPPQQK.QKBK",
				"...KQQQQQQK..KBK",
				".KQQQpPPpQQQK.K.",
				".KQQ.K..K.QQK...",
				".KKK......KKK...",
				"................",
				"................",
			])
		"boss_overlord_0":
			return PackedStringArray([
				".KW..KKKK..WK...",
				".KLKRRRRRRKLK...",
				"..KRRRRRRRRK..K.",
				".KKDDDDDDDDKK.OK",
				".KDDRRRRRRDDK.YK",
				".KDDYKKKKYDDK.BK",
				"KKRRRRYYYYRRKKBK",
				"KRRRDDGGGGDDRRBK",
				"KRRDGGYYYYGGDRRK",
				"KRRDGGYYYYGGDRRK",
				".KKKDDGGGGDDKKK.",
				"..KRRRKKKKRRRK..",
				"..KRRRK..KRRRK..",
				"..KDDDKK.KDDDK..",
				"..KKKKK..KKKKK..",
				"................",
			])
		"boss_overlord_1":
			return PackedStringArray([
				"................",
				".KW..KKKK..WK...",
				".KLKRRRRRRKLK...",
				"..KRRRRRRRRK..K.",
				".KKDDDDDDDDKK.OK",
				".KDDRRRRRRDDK.YK",
				".KDDYKKKKYDDK.BK",
				"KKRRRRYYYYRRKKBK",
				"KRRRDDGGGGDDRRBK",
				"KRRDGGYYYYGGDRRK",
				"KRRDGGYYYYGGDRRK",
				".KKKDDGGGGDDKKK.",
				".KRRRK....KRRRK.",
				".KDDDK....KDDDK.",
				".KKKKK....KKKKK.",
				"................",
			])

		# === CHESTS & PORTAL ===
		"chest_closed":
			return PackedStringArray([
				"..KKKKKKKKKKKK..",
				".KBBBBBBBBBBBBK.",
				"KBBYYYYYYYYYYBBK",
				"KBBBBBBBBBBBBBBK",
				"KYYYYYYWWYYYYYYK",
				"KBBBBBYYYYBBBBBK",
				"KbBBBBYKKYBBBBbK",
				"KbBBBBYYYYBBBBbK",
				"KbbbbbbbbbbbbbbK",
				"KyyyyyyyyyyyyyyK",
				".KKKKKKKKKKKKKK.",
			])
		"chest_boss":
			return PackedStringArray([
				"..KKKKKKKKKKKK..",
				".KRRRRRRRRRRRRK.",
				"KRRYYYYYYYYYYRRK",
				"KRRRRRRRRRRRRRRK",
				"KYYYYYYCCYYYYYYK",
				"KRRRRRYYYYRRRRRK",
				"KrRRRRYWWYRRRRrK",
				"KrRRRRYYYYRRRRrK",
				"KrrrrrrrrrrrrrrK",
				"KyyyyyyyyyyyyyyK",
				".KKKKKKKKKKKKKK.",
			])
		"chest_open":
			return PackedStringArray([
				"..KKKKKKKKKKKK..",
				".KbbbbbbbbbbbbK.",
				"KbKKKKKKKKKKKKbK",
				"KbKyyyyYYYYyyKbK",
				"KYYYYYWWYYYYYYYK",
				"KBBBBBYYYYBBBBBK",
				"KbBBBBBBBBBBBBbK",
				"KbbbbbbbbbbbbbbK",
				"KyyyyyyyyyyyyyyK",
				".KKKKKKKKKKKKKK.",
			])
		"portal_0":
			return PackedStringArray([
				"....KKKKKKKK....",
				"..KKCCCCCCCCKK..",
				".KCCWWWWWWWWCCK.",
				".KCWWPPCCPPWWCK.",
				"KCWPPCCCCCCPPWCK",
				"KCWPCWWWWWWCPWCK",
				"KCWPCWCCCCWCPWCK",
				"KCWPCWCPPCWCPWCK",
				"KCWPCWCPPCWCPWCK",
				"KCWPCWCCCCWCPWCK",
				"KCWPCWWWWWWCPWCK",
				"KCWPPCCCCCCPPWCK",
				".KCWWPPCCPPWWCK.",
				".KCCWWWWWWWWCCK.",
				"..KKCCCCCCCCKK..",
				"....KKKKKKKK....",
			])
		"portal_1":
			return PackedStringArray([
				"....KKKKKKKK....",
				"..KKPPPPPPPPKK..",
				".KPPCCCCCCCCPPK.",
				".KPCCWWWWWWCCPK.",
				"KPCWWPPWWPPWWCPK",
				"KPCWPPCCCCPPWCPK",
				"KPCWPCWWWWCPWCPK",
				"KPCWPCCWWCCPWCPK",
				"KPCWPCCWWCCPWCPK",
				"KPCWPCWWWWCPWCPK",
				"KPCWPPCCCCPPWCPK",
				"KPCWWPPWWPPWWCPK",
				".KPCCWWWWWWCCPK.",
				".KPPCCCCCCCCPPK.",
				"..KKPPPPPPPPKK..",
				"....KKKKKKKK....",
			])

		# === PICKUPS & PROJECTILES ===
		"coin":
			return PackedStringArray([
				"..KKKK..",
				".KYYYYK.",
				"KYWYYyYK",
				"KYYyYyYK",
				"KYYyYyYK",
				"KYYYYyYK",
				".KyyyyK.",
				"..KKKK..",
			])
		"heart":
			return PackedStringArray([
				".KK..KK.",
				"KRRKKRRK",
				"KRWWRRRK",
				"KRRRRrRK",
				".KRRrrK.",
				"..KrrK..",
				"...KK...",
			])
		"gem_cyan":
			return PackedStringArray([
				"...KK...",
				"..KCCK..",
				".KCWWCK.",
				"KCWCCcCK",
				"KCCcccCK",
				".KcccCK.",
				"..KccK..",
				"...KK...",
			])
		"gem_gold":
			return PackedStringArray([
				"...KK...",
				"..KYYK..",
				".KYWWYK.",
				"KYWYYyYK",
				"KYYyyyYK",
				".KyyyYK.",
				"..KyyK..",
				"...KK...",
			])
		"gem_purple":
			return PackedStringArray([
				"...KK...",
				"..KPPK..",
				".KPWWPK.",
				"KPWPPpPK",
				"KPPpppPK",
				".KpppPK.",
				"..KppK..",
				"...KK...",
			])
		"axe":
			return PackedStringArray([
				"...KK...",
				".KLLLLK.",
				"KLLWWGLK",
				"KGGGBGDK",
				".KDDbDK.",
				"...KBK..",
				"...KbK..",
				"...KK...",
			])
		"arrow":
			return PackedStringArray([
				"......KLK.",
				"KKKBBBBBLL",
				"..KBBBBBLL",
				"......KLK.",
			])
		"firebolt":
			return PackedStringArray([
				"..KK..",
				".KOOK.",
				"KOWYOK",
				"KOYROK",
				".KRRK.",
				"..KK..",
			])
		"slash":
			return PackedStringArray([
				"..KLLK..",
				".KWWWWK.",
				"KWWLLGGK",
				"KLLGG..K",
				".KKK....",
			])
		"dagger":
			return PackedStringArray([
				"......KK..",
				"KKK..KLLK.",
				".KYYKWWWWK",
				"KKK..KGGK.",
				"......KK..",
			])
		"hammer":
			return PackedStringArray([
				".KKKKKK.",
				"KYYYYYYK",
				"KYWWWWYK",
				"KyyyyyyK",
				"..KBBK..",
				"..KBBK..",
				"..KbBK..",
				"..KKKK..",
			])
		"bone":
			return PackedStringArray([
				".KK..KK.",
				"KWWKKWWK",
				".KWWWWK.",
				"KWWKKWWK",
				".KK..KK.",
			])
		"wolf_0":
			return PackedStringArray([
				"................",
				"....KK....KK....",
				"...KGGK..KGGK...",
				"..KGGGGKKGGGGK..",
				"..KGGRRKKRRGGK..",
				".KKGGGGGGGGGGKK.",
				".KGGGWGGGGWGGGK.",
				".KGGGKKKKKKGGGK.",
				"..KGGGGGGGGGGK..",
				"..KGGKGGGKGGGK..",
				"...KK.KKKK.KK...",
				"....K..KK..K....",
				"................",
				"................",
				"................",
				"................",
			])
		"wolf_1":
			return PackedStringArray([
				"................",
				"................",
				"....KK....KK....",
				"...KGGK..KGGK...",
				"..KGGGGKKGGGGK..",
				"..KGGRRKKRRGGK..",
				".KKGGGGGGGGGGKK.",
				".KGGGWGGGGWGGGK.",
				".KGGGKKKKKKGGGK.",
				"..KGGGGGGGGGGK..",
				"..KK.KGGGK.KK...",
				"...K..KKKK..K...",
				"................",
				"................",
				"................",
				"................",
			])
		"drowned_0":
			return PackedStringArray([
				"................",
				".....KKKKKK.....",
				"....KccccccK....",
				"...KcCeeeeCcK...",
				"...KccKKKKccK...",
				"...KcKWKKWKcK...",
				"....KcKKKKcK....",
				"...KccccccccK...",
				"..KcNNNccNNNcK..",
				"..KccNNccNNccK..",
				"...KccKKKKccK...",
				"...KccK..KccK...",
				"....KK....KK....",
				"................",
				"................",
				"................",
			])
		"drowned_1":
			return PackedStringArray([
				"................",
				"................",
				".....KKKKKK.....",
				"....KccccccK....",
				"...KcCeeeeCcK...",
				"...KccKKKKccK...",
				"...KcKWKKWKcK...",
				"....KcKKKKcK....",
				"..KccccccccccK..",
				"..KcNNNccNNNcK..",
				"...KccK..KccK...",
				"...KKK....KKK...",
				"................",
				"................",
				"................",
				"................",
			])
		"cultist_0":
			return PackedStringArray([
				"................",
				".....KKKKKK.....",
				"....KPPPPPPK....",
				"...KPPYYYYPPK...",
				"...KPPYKKYPPK...",
				"...KPPPKKPPPK...",
				"....KPPPPPPK....",
				"...KPPPPPPPPK...",
				"..KPYYPPPPYYPK..",
				"..KPPPPKKPPPPK..",
				"...KPPPKKPPPK...",
				"...KPPK..KPPK...",
				"....KK....KK....",
				"................",
				"................",
				"................",
			])
		"cultist_1":
			return PackedStringArray([
				"................",
				"................",
				".....KKKKKK.....",
				"....KPPPPPPK....",
				"...KPPYYYYPPK...",
				"...KPPYKKYPPK...",
				"...KPPPKKPPPK...",
				"...KPPPPPPPPK...",
				"..KPYYPPPPYYPK..",
				"..KPPPPPPPPPPK..",
				"...KPPK..KPPK...",
				"...KKK....KKK...",
				"................",
				"................",
				"................",
				"................",
			])
		"boss_wyrm_0":
			return PackedStringArray([
				"KK...........KK.",
				"KCCK.......KCCK.",
				".KCCKKKKKKKCCK..",
				"..KCCCCCCCCCK...",
				".KKCWWCCCWWCCKK.",
				"KCCCWcCCcCWcCCCK",
				"KCCCCKKCCKKCCCCK",
				".KCCCKCCCCcCCCK.",
				"..KCCCCCCCCCCK..",
				"..KCCCKKKKKCCK..",
				"...KCCK..KCCK...",
				"...KWWK..KWWK...",
				"....KK....KK....",
				"................",
				"................",
				"................",
			])
		"boss_wyrm_1":
			return PackedStringArray([
				"................",
				"KK...........KK.",
				"KCCK.......KCCK.",
				".KCCKKKKKKKCCK..",
				"..KCCCCCCCCCK...",
				".KKCWWCCCWWCCKK.",
				"KCCCWcCCcCWcCCCK",
				"KCCCCKKCCKKCCCCK",
				".KCCCKCCCCcCCCK.",
				"..KCCCKKKKKCCK..",
				"..KCCK....KCCK..",
				"..KWWK....KWWK..",
				"...KK......KK...",
				"................",
				"................",
				"................",
			])
		"boss_leviathan_0":
			return PackedStringArray([
				"..KK......KK....",
				".KccK....KccK...",
				"KcNNKKKKKKccK...",
				"KNNNccccccNNKK..",
				"KNcNNccccNNcNNK.",
				"KNNNWWCCWWNNNNK.",
				"KKNNNNKKNNNNNKK.",
				".KNNNNccNNNNNK..",
				"..KNNNccNNNNK...",
				"..KNNKKKKNNNK...",
				"...KNKK..KKNK...",
				"...KccK..KccK...",
				"....KK....KK....",
				"................",
				"................",
				"................",
			])
		"boss_leviathan_1":
			return PackedStringArray([
				"................",
				"..KK......KK....",
				".KccK....KccK...",
				"KcNNKKKKKKccK...",
				"KNNNccccccNNKK..",
				"KNcNNccccNNcNNK.",
				"KNNNWWCCWWNNNNK.",
				"KKNNNNKKNNNNNKK.",
				".KNNNNccNNNNNK..",
				"..KNNKKKKNNNK...",
				"..KNKK....KKNK..",
				"..KccK....KccK..",
				"...KK......KK...",
				"................",
				"................",
				"................",
			])
		"boss_lich_0":
			return PackedStringArray([
				"...KYYYYYYK.....",
				"..KYPPPPPPYK....",
				"..KPPWWWWPPK....",
				".KKPPWKKWPPKK...",
				".KPPPWWWWPPPK...",
				"KKPPPKKKKPPPKK..",
				"KPPPYYYYYYPPPPK.",
				"KPPPPPPPPPPPPPK.",
				".KKPPYYYYPPKK...",
				"..KPPPKKPPPK....",
				"..KPPK..KPPK....",
				"..KYYK..KYYK....",
				"...KK....KK.....",
				"................",
				"................",
				"................",
			])
		"boss_lich_1":
			return PackedStringArray([
				"................",
				"...KYYYYYYK.....",
				"..KYPPPPPPYK....",
				"..KPPWWWWPPK....",
				".KKPPWKKWPPKK...",
				".KPPPWWWWPPPK...",
				"KKPPPKKKKPPPKK..",
				"KPPPYYYYYYPPPPK.",
				"KPPPPPPPPPPPPPK.",
				".KPPPKKKPPPPK...",
				".KPPK....KPPK...",
				".KYYK....KYYK...",
				"..KK......KK....",
				"................",
				"................",
				"................",
			])
		_:
			return PackedStringArray(["K"])
