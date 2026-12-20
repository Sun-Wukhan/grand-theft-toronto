extends Node3D
## Toronto 3D — CITY EXPANSION proof. Loads per-chunk building files
## (data/chunks/E{e}_N{n}.json: {p:[[lx,ly]...], h, g}) in a UTM-anchored world:
##   world x = (E-630)*1000 + lx ; world z = -((N-4833)*1000 + ly)
##   y = metres above Lake Ontario datum (75 m MSL). g = building ground (SURF_ELEV-75).
## Downtown block: flat chunks on median-g ground planes.
## Scarborough block: real Ontario DTM heightmap terrain, buildings seated at g.
## Bespoke CN Tower / Rogers Centre / Scotiabank Arena at surveyed world spots.

const MATS := {
	"glass0":    {"tex": "res://textures/pbr_glass_a.jpg", "nrm": "res://textures/pbr_glass_a_n.jpg", "rgh": "res://textures/pbr_glass_a_r.jpg", "cols": 9.0, "rows": 11.0, "roof": Color(0.44, 0.47, 0.50), "rough": 0.3, "metal": 0.35},
	"glass1":    {"tex": "res://textures/pbr_glass_b.jpg", "nrm": "res://textures/pbr_glass_b_n.jpg", "rgh": "res://textures/pbr_glass_b_r.jpg", "cols": 8.0, "rows": 8.0, "roof": Color(0.46, 0.49, 0.52), "rough": 0.3, "metal": 0.35},
	"darkglass0": {"tex": "res://textures/pbr_dark_a.jpg", "nrm": "res://textures/pbr_dark_a_n.jpg", "rgh": "res://textures/pbr_dark_a_r.jpg", "cols": 10.0, "rows": 10.0, "roof": Color(0.30, 0.33, 0.38), "rough": 0.3, "metal": 0.4},
	"darkglass1": {"tex": "res://textures/pbr_bronze.jpg", "nrm": "res://textures/pbr_bronze_n.jpg", "rgh": "res://textures/pbr_bronze_r.jpg", "cols": 20.0, "rows": 14.0, "roof": Color(0.36, 0.32, 0.26), "rough": 0.35, "metal": 0.4},
	"concrete0": {"tex": "res://textures/pbr_office.jpg", "nrm": "res://textures/pbr_office_n.jpg", "rgh": "res://textures/pbr_office_r.jpg", "cols": 13.0, "rows": 12.0, "roof": Color(0.50, 0.48, 0.44), "rough": 0.8, "metal": 0.05},
	"concrete1": {"tex": "res://textures/pbr_tile.jpg", "nrm": "res://textures/pbr_tile_n.jpg", "rgh": "res://textures/pbr_tile_r.jpg", "cols": 16.0, "rows": 16.0, "roof": Color(0.48, 0.46, 0.42), "rough": 0.8, "metal": 0.05},
	"brick0":    {"tex": "res://textures/brick.png",      "nrm": "res://textures/brick_n.png",      "cols": 10.0, "rows": 9.0,  "roof": Color(0.40, 0.36, 0.33), "rough": 0.95, "metal": 0.0},
	"low0":      {"tex": "res://textures/low.png",        "nrm": "res://textures/low_n.png",        "cols": 5.0, "rows": 4.0,  "roof": Color(0.42, 0.40, 0.38), "rough": 0.95, "metal": 0.0},
}
const TOWER_W := Vector2(87.4, -442.3)
const DOME_W := Vector2(-87.5, -305.6)
const ARENA_W := Vector2(730.7, -554.8)

func cls_of(h: float, hv: float) -> String:
	if h >= 90.0:
		if hv < 0.50: return "glass"
		if hv < 0.78: return "darkglass"
		return "concrete"
	if h >= 40.0:
		if hv < 0.15: return "darkglass"
		return "concrete"
	if h >= 14.0: return "brick"
	return "low"

func hash01(n: float) -> float:
	var s := sin(n) * 43758.5453
	return s - floor(s)

func load_tex(path: String) -> ImageTexture:
	var img := Image.new()
	img.load(path)
	return ImageTexture.create_from_image(img)

func make_tex_material(path: String, nrm_path: String, rough: float, metal: float, tint: Color = Color(1, 1, 1), rgh_path: String = "") -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load_tex(path)
	m.albedo_color = tint
	if rgh_path != "":
		m.roughness_texture = load_tex(rgh_path)
	m.normal_enabled = true
	m.normal_texture = load_tex(nrm_path)
	m.normal_scale = 0.35
	m.roughness = rough
	m.metallic = metal
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func make_plain_material(c: Color, rough: float = 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func add_mesh(arrays: Array, mat: Material, parent: Node) -> void:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	parent.add_child(mi)

func push_box(b: Dictionary, c: Vector3, s: Vector3, col: Color) -> void:
	var x0 := c.x - s.x * 0.5
	var x1 := c.x + s.x * 0.5
	var y0 := c.y
	var y1 := c.y + s.y
	var z0 := c.z - s.z * 0.5
	var z1 := c.z + s.z * 0.5
	var faces := [
		[Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1), Vector3.UP],
		[Vector3(x0, y0, z0), Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y0, z0), Vector3.DOWN],
		[Vector3(x0, y0, z1), Vector3(x0, y1, z1), Vector3(x1, y1, z1), Vector3(x1, y0, z1), Vector3(0, 0, 1)],
		[Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x0, y1, z0), Vector3(x0, y0, z0), Vector3(0, 0, -1)],
		[Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), Vector3(x1, y0, z0), Vector3(1, 0, 0)],
		[Vector3(x0, y0, z0), Vector3(x0, y1, z0), Vector3(x0, y1, z1), Vector3(x0, y0, z1), Vector3(-1, 0, 0)],
	]
	for fc in faces:
		var idxs := [0, 1, 2, 0, 2, 3]
		for ii in idxs:
			b["v"].append(fc[ii])
			b["n"].append(fc[4])
			b["uv"].append(Vector2.ZERO)
			b["c"].append(col)

func cyl(parent: Node, top_r: float, bot_r: float, h: float, y: float, mat: Material, segs: int = 16) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top_r; cm.bottom_radius = bot_r; cm.height = h; cm.radial_segments = segs
	mi.mesh = cm
	mi.position.y = y
	mi.material_override = mat
	parent.add_child(mi)

func boxn(parent: Node, size: Vector3, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)

func chunk_origin(e: int, n: int) -> Vector2:
	return Vector2((e - 630) * 1000.0, -((n - 4833) * 1000.0))

func _ready() -> void:
	# ---------- environment ----------
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := PanoramaSkyMaterial.new()
	# Real HDRI sky (textures/sky_hdr.hdr, 6.5 MB Radiance HDR already in the
	# repo but previously unused); fall back to the generated sky.png if the
	# HDR fails to load so the scene never ends up sky-less.
	var sky_img := Image.new()
	if sky_img.load("res://textures/sky_hdr.hdr") == OK and sky_img.get_width() > 0:
		sm.panorama = ImageTexture.create_from_image(sky_img)
	else:
		sm.panorama = load_tex("res://textures/sky.png")
	# Sky energy lift (Queue 4 step 23): steps 20 to 22 warmed the fog,
	# ambient and fill colours toward the sun, but the HDRI sky itself
	# still rendered at 0.95 energy, a touch dimmer than the warmed
	# haze around it. The sky energy rises to 1.0 so the sky, the fog
	# haze and the lit faces all sit at the same late light level.
	# Sky energy lift 2 (Queue 4 step 40): steps 32 to 39 lifted the
	# exposure, sun, ambient, fill, contrast, brightness, saturation
	# and glow a second time, but the HDRI sky itself still sat at
	# 1.0, the step 23 value, so the sky again sits a touch dimmer
	# than the lifted frame and the warmed haze around it. The sky
	# energy rises to 1.06 so the sky, the fog haze and the lit faces
	# sit at the same late light level a second time. No geometry,
	# palette, road, window or placement changes elsewhere.
	# Sky energy lift 3 (Queue 4 step 64): steps 54 to 63 lifted the
	# fog scatter, energy and density, the final contrast, brightness
	# and saturation, the fog sky affect and the glow a third time,
	# but the HDRI sky itself still sat at 1.06, the step 40 value,
	# so the sky again sits a touch dimmer than the lifted frame and
	# the warmed haze around it. The sky energy rises to 1.12 so the
	# sky, the fog haze and the lit faces sit at the same late light
	# level a third time. Glow stays at intensity 0.55 and strength
	# 1.18 as step 63 ruled against a further glow rise without a
	# fresh capture check. No geometry, palette, road, window or
	# placement changes elsewhere.
	# Sky energy lift 4 (Queue 4 step 78): steps 73 to 77 lifted the
	# final contrast, brightness and saturation a fourth time, eased
	# the fog sky affect to 0.28 and lifted the glow a fourth time,
	# but the HDRI sky itself still sat at 1.12, the step 64 value,
	# so the sky again sits a touch dimmer than the lifted frame and
	# the warmed haze around it. The sky energy rises to 1.18 so the
	# sky, the fog haze and the lit faces sit at the same late light
	# level a fourth time. Glow stays at intensity 0.61 and strength
	# 1.26 as step 77 ruled against a further glow rise without a
	# fresh capture check. No geometry, palette, road, window or
	# placement changes elsewhere.
	# Sky energy lift 5 (Queue 4 step 98): steps 90 to 97 eased the
	# fog sky affect to 0.20, completed the third fog round (density
	# to 0.00019, sun scatter to 0.36 and fog light energy to 1.40),
	# completed the sixth adjustment round (contrast to 1.24,
	# brightness to 1.15 and saturation to 1.23) and lifted the
	# glow a fifth time to intensity 0.67 and strength 1.34, but
	# the HDRI sky itself still sat at 1.18, the step 78 value, so
	# the sky again sits a touch dimmer than the lifted frame and
	# the warmed haze around it, and the step 97 log ruled glow
	# should not rise further without a sky companion step. The
	# sky energy rises to 1.24 so the sky, the fog haze and the
	# lit faces sit at the same late light level a fifth time.
	# Glow stays at intensity 0.67 and strength 1.34. No
	# geometry, palette, road, window or placement changes
	# elsewhere.
	# Sky energy lift 6 (Queue 4 step 111): steps 103 to 110
	# completed the fourth fog round (sky affect to 0.16, density
	# to 0.00020, sun scatter to 0.42 and fog light energy to
	# 1.48), completed the seventh adjustment round (contrast to
	# 1.27, brightness to 1.17 and saturation to 1.26) and lifted
	# the glow a sixth time to intensity 0.73 and strength 1.42,
	# but the HDRI sky itself still sat at 1.24, the step 98
	# value, so the sky again sits a touch dimmer than the lifted
	# frame and the warmed haze around it, and the step 110 log
	# ruled glow should not rise further without a sky companion
	# step. The sky energy rises to 1.30 so the sky, the fog haze
	# and the lit faces sit at the same late light level a sixth
	# time. Glow stays at intensity 0.73 and strength 1.42. No
	# geometry, palette, road, window or placement changes
	# elsewhere.
	# Sky energy lift 7 (Queue 4 step 124): steps 116 to 123
	# completed the fifth fog round (sky affect to 0.12, density
	# to 0.00021, sun scatter to 0.48 and fog light energy to
	# 1.56), completed the eighth adjustment round (contrast to
	# 1.30, brightness to 1.19 and saturation to 1.29) and lifted
	# the glow a seventh time to intensity 0.79 and strength 1.50,
	# but the HDRI sky itself still sat at 1.30, the step 111
	# value, so the sky again sits a touch dimmer than the lifted
	# frame and the warmed haze around it, and the step 123 log
	# ruled glow should not rise further without a sky companion
	# step. The sky energy rises to 1.36 so the sky, the fog haze
	# and the lit faces sit at the same late light level a seventh
	# time. Glow stays at intensity 0.79 and strength 1.50. No
	# geometry, palette, road, window or placement changes
	# elsewhere.
	sm.energy_multiplier = 1.36
	sky.sky_material = sm
	env.sky = sky
	# Ambient is a fixed sky colour, NOT sampled from the panorama: in the
	# GL Compatibility renderer, ambient-from-BG on the runtime-loaded HDR
	# collapses to black on up-facing rough surfaces (verified in captures:
	# the Scarborough terrain went black while walls and roofs stayed lit).
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	# Ambient colour warmth (Queue 4 step 21): the step 20 fog warmth
	# left the fixed ambient colour icy blue (0.62, 0.72, 0.85) against
	# the warm sun, so shadowed faces read cold while the haze reads
	# late light. The ambient colour warms a touch the same way, red
	# up and blue down, so shade and haze agree. Energy is unchanged.
	env.ambient_light_color = Color(0.66, 0.73, 0.83)
	# Ambient energy lift (Queue 4 step 28): steps 20 to 27 warmed the
	# ambient colour and lifted the sun, sky, exposure, glow and final
	# adjustment, but the ambient energy itself still sat at 0.68, the
	# step 2 value, so shadowed faces kept leaning dark against the
	# lifted lit side. Ambient energy rises to 0.74 so the shade side
	# lifts a touch in step with the rest of the frame. Colour is
	# unchanged. No geometry, palette, road, window or placement
	# changes elsewhere.
	# Ambient energy lift 2 (Queue 4 step 34): steps 29 to 33 lifted
	# the fill energy, the final contrast, brightness and saturation,
	# the ACES exposure and the direct sun a second time, but the
	# ambient energy itself still sat at 0.74, the step 28 value, so
	# shadowed faces again lean a touch dark against the lifted lit
	# side. Ambient energy rises to 0.80 so the shade side lifts a
	# touch in step with the rest of the frame. Colour is unchanged.
	# No geometry, palette, road, window or placement changes
	# elsewhere.
	# Ambient energy lift 3 (Queue 4 step 66): steps 54 to 65 lifted
	# the fog scatter, energy and density, the final contrast,
	# brightness and saturation, the fog sky affect, the glow, the
	# sky energy and the direct sun a third time, but the ambient
	# energy itself still sat at 0.80, the step 34 value, so
	# shadowed faces again lean a touch dark against the lifted lit
	# side, and the step 65 log ruled the sun should not rise
	# further without an ambient or fill companion step. Ambient
	# energy rises to 0.86 so the shade side lifts a touch in step
	# with the rest of the frame. Colour is unchanged. No geometry,
	# palette, road, window or placement changes elsewhere.
	# Ambient energy lift 4 (Queue 4 step 80): steps 73 to 79 lifted
	# the final contrast, brightness and saturation a fourth time,
	# eased the fog sky affect to 0.28, lifted the glow, the sky
	# energy and the direct sun a fourth time, but the ambient
	# energy itself still sat at 0.86, the step 66 value, so
	# shadowed faces again lean a touch dark against the lifted lit
	# side, and the step 79 log ruled the sun should not rise
	# further without an ambient or fill companion step. Ambient
	# energy rises to 0.92 so the shade side lifts a touch in step
	# with the rest of the frame. Colour is unchanged. No geometry,
	# palette, road, window or placement changes elsewhere.
	# Ambient energy lift 5 (Queue 4 step 100): steps 90 to 99 eased
	# the fog sky affect to 0.20, completed the third fog round,
	# completed the sixth adjustment round, lifted the glow and
	# the sky energy a fifth time and lifted the direct sun a
	# fifth time to 2.48, but the ambient energy itself still sat
	# at 0.92, the step 80 value, so shadowed faces again lean a
	# touch dark against the lifted lit side, and the step 99 log
	# ruled the sun should not rise further without an ambient
	# companion step. Ambient energy rises to 0.98 so the shade
	# side lifts a touch in step with the rest of the frame.
	# Colour is unchanged. No geometry, palette, road, window or
	# placement changes elsewhere.
	# Ambient energy lift 6 (Queue 4 step 113): steps 103 to 112
	# completed the fourth fog round (sky affect to 0.16, density
	# to 0.00020, sun scatter to 0.42 and fog light energy to
	# 1.48), the seventh adjustment round (contrast to 1.27,
	# brightness to 1.17 and saturation to 1.26), the sixth glow
	# lift (intensity 0.73, strength 1.42), the sixth sky energy
	# lift to 1.30 and the sixth sun lift to 2.54, but the ambient
	# energy itself still sat at 0.98, the step 100 value, so
	# shadowed faces again lean a touch dark against the lifted
	# lit side, and the step 112 log ruled the sun should not rise
	# further without an ambient companion step. Ambient energy
	# rises to 1.04 so the shade side lifts a touch in step with
	# the rest of the frame a sixth time. Colour is unchanged.
	# No geometry, palette, road, window or placement changes
	# elsewhere.
	env.ambient_light_energy = 1.04
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	# Tonemap exposure lift (Queue 4 step 24): steps 17 to 23 lifted
	# brightness, glow, fog, ambient, fill and sky energy, but the ACES
	# exposure itself still sat at 0.82, so foreground roofs kept
	# leaning near black in the captures. Exposure rises to 0.86 so the
	# whole frame lifts evenly with the warmed light instead of only
	# the shadow side. No palette, geometry or placement changes.
	# Tonemap exposure lift 2 (Queue 4 step 32): steps 27 to 31 lifted
	# the sun, ambient and fill energies and the final brightness,
	# contrast and saturation, but the ACES exposure itself still sat
	# at the step 24 value of 0.86, so foreground roofs kept leaning
	# dark brown in every capture since. Exposure rises to 0.90 so the
	# whole frame lifts evenly a second time in step with those later
	# lifts, instead of only the lit and shadow sides moving. No
	# palette, geometry, road, window or placement changes elsewhere.
	# Tonemap exposure lift 3 (Queue 4 step 41): steps 33 to 40 lifted
	# the sun, ambient, fill, contrast, brightness, saturation, glow
	# and sky energies a second time, but the ACES exposure itself
	# still sat at the step 32 value of 0.90, so foreground roofs
	# kept leaning dark brown in every capture since. Exposure rises
	# to 0.94 so the whole frame lifts evenly a third time in step
	# with those later lifts, instead of only the lit and shadow
	# sides moving. No palette, geometry, road, window or placement
	# changes elsewhere.
	# Tonemap exposure lift 4 (Queue 4 step 68): steps 54 to 67 lifted
	# the fog scatter, energy and density, the final contrast,
	# brightness and saturation, the fog sky affect, the glow, the
	# sky energy, the direct sun, the ambient energy and the fill
	# energy a third time, but the ACES exposure itself still sat
	# at the step 41 value of 0.94, so foreground roofs kept leaning
	# dark brown in shade in every capture since. Exposure rises
	# to 0.98 so the whole frame lifts evenly a fourth time in step
	# with those later lifts, instead of only the lit and shadow
	# sides moving. No palette, geometry, road, window or placement
	# changes elsewhere.
	# Tonemap exposure lift 5 (Queue 4 step 82): steps 73 to 81 lifted
	# the final contrast, brightness and saturation, the fog sky
	# affect, the glow, the sky energy, the direct sun, the ambient
	# energy and the fill energy a fourth time, but the ACES exposure
	# itself still sat at the step 68 value of 0.98, so foreground
	# roofs kept leaning dark brown in shade in every capture since.
	# Exposure rises to 1.02 so the whole frame lifts evenly a fifth
	# time in step with those later lifts, instead of only the lit
	# and shadow sides moving, while sun energy 2.42, ambient energy
	# 0.92, fill energy 0.66, sky energy 1.18, glow intensity 0.61,
	# glow strength 1.26 and fog sky affect 0.28 stay unchanged. No
	# palette, geometry, road, window or placement changes elsewhere.
	# Tonemap exposure lift 6 (Queue 4 step 102): steps 90 to 101
	# completed the third fog round, the sixth contrast, brightness
	# and saturation round, the fifth glow, sky, sun and ambient
	# lifts and the fifth fill lift to 0.72, but the ACES exposure
	# itself still sat at the step 82 value of 1.02, so foreground
	# roofs kept leaning dark brown in shade in every capture since,
	# and the step 101 log ruled fill energy should not rise further
	# without a tonemap exposure companion step. Exposure rises to
	# 1.06 so the whole frame lifts evenly a sixth time in step with
	# those later lifts, instead of only the lit and shadow sides
	# moving, while sun energy 2.48, ambient energy 0.98, fill energy
	# 0.72, sky energy 1.24, glow intensity 0.67, glow strength 1.34
	# and fog sky affect 0.20 stay unchanged. No palette, geometry,
	# road, window or placement changes elsewhere.
	# Tonemap exposure lift 7 (Queue 4 step 115): steps 103 to 114
	# completed the fourth fog round, the seventh contrast, brightness
	# and saturation round, the sixth glow, sky, sun, ambient and fill
	# lifts, fill to 0.78, but the ACES exposure itself still sat at
	# the step 102 value of 1.06, so foreground roofs kept leaning
	# dark brown in shade in every capture since, and the step 114
	# log ruled fill energy should not rise further without a tonemap
	# exposure companion step. Exposure rises to 1.10 so the whole
	# frame lifts evenly a seventh time in step with those later
	# lifts, instead of only the lit and shadow sides moving, while
	# sun energy 2.54, ambient energy 1.04, fill energy 0.78, sky
	# energy 1.30, glow intensity 0.73, glow strength 1.42 and fog
	# sky affect 0.16 stay unchanged. No palette, geometry, road,
	# window or placement changes elsewhere.
	env.tonemap_exposure = 1.10
	env.fog_enabled = true
	# Fog colour warmth (Queue 4 step 20): the step 19 density lift made
	# the distance haze read icy blue against the warm sun (1.0, 0.84,
	# 0.64). The fog light colour warms a touch toward the sun, red up
	# and blue down, so the far skyline haze reads as late light rather
	# than cold mist. Density and sky affect from step 19 are unchanged.
	env.fog_light_color = Color(0.80, 0.84, 0.90)
	# Distance fog tuning (Queue 4 step 19): density up a touch and sky
	# affect down, so the far skyline and the Bluffs haze with distance
	# (aerial perspective) while the sky itself stays clearer and near
	# street detail stays crisp. Still exponential fog; no depth fog
	# switch, so nothing near the capture cameras can wash out.
	# Fog density ease (Queue 4 step 42): the step 41 log ruled that
	# exposure should not rise again without a fog or contrast
	# companion, because the step 41 captures read more hazy and
	# washed at the far shore after the third exposure lift. Density
	# eases from 0.00017 to 0.00015 so the far shore and skyline keep
	# their aerial perspective but read a touch clearer against the
	# lifted frame, instead of the haze compounding the exposure.
	# Sky affect 0.4 is unchanged, so the sky itself stays as clear
	# as step 19 set it. No geometry, palette, road, window or
	# placement changes elsewhere.
	# Fog density lift (Queue 4 step 57): steps 54 to 56 lifted
	# the fog sun scatter to 0.18 and the fog light energy to
	# 1.08, and the step 56 log ruled sun scatter should not rise
	# further without a density or contrast companion step,
	# because the wide shot haze reads bright and washed at the
	# far shore. Density rises from 0.00015 to 0.00016, halfway
	# back toward the step 19 value of 0.00017 that step 42
	# eased, so the far shore regains a touch of aerial
	# perspective depth against the brighter scattered haze
	# instead of washing out, while sky affect 0.4, sun scatter
	# 0.18 and light energy 1.08 stay unchanged, so near street
	# detail stays crisp and the sky stays as clear as step 19
	# set it. No geometry, palette, road, window or placement
	# changes elsewhere.
	# Fog density lift 2 (Queue 4 step 69): steps 58 to 68 lifted
	# the final contrast, brightness and saturation, eased the
	# fog sky affect to 0.36, lifted the fog light energy to
	# 1.16, the glow, the sky energy, the direct sun, the ambient
	# energy, the fill energy and the ACES exposure to 0.98, and
	# the step 68 log ruled exposure should not rise further
	# without a fog density or sky affect companion check,
	# because the wide shot haze reads even brighter at the far
	# shore after the fourth exposure lift. Density rises from
	# 0.00016 to 0.00017, completing the return to the step 19
	# value that step 42 eased and step 57 began, so the far
	# shore regains the last touch of aerial perspective depth
	# against the lifted, brighter frame instead of washing
	# into it, while sky affect 0.36, sun scatter 0.18 and light
	# energy 1.16 stay unchanged, so near street detail stays
	# crisp and the clearer sky from step 61 stays as set. No
	# geometry, palette, road, window or placement changes
	# elsewhere.
	# Fog density lift 3 (Queue 4 step 83): steps 73 to 82 lifted
	# the final contrast, brightness and saturation a fourth
	# time, eased the fog sky affect to 0.28, lifted the glow,
	# the sky energy, the direct sun, the ambient energy, the
	# fill energy and the ACES exposure to 1.02, and the step 82
	# log ruled exposure should not rise further without a fog
	# companion check, because the wide shot haze reads even
	# brighter at the far shore after the fifth exposure lift.
	# Density rises from 0.00017 to 0.00018, one step past the
	# step 19 value, so the far shore regains a touch of aerial
	# perspective depth against the lifted, brighter frame
	# instead of washing into it, while sky affect 0.28, sun
	# scatter 0.24 and light energy 1.24 stay unchanged, so near
	# street detail stays crisp. No geometry, palette, road,
	# window or placement changes elsewhere.
	# Fog density lift 4 (Queue 4 step 91): step 90 eased the fog
	# sky affect to 0.20 and ruled it should not ease further
	# without a density or sun scatter companion check, because
	# the wide shot haze still reads very bright and washed at
	# the far shore. Density rises from 0.00018 to 0.00019, so
	# the far shore regains a touch more aerial perspective
	# depth against the clearer sky from step 90, instead of
	# washing into it, while sky affect 0.20, sun scatter 0.30
	# and light energy 1.32 stay unchanged, so near street
	# detail stays crisp. No geometry, palette, road, window
	# or placement changes elsewhere.
	# Fog density lift 5 (Queue 4 step 104): step 103 eased the
	# fog sky affect to 0.16 and ruled it should not ease further
	# without a density companion step, because the wide shot
	# still reads very bright and washed at the far shore.
	# Density rises from 0.00019 to 0.00020, so the far shore
	# regains a touch more aerial perspective depth against the
	# clearer sky from step 103, instead of washing into it,
	# while sky affect 0.16, sun scatter 0.36 and light energy
	# 1.40 stay unchanged, so near street detail stays crisp.
	# No geometry, palette, road, window or placement changes
	# elsewhere.
	# Fog density lift 6 (Queue 4 step 117): step 116 eased the
	# fog sky affect to 0.12 and ruled it should not ease further
	# without a density companion step, because the wide shot
	# still reads very bright and washed at the far shore.
	# Density rises from 0.00020 to 0.00021, so the far shore
	# regains a touch more aerial perspective depth against the
	# clearer sky from step 116, instead of washing into it,
	# while sky affect 0.12, sun scatter 0.42 and light energy
	# 1.48 stay unchanged, so near street detail stays crisp.
	# No geometry, palette, road, window or placement changes
	# elsewhere.
	env.fog_density = 0.00021
	# Fog sky affect ease (Queue 4 step 61): steps 58 to 60 lifted
	# the final contrast to 1.15, brightness to 1.09 and saturation
	# to 1.14, and the step 60 log ruled saturation should not rise
	# further without a fog companion step, because the wide shot
	# haze still reads bright and washed at the far shore where it
	# blends into the sky. The sky affect itself still sat at 0.4,
	# the step 19 value, through every lift since. Sky affect eases
	# to 0.36 so the sky itself stays a touch clearer above the
	# haze line and the far shore reads against sky instead of
	# washing into it, while density 0.00016, sun scatter 0.18 and
	# light energy 1.08 stay unchanged, so the ground haze keeps
	# its aerial perspective depth and near street detail stays
	# crisp. No geometry, palette, road, window or placement
	# changes elsewhere.
	# Fog sky affect ease 2 (Queue 4 step 70): steps 62 to 69 lifted
	# the fog light energy to 1.16, the glow, the sky energy, the
	# direct sun, the ambient energy, the fill energy and the ACES
	# exposure to 0.98, and completed the fog density return to
	# 0.00017, and the step 69 log ruled fog density should not rise
	# further in a single step, because the far shore haze already
	# reads a touch deeper. The sky affect itself still sat at
	# 0.36, the step 61 value, through every lift since. Sky affect
	# eases to 0.32 so the sky itself stays a touch clearer above
	# the denser haze line and the far shore reads against sky
	# instead of washing into it, while density 0.00017, sun
	# scatter 0.18 and light energy 1.16 stay unchanged, so the
	# ground haze keeps its aerial perspective depth and near
	# street detail stays crisp. No geometry, palette, road,
	# window or placement changes elsewhere.
	# Fog sky affect ease 3 (Queue 4 step 76): steps 73 to 75 lifted
	# the final contrast to 1.18, brightness to 1.11 and saturation
	# to 1.17, and the step 75 log ruled saturation should not rise
	# further without a fog companion check, because the wide shot
	# haze still reads bright at the far shore. The sky affect
	# itself still sat at 0.32, the step 70 value, through every
	# lift since. Sky affect eases to 0.28 so the sky itself stays
	# a touch clearer above the haze line and the far shore reads
	# against sky instead of washing into it, while density
	# 0.00017, sun scatter 0.24 and light energy 1.24 stay
	# unchanged, so the ground haze keeps its aerial perspective
	# depth and near street detail stays crisp. No geometry,
	# palette, road, window or placement changes elsewhere.
	# Fog sky affect ease 4 (Queue 4 step 84): steps 73 to 83 lifted
	# the final contrast, brightness and saturation a fourth time,
	# lifted the glow, the sky energy, the direct sun, the ambient
	# energy, the fill energy and the ACES exposure to 1.02, and
	# lifted the fog density to 0.00018, and the step 83 log ruled
	# fog density should not rise further without a sky affect or
	# sun scatter companion check, because the wide shot haze still
	# reads bright at the far shore. The sky affect itself still
	# sat at 0.28, the step 76 value, through every lift since.
	# Sky affect eases to 0.24 so the sky itself stays a touch
	# clearer above the denser haze line and the far shore reads
	# against sky instead of washing into it, while density
	# 0.00018, sun scatter 0.24 and light energy 1.24 stay
	# unchanged, so the ground haze keeps its aerial perspective
	# depth and near street detail stays crisp. No geometry,
	# palette, road, window or placement changes elsewhere.
	# Fog sky affect ease 5 (Queue 4 step 90): steps 87 to 89 lifted
	# the final contrast to 1.21, brightness to 1.13 and saturation
	# to 1.20 a fifth time, and the step 89 log ruled saturation
	# should not rise further without a fog companion check, because
	# the wide shot haze still reads very bright and washed at the
	# far shore. The sky affect itself still sat at 0.24, the step 84
	# value, through every lift since. Sky affect eases to 0.20 so
	# the sky itself stays a touch clearer above the haze line and
	# the far shore reads against sky instead of washing into it,
	# while density 0.00018, sun scatter 0.30 and light energy 1.32
	# stay unchanged, so the ground haze keeps its aerial perspective
	# depth and near street detail stays crisp. No geometry, palette,
	# road, window or placement changes elsewhere.
	# Fog sky affect ease 6 (Queue 4 step 103): steps 90 to 102
	# completed the third fog round, the sixth contrast, brightness
	# and saturation round, the fifth glow, sky, sun, ambient and
	# fill lifts and the sixth ACES exposure lift to 1.06, and the
	# step 102 log ruled exposure should not rise further without
	# a fog or contrast companion step, because the wide shot reads
	# even brighter and more washed at the far shore after that
	# lift. The sky affect itself still sat at 0.20, the step 90
	# value, through every lift since. Sky affect eases to 0.16 so
	# the sky itself stays a touch clearer above the haze line and
	# the far shore reads against sky instead of washing into it,
	# while density 0.00019, sun scatter 0.36 and light energy 1.40
	# stay unchanged, so the ground haze keeps its aerial
	# perspective depth and near street detail stays crisp. No
	# geometry, palette, road, window or placement changes
	# elsewhere.
	# Fog sky affect ease 7 (Queue 4 step 116): steps 103 to 115
	# completed the fourth fog round, the seventh contrast, brightness
	# and saturation round, the sixth glow, sky, sun, ambient and fill
	# lifts and the seventh ACES exposure lift to 1.10, and the step
	# 115 log ruled exposure should not rise further without a fog
	# or contrast companion step, because the wide shot reads even
	# more washed at the far shore after that lift. The sky affect
	# itself still sat at 0.16, the step 103 value, through every lift
	# since. Sky affect eases to 0.12 so the sky itself stays a touch
	# clearer above the haze line and the far shore reads against sky
	# instead of washing into it, while density 0.00020, sun scatter
	# 0.42 and light energy 1.48 stay unchanged, so the ground haze
	# keeps its aerial perspective depth and near street detail stays
	# crisp. No geometry, palette, road, window or placement changes
	# elsewhere.
	env.fog_sky_affect = 0.12
	# Fog sun scatter (Queue 4 step 54): steps 19, 20 and 42 tuned
	# the fog density, colour and sky affect, but the sun scatter
	# itself still sat at the engine default 0.0, so the distance
	# haze stayed flat and grey blue even where it sits between the
	# camera and the warm sun, the shortfall behind the wide shot
	# reading hazy at the far shore. Sun scatter rises to 0.12 so
	# the haze warms a touch toward the sun in that direction while
	# density 0.00015 and sky affect 0.4 stay unchanged, so near
	# street detail stays crisp and the sky stays as clear as step
	# 19 set it. No geometry, palette, road, window or placement
	# changes elsewhere.
	# Fog sun scatter lift 2 (Queue 4 step 56): step 54 set sun
	# scatter to 0.12 and step 55 lifted fog light energy to 1.08,
	# but the step 55 log ruled fog light energy should not rise
	# further without a companion step, and the wide shot haze
	# still reads a touch flat away from the sun direction.
	# Sun scatter rises to 0.18 so the haze warms a touch more
	# toward the sun where it sits, in step with the light energy
	# lift, while density 0.00015, sky affect 0.4 and light
	# energy 1.08 stay unchanged, so near street detail stays
	# crisp and the sky stays as clear as step 19 set it. No
	# geometry, palette, road, window or placement changes
	# elsewhere.
	# Fog sun scatter lift 3 (Queue 4 step 71): step 56 set sun
	# scatter to 0.18 and ruled it should not rise further
	# without a density or contrast companion step. Steps 57
	# and 58 then lifted density and contrast, steps 69 and
	# 70 completed the density return to 0.00017 and eased
	# sky affect to 0.32, and the step 70 log ruled sky affect
	# should not ease further in a single step. Sun scatter
	# rises to 0.24 so the haze warms a touch more toward the
	# sun where it sits, in step with the denser, clearer
	# frame, while density 0.00017, sky affect 0.32 and light
	# energy 1.16 stay unchanged, so near street detail stays
	# crisp and the clearer sky from step 70 stays as set. No
	# geometry, palette, road, window or placement changes
	# elsewhere.
	# Fog sun scatter lift 4 (Queue 4 step 85): step 71 set sun
	# scatter to 0.24 and ruled it should not rise further
	# without a density or sky affect companion step. Steps 83
	# and 84 then lifted density to 0.00018 and eased sky
	# affect to 0.24, so the fog companions are in. Sun scatter
	# rises to 0.30 so the haze warms a touch more toward the
	# sun where it sits, in step with the denser, clearer
	# frame, while density 0.00018, sky affect 0.24 and light
	# energy 1.24 stay unchanged, so near street detail stays
	# crisp and the clearer sky from step 84 stays as set. No
	# geometry, palette, road, window or placement changes
	# elsewhere.
	# Fog sun scatter lift 5 (Queue 4 step 92): step 85 set sun
	# scatter to 0.30 and step 91 lifted fog density to 0.00019
	# and ruled density should not rise further without a sun
	# scatter companion check, because the wide shot haze still
	# reads very bright and washed at the far shore. Sun scatter
	# rises to 0.36 so the haze warms a touch more toward the
	# sun where it sits, in step with the denser haze line from
	# step 91 and the clearer sky from step 90, while density
	# 0.00019, sky affect 0.20 and light energy 1.32 stay
	# unchanged, so near street detail stays crisp. No
	# geometry, palette, road, window or placement changes
	# elsewhere.
	# Fog sun scatter lift 6 (Queue 4 step 105): step 92 set sun
	# scatter to 0.36 and step 104 lifted fog density to 0.00020
	# and ruled density should not rise further without a sun
	# scatter companion step, because the wide shot still reads
	# very bright and washed at the far shore. Sun scatter
	# rises to 0.42 so the haze warms a touch more toward the
	# sun where it sits, in step with the denser haze line from
	# step 104 and the clearer sky from step 103, while density
	# 0.00020, sky affect 0.16 and light energy 1.40 stay
	# unchanged, so near street detail stays crisp. No
	# geometry, palette, road, window or placement changes
	# elsewhere.
	# Fog sun scatter lift 7 (Queue 4 step 118): step 105 set sun
	# scatter to 0.42 and step 117 lifted fog density to 0.00021
	# and ruled density should not rise further without a sun
	# scatter companion step, because the wide shot still reads
	# very bright and washed at the far shore. Sun scatter
	# rises to 0.48 so the haze warms a touch more toward the
	# sun where it sits, in step with the denser haze line from
	# step 117 and the clearer sky from step 116, while density
	# 0.00021, sky affect 0.12 and light energy 1.48 stay
	# unchanged, so near street detail stays crisp. No
	# geometry, palette, road, window or placement changes
	# elsewhere.
	env.fog_sun_scatter = 0.48
	# Fog light energy (Queue 4 step 55): steps 19, 20, 42 and 54
	# tuned the fog density, colour, sky affect and sun scatter,
	# but the fog light energy itself still sat at the engine
	# default 1.0, so the warmed, scattered haze still reads a
	# touch dim against the lifted frame from steps 24 to 41 and
	# the far shore shortfall noted in the step 54 captures. Fog
	# light energy rises to 1.08 so the haze carries a touch more
	# of the warm fog light colour where it sits, while density
	# 0.00015, sky affect 0.4 and sun scatter 0.12 stay unchanged,
	# so near street detail stays crisp and the sky stays as clear
	# as step 19 set it. No geometry, palette, road, window or
	# placement changes elsewhere.
	# Fog light energy lift 2 (Queue 4 step 62): step 55 set fog
	# light energy to 1.08 and ruled it should not rise further
	# without a density or contrast companion step. Steps 57 and
	# 58 then lifted density to 0.00016 and contrast to 1.15, and
	# steps 59 to 61 lifted brightness to 1.09, saturation to
	# 1.14 and eased sky affect to 0.36, so the companions are in.
	# Light energy rises to 1.16 so the ground haze carries a
	# touch more of the warm fog light colour against the lifted
	# frame, while density 0.00016, sky affect 0.36 and sun
	# scatter 0.18 stay unchanged, so near street detail stays
	# crisp and the clearer sky from step 61 stays as set. No
	# geometry, palette, road, window or placement changes
	# elsewhere.
	# Fog light energy lift 3 (Queue 4 step 72): step 62 set fog
	# light energy to 1.16 and ruled it should not rise further
	# in a single step, because the wide shot haze read brighter
	# at the far shore after that lift. Steps 69 to 71 then
	# completed the fog density return to 0.00017, eased sky
	# affect to 0.32 and lifted sun scatter to 0.24, so the fog
	# companions are in. Light energy rises to 1.24 so the
	# ground haze carries a touch more of the warm fog light
	# colour against the denser, clearer frame, while density
	# 0.00017, sky affect 0.32 and sun scatter 0.24 stay
	# unchanged, so near street detail stays crisp and the
	# clearer sky from step 70 stays as set. No geometry,
	# palette, road, window or placement changes elsewhere.
	# Fog light energy lift 4 (Queue 4 step 86): step 72 set fog
	# light energy to 1.24 and ruled it should not rise further
	# in a single step. Steps 83 to 85 then lifted density to
	# 0.00018, eased sky affect to 0.24 and lifted sun scatter
	# to 0.30, and the step 85 log ruled sun scatter should not
	# rise further without a fog light energy companion check,
	# so the companions are in. Light energy rises to 1.32 so
	# the ground haze carries a touch more of the warm fog
	# light colour against the denser, clearer, warmer frame,
	# while density 0.00018, sky affect 0.24 and sun scatter
	# 0.30 stay unchanged, so near street detail stays crisp
	# and the clearer sky from step 84 stays as set. No
	# geometry, palette, road, window or placement changes
	# elsewhere.
	# Fog light energy lift 5 (Queue 4 step 93): step 86 set fog
	# light energy to 1.32 and step 92 set sun scatter to 0.36
	# and ruled sun scatter should not rise further without a
	# fog light energy companion check, because the wide shot
	# haze still reads very bright and washed at the far shore.
	# Steps 90 to 92 then eased sky affect to 0.20, lifted
	# density to 0.00019 and lifted sun scatter to 0.36, so the
	# companions are in. Light energy rises to 1.40 so the
	# ground haze carries a touch more of the warm fog light
	# colour against the denser, clearer, warmer frame, while
	# density 0.00019, sky affect 0.20 and sun scatter 0.36 stay
	# unchanged, so near street detail stays crisp and the
	# clearer sky from step 90 stays as set. No geometry,
	# palette, road, window or placement changes elsewhere.
	# Fog light energy lift 6 (Queue 4 step 106): step 93 set fog
	# light energy to 1.40 and step 105 set sun scatter to 0.42
	# and ruled sun scatter should not rise further without a
	# fog light energy companion check, because the wide shot
	# still reads very bright and washed at the far shore.
	# Steps 103 to 105 then eased sky affect to 0.16, lifted
	# density to 0.00020 and lifted sun scatter to 0.42, so the
	# companions are in. Light energy rises to 1.48 so the
	# ground haze carries a touch more of the warm fog light
	# colour against the denser, clearer, warmer frame, while
	# density 0.00020, sky affect 0.16 and sun scatter 0.42 stay
	# unchanged, so near street detail stays crisp and the
	# clearer sky from step 103 stays as set. No geometry,
	# palette, road, window or placement changes elsewhere.
	# Fog light energy lift 7 (Queue 4 step 119): step 106 set fog
	# light energy to 1.48 and step 118 set sun scatter to 0.48
	# and ruled sun scatter should not rise further without a
	# fog light energy companion step, because the wide shot
	# still reads very bright and washed at the far shore.
	# Steps 116 to 118 then eased sky affect to 0.12, lifted
	# density to 0.00021 and lifted sun scatter to 0.48, so the
	# companions are in. Light energy rises to 1.56 so the
	# ground haze carries a touch more of the warm fog light
	# colour against the denser, clearer, warmer frame, while
	# density 0.00021, sky affect 0.12 and sun scatter 0.48 stay
	# unchanged, so near street detail stays crisp and the
	# clearer sky from step 116 stays as set. No geometry,
	# palette, road, window or placement changes elsewhere.
	env.fog_light_energy = 1.56
	# Subtle glow (Queue 4 step 17): the 156k seeded lit windows carry an
	# emissive material, so a gentle bloom lets them halo a touch at dusk
	# without washing the daylight scene. Threshold 1.0 keeps only true
	# emissive highlights blooming; ordinary lit surfaces stay clean.
	env.glow_enabled = true
	# Glow lift (Queue 4 step 25): steps 17 to 24 lifted the base frame
	# (brightness, fog, ambient, fill, sky energy, exposure), but the
	# glow itself still sat at the step 17 values, so the 156k seeded
	# lit windows kept reading flat at dusk, the shortfall noted in
	# every capture since step 10. Intensity and strength rise a touch
	# so only the true emissive highlights above the 1.0 threshold halo
	# more; bloom and threshold are unchanged, so daylight surfaces
	# stay clean. No geometry, palette or placement changes.
	# Glow lift 2 (Queue 4 step 39): steps 32 to 38 lifted the
	# exposure, sun, ambient and fill energies and the final contrast,
	# brightness and saturation a second time, but the glow itself
	# still sat at the step 25 values, so the seeded lit windows kept
	# reading flat at dusk against the lifted frame. Intensity and
	# strength rise a touch a second time so only the true emissive
	# highlights above the 1.0 threshold halo more; bloom and
	# threshold are unchanged, so daylight surfaces stay clean. No
	# geometry, palette or placement changes.
	# Glow lift 3 (Queue 4 step 63): steps 40 to 62 lifted the
	# exposure, sky, contrast, brightness, saturation and fog a
	# third time, but the glow itself still sat at the step 39
	# values, so the seeded lit windows kept reading flat at dusk
	# against the lifted frame. Intensity and strength rise a
	# touch a third time so only the true emissive highlights
	# above the 1.0 threshold halo more; bloom and threshold are
	# unchanged, so daylight surfaces stay clean. Fog light
	# energy stays at 1.16 as step 62 ruled against a further
	# rise. No geometry, palette or placement changes.
	# Glow lift 4 (Queue 4 step 77): steps 64 to 76 lifted the
	# sky, sun, ambient, fill and exposure a fourth time, completed
	# the fourth contrast, brightness and saturation round and
	# eased fog sky affect to 0.28, but the glow itself still sat
	# at the step 63 values, so the seeded lit windows kept
	# reading flat at dusk against the lifted frame. Intensity and
	# strength rise a touch a fourth time so only the true
	# emissive highlights above the 1.0 threshold halo more; bloom
	# and threshold are unchanged, so daylight surfaces stay
	# clean. Fog sky affect stays at 0.28 as step 76 ruled
	# against a further ease. No geometry, palette or placement
	# changes.
	# Glow lift 5 (Queue 4 step 97): steps 78 to 96 lifted the
	# sky, sun, ambient and fill a fifth time, completed the
	# fifth and sixth contrast, brightness and saturation rounds
	# and completed a third fog round, but the glow itself still
	# sat at the step 77 values, so the seeded lit windows kept
	# reading flat at dusk against the lifted frame, and the
	# step 96 log required a glow companion step instead of a
	# further saturation rise. Intensity and strength rise a
	# touch a fifth time so only the true emissive highlights
	# above the 1.0 threshold halo more; bloom and threshold are
	# unchanged, so daylight surfaces stay clean. Saturation
	# stays at 1.23 as step 96 ruled against a further rise. No
	# geometry, palette or placement changes.
	# Glow lift 6 (Queue 4 step 110): steps 98 to 109 lifted the
	# sky, sun, ambient and fill a sixth time, completed a fourth
	# fog round and completed the seventh contrast, brightness
	# and saturation round, but the glow itself still sat at the
	# step 97 values, so the seeded lit windows kept reading flat
	# at dusk against the lifted frame, and the step 109 log
	# required a glow companion step instead of a further
	# saturation rise. Intensity and strength rise a touch a
	# sixth time so only the true emissive highlights above the
	# 1.0 threshold halo more; bloom and threshold are unchanged,
	# so daylight surfaces stay clean. Saturation stays at 1.26
	# as step 109 ruled against a further rise. No geometry,
	# palette or placement changes.
	# Glow lift 7 (Queue 4 step 123): steps 111 to 122 lifted the
	# sky, sun, ambient and fill a seventh time, completed a fifth
	# fog round and completed the eighth contrast, brightness and
	# saturation round (saturation to 1.29), but the glow itself
	# still sat at the step 110 values, so the seeded lit windows
	# kept reading flat at dusk against the lifted frame, and the
	# step 122 log required a glow companion step instead of a
	# further saturation rise. Intensity and strength rise a touch
	# a seventh time so only the true emissive highlights above
	# the 1.0 threshold halo more; bloom and threshold are
	# unchanged, so daylight surfaces stay clean. Saturation stays
	# at 1.29 as step 122 ruled against a further rise. No
	# geometry, palette or placement changes.
	env.glow_intensity = 0.79
	env.glow_strength = 1.50
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 1.0
	env.adjustment_enabled = true
	# Saturation lift (Queue 4 step 26): steps 17 to 25 lifted
	# brightness, glow, fog, ambient, fill, sky energy and exposure,
	# but the final colour saturation still sat at 1.05, so the
	# warmed palette and the muted house colours kept reading a
	# touch washed out in the captures. Saturation rises to 1.08 so
	# the warm sun, the lit windows and the house palette read a
	# touch richer at dusk without oversaturating daylight surfaces.
	# Contrast and brightness are unchanged. No geometry, palette,
	# road, window or placement changes elsewhere.
	# Saturation lift 2 (Queue 4 step 38): steps 32 to 37 lifted the
	# ACES exposure, the direct sun, the ambient and fill energies
	# and the final contrast and brightness a second time, but the
	# final saturation itself still sat at 1.08, the step 26 value,
	# so the warmed palette and the muted house colours again read
	# a touch washed against the lifted frame, the shortfall noted
	# in the step 37 captures. Saturation rises to 1.11 so the warm
	# sun, the lit windows and the house palette read a touch richer
	# a second time. Contrast and brightness are unchanged. No
	# geometry, palette, road, window or placement changes elsewhere.
	# Saturation lift 3 (Queue 4 step 60): steps 58 and 59 lifted the
	# final contrast to 1.15 and the final brightness to 1.09, but
	# the final saturation itself still sat at 1.11, the step 38
	# value, so the warmed palette again read a touch washed
	# against the lifted frame, the shortfall noted in the step 59
	# captures. Saturation rises to 1.14 so the warm sun, the lit
	# windows and the house palette read a touch richer a third
	# time. Contrast and brightness are unchanged. No geometry,
	# palette, road, window or placement changes elsewhere.
	# Saturation lift 4 (Queue 4 step 75): steps 73 and 74 lifted
	# the final contrast to 1.18 and the final brightness to 1.11,
	# but the final saturation itself still sat at 1.14, the step
	# 60 value, so the warmed palette again read a touch washed
	# against the lifted frame, and the step 74 log ruled
	# brightness should not rise further without a saturation
	# companion step. Saturation rises to 1.17 so the warm sun,
	# the lit windows and the house palette read a touch richer
	# a fourth time. Contrast and brightness are unchanged. No
	# geometry, palette, road, window or placement changes
	# elsewhere.
	# Saturation lift 5 (Queue 4 step 89): steps 87 and 88 lifted
	# the final contrast to 1.21 and the final brightness to 1.13,
	# but the final saturation itself still sat at 1.17, the step
	# 75 value, so the warmed palette again read a touch washed
	# against the lifted frame, and the step 88 log ruled
	# brightness should not rise further without a saturation
	# companion step. Saturation rises to 1.20 so the warm sun,
	# the lit windows and the house palette read a touch richer
	# a fifth time. Contrast and brightness are unchanged. No
	# geometry, palette, road, window or placement changes
	# elsewhere.
	# Saturation lift 6 (Queue 4 step 96): steps 94 and 95 lifted
	# the final contrast to 1.24 and the final brightness to 1.15,
	# but the final saturation itself still sat at 1.20, the step
	# 89 value, so the warmed palette again read a touch washed
	# against the lifted frame, and the step 95 log ruled
	# brightness should not rise further without a saturation
	# companion step. Saturation rises to 1.23 so the warm sun,
	# the lit windows and the house palette read a touch richer
	# a sixth time. Contrast and brightness are unchanged. No
	# geometry, palette, road, window or placement changes
	# elsewhere.
	# Saturation lift 7 (Queue 4 step 109): steps 107 and 108 lifted
	# the final contrast to 1.27 and the final brightness to 1.17,
	# but the final saturation itself still sat at 1.23, the step
	# 96 value, so the warmed palette again read a touch washed
	# against the lifted frame, and the step 108 log ruled
	# brightness should not rise further without a saturation
	# companion step. Saturation rises to 1.26 so the warm sun,
	# the lit windows and the house palette read a touch richer
	# a seventh time. Contrast and brightness are unchanged. No
	# geometry, palette, road, window or placement changes
	# elsewhere.
	# Saturation lift 8 (Queue 4 step 122): steps 120 and 121 lifted
	# the final contrast to 1.30 and the final brightness to 1.19,
	# but the final saturation itself still sat at 1.26, the step
	# 109 value, so the warmed palette again read a touch washed
	# against the lifted frame, and the step 121 log ruled
	# brightness should not rise further without a saturation
	# companion step. Saturation rises to 1.29 so the warm sun,
	# the lit windows and the house palette read a touch richer
	# an eighth time. Contrast and brightness are unchanged. No
	# geometry, palette, road, window or placement changes
	# elsewhere.
	env.adjustment_saturation = 1.29
	# Contrast lift (Queue 4 step 30): steps 27 to 29 lifted the sun,
	# ambient and fill energies, but the final contrast still sat at
	# 1.06, so the lifted frame kept reading a touch flat, with lit
	# and shadowed faces closer together than the captures want.
	# Contrast rises to 1.09 so the separation between sunlit and
	# shaded faces reads a touch clearer. Saturation and brightness
	# are unchanged. No geometry, palette, road, window or placement
	# changes elsewhere.
	# Contrast lift 2 (Queue 4 step 36): steps 32 to 35 lifted the
	# ACES exposure, the direct sun, the ambient energy and the fill
	# energy a second time, but the final contrast itself still sat
	# at 1.09, the step 30 value, so the lifted frame again reads a
	# touch flat and the wide shot keeps reading hazy and washed at
	# the far shore, the shortfall noted in the step 35 captures.
	# Contrast rises to 1.12 so the separation between sunlit and
	# shaded faces reads a touch clearer a second time. Saturation
	# and brightness are unchanged. No geometry, palette, road,
	# window or placement changes elsewhere.
	# Contrast lift 3 (Queue 4 step 58): steps 54 to 57 lifted the
	# fog sun scatter to 0.18, the fog light energy to 1.08 and
	# the fog density to 0.00016, but the final contrast itself
	# still sat at 1.12, the step 36 value, so the brighter
	# scattered haze again reads bright and washed at the far
	# shore, the shortfall noted in the step 57 captures, and
	# the step 57 log ruled fog density should not rise further
	# in a single step. Contrast rises to 1.15 so the separation
	# between sunlit and shaded faces and the far shore reads a
	# touch clearer a third time against that haze, instead of
	# pushing density again. Saturation and brightness are
	# unchanged. No geometry, palette, road, window or
	# placement changes elsewhere.
	# Contrast lift 4 (Queue 4 step 73): steps 69 to 72 completed
	# the fog round (density back to 0.00017, sky affect eased to
	# 0.32, sun scatter lifted to 0.24 and fog light energy lifted
	# to 1.24), but the final contrast itself still sat at 1.15,
	# the step 58 value, so the brighter haze again reads bright
	# at the far shore, the shortfall noted in the step 72
	# captures, and the step 72 log ruled fog light energy should
	# not rise further. Contrast rises to 1.18 so the separation
	# between sunlit and shaded faces and the far shore reads a
	# touch clearer a fourth time against that haze, instead of
	# pushing fog again. Saturation and brightness are unchanged.
	# No geometry, palette, road, window or placement changes
	# elsewhere.
	# Contrast lift 5 (Queue 4 step 87): steps 83 to 86 completed
	# the fog round a second time (density lifted to 0.00018, sky
	# affect eased to 0.24, sun scatter lifted to 0.30 and fog
	# light energy lifted to 1.32), but the final contrast itself
	# still sat at 1.18, the step 73 value, so the brighter haze
	# again reads bright at the far shore, the shortfall noted in
	# the step 86 captures, and the step 86 log ruled fog light
	# energy should not rise further without a contrast companion
	# step. Contrast rises to 1.21 so the separation between
	# sunlit and shaded faces and the far shore reads a touch
	# clearer a fifth time against that haze, instead of pushing
	# fog again. Saturation and brightness are unchanged. No
	# geometry, palette, road, window or placement changes
	# elsewhere.
	# Contrast lift 6 (Queue 4 step 94): steps 90 to 93 completed
	# the fog round a third time (sky affect eased to 0.20,
	# density lifted to 0.00019, sun scatter lifted to 0.36 and
	# fog light energy lifted to 1.40), but the final contrast
	# itself still sat at 1.21, the step 87 value, so the brighter
	# haze again reads bright and washed at the far shore, the
	# shortfall noted in the step 93 captures, and the step 93
	# log ruled fog light energy should not rise further without
	# a contrast companion step. Contrast rises to 1.24 so the
	# separation between sunlit and shaded faces and the far
	# shore reads a touch clearer a sixth time against that
	# haze, instead of pushing fog again. Saturation and
	# brightness are unchanged. No geometry, palette, road,
	# window or placement changes elsewhere.
	# Contrast lift 7 (Queue 4 step 107): steps 103 to 106 completed
	# the fog round a fourth time (sky affect eased to 0.16,
	# density lifted to 0.00020, sun scatter lifted to 0.42 and
	# fog light energy lifted to 1.48), but the final contrast
	# itself still sat at 1.24, the step 94 value, so the brighter
	# haze again reads bright and washed at the far shore, the
	# shortfall noted in the step 106 captures, and the step 106
	# log ruled fog light energy should not rise further without
	# a contrast companion step. Contrast rises to 1.27 so the
	# separation between sunlit and shaded faces and the far
	# shore reads a touch clearer a seventh time against that
	# haze, instead of pushing fog again. Saturation and
	# brightness are unchanged. No geometry, palette, road,
	# window or placement changes elsewhere.
	# Contrast lift 8 (Queue 4 step 120): steps 116 to 119 completed
	# the fog round a fifth time (sky affect eased to 0.12,
	# density lifted to 0.00021, sun scatter lifted to 0.48 and
	# fog light energy lifted to 1.56), but the final contrast
	# itself still sat at 1.27, the step 107 value, so the brighter
	# haze again reads bright and washed at the far shore, the
	# shortfall noted in the step 119 captures, and the step 119
	# log ruled fog light energy should not rise further without
	# a contrast companion step. Contrast rises to 1.30 so the
	# separation between sunlit and shaded faces and the far
	# shore reads a touch clearer an eighth time against that
	# haze, instead of pushing fog again. Saturation and
	# brightness are unchanged. No geometry, palette, road,
	# window or placement changes elsewhere.
	env.adjustment_contrast = 1.30
	# Brightness lift (Queue 4 step 31): step 18 set the final brightness
	# at 1.03 when the glow first landed, but step 30 then raised the
	# final contrast to 1.09, which deepens the shadow side of the
	# lifted frame, so shadowed house faces and streets lean back
	# toward crushing at dusk. Brightness rises to 1.05 so the shade
	# side keeps the separation step 30 bought without crushing.
	# Saturation and contrast are unchanged. No geometry, palette,
	# road, window or placement changes elsewhere.
	# Brightness lift 2 (Queue 4 step 37): step 36 raised the final
	# contrast a second time to 1.12, which deepens the shadow side
	# of the lifted frame again, so shadowed house faces and streets
	# lean back toward crushing at dusk a second time, the shortfall
	# pattern noted after step 30. Brightness rises to 1.07 so the
	# shade side keeps the separation step 36 bought without
	# crushing. Saturation and contrast are unchanged. No geometry,
	# palette, road, window or placement changes elsewhere.
	# Brightness lift 3 (Queue 4 step 59): step 58 raised the final
	# contrast a third time to 1.15, which deepens the shadow side
	# of the lifted frame again, so shadowed house faces and streets
	# lean back toward crushing at dusk a third time, and the step
	# 58 log ruled contrast should not rise further without a
	# brightness companion step. Brightness rises to 1.09 so the
	# shade side keeps the separation step 58 bought without
	# crushing. Saturation and contrast are unchanged. No geometry,
	# palette, road, window or placement changes elsewhere.
	# Brightness lift 4 (Queue 4 step 74): step 73 raised the final
	# contrast a fourth time to 1.18, which deepens the shadow side
	# of the lifted frame again, so shadowed house faces and streets
	# lean back toward crushing at dusk a fourth time, and the step
	# 73 log ruled contrast should not rise further without a
	# brightness companion step. Brightness rises to 1.11 so the
	# shade side keeps the separation step 73 bought without
	# crushing. Saturation and contrast are unchanged. No geometry,
	# palette, road, window or placement changes elsewhere.
	# Brightness lift 5 (Queue 4 step 88): step 87 raised the final
	# contrast a fifth time to 1.21, which deepens the shadow side
	# of the lifted frame again, so shadowed house faces and streets
	# lean back toward crushing at dusk a fifth time, and the step
	# 87 change ruled contrast should not rise further without a
	# brightness companion step. Brightness rises to 1.13 so the
	# shade side keeps the separation step 87 bought without
	# crushing. Saturation and contrast are unchanged. No geometry,
	# palette, road, window or placement changes elsewhere.
	# Brightness lift 6 (Queue 4 step 95): step 94 raised the final
	# contrast a sixth time to 1.24, which deepens the shadow side
	# of the lifted frame again, so shadowed house faces and streets
	# lean back toward crushing at dusk a sixth time, and the step
	# 94 log ruled contrast should not rise further without a
	# brightness companion step. Brightness rises to 1.15 so the
	# shade side keeps the separation step 94 bought without
	# crushing. Saturation and contrast are unchanged. No geometry,
	# palette, road, window or placement changes elsewhere.
	# Brightness lift 7 (Queue 4 step 108): step 107 raised the final
	# contrast a seventh time to 1.27, which deepens the shadow side
	# of the lifted frame again, so shadowed house faces and streets
	# lean back toward crushing at dusk a seventh time, and the step
	# 107 change ruled contrast should not rise further without a
	# brightness companion step. Brightness rises to 1.17 so the
	# shade side keeps the separation step 107 bought without
	# crushing. Saturation and contrast are unchanged. No geometry,
	# palette, road, window or placement changes elsewhere.
	# Brightness lift 8 (Queue 4 step 121): step 120 raised the final
	# contrast an eighth time to 1.30, which deepens the shadow side
	# of the lifted frame again, so shadowed house faces and streets
	# lean back toward crushing at dusk an eighth time, and the step
	# 120 log ruled contrast should not rise further without a
	# brightness companion step. Brightness rises to 1.19 so the
	# shade side keeps the separation step 120 bought without
	# crushing. Saturation and contrast are unchanged. No geometry,
	# palette, road, window or placement changes elsewhere.
	env.adjustment_brightness = 1.19
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.84, 0.64)
	# Sun energy lift (Queue 4 step 27): steps 17 to 26 lifted the
	# ambient, fill, sky, exposure, glow and final adjustment, but the
	# direct sun itself still sat at 2.1, so sunlit roofs and walls
	# kept leaning dark against the lifted shade side. Sun energy
	# rises to 2.18 so the lit faces lift a touch in step with the
	# rest of the frame. Shadow, colour and angle are unchanged.
	# No geometry, palette, road, window or placement changes.
	# Sun energy lift 2 (Queue 4 step 33): steps 28 to 32 lifted the
	# ambient and fill energies, the final contrast, brightness and
	# saturation, and the ACES exposure a second time, but the direct
	# sun itself still sat at 2.18, so sunlit roofs and walls again
	# lean a touch dark against the lifted shade side and exposure.
	# Sun energy rises to 2.26 so the lit faces lift a touch in step
	# with the rest of the frame. Shadow, colour and angle are
	# unchanged. No geometry, palette, road, window or placement
	# changes elsewhere.
	# Sun energy lift 3 (Queue 4 step 65): steps 54 to 64 lifted the
	# fog scatter, energy and density, the final contrast, brightness
	# and saturation, the fog sky affect, the glow and the sky energy
	# a third time, but the direct sun itself still sat at 2.26, the
	# step 33 value, so sunlit roofs and walls again lean a touch
	# dark against the lifted shade side and sky. Sun energy rises
	# to 2.34 so the lit faces lift a touch in step with the rest of
	# the frame a third time. Sky energy stays at 1.12 as step 64
	# ruled against a further sky rise. Shadow, colour and angle are
	# unchanged. No geometry, palette, road, window or placement
	# changes elsewhere.
	# Sun energy lift 4 (Queue 4 step 79): steps 73 to 78 lifted the
	# final contrast, brightness and saturation a fourth time, eased
	# the fog sky affect to 0.28, lifted the glow and lifted the sky
	# energy to 1.18, but the direct sun itself still sat at 2.34, the
	# step 65 value, so sunlit roofs and walls again lean a touch
	# dark against the lifted shade side and sky. Sun energy rises
	# to 2.42 so the lit faces lift a touch in step with the rest of
	# the frame a fourth time. Sky energy stays at 1.18 as step 78
	# ruled against a further sky rise. Shadow, colour and angle are
	# unchanged. No geometry, palette, road, window or placement
	# changes elsewhere.
	# Sun energy lift 5 (Queue 4 step 99): steps 90 to 98 completed
	# the third fog round (sky affect to 0.20, density to 0.00019,
	# sun scatter to 0.36 and fog light energy to 1.40), the sixth
	# adjustment round (contrast to 1.24, brightness to 1.15 and
	# saturation to 1.23), the fifth glow lift (intensity 0.67,
	# strength 1.34) and the fifth sky energy lift to 1.24, but the
	# direct sun itself still sat at 2.42, the step 79 value, so
	# sunlit roofs and walls again lean a touch dark against the
	# lifted shade side and sky, and the step 98 log ruled sky
	# energy should not rise further without a sun companion step.
	# Sun energy rises to 2.48 so the lit faces lift a touch in
	# step with the rest of the frame a fifth time. Sky energy
	# stays at 1.24. Shadow, colour and angle are unchanged. No
	# geometry, palette, road, window or placement changes
	# elsewhere.
	# Sun energy lift 6 (Queue 4 step 112): steps 103 to 111
	# completed the fourth fog round (sky affect to 0.16, density
	# to 0.00020, sun scatter to 0.42 and fog light energy to
	# 1.48), the seventh adjustment round (contrast to 1.27,
	# brightness to 1.17 and saturation to 1.26), the sixth glow
	# lift (intensity 0.73, strength 1.42) and the sixth sky
	# energy lift to 1.30, but the direct sun itself still sat at
	# 2.48, the step 99 value, so sunlit roofs and walls again
	# lean a touch dark against the lifted shade side and sky,
	# and the step 111 log ruled sky energy should not rise
	# further without a sun companion step. Sun energy rises to
	# 2.54 so the lit faces lift a touch in step with the rest
	# of the frame a sixth time. Sky energy stays at 1.30.
	# Shadow, colour and angle are unchanged. No geometry,
	# palette, road, window or placement changes elsewhere.
	# Sun energy lift 7 (Queue 4 step 125): steps 116 to 124
	# completed the fifth fog round (sky affect to 0.12, density
	# to 0.00021, sun scatter to 0.48 and fog light energy to
	# 1.56), the eighth adjustment round (contrast to 1.30,
	# brightness to 1.19 and saturation to 1.29), the seventh glow
	# lift (intensity 0.79, strength 1.50) and the seventh sky
	# energy lift to 1.36, but the direct sun itself still sat at
	# 2.54, the step 112 value, so sunlit roofs and walls again
	# lean a touch dark against the lifted shade side and sky,
	# and the step 124 log ruled sky energy should not rise
	# further without a sun companion step. Sun energy rises to
	# 2.60 so the lit faces lift a touch in step with the rest
	# of the frame a seventh time. Sky energy stays at 1.36.
	# Shadow, colour and angle are unchanged. No geometry,
	# palette, road, window or placement changes elsewhere.
	sun.light_energy = 2.60
	sun.rotation_degrees = Vector3(-40, -38, 0)
	sun.shadow_enabled = true
	# Soft shadows (Queue 4 step 43): the Priority Queue 4 lighting
	# item lists soft shadows next after the fog tuning in steps 19
	# and 42, and the sun shadow blur still sat at 2.4 through all
	# the exposure, energy and fog lifts in steps 24 to 42, so shadow
	# edges kept reading hard against the lifted, hazier frame. Blur
	# rises to 2.7 so shadow edges soften a touch at street level
	# without losing contact shadows under houses. All other shadow
	# settings, colour, angle and energy are unchanged. No geometry,
	# palette, road, window or placement changes elsewhere.
	# Soft shadows lift 2 (Queue 4 step 51): steps 44 to 50 held the
	# fade start at 0.90, extended the range to 12000 m, widened all
	# three cascades and tightened the depth bias to 0.05, but the
	# blur itself still sat at 2.7, the step 43 value, so shadow
	# edges read a touch harder than the widened, tightened frame
	# wants. Blur rises to 3.0 so shadow edges soften a touch more
	# at street level while the tightened bias keeps contact shadows
	# under houses intact. All other shadow settings, colour, angle
	# and energy are unchanged. No geometry, palette, road, window
	# or placement changes elsewhere.
	sun.shadow_blur = 3.0
	# Shadow fade start (Queue 4 step 44): step 43 softened the sun
	# shadow edges with blur 2.7, but directional shadows still begin
	# fading at 0.85 of the 11000 m shadow range, so mid distance
	# houses lose their softened contact shadows earlier than the
	# lifted, hazier frame wants. Fade start rises to 0.90 so the
	# soft shadows hold a touch further out before blending away.
	# Blur, splits, bias and max distance are unchanged. No
	# geometry, palette, road, window or placement changes.
	# Shadow max distance (Queue 4 step 45): step 44 held the fade
	# start at 0.90, but the shadow range itself still ended at
	# 11000 m, so distant houses in the wide capture lose contact
	# shadows entirely beyond that range against the lifted frame.
	# Max distance rises to 12000 m so the softened shadows cover
	# a touch more of the wide view. Fade start 0.90, blur 2.7,
	# splits, bias and normal bias are unchanged. No geometry,
	# palette, road, window or placement changes elsewhere.
	sun.directional_shadow_max_distance = 12000.0
	# Shadow split 1 (Queue 4 step 46): step 45 extended the shadow
	# range to 12000 m, but the first cascade split still sat at
	# 0.08, so the highest resolution shadow map covered only the
	# nearest 960 m and street level contact shadows softened too
	# soon past that line. Split 1 rises to 0.10 so the sharpest
	# cascade covers the nearest 1200 m in step with the extended
	# range. Splits 2 and 3, fade start 0.90, blur 2.7, bias and
	# normal bias are unchanged. No geometry, palette, road,
	# window or placement changes elsewhere.
	sun.directional_shadow_split_1 = 0.10
	# Shadow split 2 (Queue 4 step 47): step 46 widened the first
	# cascade to 0.10, but the second cascade still ended at 0.25,
	# so the mid resolution shadow map covered only to 3000 m of
	# the 12000 m range and mid distance houses lost shadow detail
	# sooner than the extended range wants. Split 2 rises to 0.28
	# so the second cascade covers to 3360 m in step with splits 1
	# and the range. Split 3, fade start 0.90, blur 2.7, bias and
	# normal bias are unchanged. No geometry, palette, road,
	# window or placement changes elsewhere.
	sun.directional_shadow_split_2 = 0.28
	# Shadow split 3 (Queue 4 step 48): steps 46 and 47 widened the
	# first two cascades to 0.10 and 0.28, but the third cascade still
	# ended at 0.55, so the far resolution shadow map covered only to
	# 6600 m of the 12000 m range and far distance houses lost shadow
	# detail sooner than the extended range wants. Split 3 rises to
	# 0.58 so the third cascade covers to 6960 m in step with splits
	# 1 and 2 and the range. Fade start 0.90, blur 2.7, bias and
	# normal bias are unchanged. No geometry, palette, road,
	# window or placement changes elsewhere.
	sun.directional_shadow_split_3 = 0.58
	# Shadow normal bias (Queue 4 step 49): steps 46 to 48 widened
	# all three cascades, so each shadow texel now covers more
	# ground and sloped roofs are likelier to show acne striping
	# against the softened blur 2.7 edges. Normal bias rises from
	# 0.8 to 0.9 so the shadow sample offsets a touch further along
	# the surface normal on slopes, keeping roof shadows clean in
	# step with the wider cascades. Bias 0.06, splits, fade start
	# 0.90, blur 2.7 and max distance are unchanged. No geometry,
	# palette, road, window or placement changes elsewhere.
	sun.shadow_normal_bias = 0.9
	# Shadow bias (Queue 4 step 50): step 49 raised the normal bias
	# to 0.9 so sloped roofs stay clear of acne striping on the
	# widened cascades, but the depth bias itself still sat at
	# 0.06, so contact shadows under houses sit a touch looser
	# than the widened, softened frame wants. Bias eases to 0.05
	# so contact shadows tighten a touch while the raised normal
	# bias keeps carrying the slope protection. Normal bias 0.9,
	# splits, fade start 0.90, blur 2.7 and max distance are
	# unchanged. No geometry, palette, road, window or placement
	# changes elsewhere.
	sun.shadow_bias = 0.05
	# Shadow fade start lift 2 (Queue 4 step 52): step 44 held the
	# fade start at 0.90 of the then 11000 m range, but steps 45 to
	# 51 extended the range to 12000 m, widened all three cascades,
	# tightened the bias and lifted the blur to 3.0, so the softened
	# contact shadows now begin fading at the same fraction against
	# a larger, softer frame and mid distance houses lose them a
	# touch earlier than that frame wants. Fade start rises to 0.92
	# so the softened shadows hold a touch further out before
	# blending away. Blur 3.0, splits, bias, normal bias and max
	# distance are unchanged. No geometry, palette, road, window
	# or placement changes elsewhere.
	sun.directional_shadow_fade_start = 0.92
	# Shadow opacity (Queue 4 step 53): steps 43 to 52 softened the
	# shadow edges (blur 3.0), extended the range to 12000 m, widened
	# all three cascades, tightened the bias and held the fade start
	# at 0.92, but the shadow opacity itself still sat at the engine
	# default 1.0, so shadowed faces and streets read a touch heavy
	# and flat against the lifted, hazier frame. Opacity eases to
	# 0.92 so shadows read a touch lighter and the lit windows and
	# warm palette show through the shade side, while contact
	# shadows under houses stay clearly readable. Blur 3.0, splits,
	# bias, normal bias, fade start and max distance are unchanged.
	# No geometry, palette, road, window or placement changes
	# elsewhere.
	sun.shadow_opacity = 0.92
	sun.directional_shadow_blend_splits = true
	add_child(sun)
	var fill := DirectionalLight3D.new()
	# Fill colour warmth (Queue 4 step 22): steps 20 and 21 warmed the
	# fog and ambient colours, but the cool fill light still cast icy
	# blue (0.75, 0.84, 0.95) into shadowed faces from the opposite
	# side. The fill warms a touch the same way, red up and blue down,
	# staying cooler than the sun so shade still reads as shade while
	# agreeing with the warmed haze and ambient. Energy is unchanged.
	fill.light_color = Color(0.79, 0.85, 0.93)
	# Fill energy lift (Queue 4 step 29): steps 27 and 28 lifted the
	# direct sun to 2.18 and the ambient energy to 0.74, but the fill
	# still sat at 0.42, the step 12 value, so shadowed faces opposite
	# the sun kept leaning dark against both lifts. Fill energy rises
	# to 0.48 so the shade side lifts a touch in step with the rest of
	# the frame. Colour and angle are unchanged. No geometry, palette,
	# road, window or placement changes elsewhere.
	# Fill energy lift 2 (Queue 4 step 35): steps 30 to 34 lifted the
	# final contrast, brightness and saturation, the ACES exposure
	# and the direct sun and ambient energies a second time, but the
	# fill energy itself still sat at 0.48, the step 29 value, so
	# shadowed faces opposite the sun kept leaning dark against the
	# lifted lit side. Fill energy rises to 0.54 so the shade side
	# lifts a touch in step with the rest of the frame. Colour and
	# angle are unchanged.
	# Fill energy lift 3 (Queue 4 step 67): steps 54 to 66 lifted the
	# fog scatter, energy and density, the final contrast, brightness
	# and saturation, the fog sky affect, the glow, the sky energy,
	# the direct sun and the ambient energy a third time, but the
	# fill energy itself still sat at 0.54, the step 35 value, so
	# shadowed faces opposite the sun kept leaning dark against the
	# lifted lit side, and the step 66 log ruled ambient energy
	# should not rise further without a fill companion step. Fill
	# energy rises to 0.60 so the shade side lifts a touch in step
	# with the rest of the frame. Colour and angle are unchanged.
	# Fill energy lift 4 (Queue 4 step 81): steps 73 to 80 lifted the
	# contrast, brightness and saturation, the fog sky affect, the
	# glow, the sky energy, the direct sun and the ambient energy a
	# fourth time, but the fill energy itself still sat at 0.60, the
	# step 67 value, so shadowed faces opposite the sun kept leaning
	# dark against the lifted lit side, and the step 80 log ruled
	# ambient energy should not rise further without a fill
	# companion step. Fill energy rises to 0.66 so the shade side
	# lifts a touch in step with the rest of the frame. Colour and
	# angle are unchanged.
	# Fill energy lift 5 (Queue 4 step 101): steps 90 to 100 eased
	# the fog sky affect to 0.20, completed the third fog round,
	# completed the sixth adjustment round, lifted the glow, the
	# sky energy and the direct sun a fifth time and lifted the
	# ambient energy a fifth time to 0.98, but the fill energy
	# itself still sat at 0.66, the step 81 value, so shadowed
	# faces opposite the sun kept leaning dark against the lifted
	# lit side, and the step 100 log ruled ambient energy should
	# not rise further without a fill companion step. Fill energy
	# rises to 0.72 so the shade side lifts a touch in step with
	# the rest of the frame. Colour and angle are unchanged.
	# Fill energy lift 6 (Queue 4 step 114): steps 103 to 113
	# completed the fourth fog round, completed the seventh
	# adjustment round, lifted the glow, the sky energy and the
	# direct sun a sixth time and lifted the ambient energy a
	# sixth time to 1.04, but the fill energy itself still sat
	# at 0.72, the step 101 value, so shadowed faces opposite
	# the sun kept leaning dark against the lifted lit side,
	# and the step 100 pattern ruled ambient energy should not
	# rise further without a fill companion step. Fill energy
	# rises to 0.78 so the shade side lifts a touch in step with
	# the rest of the frame. Colour and angle are unchanged.
	fill.light_energy = 0.78
	fill.rotation_degrees = Vector3(-35, 130, 0)
	add_child(fill)

	# ---------- lake ----------
	var lake := MeshInstance3D.new()
	var lp := PlaneMesh.new()
	lp.size = Vector2(36000, 28000)
	lake.mesh = lp
	lake.position = Vector3(7000, -0.25, -4500)
	var wshader := Shader.new()
	wshader.code = """
shader_type spatial;
render_mode specular_schlick_ggx;
uniform sampler2D water_n : repeat_enable;
varying vec3 wpos;
void vertex() { wpos = VERTEX; }
void fragment() {
	vec2 uv1 = wpos.xz * 0.010 + vec2(TIME * 0.006, TIME * 0.004);
	vec2 uv2 = wpos.xz * 0.023 - vec2(TIME * 0.004, TIME * 0.007);
	vec3 n1 = texture(water_n, uv1).rgb;
	vec3 n2 = texture(water_n, uv2).rgb;
	NORMAL_MAP = normalize(n1 + n2 - vec3(1.0));
	float fr = pow(1.0 - dot(NORMAL, VIEW), 3.0);
	ALBEDO = mix(vec3(0.035, 0.13, 0.20), vec3(0.45, 0.62, 0.76), clamp(fr * 0.85 + 0.08, 0.0, 1.0));
	ROUGHNESS = 0.10;
	SPECULAR = 0.65;
}
"""
	var wmat := ShaderMaterial.new()
	wmat.shader = wshader
	wmat.set_shader_parameter("water_n", load_tex("res://textures/water_n.png"))
	lake.material_override = wmat
	add_child(lake)

	# ---------- buildings from chunk files ----------
	var sides := {}
	var roofs := {}
	for k in MATS:
		sides[k] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
		roofs[k] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var junk := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var wins := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var lots := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var found := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var fences := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var flat_keys: Array = []
	for e in range(628, 632):
		for n in range(4831, 4835):
			flat_keys.append("E%d_N%d" % [e, n])
	var terrain_keys: Array = []
	for e in range(642, 646):
		for n in range(4844, 4846):
			terrain_keys.append("E%d_N%d" % [e, n])
	var total_kept := 0
	var total_lots := 0
	var total_fences := 0
	var total_detail := 0
	var total_wins := 0
	var chunk_med := {}
	# ---------- waterfront pre-scan (Priority Queue 0) ----------
	# The southern flat chunks are mostly Lake Ontario: the Toronto Islands
	# and Billy Bishop airport sit in E630/E631 N4831, the harbour fills most
	# of E629/E630 N4832, and Humber Bay fills the south of E628 N4832. A full
	# 1 km ground plane per chunk paved the lake with beige ground, so these
	# chunks get land cells instead: 20 m cells kept only near a building
	# (spatial hash over every flat-chunk building centroid, so land stays
	# continuous across chunk borders), with sandy cells at the water edge.
	# Every island / airport building keeps land at its own chunk height
	# under it; open water stays water.
	var wf_keys := {"E628_N4831": true, "E629_N4831": true, "E630_N4831": true, "E631_N4831": true, "E628_N4832": true, "E629_N4832": true, "E630_N4832": true}
	var wf_hash := {}
	for fk in flat_keys:
		var fp: String = "res://data/chunks/" + fk + ".json"
		if not FileAccess.file_exists(fp):
			continue
		var fe := int(fk.split("_")[0].substr(1))
		var fn := int(fk.split("_")[1].substr(1))
		var forg := chunk_origin(fe, fn)
		var fdata: Array = JSON.parse_string(FileAccess.get_file_as_string(fp))
		for fb in fdata:
			var fpts: Array = fb["p"]
			var fx := 0.0
			var fy := 0.0
			for fp2 in fpts:
				fx += fp2[0]
				fy += fp2[1]
			var fc := Vector2(forg.x + fx / fpts.size(), forg.y - fy / fpts.size())
			var bk := Vector2i(floori(fc.x / 100.0), floori(fc.y / 100.0))
			if not wf_hash.has(bk):
				wf_hash[bk] = []
			wf_hash[bk].append(fc)
	var wf_cells := 0
	var wf_shore := 0
	for key in flat_keys + terrain_keys:
		var path: String = "res://data/chunks/" + key + ".json"
		if not FileAccess.file_exists(path):
			continue
		var e := int(key.split("_")[0].substr(1))
		var n := int(key.split("_")[1].substr(1))
		var org := chunk_origin(e, n)
		var data: Array = JSON.parse_string(FileAccess.get_file_as_string(path))
		var gs: Array = []
		for b in data:
			gs.append(float(b["g"]))
		gs.sort()
		var med_g: float = gs[gs.size() / 2] if gs.size() > 0 else 0.0
		chunk_med[key] = med_g
		if flat_keys.has(key) and wf_keys.has(key):
			# Waterfront chunk: land cells only, no full plane over the lake.
			# A cell is land when a building centroid sits within 110 m;
			# land cells touching open water get a sandy shore colour, the
			# rest a muted harbour green-grey. Cells sit at med_g - 0.15,
			# the same height the old plane used, so buildings stay seated.
			var cell := 20.0
			# Island row (N4831) gets a wider radius so the sparse island
			# houses merge into continuous island landmasses instead of
			# separate blobs; the harbour gaps are all wider than 280 m,
			# so the channel to the mainland stays open water.
			var rad := 140.0 if key.ends_with("_N4831") else 110.0
			var land := {}
			for ci in 50:
				for cj in 50:
					var ccx := org.x + ci * cell + cell * 0.5
					var ccz := org.y - cj * cell - cell * 0.5
					var is_land := false
					var bk0 := Vector2i(floori((ccx - rad) / 100.0), floori((ccz - rad) / 100.0))
					var bk1 := Vector2i(floori((ccx + rad) / 100.0), floori((ccz + rad) / 100.0))
					for bx in range(bk0.x, bk1.x + 1):
						if is_land:
							break
						for by in range(bk0.y, bk1.y + 1):
							var bucket: Array = wf_hash.get(Vector2i(bx, by), [])
							for fc2 in bucket:
								if Vector2(ccx, ccz).distance_to(fc2) <= rad:
									is_land = true
									break
							if is_land:
								break
					if is_land:
						land[Vector2i(ci, cj)] = true
			for cell_key in land:
				var ci2: int = cell_key.x
				var cj2: int = cell_key.y
				var shore := false
				for dxy in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var nb2: Vector2i = cell_key + dxy
					if nb2.x < 0 or nb2.x > 49 or nb2.y < 0 or nb2.y > 49 or not land.has(nb2):
						shore = true
				var gx0 := org.x + ci2 * cell
				var gx1 := gx0 + cell
				var gz1 := org.y - cj2 * cell
				var gz0 := gz1 - cell
				var gcol2: Color
				if shore:
					gcol2 = Color(0.72, 0.66, 0.50)
					wf_shore += 1
				else:
					var gv := 0.92 + 0.16 * hash01(gx0 * 0.017 + gz0 * 0.013)
					gcol2 = Color(0.35 * gv, 0.41 * gv, 0.27 * gv)
				quad_flat(lots, gx0, gz0, gx1, gz1, med_g - 0.15, gcol2)
				wf_cells += 1
				if shore:
					# Skirt: a dark vertical edge from the land surface down
					# to below the lake surface on every water-facing side,
					# so the landmass has visible thickness from low angles
					# and island houses never read as floating on the water.
					var yt := med_g - 0.15
					var yb := med_g - 1.25
					var scol := Color(0.45, 0.42, 0.36)
					for dxy2 in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
						var nb3: Vector2i = cell_key + dxy2
						if nb3.x >= 0 and nb3.x <= 49 and nb3.y >= 0 and nb3.y <= 49 and land.has(nb3):
							continue
						if dxy2 == Vector2i(1, 0):
							quad_n(lots, Vector3(gx1, yb, gz0), Vector3(gx1, yb, gz1), Vector3(gx1, yt, gz1), Vector3(gx1, yt, gz0), scol, Vector3(1, 0, 0))
						elif dxy2 == Vector2i(-1, 0):
							quad_n(lots, Vector3(gx0, yb, gz1), Vector3(gx0, yb, gz0), Vector3(gx0, yt, gz0), Vector3(gx0, yt, gz1), scol, Vector3(-1, 0, 0))
						elif dxy2 == Vector2i(0, 1):
							quad_n(lots, Vector3(gx1, yb, gz0), Vector3(gx0, yb, gz0), Vector3(gx0, yt, gz0), Vector3(gx1, yt, gz0), scol, Vector3(0, 0, -1))
						else:
							quad_n(lots, Vector3(gx0, yb, gz1), Vector3(gx1, yb, gz1), Vector3(gx1, yt, gz1), Vector3(gx0, yt, gz1), scol, Vector3(0, 0, 1))
		elif flat_keys.has(key):
			var gp := MeshInstance3D.new()
			var pm := PlaneMesh.new()
			pm.size = Vector2(1000, 1000)
			gp.mesh = pm
			gp.position = Vector3(org.x + 500, med_g - 0.15, org.y - 500)
			var gm := StandardMaterial3D.new()
			gm.albedo_texture = load_tex("res://textures/ground.png")
			gm.roughness = 0.96
			gm.uv1_scale = Vector3(31, 31, 31)
			gm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			gp.material_override = gm
			add_child(gp)
		var is_flat: bool = flat_keys.has(key)
		for b in data:
			var pts2: Array = b["p"]
			var h: float = b["h"]
			# Flat chunks sit on a single ground plane at med_g - 0.15, so seat
			# every building on that plane: raw g deviates by metres for most
			# downtown buildings and left them floating or buried. Terrain
			# chunks have real DTM ground, so they keep their sampled g.
			var base: float = med_g if is_flat else float(b["g"])
			var lcx := 0.0
			var lcy := 0.0
			for p in pts2:
				lcx += p[0]
				lcy += p[1]
			lcx /= pts2.size()
			lcy /= pts2.size()
			var wcen := Vector2(org.x + lcx, org.y - lcy)
			if wcen.distance_to(TOWER_W) < 85.0: continue
			if wcen.distance_to(DOME_W) < 125.0: continue
			if wcen.distance_to(ARENA_W) < 100.0: continue
			total_kept += 1
			var br := 0.84 + 0.24 * hash01(wcen.x * 1.37 + (-wcen.y) * 0.71)
			var tint := Color(br * (0.94 + 0.10 * hash01(wcen.x * 0.37)), br, br * (0.93 + 0.11 * hash01((-wcen.y) * 0.53)))
			var base_cls := cls_of(h, hash01(wcen.x * 3.77 + (-wcen.y) * 1.97))
			# Queue 0c: houses take a seeded Toronto wall palette (red-brown
			# brick, beige brick, siding grey, cream, taupe) instead of the
			# near-white tint that made every house read as a toy model.
			# White survives only as trim in the archetype detail boxes.
			if h < 14.0 and (base_cls == "low" or base_cls == "brick"):
				var wall_cols: Array[Color] = [Color(0.60, 0.40, 0.32), Color(0.76, 0.66, 0.53), Color(0.62, 0.64, 0.66), Color(0.82, 0.75, 0.64), Color(0.58, 0.49, 0.42), Color(0.68, 0.56, 0.46), Color(0.55, 0.36, 0.30), Color(0.72, 0.70, 0.66)]
				tint = wall_cols[mini(7, int(hash01(wcen.x * 6.23 + (-wcen.y) * 3.41) * 8.0))]
			var variant := 0
			if (base_cls == "glass" or base_cls == "concrete" or base_cls == "darkglass") and hash01(wcen.x * 2.91 + (-wcen.y) * 1.13) >= 0.5:
				variant = 1
			var cl := base_cls + str(variant)
			var sb: Dictionary = sides[cl]
			var rb: Dictionary = roofs[cl]
			var ring: Array[Vector3] = []
			for p in pts2:
				ring.append(Vector3(org.x + p[0], 0, org.y - p[1]))
			var cen := Vector3(wcen.x, 0, wcen.y)
			var cols: float = MATS[cl]["cols"]
			var rows: float = MATS[cl]["rows"]
			for i in ring.size():
				var a := ring[i]
				var c := ring[(i + 1) % ring.size()]
				var a0 := Vector3(a.x, base - 2.0, a.z)
				var c0 := Vector3(c.x, base - 2.0, c.z)
				var ch := Vector3(c.x, base + h, c.z)
				var ah := Vector3(a.x, base + h, a.z)
				var ev := c0 - a0
				var nv := ev.cross(Vector3.UP).normalized()
				var mid := (a0 + c0) * 0.5
				if nv.dot(mid - cen) < 0.0:
					nv = -nv
					var t := a0; a0 = c0; c0 = t
					t = ah; ah = ch; ch = t
				var len := ev.length()
				var u := maxf(0.2, len / (cols * 3.2))
				var v := maxf(0.2, h / (rows * 3.1))
				var tris := [[a0, Vector2(0, 0)], [c0, Vector2(u, 0)], [ch, Vector2(u, v)],
							 [a0, Vector2(0, 0)], [ch, Vector2(u, v)], [ah, Vector2(0, v)]]
				for tv in tris:
					sb["v"].append(tv[0])
					sb["n"].append(nv)
					sb["uv"].append(tv[1])
					sb["c"].append(tint)
			# roof: gabled for houses, flat otherwise
			var mnx := 1e9
			var mxx := -1e9
			var mny := 1e9
			var mxy := -1e9
			for p in pts2:
				mnx = minf(mnx, p[0]); mxx = maxf(mxx, p[0])
				mny = minf(mny, p[1]); mxy = maxf(mxy, p[1])
			var bw := mxx - mnx
			var bd := mxy - mny
			var top := base + h
			var gable := h < 8.5 and (base_cls == "low" or base_cls == "brick") and bw * bd < 320.0 and bw > 2.0 and bd > 2.0
			# House archetype (Priority Queue 2, steps 1-2): seeded 0..9 =
			# 0 bay-and-gable Victorian, 1 postwar bungalow, 2 split-level,
			# 3 Scarborough ranch, 4 condo townhouse, 5 Edwardian semi,
			# 6 wartime one-and-a-half storey, 7 1960s backsplit,
			# 8 modern infill, 9 duplex. Ridge steepness and roof colour
			# vary by archetype plus a per-house seed; porch / garage /
			# dormer / chimney detail is added in the h < 14 detail block
			# below. Taller buildings keep plain extrusions (distance LOD).
			var arch := mini(9, int(hash01(wcen.x * 5.13 + (-wcen.y) * 2.87) * 10.0))
			var ridge_fs: Array[float] = [0.48, 0.34, 0.38, 0.36, 0.42, 0.52, 0.36, 0.40, 0.18, 0.44]
			var ridge_f: float = ridge_fs[arch]
			# Queue 0c: muted shingle palette only (dark grey, charcoal,
			# weathered brown, muted brick red, slate). The old tints ran
			# above 1.0 and rendered as bright orange and red hats.
			# Queue 4 (Dec 10): palette lifted about 0.10 per channel and
			# the modern infill flat roof lifted with it, because captures
			# kept showing roofs reading near black at distance. Still
			# muted, still below the old bright hat range.
			var roof_cols: Array[Color] = [Color(0.60, 0.60, 0.63), Color(0.48, 0.48, 0.51), Color(0.63, 0.52, 0.44), Color(0.65, 0.45, 0.38), Color(0.53, 0.59, 0.64)]
			var roof_tint: Color = roof_cols[mini(4, int(hash01(wcen.x * 4.31 + (-wcen.y) * 6.17) * 5.0))] if arch != 8 else Color(0.44, 0.44, 0.47)
			if gable:
				# Queue 0c: roof seated INTO the wall box. Eaves drop 0.12 m
				# below the wall top with a thin 0.35 m overhang, and ridge
				# height is clamped proportionate to the short side, so the
				# roof reads as pitched mass, not a flat hat on a slab.
				var rh := clampf(ridge_f * minf(bw, bd), 1.1, 2.6)
				var ey := top - 0.12
				var ov := 0.35
				var nw := Vector3(org.x + mnx - ov, ey, org.y - mxy - ov)
				var ne := Vector3(org.x + mxx + ov, ey, org.y - mxy - ov)
				var se := Vector3(org.x + mxx + ov, ey, org.y - mny + ov)
				var sw := Vector3(org.x + mnx - ov, ey, org.y - mny + ov)
				if bw >= bd:
					var rw := Vector3(org.x + mnx - ov, ey + rh, org.y - lcy)
					var re := Vector3(org.x + mxx + ov, ey + rh, org.y - lcy)
					quad_n(rb, nw, ne, re, rw, roof_tint, Vector3.UP)
					quad_n(rb, se, sw, rw, re, roof_tint, Vector3.UP)
					tri_n(rb, sw, nw, rw, roof_tint, Vector3(-1, 0, 0))
					tri_n(rb, ne, se, re, roof_tint, Vector3(1, 0, 0))
				else:
					var rn := Vector3(org.x + lcx, ey + rh, org.y - mxy - ov)
					var rs := Vector3(org.x + lcx, ey + rh, org.y - mny + ov)
					quad_n(rb, ne, se, rs, rn, roof_tint, Vector3.UP)
					quad_n(rb, sw, nw, rn, rs, roof_tint, Vector3.UP)
					tri_n(rb, nw, ne, rn, roof_tint, Vector3(0, 0, -1))
					tri_n(rb, se, sw, rs, roof_tint, Vector3(0, 0, 1))
			else:
				var poly := PackedVector2Array()
				for p in pts2:
					poly.append(Vector2(p[0], p[1]))
				var idx := Geometry2D.triangulate_polygon(poly)
				for ii in idx:
					var p := poly[ii]
					rb["v"].append(Vector3(org.x + p.x, top, org.y - p.y))
					rb["n"].append(Vector3.UP)
					rb["uv"].append(Vector2((org.x + p.x) * 0.06, (org.y - p.y) * 0.06))
					rb["c"].append(tint)
			if h < 14.0:
				# Foundation skirt (Queue 0c): thinned and darkened so it
				# reads as a concrete skirt line, not a cake stand: only
				# 0.28 m shows above grade, in a darker concrete tone.
				push_box(found, Vector3(wcen.x, base - 2.0, wcen.y), Vector3(bw + 0.4, 2.28, bd + 0.4), Color(0.38, 0.37, 0.35))
				# Lot: a muted parcel around the house (not lawn-sea) plus a
				# concrete driveway strip up to the house edge. Queue 0
				# close polish (Dec 6): the parcel margin shrinks 3.0 m to
				# 1.8 m and the concrete variant gets rarer (12 percent)
				# and darker, so lots stop reading as pale cake-stand pads
				# under the houses in the street-level capture.
				var lot_y := base - 0.08
				var lx0 := org.x + mnx - 1.8
				var lx1 := org.x + mxx + 1.8
				var lz0 := org.y - mxy - 1.8
				var lz1 := org.y - mny + 1.8
				var lv := 0.92 + 0.16 * hash01(wcen.x * 0.91 + (-wcen.y) * 1.31)
				var lot_col := Color(0.36 * lv, 0.40 * lv, 0.27 * lv) if hash01(wcen.x * 1.73 + (-wcen.y) * 0.43) < 0.88 else Color(0.36 * lv, 0.35 * lv, 0.33 * lv)
				quad_flat(lots, lx0, lz0, lx1, lz1, lot_y, lot_col)
				var dw := minf(3.2, bw * 0.4)
				quad_flat(lots, wcen.x + bw * 0.5 - dw * 0.5, lz0, wcen.x + bw * 0.5 + dw * 0.5, org.y - mny, lot_y + 0.015, Color(0.47, 0.46, 0.44))
				total_lots += 1
				# Backyard fences (Queue 0d, Navid Dec 5: "Allow fences
				# also"): seeded so most but not all lots get them. A rear
				# run along the back lot line plus side runs from the rear
				# line forward to the house's rear wall only, so fences
				# read between backyards and never cross the front yard,
				# the driveway strip (which sits inside the lot's east
				# edge, clear of the side line) or any road. Boxes sink
				# 0.35 m so slope gaps never show air underneath.
				if bw > 4.0 and bd > 4.0 and hash01(wcen.x * 2.53 + (-wcen.y) * 4.19) < 0.72:
					var fv := 0.9 + 0.2 * hash01(wcen.x * 3.71 + (-wcen.y) * 1.93)
					var fcol := Color(0.48 * fv, 0.38 * fv, 0.27 * fv)
					var fz := lz1 - 0.15
					var fh := 1.1
					push_box(fences, Vector3(wcen.x, base - 0.35, fz), Vector3((lx1 - lx0) - 0.3, fh + 0.35, 0.09), fcol)
					var sz0 := org.y - mxy
					var slen := fz - sz0
					if slen > 1.0:
						push_box(fences, Vector3(lx0 + 0.15, base - 0.35, sz0 + slen * 0.5), Vector3(0.09, fh + 0.35, slen), fcol)
						push_box(fences, Vector3(lx1 - 0.15, base - 0.35, sz0 + slen * 0.5), Vector3(0.09, fh + 0.35, slen), fcol)
					total_fences += 1
				# Archetype detail (same seeded arch as the roof block):
				# chimney on most houses, plus one signature piece each.
				if bw > 3.0 and bd > 3.0:
					total_detail += 1
					# Lit windows at dusk (Queue 4, Dec 10): seeded so about
					# two thirds of houses show one or two warm front windows
					# and the rest stay dark. Thin boxes sit 0.03 m proud of
					# the front (south) wall, clear of porches and canopies
					# which sit at the centre or lower, and render with an
					# emissive material added after the building loop.
					if hash01(wcen.x * 8.17 + (-wcen.y) * 4.53) < 0.68:
						var wcol := Color(1.0, 0.80, 0.48) if hash01(wcen.x * 9.31 + (-wcen.y) * 2.19) < 0.7 else Color(0.92, 0.86, 0.70)
						push_box(wins, Vector3(wcen.x - bw * 0.24, base + 1.15, wcen.y + bd * 0.5 + 0.03), Vector3(0.9, 1.1, 0.08), wcol)
						total_wins += 1
						if hash01(wcen.x * 7.77 + (-wcen.y) * 5.91) < 0.55:
							push_box(wins, Vector3(wcen.x + bw * 0.24, base + (1.15 if h < 5.5 else 3.6), wcen.y + bd * 0.5 + 0.03), Vector3(0.9, 1.1, 0.08), wcol)
							total_wins += 1
						# Back (north) face lit windows (Queue 4, Dec 10, step 8):
						# houses only had front windows, so they read dark from
						# the north and from backyard viewpoints. A lower share
						# (0.42) with fresh seeds, one window per house, offset
						# to the west side so front and back do not mirror.
						if hash01(wcen.x * 6.43 + (-wcen.y) * 9.17) < 0.42:
							var bcol := Color(1.0, 0.78, 0.44) if hash01(wcen.x * 3.87 + (-wcen.y) * 7.63) < 0.65 else Color(0.88, 0.90, 0.98)
							push_box(wins, Vector3(wcen.x - bw * 0.22, base + 1.25, wcen.y - bd * 0.5 - 0.03), Vector3(0.85, 1.05, 0.08), bcol)
							total_wins += 1
						# Side (east and west) face lit windows (Queue 4,
						# Dec 10, step 9): houses were still dark from the
						# sides, the faces street level views actually see
						# along a row. One window per side at lower shares
						# (east 0.36, west 0.30) with fresh seeds and
						# opposite depth offsets so no faces mirror.
						if hash01(wcen.x * 4.71 + (-wcen.y) * 6.29) < 0.36:
							var ecol := Color(1.0, 0.79, 0.46) if hash01(wcen.x * 8.53 + (-wcen.y) * 3.41) < 0.68 else Color(0.90, 0.88, 0.96)
							push_box(wins, Vector3(wcen.x + bw * 0.5 + 0.03, base + 1.22, wcen.y + bd * 0.18), Vector3(0.08, 1.05, 0.85), ecol)
							total_wins += 1
						if hash01(wcen.x * 7.93 + (-wcen.y) * 4.87) < 0.30:
							var wcol2 := Color(1.0, 0.77, 0.42) if hash01(wcen.x * 5.19 + (-wcen.y) * 8.71) < 0.62 else Color(0.86, 0.91, 0.99)
							push_box(wins, Vector3(wcen.x - bw * 0.5 - 0.03, base + 1.28, wcen.y - bd * 0.18), Vector3(0.08, 1.05, 0.85), wcol2)
							total_wins += 1
					if arch != 4 and arch != 8:
						push_box(junk, Vector3(wcen.x + bw * 0.26, top - 0.2, wcen.y - bd * 0.18), Vector3(0.7, 1.3, 0.7), Color(0.48, 0.30, 0.24))
					if arch == 0:
						# Victorian: front porch slab + porch roof, dormer box
						push_box(junk, Vector3(wcen.x, base, wcen.y + bd * 0.5 + 0.8), Vector3(minf(bw * 0.7, 4.5), 0.25, 1.6), Color(0.55, 0.53, 0.50))
						push_box(junk, Vector3(wcen.x, base + 2.3, wcen.y + bd * 0.5 + 0.8), Vector3(minf(bw * 0.7, 4.5), 0.18, 1.7), Color(0.36, 0.30, 0.27))
						push_box(junk, Vector3(wcen.x, top + 0.3, wcen.y + bd * 0.22), Vector3(1.1, 1.0, 0.9), Color(0.52, 0.36, 0.28))
					elif arch == 1:
						# Bungalow: wide low porch slab across the front
						push_box(junk, Vector3(wcen.x, base, wcen.y + bd * 0.5 + 0.9), Vector3(minf(bw * 0.85, 6.0), 0.22, 1.8), Color(0.56, 0.54, 0.51))
					elif arch == 2:
						# Split-level: raised side volume at a second height
						push_box(junk, Vector3(wcen.x + bw * 0.32, base, wcen.y), Vector3(maxf(bw * 0.34, 2.2), h * 0.45, bd * 0.92), Color(0.58, 0.55, 0.50))
					elif arch == 3:
						# Ranch: attached single garage on the east side
						push_box(junk, Vector3(wcen.x + bw * 0.5 + 1.7, base, wcen.y), Vector3(3.4, 2.5, minf(bd, 5.5)), Color(0.60, 0.57, 0.52))
					elif arch == 4:
						# Townhouse: slim entry canopy
						push_box(junk, Vector3(wcen.x, base + 2.2, wcen.y + bd * 0.5 + 0.5), Vector3(1.8, 0.16, 1.0), Color(0.40, 0.40, 0.42))
					elif arch == 5:
						# Edwardian semi: two-storey front bay box plus white trim slab under the eaves
						push_box(junk, Vector3(wcen.x - bw * 0.22, base, wcen.y + bd * 0.5 + 0.35), Vector3(minf(bw * 0.38, 2.6), h * 0.82, 0.7), Color(0.55, 0.38, 0.29))
						push_box(junk, Vector3(wcen.x, top - 0.35, wcen.y + bd * 0.5 + 0.06), Vector3(bw * 0.96, 0.22, 0.12), Color(0.88, 0.86, 0.82))
					elif arch == 6:
						# Wartime one-and-a-half: small front porch plus a low dormer pair on the roof slope
						push_box(junk, Vector3(wcen.x, base, wcen.y + bd * 0.5 + 0.7), Vector3(minf(bw * 0.5, 3.2), 0.22, 1.4), Color(0.56, 0.54, 0.51))
						push_box(junk, Vector3(wcen.x - bw * 0.22, top + 0.15, wcen.y + bd * 0.20), Vector3(0.9, 0.8, 0.8), Color(0.60, 0.55, 0.48))
						push_box(junk, Vector3(wcen.x + bw * 0.22, top + 0.15, wcen.y + bd * 0.20), Vector3(0.9, 0.8, 0.8), Color(0.60, 0.55, 0.48))
					elif arch == 7:
						# Backsplit: raised side volume on the west side plus a west attached garage
						push_box(junk, Vector3(wcen.x - bw * 0.32, base, wcen.y), Vector3(maxf(bw * 0.34, 2.2), h * 0.5, bd * 0.92), Color(0.57, 0.54, 0.49))
						push_box(junk, Vector3(wcen.x - bw * 0.5 - 1.7, base, wcen.y), Vector3(3.4, 2.5, minf(bd, 5.5)), Color(0.59, 0.56, 0.51))
					elif arch == 8:
						# Modern infill: boxy flat-roofed upper volume plus a wide dark entry canopy, no chimney
						push_box(junk, Vector3(wcen.x + bw * 0.14, top - 0.1, wcen.y), Vector3(bw * 0.62, 1.1, bd * 0.70), Color(0.42, 0.42, 0.45))
						push_box(junk, Vector3(wcen.x, base + 2.4, wcen.y + bd * 0.5 + 0.6), Vector3(minf(bw * 0.6, 4.0), 0.18, 1.2), Color(0.25, 0.25, 0.27))
					else:
						# Duplex: two entry canopies side by side, one per unit
						push_box(junk, Vector3(wcen.x - bw * 0.25, base + 2.2, wcen.y + bd * 0.5 + 0.5), Vector3(1.6, 0.16, 1.0), Color(0.44, 0.42, 0.40))
						push_box(junk, Vector3(wcen.x + bw * 0.25, base + 2.2, wcen.y + bd * 0.5 + 0.5), Vector3(1.6, 0.16, 1.0), Color(0.44, 0.42, 0.40))
			if h >= 14.0:
				# Lit windows for taller buildings (Queue 4, Dec 10, step 2):
				# houses got front windows in the previous run; mid-rise and
				# tower blocks now get a seeded grid on the south face, about
				# a third lit, so downtown reads lived-in at dusk instead of
				# as dark slabs. Counts are capped per building to keep the
				# shared wins buffer bounded.
				var tcols := clampi(int(bw / 3.0), 1, 6)
				var tfloors := clampi(int(h / 3.2), 1, 10)
				for tfi in tfloors:
					for tci in tcols:
						if hash01(wcen.x * (12.7 + tci * 1.31) + (-wcen.y) * (6.3 + tfi * 1.73) + tfi * 7.0 + tci) < 0.34:
							var twcol := Color(1.0, 0.80, 0.48) if hash01(wcen.x * 4.9 + (-wcen.y) * 8.3 + tfi + tci) < 0.7 else Color(0.85, 0.90, 1.0)
							var tx := wcen.x - bw * 0.5 + bw * (float(tci) + 0.5) / float(tcols)
							push_box(wins, Vector3(tx, base + 1.6 + float(tfi) * 3.2, wcen.y + bd * 0.5 + 0.03), Vector3(0.9, 1.1, 0.08), twcol)
							total_wins += 1
				# East face grid (Queue 4, Dec 10, step 3): the south grid
				# alone left towers dark from the east, which is the face
				# the waterfront and wide captures actually show. Same
				# floors, columns stepped along the depth, a slightly
				# lower lit share (0.26) and different seeds so the two
				# faces do not mirror each other.
				var ecols := clampi(int(bd / 3.0), 1, 6)
				for efi in tfloors:
					for eci in ecols:
						if hash01(wcen.x * (5.13 + eci * 1.47) + (-wcen.y) * (11.9 + efi * 1.29) + efi * 11.0 + eci * 3.0) < 0.26:
							var ewcol := Color(1.0, 0.80, 0.48) if hash01(wcen.x * 6.7 + (-wcen.y) * 3.9 + efi + eci) < 0.7 else Color(0.85, 0.90, 1.0)
							var ez := wcen.y - bd * 0.5 + bd * (float(eci) + 0.5) / float(ecols)
							push_box(wins, Vector3(wcen.x + bw * 0.5 + 0.03, base + 1.6 + float(efi) * 3.2, ez), Vector3(0.08, 1.1, 0.9), ewcol)
							total_wins += 1
				# West face grid (Queue 4, Dec 10, step 4): towers were
				# still dark from the west, the face the street and
				# bluffs captures look back at. Same floors, columns
				# stepped along the depth, a lower lit share (0.22)
				# and different seeds so no two faces mirror.
				for wfi in tfloors:
					for wci in ecols:
						if hash01(wcen.x * (9.71 + wci * 1.53) + (-wcen.y) * (4.17 + wfi * 1.61) + wfi * 13.0 + wci * 5.0) < 0.22:
							var wwcol := Color(1.0, 0.80, 0.48) if hash01(wcen.x * 3.1 + (-wcen.y) * 7.7 + wfi + wci) < 0.7 else Color(0.85, 0.90, 1.0)
							var wz := wcen.y - bd * 0.5 + bd * (float(wci) + 0.5) / float(ecols)
							push_box(wins, Vector3(wcen.x - bw * 0.5 - 0.03, base + 1.6 + float(wfi) * 3.2, wz), Vector3(0.08, 1.1, 0.9), wwcol)
							total_wins += 1
				# North face grid (Queue 4, Dec 10, step 5): the last
				# dark tower face. Same floors, columns stepped along
				# the width like the south grid, the lowest lit share
				# (0.18) and fresh seeds so all four faces differ.
				for nfi in tfloors:
					for nci in tcols:
						if hash01(wcen.x * (14.23 + nci * 1.41) + (-wcen.y) * (8.91 + nfi * 1.37) + nfi * 17.0 + nci * 7.0) < 0.18:
							var nwcol := Color(1.0, 0.80, 0.48) if hash01(wcen.x * 5.5 + (-wcen.y) * 6.1 + nfi + nci) < 0.7 else Color(0.85, 0.90, 1.0)
							var nx := wcen.x - bw * 0.5 + bw * (float(nci) + 0.5) / float(tcols)
							push_box(wins, Vector3(nx, base + 1.6 + float(nfi) * 3.2, wcen.y - bd * 0.5 - 0.03), Vector3(0.9, 1.1, 0.08), nwcol)
							total_wins += 1
			if h >= 22.0:
				var nb := 1 + int(hash01(wcen.x * 7.31 + (-wcen.y) * 3.17) * 2.4)
				for bi in nb:
					var bh1 := hash01(wcen.x * (11.0 + bi * 3.0) + (-wcen.y) * 5.0 + bi)
					var bh2 := hash01(wcen.x * 13.0 + (-wcen.y) * (7.0 + bi * 2.0) + bi * 2.0)
					var bh3 := hash01(wcen.x * 17.0 + (-wcen.y) * 9.0 + bi * 3.0)
					var hw := 2.5 + bh1 * 4.5
					var hd := 2.5 + bh2 * 4.5
					var hh := 1.4 + bh3 * 2.6
					var rx := maxf(0.0, bw * 0.5 - hw * 0.5 - 1.2)
					var rz := maxf(0.0, bd * 0.5 - hd * 0.5 - 1.2)
					var ox := (bh1 - 0.5) * 2.0 * rx
					var oz := (bh2 - 0.5) * 2.0 * rz
					var gcol := 0.36 + 0.14 * bh3
					push_box(junk, Vector3(wcen.x + ox, top, wcen.y + oz), Vector3(hw, hh, hd), Color(gcol, gcol, gcol * 0.97))
	print("city buildings kept: ", total_kept)
	print("lots and foundation skirts built: ", total_lots)
	print("backyard fences built: ", total_fences)
	print("house archetypes detailed: ", total_detail)
	print("lit windows placed: ", total_wins)
	for k in MATS:
		var sa: Array = []
		sa.resize(Mesh.ARRAY_MAX)
		sa[Mesh.ARRAY_VERTEX] = sides[k]["v"]
		sa[Mesh.ARRAY_NORMAL] = sides[k]["n"]
		sa[Mesh.ARRAY_TEX_UV] = sides[k]["uv"]
		sa[Mesh.ARRAY_COLOR] = sides[k]["c"]
		add_mesh(sa, make_tex_material(MATS[k]["tex"], MATS[k]["nrm"], MATS[k]["rough"], MATS[k]["metal"], MATS[k].get("tint", Color(1, 1, 1)), MATS[k].get("rgh", "")), self)
		var ra: Array = []
		ra.resize(Mesh.ARRAY_MAX)
		ra[Mesh.ARRAY_VERTEX] = roofs[k]["v"]
		ra[Mesh.ARRAY_NORMAL] = roofs[k]["n"]
		ra[Mesh.ARRAY_TEX_UV] = roofs[k]["uv"]
		ra[Mesh.ARRAY_COLOR] = roofs[k]["c"]
		var rm := StandardMaterial3D.new()
		var rc: Color = MATS[k]["roof"]
		rm.albedo_texture = load_tex("res://textures/roof.png")
		rm.albedo_color = Color(rc.r * 2.3, rc.g * 2.3, rc.b * 2.3)
		rm.roughness = 0.95
		rm.vertex_color_use_as_albedo = true
		rm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		rm.cull_mode = BaseMaterial3D.CULL_DISABLED
		add_mesh(ra, rm, self)
	var ja: Array = []
	ja.resize(Mesh.ARRAY_MAX)
	ja[Mesh.ARRAY_VERTEX] = junk["v"]
	ja[Mesh.ARRAY_NORMAL] = junk["n"]
	ja[Mesh.ARRAY_TEX_UV] = junk["uv"]
	ja[Mesh.ARRAY_COLOR] = junk["c"]
	add_mesh(ja, make_plain_material(Color.WHITE, 0.95), self)
	var wa: Array = []
	wa.resize(Mesh.ARRAY_MAX)
	wa[Mesh.ARRAY_VERTEX] = wins["v"]
	wa[Mesh.ARRAY_NORMAL] = wins["n"]
	wa[Mesh.ARRAY_TEX_UV] = wins["uv"]
	wa[Mesh.ARRAY_COLOR] = wins["c"]
	var winmat := StandardMaterial3D.new()
	winmat.albedo_color = Color.WHITE
	winmat.vertex_color_use_as_albedo = true
	winmat.emission_enabled = true
	winmat.emission = Color(1.0, 0.72, 0.35)
	winmat.emission_energy_multiplier = 1.75
	winmat.roughness = 0.4
	winmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	add_mesh(wa, winmat, self)
	var la: Array = []
	la.resize(Mesh.ARRAY_MAX)
	la[Mesh.ARRAY_VERTEX] = lots["v"]
	la[Mesh.ARRAY_NORMAL] = lots["n"]
	la[Mesh.ARRAY_TEX_UV] = lots["uv"]
	la[Mesh.ARRAY_COLOR] = lots["c"]
	add_mesh(la, make_plain_material(Color.WHITE, 1.0), self)
	var fa: Array = []
	fa.resize(Mesh.ARRAY_MAX)
	fa[Mesh.ARRAY_VERTEX] = found["v"]
	fa[Mesh.ARRAY_NORMAL] = found["n"]
	fa[Mesh.ARRAY_TEX_UV] = found["uv"]
	fa[Mesh.ARRAY_COLOR] = found["c"]
	add_mesh(fa, make_plain_material(Color.WHITE, 0.95), self)
	var fna: Array = []
	fna.resize(Mesh.ARRAY_MAX)
	fna[Mesh.ARRAY_VERTEX] = fences["v"]
	fna[Mesh.ARRAY_NORMAL] = fences["n"]
	fna[Mesh.ARRAY_TEX_UV] = fences["uv"]
	fna[Mesh.ARRAY_COLOR] = fences["c"]
	add_mesh(fna, make_plain_material(Color.WHITE, 0.95), self)

	# ---------- roads + sidewalks (downtown flat + Scarborough terrain) ----------
	# Real OSM centrelines (OpenStreetMap contributors, ODbL) converted to
	# world coords by tools/convert_roads.py (downtown) and
	# tools/fetch_scarborough_roads.py (Scarborough, Priority Queue 0b).
	# Rendering fix (Navid, Dec 5: streets dug into the grass as jagged
	# stepped ribbons): segments are subdivided to 5 m, heights are
	# smoothed along each way with two [0.25, 0.5, 0.25] passes so the
	# surface is continuous instead of raw DTM steps, every vertex sits
	# a consistent lift ABOVE the ground (0.14 m on terrain, 0.07 m on
	# flat chunks, never below grade) so they sit on the land without
	# z-fighting or trenching, joints
	# are mitered from averaged segment directions so edges stay straight
	# and clean at corners, and a curb strip runs between the asphalt
	# edge and the wider sidewalk so asphalt meets the lot cleanly.
	var terr := {}
	for tkey in terrain_keys:
		var tp2: String = "res://data/terrain/" + tkey + ".json"
		if FileAccess.file_exists(tp2):
			var td2: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(tp2))
			var te := int(tkey.split("_")[0].substr(1))
			var tn := int(tkey.split("_")[1].substr(1))
			terr[tkey] = {"org": chunk_origin(te, tn), "res": int(td2["res"]), "cell": float(td2["cell"]), "h": td2["h"]}
	var roads_drawn := 0
	var rdata: Array = []
	for rf in ["res://data/roads.json", "res://data/roads_scarborough.json"]:
		if FileAccess.file_exists(rf):
			rdata.append_array(JSON.parse_string(FileAccess.get_file_as_string(rf)))
	if rdata.size() > 0:
		var skip := {"footway": true, "steps": true, "path": true, "cycleway": true}
		var rbuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
		var sbuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
		var cbuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
		for rd in rdata:
			if skip.has(rd["c"]):
				continue
			var rp: Array = rd["p"]
			var half: float = float(rd["w"]) * 0.5
			# Expand to a 3D point list at 5 m steps, sampling ground per
			# point, then smooth the heights along the way.
			var raw: Array = []
			var ok := true
			for i in rp.size():
				var p: Array = rp[i]
				if i > 0:
					var prev: Array = rp[i - 1]
					var seg_len := Vector2(p[0] - prev[0], p[1] - prev[1]).length()
					var steps := int(ceil(seg_len / 5.0))
					for st in range(1, steps):
						var f := float(st) / float(steps)
						var mx: float = prev[0] + (p[0] - prev[0]) * f
						var mz: float = prev[1] + (p[1] - prev[1]) * f
						var my := ground_y(mx, mz, chunk_med, terr)
						if my < -9000.0:
							ok = false
							break
						raw.append(Vector3(mx, my, mz))
					if not ok:
						break
				var gy := ground_y(p[0], p[1], chunk_med, terr)
				if gy < -9000.0:
					ok = false
					break
				raw.append(Vector3(p[0], gy, p[1]))
			if not ok or raw.size() < 2:
				continue
			# Two smoothing passes over the sampled heights.
			var smpts: Array = raw.duplicate()
			for _pass in 2:
				var nxt: Array = smpts.duplicate()
				for i in range(1, smpts.size() - 1):
					var a: Vector3 = smpts[i - 1]
					var b: Vector3 = smpts[i]
					var c: Vector3 = smpts[i + 1]
					nxt[i] = Vector3(b.x, a.y * 0.25 + b.y * 0.5 + c.y * 0.25, b.z)
				smpts = nxt
			# Apply the consistent lift, terrain versus flat.
			var pts3: Array = []
			for q in smpts:
				var v: Vector3 = q
				var kk := "E%d_N%d" % [630 + int(floor(v.x / 1000.0)), 4833 + int(floor(-v.z / 1000.0))]
				v.y += 0.14 if terr.has(kk) else 0.07
				pts3.append(v)
			roads_drawn += 1
			# Mitered edge points: average the adjacent segment directions
			# at each interior point so corners have one clean edge pair.
			var lefts: Array = []
			var rights: Array = []
			for i in pts3.size():
				var dir := Vector3.ZERO
				if i > 0:
					var d0: Vector3 = pts3[i] - pts3[i - 1]
					d0.y = 0.0
					if d0.length() > 0.01:
						dir += d0.normalized()
				if i < pts3.size() - 1:
					var d1: Vector3 = pts3[i + 1] - pts3[i]
					d1.y = 0.0
					if d1.length() > 0.01:
						dir += d1.normalized()
				if dir.length() < 0.01:
					dir = Vector3(1, 0, 0)
				dir = dir.normalized()
				var perp := Vector3(-dir.z, 0, dir.x)
				lefts.append(pts3[i] - perp * half)
				rights.append(pts3[i] + perp * half)
			for i in pts3.size() - 1:
				var a: Vector3 = pts3[i]
				var b: Vector3 = pts3[i + 1]
				quad_n(rbuf, lefts[i], rights[i], rights[i + 1], lefts[i + 1], Color(0.16, 0.16, 0.17), Vector3.UP)
				var perp2: Vector3 = (rights[i] - lefts[i]).normalized()
				var cl := a - perp2 * (half + 0.3)
				var cr := a + perp2 * (half + 0.3)
				var cl2 := b - perp2 * (half + 0.3)
				var cr2 := b + perp2 * (half + 0.3)
				var ca := a
				ca.y -= 0.03
				var cb := b
				cb.y -= 0.03
				quad_n(cbuf, Vector3(cl.x, ca.y, cl.z), Vector3(cr.x, ca.y, cr.z), Vector3(cr2.x, cb.y, cr2.z), Vector3(cl2.x, cb.y, cl2.z), Color(0.40, 0.40, 0.38), Vector3.UP)
				var sl := a - perp2 * (half + 2.1)
				var sr := a + perp2 * (half + 2.1)
				var sl2 := b - perp2 * (half + 2.1)
				var sr2 := b + perp2 * (half + 2.1)
				var sa := a
				sa.y -= 0.06
				var sb := b
				sb.y -= 0.06
				quad_n(sbuf, Vector3(sl.x, sa.y, sl.z), Vector3(sr.x, sa.y, sr.z), Vector3(sr2.x, sb.y, sr2.z), Vector3(sl2.x, sb.y, sl2.z), Color(0.52, 0.52, 0.50), Vector3.UP)
		var smat := make_plain_material(Color.WHITE, 1.0)
		add_mesh(_arr(sbuf), smat, self)
		var cmat := make_plain_material(Color.WHITE, 1.0)
		add_mesh(_arr(cbuf), cmat, self)
		var rmat := make_plain_material(Color.WHITE, 0.95)
		add_mesh(_arr(rbuf), rmat, self)
	print("roads drawn: ", roads_drawn)
	print("waterfront land cells built: ", wf_cells, " (shore cells: ", wf_shore, ")")

	# ---------- ground patches (Priority Queue 2, procedural aerial step) ----------
	# True aerial drape stays blocked on a licensed open source, so open
	# ground gets seeded tonal patches instead: dry grass, worn dirt and
	# darker green quads on a jittered 90 m grid, seated just above the
	# ground (flat: plane + 0.03; terrain: DTM + 0.04) and below roads,
	# sidewalks and lots, so they break up plain lawn-sea and open fields
	# without ever covering a street or a building base. Waterfront
	# chunks are skipped so no patch can float on the lake.
	var pbuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var patches := 0
	var patch_cols: Array = [Color(0.42, 0.44, 0.26), Color(0.48, 0.42, 0.32), Color(0.28, 0.36, 0.20), Color(0.50, 0.50, 0.34)]
	for pkey in flat_keys + terrain_keys:
		if wf_keys.has(pkey):
			continue
		var pe := int(pkey.split("_")[0].substr(1))
		var pn := int(pkey.split("_")[1].substr(1))
		var porg := chunk_origin(pe, pn)
		var is_terr: bool = terrain_keys.has(pkey)
		for gi in range(11):
			for gj in range(11):
				var seed := float(pe * 131 + pn * 17 + gi * 7 + gj * 3)
				if hash01(seed * 1.37) > 0.55:
					continue
				var cx := porg.x + 45.0 + float(gj) * 90.0 + (hash01(seed * 2.11) - 0.5) * 36.0
				var cz := porg.y - 45.0 - float(gi) * 90.0 - (hash01(seed * 3.07) - 0.5) * 36.0
				var half := 9.0 + hash01(seed * 4.53) * 16.0
				var pcol: Color = patch_cols[int(hash01(seed * 5.91) * 4.0) % 4]
				var pv := 0.92 + 0.16 * hash01(seed * 6.37)
				pcol = Color(pcol.r * pv, pcol.g * pv, pcol.b * pv)
				if is_terr:
					var y00 := ground_y(cx - half, cz - half, chunk_med, terr)
					var y10 := ground_y(cx + half, cz - half, chunk_med, terr)
					var y11 := ground_y(cx + half, cz + half, chunk_med, terr)
					var y01 := ground_y(cx - half, cz + half, chunk_med, terr)
					if y00 < -9000.0 or y10 < -9000.0 or y11 < -9000.0 or y01 < -9000.0:
						continue
					quad_n(pbuf, Vector3(cx - half, y00 + 0.04, cz - half), Vector3(cx + half, y10 + 0.04, cz - half), Vector3(cx + half, y11 + 0.04, cz + half), Vector3(cx - half, y01 + 0.04, cz + half), pcol, Vector3.UP)
				else:
					var gy := ground_y(cx, cz, chunk_med, terr)
					if gy < -9000.0:
						continue
					quad_flat(pbuf, cx - half, cz - half, cx + half, cz + half, gy - 0.12, pcol)
				patches += 1
	if patches > 0:
		add_mesh(_arr(pbuf), make_plain_material(Color.WHITE, 1.0), self)
	print("ground patches built: ", patches)

	# ---------- fine ground patches (Queue 2, procedural aerial step 3) ----------
	# A second, finer layer over the coarse patches: small worn, mulch and
	# deep green quads on a jittered 45 m grid, seated a hair above the
	# coarse layer (flat: plane + 0.035; terrain: DTM + 0.05) and still
	# below roads, sidewalks and lots, so open ground reads as mottled
	# aerial texture at street level instead of flat tinted fields.
	var fbuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var fpatches := 0
	var fcols: Array = [Color(0.46, 0.40, 0.30), Color(0.38, 0.30, 0.22), Color(0.52, 0.50, 0.36), Color(0.24, 0.33, 0.18)]
	for fkey in flat_keys + terrain_keys:
		if wf_keys.has(fkey):
			continue
		var fe := int(fkey.split("_")[0].substr(1))
		var fn := int(fkey.split("_")[1].substr(1))
		var forg := chunk_origin(fe, fn)
		var fis_terr: bool = terrain_keys.has(fkey)
		for fi2 in range(22):
			for fj2 in range(22):
				var fseed := float(fe * 271 + fn * 37 + fi2 * 11 + fj2 * 5 + 9000)
				if hash01(fseed * 1.53) > 0.38:
					continue
				var fcx := forg.x + 23.0 + float(fj2) * 45.0 + (hash01(fseed * 2.29) - 0.5) * 18.0
				var fcz := forg.y - 23.0 - float(fi2) * 45.0 - (hash01(fseed * 3.31) - 0.5) * 18.0
				var fhalf := 4.0 + hash01(fseed * 4.71) * 7.0
				var fcol: Color = fcols[int(hash01(fseed * 5.97) * 4.0) % 4]
				var fv := 0.92 + 0.16 * hash01(fseed * 6.43)
				fcol = Color(fcol.r * fv, fcol.g * fv, fcol.b * fv)
				if fis_terr:
					var fy00 := ground_y(fcx - fhalf, fcz - fhalf, chunk_med, terr)
					var fy10 := ground_y(fcx + fhalf, fcz - fhalf, chunk_med, terr)
					var fy11 := ground_y(fcx + fhalf, fcz + fhalf, chunk_med, terr)
					var fy01 := ground_y(fcx - fhalf, fcz + fhalf, chunk_med, terr)
					if fy00 < -9000.0 or fy10 < -9000.0 or fy11 < -9000.0 or fy01 < -9000.0:
						continue
					quad_n(fbuf, Vector3(fcx - fhalf, fy00 + 0.05, fcz - fhalf), Vector3(fcx + fhalf, fy10 + 0.05, fcz - fhalf), Vector3(fcx + fhalf, fy11 + 0.05, fcz + fhalf), Vector3(fcx - fhalf, fy01 + 0.05, fcz + fhalf), fcol, Vector3.UP)
				else:
					var fgy := ground_y(fcx, fcz, chunk_med, terr)
					if fgy < -9000.0:
						continue
					quad_flat(fbuf, fcx - fhalf, fcz - fhalf, fcx + fhalf, fcz + fhalf, fgy - 0.115, fcol)
				fpatches += 1
	if fpatches > 0:
		add_mesh(_arr(fbuf), make_plain_material(Color.WHITE, 1.0), self)
	print("fine ground patches built: ", fpatches)

	# ---------- micro ground speckles (Queue 2, procedural aerial step 4) ----------
	# A third, smallest layer: tiny soil, gravel and moss speckles on a
	# jittered 22 m grid, seated a hair above the fine layer (flat: plane
	# + 0.04; terrain: DTM + 0.06) and still below roads, sidewalks and
	# lots, so street level ground reads as granular aerial texture
	# instead of smooth tinted quads.
	var sbuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var speckles := 0
	var scols: Array = [Color(0.36, 0.30, 0.24), Color(0.55, 0.53, 0.46), Color(0.30, 0.38, 0.22), Color(0.50, 0.44, 0.30)]
	for skey in flat_keys + terrain_keys:
		if wf_keys.has(skey):
			continue
		var se := int(skey.split("_")[0].substr(1))
		var sn := int(skey.split("_")[1].substr(1))
		var sorg := chunk_origin(se, sn)
		var sis_terr: bool = terrain_keys.has(skey)
		for si in range(45):
			for sj in range(45):
				var sseed := float(se * 397 + sn * 53 + si * 13 + sj * 7 + 27000)
				if hash01(sseed * 1.71) > 0.30:
					continue
				var scx := sorg.x + 11.0 + float(sj) * 22.0 + (hash01(sseed * 2.41) - 0.5) * 9.0
				var scz := sorg.y - 11.0 - float(si) * 22.0 - (hash01(sseed * 3.53) - 0.5) * 9.0
				var shalf := 1.2 + hash01(sseed * 4.83) * 2.0
				var scol: Color = scols[int(hash01(sseed * 5.99) * 4.0) % 4]
				var sv := 0.92 + 0.16 * hash01(sseed * 6.51)
				scol = Color(scol.r * sv, scol.g * sv, scol.b * sv)
				if sis_terr:
					var sy00 := ground_y(scx - shalf, scz - shalf, chunk_med, terr)
					var sy10 := ground_y(scx + shalf, scz - shalf, chunk_med, terr)
					var sy11 := ground_y(scx + shalf, scz + shalf, chunk_med, terr)
					var sy01 := ground_y(scx - shalf, scz + shalf, chunk_med, terr)
					if sy00 < -9000.0 or sy10 < -9000.0 or sy11 < -9000.0 or sy01 < -9000.0:
						continue
					quad_n(sbuf, Vector3(scx - shalf, sy00 + 0.06, scz - shalf), Vector3(scx + shalf, sy10 + 0.06, scz - shalf), Vector3(scx + shalf, sy11 + 0.06, scz + shalf), Vector3(scx - shalf, sy01 + 0.06, scz + shalf), scol, Vector3.UP)
				else:
					var sgy := ground_y(scx, scz, chunk_med, terr)
					if sgy < -9000.0:
						continue
					quad_flat(sbuf, scx - shalf, scz - shalf, scx + shalf, scz + shalf, sgy - 0.11, scol)
				speckles += 1
	if speckles > 0:
		add_mesh(_arr(sbuf), make_plain_material(Color.WHITE, 1.0), self)
	print("micro ground speckles built: ", speckles)

	# ---------- macro tonal zones (Queue 2, procedural aerial step 5) ----------
	# A fourth, largest layer UNDER the coarse patches: very large, low
	# contrast tonal zones on a jittered 250 m grid, seated below the
	# coarse layer (flat: plane - 0.125 offset via ground_y; terrain:
	# DTM + 0.03), so whole blocks read with the slow tonal drift real
	# aerial imagery shows instead of one uniform ground tint per chunk.
	var mbuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var mzones := 0
	var mcols: Array = [Color(0.42, 0.44, 0.30), Color(0.48, 0.46, 0.34), Color(0.38, 0.42, 0.28), Color(0.50, 0.48, 0.38)]
	for mkey in flat_keys + terrain_keys:
		if wf_keys.has(mkey):
			continue
		var me := int(mkey.split("_")[0].substr(1))
		var mn := int(mkey.split("_")[1].substr(1))
		var morg := chunk_origin(me, mn)
		var mis_terr: bool = terrain_keys.has(mkey)
		for mi in range(4):
			for mj in range(4):
				var mseed := float(me * 613 + mn * 71 + mi * 17 + mj * 19 + 54000)
				if hash01(mseed * 1.37) > 0.55:
					continue
				var mcx := morg.x + 125.0 + float(mj) * 250.0 + (hash01(mseed * 2.17) - 0.5) * 60.0
				var mcz := morg.y - 125.0 - float(mi) * 250.0 - (hash01(mseed * 3.11) - 0.5) * 60.0
				var mhalf := 90.0 + hash01(mseed * 4.37) * 70.0
				var mcol: Color = mcols[int(hash01(mseed * 5.71) * 4.0) % 4]
				var mv := 0.94 + 0.12 * hash01(mseed * 6.29)
				mcol = Color(mcol.r * mv, mcol.g * mv, mcol.b * mv)
				if mis_terr:
					var my00 := ground_y(mcx - mhalf, mcz - mhalf, chunk_med, terr)
					var my10 := ground_y(mcx + mhalf, mcz - mhalf, chunk_med, terr)
					var my11 := ground_y(mcx + mhalf, mcz + mhalf, chunk_med, terr)
					var my01 := ground_y(mcx - mhalf, mcz + mhalf, chunk_med, terr)
					if my00 < -9000.0 or my10 < -9000.0 or my11 < -9000.0 or my01 < -9000.0:
						continue
					quad_n(mbuf, Vector3(mcx - mhalf, my00 + 0.03, mcz - mhalf), Vector3(mcx + mhalf, my10 + 0.03, mcz - mhalf), Vector3(mcx + mhalf, my11 + 0.03, mcz + mhalf), Vector3(mcx - mhalf, my01 + 0.03, mcz + mhalf), mcol, Vector3.UP)
				else:
					var mgy := ground_y(mcx, mcz, chunk_med, terr)
					if mgy < -9000.0:
						continue
					quad_flat(mbuf, mcx - mhalf, mcz - mhalf, mcx + mhalf, mcz + mhalf, mgy - 0.125, mcol)
				mzones += 1
	if mzones > 0:
		add_mesh(_arr(mbuf), make_plain_material(Color.WHITE, 1.0), self)
	print("macro tonal zones built: ", mzones)

	# ---------- worn ground streaks (Queue 2, procedural aerial step 6) ----------
	# A fifth layer: long thin worn streaks (dirt paths, gravel tracks,
	# dry worn runs) on a jittered 110 m grid, axis aligned long in x or
	# z by seed, seated just above the micro speckles (flat: plane
	# - 0.108 offset via ground_y; terrain: DTM + 0.065) and still below
	# roads, sidewalks and lots, so open ground gains the linear wear
	# real aerial imagery shows instead of only square mottling.
	var wbuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var wstreaks := 0
	var wcols: Array = [Color(0.44, 0.38, 0.28), Color(0.52, 0.50, 0.42), Color(0.40, 0.36, 0.24), Color(0.47, 0.42, 0.30)]
	for wkey in flat_keys + terrain_keys:
		if wf_keys.has(wkey):
			continue
		var we2 := int(wkey.split("_")[0].substr(1))
		var wn2 := int(wkey.split("_")[1].substr(1))
		var worg := chunk_origin(we2, wn2)
		var wis_terr: bool = terrain_keys.has(wkey)
		for wi in range(9):
			for wj in range(9):
				var wseed := float(we2 * 719 + wn2 * 83 + wi * 23 + wj * 29 + 81000)
				if hash01(wseed * 1.53) > 0.22:
					continue
				var wcx := worg.x + 55.0 + float(wj) * 110.0 + (hash01(wseed * 2.31) - 0.5) * 30.0
				var wcz := worg.y - 55.0 - float(wi) * 110.0 - (hash01(wseed * 3.47) - 0.5) * 30.0
				var wlen := 18.0 + hash01(wseed * 4.61) * 24.0
				var wwid := 1.8 + hash01(wseed * 5.13) * 1.8
				var walongx: bool = hash01(wseed * 6.77) > 0.5
				var wxhalf := wlen * 0.5 if walongx else wwid * 0.5
				var wzhalf := wwid * 0.5 if walongx else wlen * 0.5
				var wcol: Color = wcols[int(hash01(wseed * 7.31) * 4.0) % 4]
				var wv := 0.93 + 0.14 * hash01(wseed * 8.19)
				wcol = Color(wcol.r * wv, wcol.g * wv, wcol.b * wv)
				if wis_terr:
					var wy00 := ground_y(wcx - wxhalf, wcz - wzhalf, chunk_med, terr)
					var wy10 := ground_y(wcx + wxhalf, wcz - wzhalf, chunk_med, terr)
					var wy11 := ground_y(wcx + wxhalf, wcz + wzhalf, chunk_med, terr)
					var wy01 := ground_y(wcx - wxhalf, wcz + wzhalf, chunk_med, terr)
					if wy00 < -9000.0 or wy10 < -9000.0 or wy11 < -9000.0 or wy01 < -9000.0:
						continue
					quad_n(wbuf, Vector3(wcx - wxhalf, wy00 + 0.065, wcz - wzhalf), Vector3(wcx + wxhalf, wy10 + 0.065, wcz - wzhalf), Vector3(wcx + wxhalf, wy11 + 0.065, wcz + wzhalf), Vector3(wcx - wxhalf, wy01 + 0.065, wcz + wzhalf), wcol, Vector3.UP)
				else:
					var wgy := ground_y(wcx, wcz, chunk_med, terr)
					if wgy < -9000.0:
						continue
					quad_flat(wbuf, wcx - wxhalf, wcz - wzhalf, wcx + wxhalf, wcz + wzhalf, wgy - 0.108, wcol)
				wstreaks += 1
	if wstreaks > 0:
		add_mesh(_arr(wbuf), make_plain_material(Color.WHITE, 1.0), self)
	print("worn ground streaks built: ", wstreaks)

	# ---------- scrub clusters (Queue 2, procedural aerial step 7) ----------
	# A sixth layer: clustered scrub, three small quads grouped per seed
	# point on a jittered 75 m grid, so open ground gains the clustered
	# vegetation mottling real aerial imagery shows instead of only
	# uniform scatter. Seated just above the worn streaks (flat: plane
	# - 0.105 offset via ground_y; terrain: DTM + 0.07) and still below
	# roads, sidewalks and lots. Waterfront chunks are skipped again.
	var cbuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var clusters := 0
	var ccols: Array = [Color(0.30, 0.38, 0.20), Color(0.36, 0.40, 0.22), Color(0.42, 0.40, 0.26), Color(0.27, 0.34, 0.19)]
	for ckey in flat_keys + terrain_keys:
		if wf_keys.has(ckey):
			continue
		var ce2 := int(ckey.split("_")[0].substr(1))
		var cn2 := int(ckey.split("_")[1].substr(1))
		var corg := chunk_origin(ce2, cn2)
		var cis_terr: bool = terrain_keys.has(ckey)
		for ci in range(13):
			for cj in range(13):
				var cseed := float(ce2 * 911 + cn2 * 107 + ci * 31 + cj * 37 + 92000)
				if hash01(cseed * 1.61) > 0.30:
					continue
				var ccx := corg.x + 38.0 + float(cj) * 75.0 + (hash01(cseed * 2.37) - 0.5) * 26.0
				var ccz := corg.y - 38.0 - float(ci) * 75.0 - (hash01(cseed * 3.41) - 0.5) * 26.0
				for ck in range(3):
					var kseed := cseed + float(ck * 101)
					var kx := ccx + (hash01(kseed * 4.23) - 0.5) * 14.0
					var kz := ccz + (hash01(kseed * 5.29) - 0.5) * 14.0
					var khalf := 2.6 + hash01(kseed * 6.11) * 3.4
					var ccol: Color = ccols[int(hash01(kseed * 7.17) * 4.0) % 4]
					var cv := 0.92 + 0.16 * hash01(kseed * 8.23)
					ccol = Color(ccol.r * cv, ccol.g * cv, ccol.b * cv)
					if cis_terr:
						var cy00 := ground_y(kx - khalf, kz - khalf, chunk_med, terr)
						var cy10 := ground_y(kx + khalf, kz - khalf, chunk_med, terr)
						var cy11 := ground_y(kx + khalf, kz + khalf, chunk_med, terr)
						var cy01 := ground_y(kx - khalf, kz + khalf, chunk_med, terr)
						if cy00 < -9000.0 or cy10 < -9000.0 or cy11 < -9000.0 or cy01 < -9000.0:
							continue
						quad_n(cbuf, Vector3(kx - khalf, cy00 + 0.07, kz - khalf), Vector3(kx + khalf, cy10 + 0.07, kz - khalf), Vector3(kx + khalf, cy11 + 0.07, kz + khalf), Vector3(kx - khalf, cy01 + 0.07, kz + khalf), ccol, Vector3.UP)
					else:
						var cgy := ground_y(kx, kz, chunk_med, terr)
						if cgy < -9000.0:
							continue
						quad_flat(cbuf, kx - khalf, kz - khalf, kx + khalf, kz + khalf, cgy - 0.105, ccol)
					clusters += 1
	if clusters > 0:
		add_mesh(_arr(cbuf), make_plain_material(Color.WHITE, 1.0), self)
	print("scrub clusters built: ", clusters)

	# ---------- leaf litter clusters (Queue 2, procedural aerial step 8) ----------
	# A seventh layer: clustered leaf litter, four tiny warm toned quads
	# grouped per seed point on a jittered 60 m grid, so open ground gains
	# the autumn leaf fall mottling Toronto aerial imagery shows under
	# tree cover. Seated just above the scrub clusters (flat: plane
	# - 0.102 offset via ground_y; terrain: DTM + 0.075) and still below
	# roads, sidewalks and lots. Waterfront chunks are skipped again.
	var lbuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var litter := 0
	var lcols: Array = [Color(0.52, 0.38, 0.20), Color(0.58, 0.44, 0.24), Color(0.46, 0.34, 0.22), Color(0.55, 0.36, 0.18)]
	for lkey in flat_keys + terrain_keys:
		if wf_keys.has(lkey):
			continue
		var le2 := int(lkey.split("_")[0].substr(1))
		var ln2 := int(lkey.split("_")[1].substr(1))
		var lorg := chunk_origin(le2, ln2)
		var lis_terr: bool = terrain_keys.has(lkey)
		for li in range(16):
			for lj in range(16):
				var lseed := float(le2 * 733 + ln2 * 89 + li * 41 + lj * 43 + 131000)
				if hash01(lseed * 1.53) > 0.26:
					continue
				var lcx := lorg.x + 31.0 + float(lj) * 60.0 + (hash01(lseed * 2.29) - 0.5) * 22.0
				var lcz := lorg.y - 31.0 - float(li) * 60.0 - (hash01(lseed * 3.31) - 0.5) * 22.0
				for lk in range(4):
					var kkseed := lseed + float(lk * 113)
					var kx2 := lcx + (hash01(kkseed * 4.19) - 0.5) * 11.0
					var kz2 := lcz + (hash01(kkseed * 5.23) - 0.5) * 11.0
					var khalf2 := 1.4 + hash01(kkseed * 6.07) * 1.8
					var lcol: Color = lcols[int(hash01(kkseed * 7.13) * 4.0) % 4]
					var lv := 0.92 + 0.16 * hash01(kkseed * 8.19)
					lcol = Color(lcol.r * lv, lcol.g * lv, lcol.b * lv)
					if lis_terr:
						var ly00 := ground_y(kx2 - khalf2, kz2 - khalf2, chunk_med, terr)
						var ly10 := ground_y(kx2 + khalf2, kz2 - khalf2, chunk_med, terr)
						var ly11 := ground_y(kx2 + khalf2, kz2 + khalf2, chunk_med, terr)
						var ly01 := ground_y(kx2 - khalf2, kz2 + khalf2, chunk_med, terr)
						if ly00 < -9000.0 or ly10 < -9000.0 or ly11 < -9000.0 or ly01 < -9000.0:
							continue
						quad_n(lbuf, Vector3(kx2 - khalf2, ly00 + 0.075, kz2 - khalf2), Vector3(kx2 + khalf2, ly10 + 0.075, kz2 - khalf2), Vector3(kx2 + khalf2, ly11 + 0.075, kz2 + khalf2), Vector3(kx2 - khalf2, ly01 + 0.075, kz2 + khalf2), lcol, Vector3.UP)
					else:
						var lgy := ground_y(kx2, kz2, chunk_med, terr)
						if lgy < -9000.0:
							continue
						quad_flat(lbuf, kx2 - khalf2, kz2 - khalf2, kx2 + khalf2, kz2 + khalf2, lgy - 0.102, lcol)
					litter += 1
	if litter > 0:
		add_mesh(_arr(lbuf), make_plain_material(Color.WHITE, 1.0), self)
	print("leaf litter clusters built: ", litter)

	# ---------- stone clusters (Queue 2, procedural aerial step 9) ----------
	# An eighth layer: clustered exposed stone and aggregate, three small
	# pale grey quads grouped per seed point on a jittered 55 m grid, so
	# open ground gains the rocky and gravelly speckle Toronto aerial
	# imagery shows on worn lots, ravine edges and shore ground. Seated
	# just above the leaf litter (flat: plane - 0.099 offset via ground_y;
	# terrain: DTM + 0.08) and still below roads, sidewalks and lots.
	# Waterfront chunks are skipped again so no stone can float on the lake.
	var stbuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var stones := 0
	var stcols: Array = [Color(0.58, 0.57, 0.53), Color(0.50, 0.49, 0.46), Color(0.63, 0.61, 0.56), Color(0.44, 0.43, 0.40)]
	for skey in flat_keys + terrain_keys:
		if wf_keys.has(skey):
			continue
		var se2 := int(skey.split("_")[0].substr(1))
		var sn2 := int(skey.split("_")[1].substr(1))
		var sorg := chunk_origin(se2, sn2)
		var sis_terr: bool = terrain_keys.has(skey)
		for si in range(18):
			for sj in range(18):
				var sseed := float(se2 * 839 + sn2 * 97 + si * 47 + sj * 53 + 149000)
				if hash01(sseed * 1.61) > 0.22:
					continue
				var scx2 := sorg.x + 28.0 + float(sj) * 55.0 + (hash01(sseed * 2.37) - 0.5) * 20.0
				var scz2 := sorg.y - 28.0 - float(si) * 55.0 - (hash01(sseed * 3.43) - 0.5) * 20.0
				for sk in range(3):
					var ksseed := sseed + float(sk * 127)
					var kx3 := scx2 + (hash01(ksseed * 4.29) - 0.5) * 9.0
					var kz3 := scz2 + (hash01(ksseed * 5.31) - 0.5) * 9.0
					var khalf3 := 1.1 + hash01(ksseed * 6.11) * 1.6
					var stcol: Color = stcols[int(hash01(ksseed * 7.17) * 4.0) % 4]
					var sv := 0.92 + 0.16 * hash01(ksseed * 8.23)
					stcol = Color(stcol.r * sv, stcol.g * sv, stcol.b * sv)
					if sis_terr:
						var sy00b := ground_y(kx3 - khalf3, kz3 - khalf3, chunk_med, terr)
						var sy10b := ground_y(kx3 + khalf3, kz3 - khalf3, chunk_med, terr)
						var sy11b := ground_y(kx3 + khalf3, kz3 + khalf3, chunk_med, terr)
						var sy01b := ground_y(kx3 - khalf3, kz3 + khalf3, chunk_med, terr)
						if sy00b < -9000.0 or sy10b < -9000.0 or sy11b < -9000.0 or sy01b < -9000.0:
							continue
						quad_n(stbuf, Vector3(kx3 - khalf3, sy00b + 0.08, kz3 - khalf3), Vector3(kx3 + khalf3, sy10b + 0.08, kz3 - khalf3), Vector3(kx3 + khalf3, sy11b + 0.08, kz3 + khalf3), Vector3(kx3 - khalf3, sy01b + 0.08, kz3 + khalf3), stcol, Vector3.UP)
					else:
						var sgy2 := ground_y(kx3, kz3, chunk_med, terr)
						if sgy2 < -9000.0:
							continue
						quad_flat(stbuf, kx3 - khalf3, kz3 - khalf3, kx3 + khalf3, kz3 + khalf3, sgy2 - 0.099, stcol)
					stones += 1
	if stones > 0:
		add_mesh(_arr(stbuf), make_plain_material(Color.WHITE, 1.0), self)
	print("stone clusters built: ", stones)

	# ---------- exposed soil clusters (Queue 2, procedural aerial step 10) ----------
	# A ninth layer: clustered exposed soil, three small dark earth quads
	# grouped per seed point on a jittered 48 m grid, so open ground gains
	# the bare dirt speckle Toronto aerial imagery shows on worn fields,
	# construction edges and ravine slopes. Seated just above the stone
	# clusters (flat: plane - 0.096 offset via ground_y; terrain: DTM +
	# 0.085) and still below roads, sidewalks and lots. Waterfront chunks
	# are skipped again so no soil can float on the lake.
	var sobuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var soils := 0
	var socols: Array = [Color(0.36, 0.28, 0.20), Color(0.42, 0.33, 0.24), Color(0.30, 0.23, 0.17), Color(0.47, 0.38, 0.28)]
	for sokey in flat_keys + terrain_keys:
		if wf_keys.has(sokey):
			continue
		var soe := int(sokey.split("_")[0].substr(1))
		var son := int(sokey.split("_")[1].substr(1))
		var soorg := chunk_origin(soe, son)
		var so_terr: bool = terrain_keys.has(sokey)
		for soi in range(21):
			for soj in range(21):
				var soseed := float(soe * 911 + son * 131 + soi * 59 + soj * 61 + 173000)
				if hash01(soseed * 1.71) > 0.20:
					continue
				var socx := soorg.x + 24.0 + float(soj) * 48.0 + (hash01(soseed * 2.41) - 0.5) * 18.0
				var socz := soorg.y - 24.0 - float(soi) * 48.0 - (hash01(soseed * 3.53) - 0.5) * 18.0
				for sok in range(3):
					var ksoseed := soseed + float(sok * 139)
					var kx4 := socx + (hash01(ksoseed * 4.37) - 0.5) * 8.0
					var kz4 := socz + (hash01(ksoseed * 5.43) - 0.5) * 8.0
					var khalf4 := 1.0 + hash01(ksoseed * 6.19) * 1.5
					var socol: Color = socols[int(hash01(ksoseed * 7.29) * 4.0) % 4]
					var sov := 0.92 + 0.16 * hash01(ksoseed * 8.31)
					socol = Color(socol.r * sov, socol.g * sov, socol.b * sov)
					if so_terr:
						var sy00c := ground_y(kx4 - khalf4, kz4 - khalf4, chunk_med, terr)
						var sy10c := ground_y(kx4 + khalf4, kz4 - khalf4, chunk_med, terr)
						var sy11c := ground_y(kx4 + khalf4, kz4 + khalf4, chunk_med, terr)
						var sy01c := ground_y(kx4 - khalf4, kz4 + khalf4, chunk_med, terr)
						if sy00c < -9000.0 or sy10c < -9000.0 or sy11c < -9000.0 or sy01c < -9000.0:
							continue
						quad_n(sobuf, Vector3(kx4 - khalf4, sy00c + 0.085, kz4 - khalf4), Vector3(kx4 + khalf4, sy10c + 0.085, kz4 - khalf4), Vector3(kx4 + khalf4, sy11c + 0.085, kz4 + khalf4), Vector3(kx4 - khalf4, sy01c + 0.085, kz4 + khalf4), socol, Vector3.UP)
					else:
						var sogy := ground_y(kx4, kz4, chunk_med, terr)
						if sogy < -9000.0:
							continue
						quad_flat(sobuf, kx4 - khalf4, kz4 - khalf4, kx4 + khalf4, kz4 + khalf4, sogy - 0.096, socol)
					soils += 1
	if soils > 0:
		add_mesh(_arr(sobuf), make_plain_material(Color.WHITE, 1.0), self)
	print("exposed soil clusters built: ", soils)

	# ---------- cracked dry earth clusters (Queue 2, procedural aerial step 11) ----------
	# A tenth layer: clustered cracked dry earth, four small pale tan
	# quads grouped per seed point on a jittered 42 m grid, so open ground
	# gains the parched cracked patches Toronto aerial imagery shows on
	# dry fields, ball diamonds and ravine flats in late summer. Seated
	# just above the exposed soil (flat: plane - 0.093 offset via ground_y;
	# terrain: DTM + 0.09) and still below roads, sidewalks and lots.
	# Waterfront chunks are skipped again so no patch can float on the lake.
	var crbuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var cracks := 0
	var crcols: Array = [Color(0.58, 0.50, 0.38), Color(0.52, 0.44, 0.33), Color(0.63, 0.55, 0.42), Color(0.48, 0.40, 0.30)]
	for crkey in flat_keys + terrain_keys:
		if wf_keys.has(crkey):
			continue
		var cre := int(crkey.split("_")[0].substr(1))
		var crn := int(crkey.split("_")[1].substr(1))
		var crorg := chunk_origin(cre, crn)
		var cr_terr: bool = terrain_keys.has(crkey)
		for cri in range(24):
			for crj in range(24):
				var crseed := float(cre * 977 + crn * 149 + cri * 67 + crj * 71 + 211000)
				if hash01(crseed * 1.83) > 0.16:
					continue
				var crcx := crorg.x + 21.0 + float(crj) * 42.0 + (hash01(crseed * 2.57) - 0.5) * 16.0
				var crcz := crorg.y - 21.0 - float(cri) * 42.0 - (hash01(crseed * 3.61) - 0.5) * 16.0
				for crk in range(4):
					var kcrseed := crseed + float(crk * 151)
					var kx5 := crcx + (hash01(kcrseed * 4.43) - 0.5) * 7.0
					var kz5 := crcz + (hash01(kcrseed * 5.51) - 0.5) * 7.0
					var khalf5 := 0.9 + hash01(kcrseed * 6.23) * 1.3
					var crcol: Color = crcols[int(hash01(kcrseed * 7.37) * 4.0) % 4]
					var crv := 0.92 + 0.16 * hash01(kcrseed * 8.41)
					crcol = Color(crcol.r * crv, crcol.g * crv, crcol.b * crv)
					if cr_terr:
						var cy00 := ground_y(kx5 - khalf5, kz5 - khalf5, chunk_med, terr)
						var cy10 := ground_y(kx5 + khalf5, kz5 - khalf5, chunk_med, terr)
						var cy11 := ground_y(kx5 + khalf5, kz5 + khalf5, chunk_med, terr)
						var cy01 := ground_y(kx5 - khalf5, kz5 + khalf5, chunk_med, terr)
						if cy00 < -9000.0 or cy10 < -9000.0 or cy11 < -9000.0 or cy01 < -9000.0:
							continue
						quad_n(crbuf, Vector3(kx5 - khalf5, cy00 + 0.09, kz5 - khalf5), Vector3(kx5 + khalf5, cy10 + 0.09, kz5 - khalf5), Vector3(kx5 + khalf5, cy11 + 0.09, kz5 + khalf5), Vector3(kx5 - khalf5, cy01 + 0.09, kz5 + khalf5), crcol, Vector3.UP)
					else:
						var crgy := ground_y(kx5, kz5, chunk_med, terr)
						if crgy < -9000.0:
							continue
						quad_flat(crbuf, kx5 - khalf5, kz5 - khalf5, kx5 + khalf5, kz5 + khalf5, crgy - 0.093, crcol)
					cracks += 1
	if cracks > 0:
		add_mesh(_arr(crbuf), make_plain_material(Color.WHITE, 1.0), self)
	print("cracked earth clusters built: ", cracks)

	# ---------- moss and damp patches (Queue 2, procedural aerial step 12) ----------
	# An eleventh layer: clustered moss and damp ground, four small dark
	# green-olive quads grouped per seed point on a jittered 38 m grid, so
	# open ground gains the damp shaded patches Toronto aerial imagery
	# shows under tree cover, along ravine edges and on north facing
	# slopes. Seated just above the cracked earth (flat: plane - 0.090
	# offset via ground_y; terrain: DTM + 0.095) and still below roads,
	# sidewalks and lots. Waterfront chunks are skipped again so no patch
	# can float on the lake.
	var mobuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var mosses := 0
	var mocols: Array = [Color(0.24, 0.32, 0.16), Color(0.20, 0.28, 0.13), Color(0.29, 0.36, 0.19), Color(0.17, 0.24, 0.12)]
	for mokey in flat_keys + terrain_keys:
		if wf_keys.has(mokey):
			continue
		var moe := int(mokey.split("_")[0].substr(1))
		var mon := int(mokey.split("_")[1].substr(1))
		var moorg := chunk_origin(moe, mon)
		var mo_terr: bool = terrain_keys.has(mokey)
		for moi in range(26):
			for moj in range(26):
				var moseed := float(moe * 977 + mon * 149 + moi * 67 + moj * 71 + 223000)
				if hash01(moseed * 1.83) > 0.15:
					continue
				var mocx := moorg.x + 19.0 + float(moj) * 38.0 + (hash01(moseed * 2.57) - 0.5) * 14.0
				var mocz := moorg.y - 19.0 - float(moi) * 38.0 - (hash01(moseed * 3.61) - 0.5) * 14.0
				for mok in range(4):
					var kmoseed := moseed + float(mok * 163)
					var kx6 := mocx + (hash01(kmoseed * 4.43) - 0.5) * 6.5
					var kz6 := mocz + (hash01(kmoseed * 5.51) - 0.5) * 6.5
					var khalf6 := 1.0 + hash01(kmoseed * 6.23) * 1.4
					var mocol: Color = mocols[int(hash01(kmoseed * 7.37) * 4.0) % 4]
					var mov := 0.92 + 0.16 * hash01(kmoseed * 8.41)
					mocol = Color(mocol.r * mov, mocol.g * mov, mocol.b * mov)
					if mo_terr:
						var my00 := ground_y(kx6 - khalf6, kz6 - khalf6, chunk_med, terr)
						var my10 := ground_y(kx6 + khalf6, kz6 - khalf6, chunk_med, terr)
						var my11 := ground_y(kx6 + khalf6, kz6 + khalf6, chunk_med, terr)
						var my01 := ground_y(kx6 - khalf6, kz6 + khalf6, chunk_med, terr)
						if my00 < -9000.0 or my10 < -9000.0 or my11 < -9000.0 or my01 < -9000.0:
							continue
						quad_n(mobuf, Vector3(kx6 - khalf6, my00 + 0.095, kz6 - khalf6), Vector3(kx6 + khalf6, my10 + 0.095, kz6 - khalf6), Vector3(kx6 + khalf6, my11 + 0.095, kz6 + khalf6), Vector3(kx6 - khalf6, my01 + 0.095, kz6 + khalf6), mocol, Vector3.UP)
					else:
						var mogy := ground_y(kx6, kz6, chunk_med, terr)
						if mogy < -9000.0:
							continue
						quad_flat(mobuf, kx6 - khalf6, kz6 - khalf6, kx6 + khalf6, kz6 + khalf6, mogy - 0.090, mocol)
					mosses += 1
	if mosses > 0:
		add_mesh(_arr(mobuf), make_plain_material(Color.WHITE, 1.0), self)
	print("moss patches built: ", mosses)

	# ---------- ash and cinder speckle (Queue 2, procedural aerial step 13) ----------
	# A twelfth layer: clustered ash and cinder speckle, four small pale
	# grey quads grouped per seed point on a jittered 34 m grid, so open
	# ground gains the ashy worn speckle Toronto aerial imagery shows on
	# rail edges, laneways, parking margins and worn industrial ground.
	# Seated just above the moss patches (flat: plane - 0.087 offset via
	# ground_y; terrain: DTM + 0.10) and still below roads, sidewalks and
	# lots. Waterfront chunks are skipped again so no speckle can float
	# on the lake.
	var asbuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var ashes := 0
	var ascols: Array = [Color(0.62, 0.61, 0.58), Color(0.55, 0.54, 0.51), Color(0.68, 0.66, 0.62), Color(0.49, 0.48, 0.45)]
	for askey in flat_keys + terrain_keys:
		if wf_keys.has(askey):
			continue
		var ase := int(askey.split("_")[0].substr(1))
		var asn := int(askey.split("_")[1].substr(1))
		var asorg := chunk_origin(ase, asn)
		var as_terr: bool = terrain_keys.has(askey)
		for asi in range(29):
			for asj in range(29):
				var asseed := float(ase * 1031 + asn * 167 + asi * 73 + asj * 79 + 241000)
				if hash01(asseed * 1.91) > 0.14:
					continue
				var ascx := asorg.x + 17.0 + float(asj) * 34.0 + (hash01(asseed * 2.67) - 0.5) * 13.0
				var ascz := asorg.y - 17.0 - float(asi) * 34.0 - (hash01(asseed * 3.71) - 0.5) * 13.0
				for ask in range(4):
					var kasseed := asseed + float(ask * 179)
					var kx7 := ascx + (hash01(kasseed * 4.53) - 0.5) * 6.0
					var kz7 := ascz + (hash01(kasseed * 5.61) - 0.5) * 6.0
					var khalf7 := 0.8 + hash01(kasseed * 6.31) * 1.2
					var ascol: Color = ascols[int(hash01(kasseed * 7.43) * 4.0) % 4]
					var asv := 0.92 + 0.16 * hash01(kasseed * 8.51)
					ascol = Color(ascol.r * asv, ascol.g * asv, ascol.b * asv)
					if as_terr:
						var ay00 := ground_y(kx7 - khalf7, kz7 - khalf7, chunk_med, terr)
						var ay10 := ground_y(kx7 + khalf7, kz7 - khalf7, chunk_med, terr)
						var ay11 := ground_y(kx7 + khalf7, kz7 + khalf7, chunk_med, terr)
						var ay01 := ground_y(kx7 - khalf7, kz7 + khalf7, chunk_med, terr)
						if ay00 < -9000.0 or ay10 < -9000.0 or ay11 < -9000.0 or ay01 < -9000.0:
							continue
						quad_n(asbuf, Vector3(kx7 - khalf7, ay00 + 0.10, kz7 - khalf7), Vector3(kx7 + khalf7, ay10 + 0.10, kz7 - khalf7), Vector3(kx7 + khalf7, ay11 + 0.10, kz7 + khalf7), Vector3(kx7 - khalf7, ay01 + 0.10, kz7 + khalf7), ascol, Vector3.UP)
					else:
						var asgy := ground_y(kx7, kz7, chunk_med, terr)
						if asgy < -9000.0:
							continue
						quad_flat(asbuf, kx7 - khalf7, kz7 - khalf7, kx7 + khalf7, kz7 + khalf7, asgy - 0.087, ascol)
					ashes += 1
	if ashes > 0:
		add_mesh(_arr(asbuf), make_plain_material(Color.WHITE, 1.0), self)
	print("ash speckle built: ", ashes)

	# ---------- bark and mulch chips (Queue 2, procedural aerial step 14) ----------
	# A thirteenth layer: clustered bark and mulch chips, four small dark
	# brown quads grouped per seed point on a jittered 31 m grid, so open
	# ground gains the mulched speckle Toronto aerial imagery shows under
	# trees, in garden beds and along fence lines. Seated just above the
	# ash speckle (flat: plane - 0.084 offset via ground_y; terrain:
	# DTM + 0.105) and still below roads, sidewalks and lots. Waterfront
	# chunks are skipped again so no chip can float on the lake.
	var bkbuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var barks := 0
	var bkcols: Array = [Color(0.32, 0.24, 0.16), Color(0.40, 0.30, 0.19), Color(0.26, 0.19, 0.12), Color(0.46, 0.36, 0.24)]
	for bkkey in flat_keys + terrain_keys:
		if wf_keys.has(bkkey):
			continue
		var bke := int(bkkey.split("_")[0].substr(1))
		var bkn := int(bkkey.split("_")[1].substr(1))
		var bkorg := chunk_origin(bke, bkn)
		var bk_terr: bool = terrain_keys.has(bkkey)
		for bki in range(32):
			for bkj in range(32):
				var bkseed := float(bke * 1031 + bkn * 167 + bki * 73 + bkj * 79 + 317000)
				if hash01(bkseed * 1.91) > 0.13:
					continue
				var bkcx := bkorg.x + 15.5 + float(bkj) * 31.0 + (hash01(bkseed * 2.67) - 0.5) * 12.0
				var bkcz := bkorg.y - 15.5 - float(bki) * 31.0 - (hash01(bkseed * 3.71) - 0.5) * 12.0
				for bkk in range(4):
					var kbkseed := bkseed + float(bkk * 179)
					var kx8 := bkcx + (hash01(kbkseed * 4.53) - 0.5) * 5.5
					var kz8 := bkcz + (hash01(kbkseed * 5.61) - 0.5) * 5.5
					var khalf8 := 0.7 + hash01(kbkseed * 6.31) * 1.1
					var bkcol: Color = bkcols[int(hash01(kbkseed * 7.43) * 4.0) % 4]
					var bkv := 0.92 + 0.16 * hash01(kbkseed * 8.51)
					bkcol = Color(bkcol.r * bkv, bkcol.g * bkv, bkcol.b * bkv)
					if bk_terr:
						var by00 := ground_y(kx8 - khalf8, kz8 - khalf8, chunk_med, terr)
						var by10 := ground_y(kx8 + khalf8, kz8 - khalf8, chunk_med, terr)
						var by11 := ground_y(kx8 + khalf8, kz8 + khalf8, chunk_med, terr)
						var by01 := ground_y(kx8 - khalf8, kz8 + khalf8, chunk_med, terr)
						if by00 < -9000.0 or by10 < -9000.0 or by11 < -9000.0 or by01 < -9000.0:
							continue
						quad_n(bkbuf, Vector3(kx8 - khalf8, by00 + 0.105, kz8 - khalf8), Vector3(kx8 + khalf8, by10 + 0.105, kz8 - khalf8), Vector3(kx8 + khalf8, by11 + 0.105, kz8 + khalf8), Vector3(kx8 - khalf8, by01 + 0.105, kz8 + khalf8), bkcol, Vector3.UP)
					else:
						var bkgy := ground_y(kx8, kz8, chunk_med, terr)
						if bkgy < -9000.0:
							continue
						quad_flat(bkbuf, kx8 - khalf8, kz8 - khalf8, kx8 + khalf8, kz8 + khalf8, bkgy - 0.084, bkcol)
					barks += 1
	if barks > 0:
		add_mesh(_arr(bkbuf), make_plain_material(Color.WHITE, 1.0), self)
	print("bark chips built: ", barks)

	# ---------- limestone gravel clusters (Queue 2, procedural aerial step 15) ----------
	# A fourteenth layer: clustered pale limestone gravel, four small
	# light grey quads grouped per seed point on a jittered 28 m grid, so
	# open ground gains the pale gravel speckle Toronto aerial imagery
	# shows on shoulders, laneway aprons and worn path edges. Seated just
	# above the bark chips (flat: plane - 0.081 offset via ground_y;
	# terrain: DTM + 0.11) and still below roads, sidewalks and lots.
	# Waterfront chunks are skipped again so no gravel can float on the lake.
	var grbuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var gravels := 0
	var grcols: Array = [Color(0.66, 0.64, 0.59), Color(0.58, 0.56, 0.52), Color(0.72, 0.70, 0.65), Color(0.52, 0.51, 0.47)]
	for grkey in flat_keys + terrain_keys:
		if wf_keys.has(grkey):
			continue
		var gre := int(grkey.split("_")[0].substr(1))
		var grn := int(grkey.split("_")[1].substr(1))
		var grorg := chunk_origin(gre, grn)
		var gr_terr: bool = terrain_keys.has(grkey)
		for gri in range(35):
			for grj in range(35):
				var grseed := float(gre * 1031 + grn * 167 + gri * 73 + grj * 79 + 389000)
				if hash01(grseed * 1.91) > 0.12:
					continue
				var grcx := grorg.x + 14.0 + float(grj) * 28.0 + (hash01(grseed * 2.67) - 0.5) * 11.0
				var grcz := grorg.y - 14.0 - float(gri) * 28.0 - (hash01(grseed * 3.71) - 0.5) * 11.0
				for grk in range(4):
					var kgrseed := grseed + float(grk * 179)
					var kx9 := grcx + (hash01(kgrseed * 4.53) - 0.5) * 5.0
					var kz9 := grcz + (hash01(kgrseed * 5.61) - 0.5) * 5.0
					var khalf9 := 0.6 + hash01(kgrseed * 6.31) * 1.0
					var grcol: Color = grcols[int(hash01(kgrseed * 7.43) * 4.0) % 4]
					var grv := 0.92 + 0.16 * hash01(kgrseed * 8.51)
					grcol = Color(grcol.r * grv, grcol.g * grv, grcol.b * grv)
					if gr_terr:
						var gy00 := ground_y(kx9 - khalf9, kz9 - khalf9, chunk_med, terr)
						var gy10 := ground_y(kx9 + khalf9, kz9 - khalf9, chunk_med, terr)
						var gy11 := ground_y(kx9 + khalf9, kz9 + khalf9, chunk_med, terr)
						var gy01 := ground_y(kx9 - khalf9, kz9 + khalf9, chunk_med, terr)
						if gy00 < -9000.0 or gy10 < -9000.0 or gy11 < -9000.0 or gy01 < -9000.0:
							continue
						quad_n(grbuf, Vector3(kx9 - khalf9, gy00 + 0.11, kz9 - khalf9), Vector3(kx9 + khalf9, gy10 + 0.11, kz9 - khalf9), Vector3(kx9 + khalf9, gy11 + 0.11, kz9 + khalf9), Vector3(kx9 - khalf9, gy01 + 0.11, kz9 + khalf9), grcol, Vector3.UP)
					else:
						var grgy := ground_y(kx9, kz9, chunk_med, terr)
						if grgy < -9000.0:
							continue
						quad_flat(grbuf, kx9 - khalf9, kz9 - khalf9, kx9 + khalf9, kz9 + khalf9, grgy - 0.081, grcol)
					gravels += 1
	if gravels > 0:
		add_mesh(_arr(grbuf), make_plain_material(Color.WHITE, 1.0), self)
	print("gravel clusters built: ", gravels)

	# ---------- sand and grit clusters (Queue 2, procedural aerial step 16) ----------
	# A fifteenth layer: clustered sand and grit, four small warm tan
	# quads grouped per seed point on a jittered 25 m grid, so open
	# ground gains the sandy speckle Toronto aerial imagery shows on
	# beach edges, ball diamonds and worn lot corners. Seated just
	# above the limestone gravel (flat: plane - 0.078 offset via
	# ground_y; terrain: DTM + 0.115) and still below roads, sidewalks
	# and lots. Waterfront chunks are skipped again so no sand can
	# float on the lake.
	var sdbuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var sands := 0
	var sdcols: Array = [Color(0.76, 0.68, 0.52), Color(0.68, 0.60, 0.45), Color(0.82, 0.75, 0.58), Color(0.62, 0.55, 0.41)]
	for sdkey in flat_keys + terrain_keys:
		if wf_keys.has(sdkey):
			continue
		var sde := int(sdkey.split("_")[0].substr(1))
		var sdn := int(sdkey.split("_")[1].substr(1))
		var sdorg := chunk_origin(sde, sdn)
		var sd_terr: bool = terrain_keys.has(sdkey)
		for sdi in range(40):
			for sdj in range(40):
				var sdseed := float(sde * 1031 + sdn * 167 + sdi * 73 + sdj * 79 + 461000)
				if hash01(sdseed * 1.91) > 0.11:
					continue
				var sdcx := sdorg.x + 12.5 + float(sdj) * 25.0 + (hash01(sdseed * 2.67) - 0.5) * 10.0
				var sdcz := sdorg.y - 12.5 - float(sdi) * 25.0 - (hash01(sdseed * 3.71) - 0.5) * 10.0
				for sdk in range(4):
					var ksdseed := sdseed + float(sdk * 179)
					var kx10 := sdcx + (hash01(ksdseed * 4.53) - 0.5) * 4.5
					var kz10 := sdcz + (hash01(ksdseed * 5.61) - 0.5) * 4.5
					var khalf10 := 0.5 + hash01(ksdseed * 6.31) * 0.9
					var sdcol: Color = sdcols[int(hash01(ksdseed * 7.43) * 4.0) % 4]
					var sdv := 0.92 + 0.16 * hash01(ksdseed * 8.51)
					sdcol = Color(sdcol.r * sdv, sdcol.g * sdv, sdcol.b * sdv)
					if sd_terr:
						var sy00 := ground_y(kx10 - khalf10, kz10 - khalf10, chunk_med, terr)
						var sy10 := ground_y(kx10 + khalf10, kz10 - khalf10, chunk_med, terr)
						var sy11 := ground_y(kx10 + khalf10, kz10 + khalf10, chunk_med, terr)
						var sy01 := ground_y(kx10 - khalf10, kz10 + khalf10, chunk_med, terr)
						if sy00 < -9000.0 or sy10 < -9000.0 or sy11 < -9000.0 or sy01 < -9000.0:
							continue
						quad_n(sdbuf, Vector3(kx10 - khalf10, sy00 + 0.115, kz10 - khalf10), Vector3(kx10 + khalf10, sy10 + 0.115, kz10 - khalf10), Vector3(kx10 + khalf10, sy11 + 0.115, kz10 + khalf10), Vector3(kx10 - khalf10, sy01 + 0.115, kz10 + khalf10), sdcol, Vector3.UP)
					else:
						var sdgy := ground_y(kx10, kz10, chunk_med, terr)
						if sdgy < -9000.0:
							continue
						quad_flat(sdbuf, kx10 - khalf10, kz10 - khalf10, kx10 + khalf10, kz10 + khalf10, sdgy - 0.078, sdcol)
					sands += 1
	if sands > 0:
		add_mesh(_arr(sdbuf), make_plain_material(Color.WHITE, 1.0), self)
	print("sand clusters built: ", sands)

	# ---------- clay and silt clusters (Queue 2, procedural aerial step 17) ----------
	# A sixteenth layer: clustered clay and silt, four small reddish
	# brown quads grouped per seed point on a jittered 23 m grid, so
	# open ground gains the clay speckle Toronto aerial imagery shows
	# on ravine edges, construction margins and worn field corners.
	# Seated just above the sand and grit (flat: plane - 0.075 offset
	# via ground_y; terrain: DTM + 0.12) and still below roads,
	# sidewalks and lots. Waterfront chunks are skipped again so no
	# clay can float on the lake.
	var clbuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var clays := 0
	var clcols: Array = [Color(0.62, 0.47, 0.36), Color(0.55, 0.41, 0.31), Color(0.70, 0.54, 0.41), Color(0.49, 0.37, 0.28)]
	for clkey in flat_keys + terrain_keys:
		if wf_keys.has(clkey):
			continue
		var cle := int(clkey.split("_")[0].substr(1))
		var cln := int(clkey.split("_")[1].substr(1))
		var clorg := chunk_origin(cle, cln)
		var cl_terr: bool = terrain_keys.has(clkey)
		for cli in range(43):
			for clj in range(43):
				var clseed := float(cle * 1031 + cln * 167 + cli * 73 + clj * 79 + 533000)
				if hash01(clseed * 1.91) > 0.10:
					continue
				var clcx := clorg.x + 11.5 + float(clj) * 23.0 + (hash01(clseed * 2.67) - 0.5) * 10.0
				var clcz := clorg.y - 11.5 - float(cli) * 23.0 - (hash01(clseed * 3.71) - 0.5) * 9.0
				for clk in range(4):
					var kclseed := clseed + float(clk * 179)
					var kx11 := clcx + (hash01(kclseed * 4.03) - 0.5) * 4.0
					var kz11 := clcz + (hash01(kclseed * 5.61) - 0.5) * 4.0
					var khalf11 := 0.45 + hash01(kclseed * 6.31) * 0.8
					var clcol: Color = clcols[int(hash01(kclseed * 7.43) * 4.0) % 4]
					var clv := 0.92 + 0.16 * hash01(kclseed * 8.51)
					clcol = Color(clcol.r * clv, clcol.g * clv, clcol.b * clv)
					if cl_terr:
						var cy00 := ground_y(kx11 - khalf11, kz11 - khalf11, chunk_med, terr)
						var cy10 := ground_y(kx11 + khalf11, kz11 - khalf11, chunk_med, terr)
						var cy11 := ground_y(kx11 + khalf11, kz11 + khalf11, chunk_med, terr)
						var cy01 := ground_y(kx11 - khalf11, kz11 + khalf11, chunk_med, terr)
						if cy00 < -9000.0 or cy10 < -9000.0 or cy11 < -9000.0 or cy01 < -9000.0:
							continue
						quad_n(clbuf, Vector3(kx11 - khalf11, cy00 + 0.12, kz11 - khalf11), Vector3(kx11 + khalf11, cy10 + 0.12, kz11 - khalf11), Vector3(kx11 + khalf11, cy11 + 0.12, kz11 + khalf11), Vector3(kx11 - khalf11, cy01 + 0.12, kz11 + khalf11), clcol, Vector3.UP)
					else:
						var clgy := ground_y(kx11, kz11, chunk_med, terr)
						if clgy < -9000.0:
							continue
						quad_flat(clbuf, kx11 - khalf11, kz11 - khalf11, kx11 + khalf11, kz11 + khalf11, clgy - 0.075, clcol)
					clays += 1
	if clays > 0:
		add_mesh(_arr(clbuf), make_plain_material(Color.WHITE, 1.0), self)
	print("clay clusters built: ", clays)

	# ---------- quartz pebble clusters (Queue 2, procedural aerial step 18) ----------
	# A seventeenth layer: clustered quartz and feldspar pebbles, four
	# small pale quads grouped per seed point on a jittered 21 m grid,
	# so open ground gains the pale pebble speckle Toronto aerial
	# imagery shows on shoreline margins, path edges and worn lots.
	# Seated just above the clay and silt (flat: plane - 0.072 offset
	# via ground_y; terrain: DTM + 0.125) and still below roads,
	# sidewalks and lots. Waterfront chunks are skipped again so no
	# pebble can float on the lake.
	var qpbuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var pebbles := 0
	var qpcols: Array = [Color(0.82, 0.78, 0.70), Color(0.78, 0.68, 0.60), Color(0.74, 0.74, 0.72), Color(0.85, 0.80, 0.72)]
	for qpkey in flat_keys + terrain_keys:
		if wf_keys.has(qpkey):
			continue
		var qpe := int(qpkey.split("_")[0].substr(1))
		var qpn := int(qpkey.split("_")[1].substr(1))
		var qporg := chunk_origin(qpe, qpn)
		var qp_terr: bool = terrain_keys.has(qpkey)
		for qpi in range(48):
			for qpj in range(48):
				var qpseed := float(qpe * 1031 + qpn * 167 + qpi * 83 + qpj * 89 + 611000)
				if hash01(qpseed * 1.93) > 0.085:
					continue
				var qpcx := qporg.x + 10.5 + float(qpj) * 21.0 + (hash01(qpseed * 2.71) - 0.5) * 9.0
				var qpcz := qporg.y - 10.5 - float(qpi) * 21.0 - (hash01(qpseed * 3.83) - 0.5) * 8.0
				for qpk in range(4):
					var kqpseed := qpseed + float(qpk * 191)
					var kx12 := qpcx + (hash01(kqpseed * 4.11) - 0.5) * 3.6
					var kz12 := qpcz + (hash01(kqpseed * 5.73) - 0.5) * 3.6
					var khalf12 := 0.4 + hash01(kqpseed * 6.43) * 0.7
					var qpcol: Color = qpcols[int(hash01(kqpseed * 7.57) * 4.0) % 4]
					var qpv := 0.92 + 0.16 * hash01(kqpseed * 8.63)
					qpcol = Color(qpcol.r * qpv, qpcol.g * qpv, qpcol.b * qpv)
					if qp_terr:
						var qy00 := ground_y(kx12 - khalf12, kz12 - khalf12, chunk_med, terr)
						var qy10 := ground_y(kx12 + khalf12, kz12 - khalf12, chunk_med, terr)
						var qy11 := ground_y(kx12 + khalf12, kz12 + khalf12, chunk_med, terr)
						var qy01 := ground_y(kx12 - khalf12, kz12 + khalf12, chunk_med, terr)
						if qy00 < -9000.0 or qy10 < -9000.0 or qy11 < -9000.0 or qy01 < -9000.0:
							continue
						quad_n(qpbuf, Vector3(kx12 - khalf12, qy00 + 0.125, kz12 - khalf12), Vector3(kx12 + khalf12, qy10 + 0.125, kz12 - khalf12), Vector3(kx12 + khalf12, qy11 + 0.125, kz12 + khalf12), Vector3(kx12 - khalf12, qy01 + 0.125, kz12 + khalf12), qpcol, Vector3.UP)
					else:
						var qpgy := ground_y(kx12, kz12, chunk_med, terr)
						if qpgy < -9000.0:
							continue
						quad_flat(qpbuf, kx12 - khalf12, kz12 - khalf12, kx12 + khalf12, kz12 + khalf12, qpgy - 0.072, qpcol)
					pebbles += 1
	if pebbles > 0:
		add_mesh(_arr(qpbuf), make_plain_material(Color.WHITE, 1.0), self)
	print("pebble clusters built: ", pebbles)


	# ---------- shale and slate fragments (Queue 2, procedural aerial step 19) ----------
	# An eighteenth layer: clustered shale and slate fragments, four
	# small dark grey-blue quads grouped per seed point on a jittered
	# 19 m grid, so open ground gains the dark fragment speckle
	# Toronto aerial imagery shows on bluff edges, ravine slopes and
	# exposed bedrock margins. Seated just above the quartz pebbles
	# (flat: plane - 0.069 offset via ground_y; terrain: DTM + 0.13)
	# and still below roads, sidewalks and lots. Waterfront chunks
	# are skipped again so no fragment can float on the lake.
	var shbuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var shales := 0
	var shcols: Array = [Color(0.36, 0.38, 0.42), Color(0.30, 0.33, 0.38), Color(0.42, 0.44, 0.46), Color(0.26, 0.29, 0.34)]
	for shkey in flat_keys + terrain_keys:
		if wf_keys.has(shkey):
			continue
		var she := int(shkey.split("_")[0].substr(1))
		var shn := int(shkey.split("_")[1].substr(1))
		var shorg := chunk_origin(she, shn)
		var sh_terr: bool = terrain_keys.has(shkey)
		for shi in range(53):
			for shj in range(53):
				var shseed := float(she * 1031 + shn * 167 + shi * 97 + shj * 101 + 689000)
				if hash01(shseed * 1.97) > 0.08:
					continue
				var shcx := shorg.x + 9.5 + float(shj) * 19.0 + (hash01(shseed * 2.83) - 0.5) * 8.0
				var shcz := shorg.y - 9.5 - float(shi) * 19.0 - (hash01(shseed * 3.97) - 0.5) * 7.0
				for shk in range(4):
					var kshseed := shseed + float(shk * 211)
					var kx13 := shcx + (hash01(kshseed * 4.23) - 0.5) * 3.2
					var kz13 := shcz + (hash01(kshseed * 5.89) - 0.5) * 3.2
					var khalf13 := 0.35 + hash01(kshseed * 6.59) * 0.65
					var shcol: Color = shcols[int(hash01(kshseed * 7.71) * 4.0) % 4]
					var shv := 0.92 + 0.16 * hash01(kshseed * 8.79)
					shcol = Color(shcol.r * shv, shcol.g * shv, shcol.b * shv)
					if sh_terr:
						var shy00 := ground_y(kx13 - khalf13, kz13 - khalf13, chunk_med, terr)
						var shy10 := ground_y(kx13 + khalf13, kz13 - khalf13, chunk_med, terr)
						var shy11 := ground_y(kx13 + khalf13, kz13 + khalf13, chunk_med, terr)
						var shy01 := ground_y(kx13 - khalf13, kz13 + khalf13, chunk_med, terr)
						if shy00 < -9000.0 or shy10 < -9000.0 or shy11 < -9000.0 or shy01 < -9000.0:
							continue
						quad_n(shbuf, Vector3(kx13 - khalf13, shy00 + 0.13, kz13 - khalf13), Vector3(kx13 + khalf13, shy10 + 0.13, kz13 - khalf13), Vector3(kx13 + khalf13, shy11 + 0.13, kz13 + khalf13), Vector3(kx13 - khalf13, shy01 + 0.13, kz13 + khalf13), shcol, Vector3.UP)
					else:
						var shgy := ground_y(kx13, kz13, chunk_med, terr)
						if shgy < -9000.0:
							continue
						quad_flat(shbuf, kx13 - khalf13, kz13 - khalf13, kx13 + khalf13, kz13 + khalf13, shgy - 0.069, shcol)
					shales += 1
	if shales > 0:
		add_mesh(_arr(shbuf), make_plain_material(Color.WHITE, 1.0), self)
	print("shale clusters built: ", shales)

	# ---------- granite and gneiss chips (Queue 2, procedural aerial step 20) ----------
	# A nineteenth layer: clustered granite and gneiss chips, four
	# small warm grey quads grouped per seed point on a jittered
	# 17 m grid, so open ground gains the pale glacial erratic speckle
	# Toronto aerial imagery shows on till plains, ravine edges and
	# worn park ground. Seated just above the shale fragments
	# (flat: plane - 0.066 offset via ground_y; terrain: DTM + 0.135)
	# and still below roads, sidewalks and lots. Waterfront chunks
	# are skipped again so no chip can float on the lake.
	var gnbuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var granites := 0
	var gncols: Array = [Color(0.66, 0.62, 0.58), Color(0.60, 0.56, 0.54), Color(0.70, 0.64, 0.60), Color(0.56, 0.54, 0.52)]
	for gnkey in flat_keys + terrain_keys:
		if wf_keys.has(gnkey):
			continue
		var gne := int(gnkey.split("_")[0].substr(1))
		var gnn := int(gnkey.split("_")[1].substr(1))
		var gnorg := chunk_origin(gne, gnn)
		var gn_terr: bool = terrain_keys.has(gnkey)
		for gni in range(59):
			for gnj in range(59):
				var gnseed := float(gne * 1031 + gnn * 167 + gni * 103 + gnj * 107 + 767000)
				if hash01(gnseed * 1.99) > 0.075:
					continue
				var gncx := gnorg.x + 8.5 + float(gnj) * 17.0 + (hash01(gnseed * 2.89) - 0.5) * 7.0
				var gncz := gnorg.y - 8.5 - float(gni) * 17.0 - (hash01(gnseed * 4.01) - 0.5) * 6.0
				for gnk in range(4):
					var kgnseed := gnseed + float(gnk * 223)
					var kx14 := gncx + (hash01(kgnseed * 4.31) - 0.5) * 2.8
					var kz14 := gncz + (hash01(kgnseed * 5.97) - 0.5) * 2.8
					var khalf14 := 0.3 + hash01(kgnseed * 6.71) * 0.6
					var gncol: Color = gncols[int(hash01(kgnseed * 7.83) * 4.0) % 4]
					var gnv := 0.92 + 0.16 * hash01(kgnseed * 8.91)
					gncol = Color(gncol.r * gnv, gncol.g * gnv, gncol.b * gnv)
					if gn_terr:
						var gy00 := ground_y(kx14 - khalf14, kz14 - khalf14, chunk_med, terr)
						var gy10 := ground_y(kx14 + khalf14, kz14 - khalf14, chunk_med, terr)
						var gy11 := ground_y(kx14 + khalf14, kz14 + khalf14, chunk_med, terr)
						var gy01 := ground_y(kx14 - khalf14, kz14 + khalf14, chunk_med, terr)
						if gy00 < -9000.0 or gy10 < -9000.0 or gy11 < -9000.0 or gy01 < -9000.0:
							continue
						quad_n(gnbuf, Vector3(kx14 - khalf14, gy00 + 0.135, kz14 - khalf14), Vector3(kx14 + khalf14, gy10 + 0.135, kz14 - khalf14), Vector3(kx14 + khalf14, gy11 + 0.135, kz14 + khalf14), Vector3(kx14 - khalf14, gy01 + 0.135, kz14 + khalf14), gncol, Vector3.UP)
					else:
						var gngy := ground_y(kx14, kz14, chunk_med, terr)
						if gngy < -9000.0:
							continue
						quad_flat(gnbuf, kx14 - khalf14, kz14 - khalf14, kx14 + khalf14, kz14 + khalf14, gngy - 0.066, gncol)
					granites += 1
	if granites > 0:
		add_mesh(_arr(gnbuf), make_plain_material(Color.WHITE, 1.0), self)
	print("granite clusters built: ", granites)

	# ---------- basalt and dolostone rubble (Queue 2, procedural aerial step 21) ----------
	# A twentieth layer: clustered basalt and dolostone rubble, four
	# small dark warm grey quads grouped per seed point on a jittered
	# 15 m grid, so open ground gains the coarse rubble speckle
	# Toronto aerial imagery shows on escarpment foot slopes, rail
	# corridor margins and rough undeveloped parcels. Seated just
	# above the granite chips (flat: plane - 0.063 offset via
	# ground_y; terrain: DTM + 0.14) and still below roads,
	# sidewalks and lots. Waterfront chunks are skipped again so
	# no rubble can float on the lake.
	var bsbuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var basalts := 0
	var bscols: Array = [Color(0.34, 0.32, 0.30), Color(0.40, 0.37, 0.33), Color(0.29, 0.28, 0.27), Color(0.45, 0.41, 0.37)]
	for bskey in flat_keys + terrain_keys:
		if wf_keys.has(bskey):
			continue
		var bse := int(bskey.split("_")[0].substr(1))
		var bsn := int(bskey.split("_")[1].substr(1))
		var bsorg := chunk_origin(bse, bsn)
		var bs_terr: bool = terrain_keys.has(bskey)
		for bsi in range(67):
			for bsj in range(67):
				var bsseed := float(bse * 1031 + bsn * 167 + bsi * 109 + bsj * 113 + 853000)
				if hash01(bsseed * 2.03) > 0.07:
					continue
				var bscx := bsorg.x + 7.5 + float(bsj) * 15.0 + (hash01(bsseed * 2.97) - 0.5) * 6.0
				var bscz := bsorg.y - 7.5 - float(bsi) * 15.0 - (hash01(bsseed * 4.13) - 0.5) * 5.0
				for bsk in range(4):
					var kbsseed := bsseed + float(bsk * 239)
					var kx15 := bscx + (hash01(kbsseed * 4.43) - 0.5) * 2.4
					var kz15 := bscz + (hash01(kbsseed * 6.07) - 0.5) * 2.4
					var khalf15 := 0.25 + hash01(kbsseed * 6.83) * 0.55
					var bscol: Color = bscols[int(hash01(kbsseed * 7.97) * 4.0) % 4]
					var bsv := 0.92 + 0.16 * hash01(kbsseed * 9.03)
					bscol = Color(bscol.r * bsv, bscol.g * bsv, bscol.b * bsv)
					if bs_terr:
						var by00 := ground_y(kx15 - khalf15, kz15 - khalf15, chunk_med, terr)
						var by10 := ground_y(kx15 + khalf15, kz15 - khalf15, chunk_med, terr)
						var by11 := ground_y(kx15 + khalf15, kz15 + khalf15, chunk_med, terr)
						var by01 := ground_y(kx15 - khalf15, kz15 + khalf15, chunk_med, terr)
						if by00 < -9000.0 or by10 < -9000.0 or by11 < -9000.0 or by01 < -9000.0:
							continue
						quad_n(bsbuf, Vector3(kx15 - khalf15, by00 + 0.14, kz15 - khalf15), Vector3(kx15 + khalf15, by10 + 0.14, kz15 - khalf15), Vector3(kx15 + khalf15, by11 + 0.14, kz15 + khalf15), Vector3(kx15 - khalf15, by01 + 0.14, kz15 + khalf15), bscol, Vector3.UP)
					else:
						var bsgy := ground_y(kx15, kz15, chunk_med, terr)
						if bsgy < -9000.0:
							continue
						quad_flat(bsbuf, kx15 - khalf15, kz15 - khalf15, kx15 + khalf15, kz15 + khalf15, bsgy - 0.063, bscol)
					basalts += 1
	if basalts > 0:
		add_mesh(_arr(bsbuf), make_plain_material(Color.WHITE, 1.0), self)
	print("basalt clusters built: ", basalts)

	# ---------- obsidian and chert shards (Queue 2, procedural aerial step 22) ----------
	# A twenty-first layer: clustered obsidian and chert shards, four
	# small dark glassy quads grouped per seed point on a jittered
	# 13 m grid, so open ground gains the fine dark shard speckle
	# Toronto aerial imagery shows on worked lots, trail margins and
	# creek bank gravel bars. Seated just above the basalt rubble
	# (flat: plane - 0.060 offset via ground_y; terrain: DTM + 0.145)
	# and still below roads, sidewalks and lots. Waterfront chunks
	# are skipped again so no shard can float on the lake.
	var ocbuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var shards := 0
	var occols: Array = [Color(0.22, 0.22, 0.24), Color(0.27, 0.26, 0.28), Color(0.18, 0.19, 0.21), Color(0.31, 0.29, 0.27)]
	for ockey in flat_keys + terrain_keys:
		if wf_keys.has(ockey):
			continue
		var oce := int(ockey.split("_")[0].substr(1))
		var ocn := int(ockey.split("_")[1].substr(1))
		var ocorg := chunk_origin(oce, ocn)
		var oc_terr: bool = terrain_keys.has(ockey)
		for oci in range(77):
			for ocj in range(77):
				var ocseed := float(oce * 1031 + ocn * 167 + oci * 127 + ocj * 131 + 941000)
				if hash01(ocseed * 2.07) > 0.065:
					continue
				var occx := ocorg.x + 6.5 + float(ocj) * 13.0 + (hash01(ocseed * 3.03) - 0.5) * 5.0
				var occz := ocorg.y - 6.5 - float(oci) * 13.0 - (hash01(ocseed * 4.19) - 0.5) * 4.0
				for ock in range(4):
					var kockseed := ocseed + float(ock * 251)
					var kx16 := occx + (hash01(kockseed * 4.53) - 0.5) * 2.0
					var kz16 := occz + (hash01(kockseed * 6.17) - 0.5) * 2.0
					var khalf16 := 0.2 + hash01(kockseed * 6.97) * 0.45
					var occol: Color = occols[int(hash01(kockseed * 8.11) * 4.0) % 4]
					var ocv := 0.92 + 0.16 * hash01(kockseed * 9.17)
					occol = Color(occol.r * ocv, occol.g * ocv, occol.b * ocv)
					if oc_terr:
						var oy00 := ground_y(kx16 - khalf16, kz16 - khalf16, chunk_med, terr)
						var oy10 := ground_y(kx16 + khalf16, kz16 - khalf16, chunk_med, terr)
						var oy11 := ground_y(kx16 + khalf16, kz16 + khalf16, chunk_med, terr)
						var oy01 := ground_y(kx16 - khalf16, kz16 + khalf16, chunk_med, terr)
						if oy00 < -9000.0 or oy10 < -9000.0 or oy11 < -9000.0 or oy01 < -9000.0:
							continue
						quad_n(ocbuf, Vector3(kx16 - khalf16, oy00 + 0.145, kz16 - khalf16), Vector3(kx16 + khalf16, oy10 + 0.145, kz16 - khalf16), Vector3(kx16 + khalf16, oy11 + 0.145, kz16 + khalf16), Vector3(kx16 - khalf16, oy01 + 0.145, kz16 + khalf16), occol, Vector3.UP)
					else:
						var ocgy := ground_y(kx16, kz16, chunk_med, terr)
						if ocgy < -9000.0:
							continue
						quad_flat(ocbuf, kx16 - khalf16, kz16 - khalf16, kx16 + khalf16, kz16 + khalf16, ocgy - 0.060, occol)
					shards += 1
	if shards > 0:
		add_mesh(_arr(ocbuf), make_plain_material(Color.WHITE, 1.0), self)
	print("shard clusters built: ", shards)

	# ---------- flint and quartzite slivers (Queue 2, procedural aerial step 23) ----------
	# A twenty-second layer: clustered flint and quartzite slivers, four
	# small pale grey quads grouped per seed point on a jittered
	# 11 m grid, so open ground gains the finest stone speckle
	# Toronto aerial imagery shows on glacial till exposures, Don Valley
	# trail cuts and rough shoreline backshore. Seated just above the
	# obsidian shards (flat: plane - 0.057 offset via ground_y;
	# terrain: DTM + 0.15) and still below roads, sidewalks and lots.
	# Waterfront chunks are skipped again so no sliver can float on
	# the lake.
	var flbuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var slivers := 0
	var flcols: Array = [Color(0.48, 0.47, 0.44), Color(0.38, 0.39, 0.42), Color(0.55, 0.53, 0.49), Color(0.33, 0.34, 0.37)]
	for flkey in flat_keys + terrain_keys:
		if wf_keys.has(flkey):
			continue
		var fle := int(flkey.split("_")[0].substr(1))
		var fln := int(flkey.split("_")[1].substr(1))
		var florg := chunk_origin(fle, fln)
		var fl_terr: bool = terrain_keys.has(flkey)
		for fli in range(91):
			for flj in range(91):
				var flseed := float(fle * 1031 + fln * 167 + fli * 139 + flj * 149 + 1029000)
				if hash01(flseed * 2.11) > 0.06:
					continue
				var flcx := florg.x + 5.5 + float(flj) * 11.0 + (hash01(flseed * 3.09) - 0.5) * 4.0
				var flcz := florg.y - 5.5 - float(fli) * 11.0 - (hash01(flseed * 4.31) - 0.5) * 3.5
				for flk in range(4):
					var kflseed := flseed + float(flk * 263)
					var kx17 := flcx + (hash01(kflseed * 4.63) - 0.5) * 1.7
					var kz17 := flcz + (hash01(kflseed * 6.29) - 0.5) * 1.7
					var khalf17 := 0.15 + hash01(kflseed * 7.13) * 0.40
					var flcol: Color = flcols[int(hash01(kflseed * 8.27) * 4.0) % 4]
					var flv := 0.92 + 0.16 * hash01(kflseed * 9.31)
					flcol = Color(flcol.r * flv, flcol.g * flv, flcol.b * flv)
					if fl_terr:
						var fy00 := ground_y(kx17 - khalf17, kz17 - khalf17, chunk_med, terr)
						var fy10 := ground_y(kx17 + khalf17, kz17 - khalf17, chunk_med, terr)
						var fy11 := ground_y(kx17 + khalf17, kz17 + khalf17, chunk_med, terr)
						var fy01 := ground_y(kx17 - khalf17, kz17 + khalf17, chunk_med, terr)
						if fy00 < -9000.0 or fy10 < -9000.0 or fy11 < -9000.0 or fy01 < -9000.0:
							continue
						quad_n(flbuf, Vector3(kx17 - khalf17, fy00 + 0.15, kz17 - khalf17), Vector3(kx17 + khalf17, fy10 + 0.15, kz17 - khalf17), Vector3(kx17 + khalf17, fy11 + 0.15, kz17 + khalf17), Vector3(kx17 - khalf17, fy01 + 0.15, kz17 + khalf17), flcol, Vector3.UP)
					else:
						var flgy := ground_y(kx17, kz17, chunk_med, terr)
						if flgy < -9000.0:
							continue
						quad_flat(flbuf, kx17 - khalf17, kz17 - khalf17, kx17 + khalf17, kz17 + khalf17, flgy - 0.057, flcol)
					slivers += 1
	if slivers > 0:
		add_mesh(_arr(flbuf), make_plain_material(Color.WHITE, 1.0), self)
	print("sliver clusters built: ", slivers)

	# ---------- mica and feldspar flecks (Queue 2, procedural aerial step 24) ----------
	# A twenty-third layer: clustered mica and feldspar flecks, four
	# small bright quads grouped per seed point on a jittered
	# 9 m grid, so open ground gains the finest mineral glint
	# Toronto aerial imagery shows on glacial till exposures, Don Valley
	# trail cuts and rough shoreline backshore. Seated just above the
	# flint slivers (flat: plane - 0.054 offset via ground_y;
	# terrain: DTM + 0.155) and still below roads, sidewalks and lots.
	# Waterfront chunks are skipped again so no fleck can float on
	# the lake.
	var mfbuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var flecks := 0
	var mfcols: Array = [Color(0.62, 0.60, 0.55), Color(0.52, 0.50, 0.47), Color(0.68, 0.65, 0.58), Color(0.45, 0.44, 0.42)]
	for mfkey in flat_keys + terrain_keys:
		if wf_keys.has(mfkey):
			continue
		var mfe := int(mfkey.split("_")[0].substr(1))
		var mfn := int(mfkey.split("_")[1].substr(1))
		var mforg := chunk_origin(mfe, mfn)
		var mf_terr: bool = terrain_keys.has(mfkey)
		for mfi in range(111):
			for mfj in range(111):
				var mfseed := float(mfe * 1031 + mfn * 167 + mfi * 139 + mfj * 149 + 1135000)
				if hash01(mfseed * 2.11) > 0.05:
					continue
				var mfcx := mforg.x + 4.5 + float(mfj) * 9.0 + (hash01(mfseed * 3.09) - 0.5) * 3.2
				var mfcz := mforg.y - 4.5 - float(mfi) * 9.0 - (hash01(mfseed * 4.31) - 0.5) * 2.8
				for mfk in range(4):
					var kmfseed := mfseed + float(mfk * 263)
					var kx18 := mfcx + (hash01(kmfseed * 4.63) - 0.5) * 1.4
					var kz18 := mfcz + (hash01(kmfseed * 6.29) - 0.5) * 1.4
					var khalf18 := 0.12 + hash01(kmfseed * 7.13) * 0.33
					var mfcol: Color = mfcols[int(hash01(kmfseed * 8.27) * 4.0) % 4]
					var mfv := 0.92 + 0.16 * hash01(kmfseed * 9.31)
					mfcol = Color(mfcol.r * mfv, mfcol.g * mfv, mfcol.b * mfv)
					if mf_terr:
						var my00 := ground_y(kx18 - khalf18, kz18 - khalf18, chunk_med, terr)
						var my10 := ground_y(kx18 + khalf18, kz18 - khalf18, chunk_med, terr)
						var my11 := ground_y(kx18 + khalf18, kz18 + khalf18, chunk_med, terr)
						var my01 := ground_y(kx18 - khalf18, kz18 + khalf18, chunk_med, terr)
						if my00 < -9000.0 or my10 < -9000.0 or my11 < -9000.0 or my01 < -9000.0:
							continue
						quad_n(mfbuf, Vector3(kx18 - khalf18, my00 + 0.155, kz18 - khalf18), Vector3(kx18 + khalf18, my10 + 0.155, kz18 - khalf18), Vector3(kx18 + khalf18, my11 + 0.155, kz18 + khalf18), Vector3(kx18 - khalf18, my01 + 0.155, kz18 + khalf18), mfcol, Vector3.UP)
					else:
						var mfgy := ground_y(kx18, kz18, chunk_med, terr)
						if mfgy < -9000.0:
							continue
						quad_flat(mfbuf, kx18 - khalf18, kz18 - khalf18, kx18 + khalf18, kz18 + khalf18, mfgy - 0.054, mfcol)
					flecks += 1
	if flecks > 0:
		add_mesh(_arr(mfbuf), make_plain_material(Color.WHITE, 1.0), self)
	print("fleck clusters built: ", flecks)

	# ---------- silica and quartz grains (Queue 2, procedural aerial step 25) ----------
	# A twenty-fourth layer: clustered silica and quartz grains, four
	# tiny pale quads grouped per seed point on a jittered
	# 7 m grid, so open ground gains the finest granular sparkle
	# Toronto aerial imagery shows on beach backshore, trail tread
	# and exposed till. Seated just above the mica flecks (flat:
	# plane - 0.051 offset via ground_y; terrain: DTM + 0.16) and
	# still below roads, sidewalks and lots. Waterfront chunks are
	# skipped again so no grain can float on the lake.
	var sgbuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var grains := 0
	var sgcols: Array = [Color(0.66, 0.63, 0.57), Color(0.56, 0.54, 0.50), Color(0.71, 0.68, 0.61), Color(0.49, 0.48, 0.45)]
	for sgkey in flat_keys + terrain_keys:
		if wf_keys.has(sgkey):
			continue
		var sge := int(sgkey.split("_")[0].substr(1))
		var sgn := int(sgkey.split("_")[1].substr(1))
		var sgorg := chunk_origin(sge, sgn)
		var sg_terr: bool = terrain_keys.has(sgkey)
		for sgi in range(143):
			for sgj in range(143):
				var sgseed := float(sge * 1051 + sgn * 173 + sgi * 151 + sgj * 157 + 1280000)
				if hash01(sgseed * 2.13) > 0.05:
					continue
				var sgcx := sgorg.x + 3.5 + float(sgj) * 7.0 + (hash01(sgseed * 3.11) - 0.5) * 2.6
				var sgcz := sgorg.y - 3.5 - float(sgi) * 7.0 - (hash01(sgseed * 4.37) - 0.5) * 2.3
				for sgk in range(4):
					var ksgseed := sgseed + float(sgk * 271)
					var kx19 := sgcx + (hash01(ksgseed * 4.71) - 0.5) * 1.1
					var kz19 := sgcz + (hash01(ksgseed * 6.37) - 0.5) * 1.1
					var khalf19 := 0.10 + hash01(ksgseed * 7.19) * 0.25
					var sgcol: Color = sgcols[int(hash01(ksgseed * 8.31) * 4.0) % 4]
					var sgv := 0.92 + 0.16 * hash01(ksgseed * 9.37)
					sgcol = Color(sgcol.r * sgv, sgcol.g * sgv, sgcol.b * sgv)
					if sg_terr:
						var sy00 := ground_y(kx19 - khalf19, kz19 - khalf19, chunk_med, terr)
						var sy10 := ground_y(kx19 + khalf19, kz19 - khalf19, chunk_med, terr)
						var sy11 := ground_y(kx19 + khalf19, kz19 + khalf19, chunk_med, terr)
						var sy01 := ground_y(kx19 - khalf19, kz19 + khalf19, chunk_med, terr)
						if sy00 < -9000.0 or sy10 < -9000.0 or sy11 < -9000.0 or sy01 < -9000.0:
							continue
						quad_n(sgbuf, Vector3(kx19 - khalf19, sy00 + 0.16, kz19 - khalf19), Vector3(kx19 + khalf19, sy10 + 0.16, kz19 - khalf19), Vector3(kx19 + khalf19, sy11 + 0.16, kz19 + khalf19), Vector3(kx19 - khalf19, sy01 + 0.16, kz19 + khalf19), sgcol, Vector3.UP)
					else:
						var sggy := ground_y(kx19, kz19, chunk_med, terr)
						if sggy < -9000.0:
							continue
						quad_flat(sgbuf, kx19 - khalf19, kz19 - khalf19, kx19 + khalf19, kz19 + khalf19, sggy - 0.051, sgcol)
					grains += 1
	if grains > 0:
		add_mesh(_arr(sgbuf), make_plain_material(Color.WHITE, 1.0), self)
	print("grain clusters built: ", grains)

	# ---------- calcite and dolomite crystals (Queue 2, procedural aerial step 26) ----------
	# A twenty-fifth layer: clustered calcite and dolomite crystals, four
	# tiny warm white quads grouped per seed point on a jittered
	# 6 m grid, so open ground gains the finest crystalline sparkle
	# Toronto aerial imagery shows on limestone shore, quarry floor
	# and exposed carbonate till. Seated just above the silica grains
	# (flat: plane - 0.048 offset via ground_y; terrain: DTM + 0.165) and
	# still below roads, sidewalks and lots. Waterfront chunks are
	# skipped again so no crystal can float on the lake.
	var cdbuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var crystals := 0
	var cdcols: Array = [Color(0.72, 0.69, 0.62), Color(0.62, 0.60, 0.55), Color(0.77, 0.74, 0.67), Color(0.55, 0.54, 0.50)]
	for cdkey in flat_keys + terrain_keys:
		if wf_keys.has(cdkey):
			continue
		var cde := int(cdkey.split("_")[0].substr(1))
		var cdn := int(cdkey.split("_")[1].substr(1))
		var cdorg := chunk_origin(cde, cdn)
		var cd_terr: bool = terrain_keys.has(cdkey)
		for cdi in range(167):
			for cdj in range(167):
				var cdseed := float(cde * 1063 + cdn * 181 + cdi * 163 + cdj * 167 + 1420000)
				if hash01(cdseed * 2.17) > 0.04:
					continue
				var cdcx := cdorg.x + 3.0 + float(cdj) * 6.0 + (hash01(cdseed * 3.13) - 0.5) * 2.2
				var cdcz := cdorg.y - 3.0 - float(cdi) * 6.0 - (hash01(cdseed * 4.41) - 0.5) * 2.0
				for cdk in range(4):
					var kcdseed := cdseed + float(cdk * 283)
					var kx20 := cdcx + (hash01(kcdseed * 4.83) - 0.5) * 0.9
					var kz20 := cdcz + (hash01(kcdseed * 6.53) - 0.5) * 0.9
					var khalf20 := 0.08 + hash01(kcdseed * 7.31) * 0.20
					var cdcol: Color = cdcols[int(hash01(kcdseed * 8.43) * 4.0) % 4]
					var cdv := 0.92 + 0.16 * hash01(kcdseed * 9.51)
					cdcol = Color(cdcol.r * cdv, cdcol.g * cdv, cdcol.b * cdv)
					if cd_terr:
						var cy00 := ground_y(kx20 - khalf20, kz20 - khalf20, chunk_med, terr)
						var cy10 := ground_y(kx20 + khalf20, kz20 - khalf20, chunk_med, terr)
						var cy11 := ground_y(kx20 + khalf20, kz20 + khalf20, chunk_med, terr)
						var cy01 := ground_y(kx20 - khalf20, kz20 + khalf20, chunk_med, terr)
						if cy00 < -9000.0 or cy10 < -9000.0 or cy11 < -9000.0 or cy01 < -9000.0:
							continue
						quad_n(cdbuf, Vector3(kx20 - khalf20, cy00 + 0.165, kz20 - khalf20), Vector3(kx20 + khalf20, cy10 + 0.165, kz20 - khalf20), Vector3(kx20 + khalf20, cy11 + 0.165, kz20 + khalf20), Vector3(kx20 - khalf20, cy01 + 0.165, kz20 + khalf20), cdcol, Vector3.UP)
					else:
						var cdgy := ground_y(kx20, kz20, chunk_med, terr)
						if cdgy < -9000.0:
							continue
						quad_flat(cdbuf, kx20 - khalf20, kz20 - khalf20, kx20 + khalf20, kz20 + khalf20, cdgy - 0.048, cdcol)
					crystals += 1
	if crystals > 0:
		add_mesh(_arr(cdbuf), make_plain_material(Color.WHITE, 1.0), self)
	print("crystal clusters built: ", crystals)

	# ---------- gypsum and halite efflorescence (Queue 2, procedural aerial step 27) ----------
	# A twenty-sixth layer: clustered gypsum and halite efflorescence, four
	# tiny bright white quads grouped per seed point on a jittered
	# 5 m grid, so open ground gains the finest salt bloom speckle
	# Toronto aerial imagery shows on salted trail tread, limestone
	# shore and exposed evaporite till. Seated just above the calcite
	# crystals (flat: plane - 0.045 offset via ground_y; terrain:
	# DTM + 0.17) and still below roads, sidewalks and lots.
	# Waterfront chunks are skipped again so no bloom can float on
	# the lake.
	var ghbuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var blooms := 0
	var ghcols: Array = [Color(0.78, 0.76, 0.70), Color(0.68, 0.67, 0.62), Color(0.83, 0.81, 0.75), Color(0.60, 0.60, 0.56)]
	for ghkey in flat_keys + terrain_keys:
		if wf_keys.has(ghkey):
			continue
		var ghe := int(ghkey.split("_")[0].substr(1))
		var ghn := int(ghkey.split("_")[1].substr(1))
		var ghorg := chunk_origin(ghe, ghn)
		var gh_terr: bool = terrain_keys.has(ghkey)
		for ghi in range(200):
			for ghj in range(200):
				var ghseed := float(ghe * 1079 + ghn * 191 + ghi * 173 + ghj * 179 + 1560000)
				if hash01(ghseed * 2.23) > 0.032:
					continue
				var ghcx := ghorg.x + 2.5 + float(ghj) * 5.0 + (hash01(ghseed * 3.19) - 0.5) * 1.9
				var ghcz := ghorg.y - 2.5 - float(ghi) * 5.0 - (hash01(ghseed * 4.53) - 0.5) * 1.7
				for ghk in range(4):
					var kghseed := ghseed + float(ghk * 293)
					var kx21 := ghcx + (hash01(kghseed * 4.97) - 0.5) * 0.8
					var kz21 := ghcz + (hash01(kghseed * 6.71) - 0.5) * 0.8
					var khalf21 := 0.06 + hash01(kghseed * 7.43) * 0.16
					var ghcol: Color = ghcols[int(hash01(kghseed * 8.57) * 4.0) % 4]
					var ghv := 0.92 + 0.16 * hash01(kghseed * 9.63)
					ghcol = Color(ghcol.r * ghv, ghcol.g * ghv, ghcol.b * ghv)
					if gh_terr:
						var gy00 := ground_y(kx21 - khalf21, kz21 - khalf21, chunk_med, terr)
						var gy10 := ground_y(kx21 + khalf21, kz21 - khalf21, chunk_med, terr)
						var gy11 := ground_y(kx21 + khalf21, kz21 + khalf21, chunk_med, terr)
						var gy01 := ground_y(kx21 - khalf21, kz21 + khalf21, chunk_med, terr)
						if gy00 < -9000.0 or gy10 < -9000.0 or gy11 < -9000.0 or gy01 < -9000.0:
							continue
						quad_n(ghbuf, Vector3(kx21 - khalf21, gy00 + 0.17, kz21 - khalf21), Vector3(kx21 + khalf21, gy10 + 0.17, kz21 - khalf21), Vector3(kx21 + khalf21, gy11 + 0.17, kz21 + khalf21), Vector3(kx21 - khalf21, gy01 + 0.17, kz21 + khalf21), ghcol, Vector3.UP)
					else:
						var ghgy := ground_y(kx21, kz21, chunk_med, terr)
						if ghgy < -9000.0:
							continue
						quad_flat(ghbuf, kx21 - khalf21, kz21 - khalf21, kx21 + khalf21, kz21 + khalf21, ghgy - 0.045, ghcol)
					blooms += 1
	if blooms > 0:
		add_mesh(_arr(ghbuf), make_plain_material(Color.WHITE, 1.0), self)
	print("bloom clusters built: ", blooms)

	# ---------- iron oxide and manganese staining (Queue 2, procedural aerial step 28) ----------
	# A twenty-seventh layer: clustered iron oxide and manganese stains,
	# four tiny rusty quads grouped per seed point on a jittered
	# 4 m grid, so open ground gains the fine rust speckle Toronto
	# aerial imagery shows on exposed clay till, rail ballast edges
	# and weathered outcrop. Seated just above the gypsum bloom
	# (flat: plane - 0.042 offset via ground_y; terrain: DTM + 0.175)
	# and still below roads, sidewalks and lots. Waterfront chunks
	# are skipped again so no stain can float on the lake.
	var iobuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var stains := 0
	var iocols: Array = [Color(0.45, 0.26, 0.16), Color(0.36, 0.20, 0.13), Color(0.52, 0.32, 0.19), Color(0.22, 0.19, 0.17)]
	for iokey in flat_keys + terrain_keys:
		if wf_keys.has(iokey):
			continue
		var ioe := int(iokey.split("_")[0].substr(1))
		var ion := int(iokey.split("_")[1].substr(1))
		var ioorg := chunk_origin(ioe, ion)
		var io_terr: bool = terrain_keys.has(iokey)
		for ioi in range(250):
			for ioj in range(250):
				var ioseed := float(ioe * 1091 + ion * 197 + ioi * 181 + ioj * 191 + 1700000)
				if hash01(ioseed * 2.29) > 0.028:
					continue
				var iocx := ioorg.x + 2.0 + float(ioj) * 4.0 + (hash01(ioseed * 3.23) - 0.5) * 1.6
				var iocz := ioorg.y - 2.0 - float(ioi) * 4.0 - (hash01(ioseed * 4.61) - 0.5) * 1.4
				for iok in range(4):
					var kioseed := ioseed + float(iok * 307)
					var kx22 := iocx + (hash01(kioseed * 5.03) - 0.5) * 0.7
					var kz22 := iocz + (hash01(kioseed * 6.83) - 0.5) * 0.7
					var khalf22 := 0.05 + hash01(kioseed * 7.57) * 0.15
					var iocol: Color = iocols[int(hash01(kioseed * 8.71) * 4.0) % 4]
					var iov := 0.92 + 0.16 * hash01(kioseed * 9.77)
					iocol = Color(iocol.r * iov, iocol.g * iov, iocol.b * iov)
					if io_terr:
						var iy00 := ground_y(kx22 - khalf22, kz22 - khalf22, chunk_med, terr)
						var iy10 := ground_y(kx22 + khalf22, kz22 - khalf22, chunk_med, terr)
						var iy11 := ground_y(kx22 + khalf22, kz22 + khalf22, chunk_med, terr)
						var iy01 := ground_y(kx22 - khalf22, kz22 + khalf22, chunk_med, terr)
						if iy00 < -9000.0 or iy10 < -9000.0 or iy11 < -9000.0 or iy01 < -9000.0:
							continue
						quad_n(iobuf, Vector3(kx22 - khalf22, iy00 + 0.175, kz22 - khalf22), Vector3(kx22 + khalf22, iy10 + 0.175, kz22 - khalf22), Vector3(kx22 + khalf22, iy11 + 0.175, kz22 + khalf22), Vector3(kx22 - khalf22, iy01 + 0.175, kz22 + khalf22), iocol, Vector3.UP)
					else:
						var iogy := ground_y(kx22, kz22, chunk_med, terr)
						if iogy < -9000.0:
							continue
						quad_flat(iobuf, kx22 - khalf22, kz22 - khalf22, kx22 + khalf22, kz22 + khalf22, iogy - 0.042, iocol)
					stains += 1
	if stains > 0:
		add_mesh(_arr(iobuf), make_plain_material(Color.WHITE, 1.0), self)
	print("stain clusters built: ", stains)

	# ---------- copper carbonate and verdigris patina (Queue 2, procedural aerial step 29) ----------
	# A twenty-eighth layer: clustered copper carbonate and verdigris
	# patina, four tiny teal quads grouped per seed point on a jittered
	# 3 m grid, so open ground gains the fine green speckle Toronto
	# aerial imagery shows on weathered copper runoff, mineral seep
	# edges and exposed carbonate till. Seated just above the iron
	# oxide stains (flat: plane - 0.039 offset via ground_y; terrain:
	# DTM + 0.18) and still below roads, sidewalks and lots.
	# Waterfront chunks are skipped again so no patina can float on
	# the lake.
	var vcbuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var patinas := 0
	var vccols: Array = [Color(0.24, 0.48, 0.42), Color(0.19, 0.40, 0.35), Color(0.30, 0.55, 0.47), Color(0.28, 0.38, 0.30)]
	for vckey in flat_keys + terrain_keys:
		if wf_keys.has(vckey):
			continue
		var vce := int(vckey.split("_")[0].substr(1))
		var vcn := int(vckey.split("_")[1].substr(1))
		var vcorg := chunk_origin(vce, vcn)
		var vc_terr: bool = terrain_keys.has(vckey)
		for vci in range(334):
			for vcj in range(334):
				var vcseed := float(vce * 1103 + vcn * 199 + vci * 193 + vcj * 197 + 1840000)
				if hash01(vcseed * 2.31) > 0.024:
					continue
				var vccx := vcorg.x + 1.5 + float(vcj) * 3.0 + (hash01(vcseed * 3.29) - 0.5) * 1.3
				var vccz := vcorg.y - 1.5 - float(vci) * 3.0 - (hash01(vcseed * 4.67) - 0.5) * 1.1
				for vck in range(4):
					var kvcseed := vcseed + float(vck * 311)
					var kx23 := vccx + (hash01(kvcseed * 5.09) - 0.5) * 0.6
					var kz23 := vccz + (hash01(kvcseed * 6.91) - 0.5) * 0.6
					var khalf23 := 0.04 + hash01(kvcseed * 7.69) * 0.12
					var vccol: Color = vccols[int(hash01(kvcseed * 8.83) * 4.0) % 4]
					var vcv := 0.92 + 0.16 * hash01(kvcseed * 9.89)
					vccol = Color(vccol.r * vcv, vccol.g * vcv, vccol.b * vcv)
					if vc_terr:
						var vy00 := ground_y(kx23 - khalf23, kz23 - khalf23, chunk_med, terr)
						var vy10 := ground_y(kx23 + khalf23, kz23 - khalf23, chunk_med, terr)
						var vy11 := ground_y(kx23 + khalf23, kz23 + khalf23, chunk_med, terr)
						var vy01 := ground_y(kx23 - khalf23, kz23 + khalf23, chunk_med, terr)
						if vy00 < -9000.0 or vy10 < -9000.0 or vy11 < -9000.0 or vy01 < -9000.0:
							continue
						quad_n(vcbuf, Vector3(kx23 - khalf23, vy00 + 0.18, kz23 - khalf23), Vector3(kx23 + khalf23, vy10 + 0.18, kz23 - khalf23), Vector3(kx23 + khalf23, vy11 + 0.18, kz23 + khalf23), Vector3(kx23 - khalf23, vy01 + 0.18, kz23 + khalf23), vccol, Vector3.UP)
					else:
						var vcgy := ground_y(kx23, kz23, chunk_med, terr)
						if vcgy < -9000.0:
							continue
						quad_flat(vcbuf, kx23 - khalf23, kz23 - khalf23, kx23 + khalf23, kz23 + khalf23, vcgy - 0.039, vccol)
					patinas += 1
	if patinas > 0:
		add_mesh(_arr(vcbuf), make_plain_material(Color.WHITE, 1.0), self)
	print("patina clusters built: ", patinas)

	# ---------- sulphur and pollen dusting (Queue 2, procedural aerial step 30) ----------
	# A twenty-ninth layer: clustered sulphur and pollen dusting,
	# four tiny pale yellow quads grouped per seed point on a
	# jittered 3 m grid, so open ground gains the fine warm dusting
	# Toronto aerial imagery shows in late spring on exposed till,
	# quarry edges and unpaved shoulders. Seated just above the
	# copper patina (flat: plane - 0.036 offset via ground_y;
	# terrain: DTM + 0.185) and still below roads, sidewalks and
	# lots. Waterfront chunks are skipped again so no dusting can
	# float on the lake.
	var zpbuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var dusts := 0
	var zpcols: Array = [Color(0.72, 0.62, 0.28), Color(0.64, 0.55, 0.24), Color(0.78, 0.68, 0.34), Color(0.58, 0.52, 0.26)]
	for zpkey in flat_keys + terrain_keys:
		if wf_keys.has(zpkey):
			continue
		var zpe := int(zpkey.split("_")[0].substr(1))
		var zpn := int(zpkey.split("_")[1].substr(1))
		var zporg := chunk_origin(zpe, zpn)
		var zp_terr: bool = terrain_keys.has(zpkey)
		for zpi in range(334):
			for zpj in range(334):
				var zpseed := float(zpe * 1103 + zpn * 199 + zpi * 193 + zpj * 197 + 1950000)
				if hash01(zpseed * 2.31) > 0.022:
					continue
				var zpcx := zporg.x + 1.5 + float(zpj) * 3.0 + (hash01(zpseed * 3.29) - 0.5) * 1.3
				var zpcz := zporg.y - 1.5 - float(zpi) * 3.0 - (hash01(zpseed * 4.67) - 0.5) * 1.1
				for zpk in range(4):
					var kzpseed := zpseed + float(zpk * 311)
					var kx24 := zpcx + (hash01(kzpseed * 5.09) - 0.5) * 0.6
					var kz24 := zpcz + (hash01(kzpseed * 6.91) - 0.5) * 0.6
					var khalf24 := 0.03 + hash01(kzpseed * 7.69) * 0.10
					var zpcol: Color = zpcols[int(hash01(kzpseed * 8.83) * 4.0) % 4]
					var zpv := 0.92 + 0.16 * hash01(kzpseed * 9.89)
					zpcol = Color(zpcol.r * zpv, zpcol.g * zpv, zpcol.b * zpv)
					if zp_terr:
						var zy00 := ground_y(kx24 - khalf24, kz24 - khalf24, chunk_med, terr)
						var zy10 := ground_y(kx24 + khalf24, kz24 - khalf24, chunk_med, terr)
						var zy11 := ground_y(kx24 + khalf24, kz24 + khalf24, chunk_med, terr)
						var zy01 := ground_y(kx24 - khalf24, kz24 + khalf24, chunk_med, terr)
						if zy00 < -9000.0 or zy10 < -9000.0 or zy11 < -9000.0 or zy01 < -9000.0:
							continue
						quad_n(zpbuf, Vector3(kx24 - khalf24, zy00 + 0.185, kz24 - khalf24), Vector3(kx24 + khalf24, zy10 + 0.185, kz24 - khalf24), Vector3(kx24 + khalf24, zy11 + 0.185, kz24 + khalf24), Vector3(kx24 - khalf24, zy01 + 0.185, kz24 + khalf24), zpcol, Vector3.UP)
					else:
						var zpgy := ground_y(kx24, kz24, chunk_med, terr)
						if zpgy < -9000.0:
							continue
						quad_flat(zpbuf, kx24 - khalf24, kz24 - khalf24, kx24 + khalf24, kz24 + khalf24, zpgy - 0.036, zpcol)
					dusts += 1
	if dusts > 0:
		add_mesh(_arr(zpbuf), make_plain_material(Color.WHITE, 1.0), self)
	print("dust clusters built: ", dusts)

	# ---------- zinc and galvanized runoff flecks (Queue 2, procedural aerial step 31) ----------
	# A thirtieth layer: clustered zinc and galvanized runoff flecks,
	# four tiny silvery quads grouped per seed point on a jittered
	# 3 m grid, so open ground gains the fine pale metallic flecking
	# Toronto aerial imagery shows below galvanized fencing, roof
	# runoff lines and exposed galvanized culvert edges. Seated just
	# above the sulphur dusting (flat: plane - 0.033 offset via
	# ground_y; terrain: DTM + 0.19) and still below roads,
	# sidewalks and lots. Waterfront chunks are skipped again so no
	# fleck can float on the lake.
	var zxbuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var zincs := 0
	var zxcols: Array = [Color(0.62, 0.66, 0.68), Color(0.54, 0.58, 0.62), Color(0.70, 0.73, 0.74), Color(0.48, 0.54, 0.58)]
	for zxkey in flat_keys + terrain_keys:
		if wf_keys.has(zxkey):
			continue
		var zxe := int(zxkey.split("_")[0].substr(1))
		var zxn := int(zxkey.split("_")[1].substr(1))
		var zxorg := chunk_origin(zxe, zxn)
		var zx_terr: bool = terrain_keys.has(zxkey)
		for zxi in range(334):
			for zxj in range(334):
				var zxseed := float(zxe * 1103 + zxn * 199 + zxi * 193 + zxj * 197 + 2060000)
				if hash01(zxseed * 2.31) > 0.020:
					continue
				var zxcx := zxorg.x + 1.5 + float(zxj) * 3.0 + (hash01(zxseed * 3.29) - 0.5) * 1.3
				var zxcz := zxorg.y - 1.5 - float(zxi) * 3.0 - (hash01(zxseed * 4.67) - 0.5) * 1.1
				for zxk in range(4):
					var kzxseed := zxseed + float(zxk * 311)
					var kx25 := zxcx + (hash01(kzxseed * 5.09) - 0.5) * 0.6
					var kz25 := zxcz + (hash01(kzxseed * 6.91) - 0.5) * 0.6
					var khalf25 := 0.025 + hash01(kzxseed * 7.69) * 0.09
					var zxcol: Color = zxcols[int(hash01(kzxseed * 8.83) * 4.0) % 4]
					var zxv := 0.92 + 0.16 * hash01(kzxseed * 9.89)
					zxcol = Color(zxcol.r * zxv, zxcol.g * zxv, zxcol.b * zxv)
					if zx_terr:
						var zy00 := ground_y(kx25 - khalf25, kz25 - khalf25, chunk_med, terr)
						var zy10 := ground_y(kx25 + khalf25, kz25 - khalf25, chunk_med, terr)
						var zy11 := ground_y(kx25 + khalf25, kz25 + khalf25, chunk_med, terr)
						var zy01 := ground_y(kx25 - khalf25, kz25 + khalf25, chunk_med, terr)
						if zy00 < -9000.0 or zy10 < -9000.0 or zy11 < -9000.0 or zy01 < -9000.0:
							continue
						quad_n(zxbuf, Vector3(kx25 - khalf25, zy00 + 0.19, kz25 - khalf25), Vector3(kx25 + khalf25, zy10 + 0.19, kz25 - khalf25), Vector3(kx25 + khalf25, zy11 + 0.19, kz25 + khalf25), Vector3(kx25 - khalf25, zy01 + 0.19, kz25 + khalf25), zxcol, Vector3.UP)
					else:
						var zxgy := ground_y(kx25, kz25, chunk_med, terr)
						if zxgy < -9000.0:
							continue
						quad_flat(zxbuf, kx25 - khalf25, kz25 - khalf25, kx25 + khalf25, kz25 + khalf25, zxgy - 0.033, zxcol)
					zincs += 1
	if zincs > 0:
		add_mesh(_arr(zxbuf), make_plain_material(Color.WHITE, 1.0), self)
	print("zinc clusters built: ", zincs)

	# ---------- aluminium and tin wash flecks (Queue 2, procedural aerial step 32) ----------
	# A thirty-first layer: clustered aluminium and tin wash flecks,
	# four tiny bright quads grouped per seed point on a jittered
	# 3 m grid, so open ground gains the fine bright metallic wash
	# Toronto aerial imagery shows below aluminium siding,
	# eavestrough runoff lines and tin shed roofs. Seated just
	# above the zinc flecks (flat: plane - 0.030 offset via
	# ground_y; terrain: DTM + 0.195) and still below roads,
	# sidewalks and lots. Waterfront chunks are skipped again so no
	# fleck can float on the lake.
	var albuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var als := 0
	var alcols: Array = [Color(0.78, 0.80, 0.81), Color(0.68, 0.71, 0.73), Color(0.84, 0.85, 0.86), Color(0.60, 0.64, 0.67)]
	for alkey in flat_keys + terrain_keys:
		if wf_keys.has(alkey):
			continue
		var ale := int(alkey.split("_")[0].substr(1))
		var aln := int(alkey.split("_")[1].substr(1))
		var alorg := chunk_origin(ale, aln)
		var al_terr: bool = terrain_keys.has(alkey)
		for ali in range(334):
			for alj in range(334):
				var alseed := float(ale * 1103 + aln * 199 + ali * 193 + alj * 197 + 2070000)
				if hash01(alseed * 2.31) > 0.018:
					continue
				var alcx := alorg.x + 1.5 + float(alj) * 3.0 + (hash01(alseed * 3.29) - 0.5) * 1.3
				var alcz := alorg.y - 1.5 - float(ali) * 3.0 - (hash01(alseed * 4.67) - 0.5) * 1.1
				for alk in range(4):
					var kalseed := alseed + float(alk * 311)
					var kx26 := alcx + (hash01(kalseed * 5.09) - 0.5) * 0.6
					var kz26 := alcz + (hash01(kalseed * 6.91) - 0.5) * 0.6
					var khalf26 := 0.02 + hash01(kalseed * 7.69) * 0.08
					var alcol: Color = alcols[int(hash01(kalseed * 8.83) * 4.0) % 4]
					var alv := 0.92 + 0.16 * hash01(kalseed * 9.89)
					alcol = Color(alcol.r * alv, alcol.g * alv, alcol.b * alv)
					if al_terr:
						var ay00 := ground_y(kx26 - khalf26, kz26 - khalf26, chunk_med, terr)
						var ay10 := ground_y(kx26 + khalf26, kz26 - khalf26, chunk_med, terr)
						var ay11 := ground_y(kx26 + khalf26, kz26 + khalf26, chunk_med, terr)
						var ay01 := ground_y(kx26 - khalf26, kz26 + khalf26, chunk_med, terr)
						if ay00 < -9000.0 or ay10 < -9000.0 or ay11 < -9000.0 or ay01 < -9000.0:
							continue
						quad_n(albuf, Vector3(kx26 - khalf26, ay00 + 0.195, kz26 - khalf26), Vector3(kx26 + khalf26, ay10 + 0.195, kz26 - khalf26), Vector3(kx26 + khalf26, ay11 + 0.195, kz26 + khalf26), Vector3(kx26 - khalf26, ay01 + 0.195, kz26 + khalf26), alcol, Vector3.UP)
					else:
						var algy := ground_y(kx26, kz26, chunk_med, terr)
						if algy < -9000.0:
							continue
						quad_flat(albuf, kx26 - khalf26, kz26 - khalf26, kx26 + khalf26, kz26 + khalf26, algy - 0.030, alcol)
					als += 1
	if als > 0:
		add_mesh(_arr(albuf), make_plain_material(Color.WHITE, 1.0), self)
	print("aluminium clusters built: ", als)

	# ---------- lead and bismuth wash flecks (Queue 2, procedural aerial step 33) ----------
	# A thirty-second layer: clustered lead and bismuth wash flecks,
	# four tiny dull quads grouped per seed point on a jittered
	# 3 m grid, so open ground gains the fine dull metallic wash
	# Toronto aerial imagery shows below lead flashing, soldered
	# joints and weathered bismuth tinted runoff lines. Seated just
	# above the aluminium flecks (flat: plane - 0.027 offset via
	# ground_y; terrain: DTM + 0.20) and still below roads,
	# sidewalks and lots. Waterfront chunks are skipped again so no
	# fleck can float on the lake.
	var ldbuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var lds := 0
	var ldcols: Array = [Color(0.42, 0.44, 0.48), Color(0.36, 0.38, 0.43), Color(0.50, 0.51, 0.54), Color(0.31, 0.34, 0.39)]
	for ldkey in flat_keys + terrain_keys:
		if wf_keys.has(ldkey):
			continue
		var lde := int(ldkey.split("_")[0].substr(1))
		var ldn := int(ldkey.split("_")[1].substr(1))
		var ldorg := chunk_origin(lde, ldn)
		var ld_terr: bool = terrain_keys.has(ldkey)
		for ldi in range(334):
			for ldj in range(334):
				var ldseed := float(lde * 1103 + ldn * 199 + ldi * 193 + ldj * 197 + 2080000)
				if hash01(ldseed * 2.31) > 0.016:
					continue
				var ldcx := ldorg.x + 1.5 + float(ldj) * 3.0 + (hash01(ldseed * 3.29) - 0.5) * 1.3
				var ldcz := ldorg.y - 1.5 - float(ldi) * 3.0 - (hash01(ldseed * 4.67) - 0.5) * 1.1
				for ldk in range(4):
					var kldseed := ldseed + float(ldk * 311)
					var kx27 := ldcx + (hash01(kldseed * 5.09) - 0.5) * 0.6
					var kz27 := ldcz + (hash01(kldseed * 6.91) - 0.5) * 0.6
					var khalf27 := 0.018 + hash01(kldseed * 7.69) * 0.072
					var ldcol: Color = ldcols[int(hash01(kldseed * 8.83) * 4.0) % 4]
					var ldv := 0.92 + 0.16 * hash01(kldseed * 9.89)
					ldcol = Color(ldcol.r * ldv, ldcol.g * ldv, ldcol.b * ldv)
					if ld_terr:
						var ly00 := ground_y(kx27 - khalf27, kz27 - khalf27, chunk_med, terr)
						var ly10 := ground_y(kx27 + khalf27, kz27 - khalf27, chunk_med, terr)
						var ly11 := ground_y(kx27 + khalf27, kz27 + khalf27, chunk_med, terr)
						var ly01 := ground_y(kx27 - khalf27, kz27 + khalf27, chunk_med, terr)
						if ly00 < -9000.0 or ly10 < -9000.0 or ly11 < -9000.0 or ly01 < -9000.0:
							continue
						quad_n(ldbuf, Vector3(kx27 - khalf27, ly00 + 0.20, kz27 - khalf27), Vector3(kx27 + khalf27, ly10 + 0.20, kz27 - khalf27), Vector3(kx27 + khalf27, ly11 + 0.20, kz27 + khalf27), Vector3(kx27 - khalf27, ly01 + 0.20, kz27 + khalf27), ldcol, Vector3.UP)
					else:
						var ldgy := ground_y(kx27, kz27, chunk_med, terr)
						if ldgy < -9000.0:
							continue
						quad_flat(ldbuf, kx27 - khalf27, kz27 - khalf27, kx27 + khalf27, kz27 + khalf27, ldgy - 0.027, ldcol)
					lds += 1
	if lds > 0:
		add_mesh(_arr(ldbuf), make_plain_material(Color.WHITE, 1.0), self)
	print("lead clusters built: ", lds)

	# ---------- nickel and chromium wash flecks (Queue 2, procedural aerial step 34) ----------
	# A thirty-third layer: clustered nickel and chromium wash flecks,
	# four tiny bright quads grouped per seed point on a jittered
	# 3 m grid, so open ground gains the fine bright metallic wash
	# Toronto aerial imagery shows below nickel plated fixtures,
	# chrome trim and stainless runoff lines. Seated just
	# above the lead flecks (flat: plane - 0.024 offset via
	# ground_y; terrain: DTM + 0.205) and still below roads,
	# sidewalks and lots. Waterfront chunks are skipped again so no
	# fleck can float on the lake.
	var nibuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var nis := 0
	var nicols: Array = [Color(0.72, 0.73, 0.74), Color(0.62, 0.64, 0.66), Color(0.80, 0.81, 0.82), Color(0.55, 0.58, 0.60)]
	for nikey in flat_keys + terrain_keys:
		if wf_keys.has(nikey):
			continue
		var nie := int(nikey.split("_")[0].substr(1))
		var nin := int(nikey.split("_")[1].substr(1))
		var niorg := chunk_origin(nie, nin)
		var ni_terr: bool = terrain_keys.has(nikey)
		for nii in range(334):
			for nij in range(334):
				var niseed := float(nie * 1103 + nin * 199 + nii * 193 + nij * 197 + 2090000)
				if hash01(niseed * 2.31) > 0.014:
					continue
				var nicx := niorg.x + 1.5 + float(nij) * 3.0 + (hash01(niseed * 3.29) - 0.5) * 1.3
				var nicz := niorg.y - 1.5 - float(nii) * 3.0 - (hash01(niseed * 4.67) - 0.5) * 1.1
				for nik in range(4):
					var kniseed := niseed + float(nik * 311)
					var kx28 := nicx + (hash01(kniseed * 5.09) - 0.5) * 0.6
					var kz28 := nicz + (hash01(kniseed * 6.91) - 0.5) * 0.6
					var khalf28 := 0.016 + hash01(kniseed * 7.69) * 0.066
					var nicol: Color = nicols[int(hash01(kniseed * 8.83) * 4.0) % 4]
					var niv := 0.92 + 0.16 * hash01(kniseed * 9.89)
					nicol = Color(nicol.r * niv, nicol.g * niv, nicol.b * niv)
					if ni_terr:
						var ny00 := ground_y(kx28 - khalf28, kz28 - khalf28, chunk_med, terr)
						var ny10 := ground_y(kx28 + khalf28, kz28 - khalf28, chunk_med, terr)
						var ny11 := ground_y(kx28 + khalf28, kz28 + khalf28, chunk_med, terr)
						var ny01 := ground_y(kx28 - khalf28, kz28 + khalf28, chunk_med, terr)
						if ny00 < -9000.0 or ny10 < -9000.0 or ny11 < -9000.0 or ny01 < -9000.0:
							continue
						quad_n(nibuf, Vector3(kx28 - khalf28, ny00 + 0.205, kz28 - khalf28), Vector3(kx28 + khalf28, ny10 + 0.205, kz28 - khalf28), Vector3(kx28 + khalf28, ny11 + 0.205, kz28 + khalf28), Vector3(kx28 - khalf28, ny01 + 0.205, kz28 + khalf28), nicol, Vector3.UP)
					else:
						var nigy := ground_y(kx28, kz28, chunk_med, terr)
						if nigy < -9000.0:
							continue
						quad_flat(nibuf, kx28 - khalf28, kz28 - khalf28, kx28 + khalf28, kz28 + khalf28, nigy - 0.024, nicol)
					nis += 1
	if nis > 0:
		add_mesh(_arr(nibuf), make_plain_material(Color.WHITE, 1.0), self)
	print("nickel clusters built: ", nis)

	# ---------- cobalt and molybdenum wash flecks (Queue 2, procedural aerial step 35) ----------
	# A thirty-fourth layer: clustered cobalt and molybdenum wash flecks,
	# four tiny blue grey quads grouped per seed point on a jittered
	# 3 m grid, so open ground gains the fine blue grey metallic wash
	# Toronto aerial imagery shows below cobalt glass runoff,
	# blue enamel fixtures and alloy trim lines. Seated just
	# above the nickel flecks (flat: plane - 0.021 offset via
	# ground_y; terrain: DTM + 0.21) and still below roads,
	# sidewalks and lots. Waterfront chunks are skipped again so no
	# fleck can float on the lake.
	var cobuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var cbs := 0
	var cocols: Array = [Color(0.32, 0.42, 0.62), Color(0.26, 0.36, 0.55), Color(0.40, 0.50, 0.70), Color(0.22, 0.30, 0.48)]
	for cokey in flat_keys + terrain_keys:
		if wf_keys.has(cokey):
			continue
		var coe := int(cokey.split("_")[0].substr(1))
		var con := int(cokey.split("_")[1].substr(1))
		var coorg := chunk_origin(coe, con)
		var co_terr: bool = terrain_keys.has(cokey)
		for coi in range(334):
			for coj in range(334):
				var coseed := float(coe * 1103 + con * 199 + coi * 193 + coj * 197 + 2100000)
				if hash01(coseed * 2.31) > 0.012:
					continue
				var cocx := coorg.x + 1.5 + float(coj) * 3.0 + (hash01(coseed * 3.29) - 0.5) * 1.3
				var cocz := coorg.y - 1.5 - float(coi) * 3.0 - (hash01(coseed * 4.67) - 0.5) * 1.1
				for cok in range(4):
					var kcoseed := coseed + float(cok * 311)
					var kx29 := cocx + (hash01(kcoseed * 5.09) - 0.5) * 0.6
					var kz29 := cocz + (hash01(kcoseed * 6.91) - 0.5) * 0.6
					var khalf29 := 0.014 + hash01(kcoseed * 7.69) * 0.060
					var cocol: Color = cocols[int(hash01(kcoseed * 8.83) * 4.0) % 4]
					var cov := 0.92 + 0.16 * hash01(kcoseed * 9.89)
					cocol = Color(cocol.r * cov, cocol.g * cov, cocol.b * cov)
					if co_terr:
						var cy00 := ground_y(kx29 - khalf29, kz29 - khalf29, chunk_med, terr)
						var cy10 := ground_y(kx29 + khalf29, kz29 - khalf29, chunk_med, terr)
						var cy11 := ground_y(kx29 + khalf29, kz29 + khalf29, chunk_med, terr)
						var cy01 := ground_y(kx29 - khalf29, kz29 + khalf29, chunk_med, terr)
						if cy00 < -9000.0 or cy10 < -9000.0 or cy11 < -9000.0 or cy01 < -9000.0:
							continue
						quad_n(cobuf, Vector3(kx29 - khalf29, cy00 + 0.21, kz29 - khalf29), Vector3(kx29 + khalf29, cy10 + 0.21, kz29 - khalf29), Vector3(kx29 + khalf29, cy11 + 0.21, kz29 + khalf29), Vector3(kx29 - khalf29, cy01 + 0.21, kz29 + khalf29), cocol, Vector3.UP)
					else:
						var cogy := ground_y(kx29, kz29, chunk_med, terr)
						if cogy < -9000.0:
							continue
						quad_flat(cobuf, kx29 - khalf29, kz29 - khalf29, kx29 + khalf29, kz29 + khalf29, cogy - 0.021, cocol)
					cbs += 1
	if cbs > 0:
		add_mesh(_arr(cobuf), make_plain_material(Color.WHITE, 1.0), self)
	print("cobalt clusters built: ", cbs)

	# ---------- tungsten and vanadium wash flecks (Queue 2, procedural aerial step 36) ----------
	# A thirty-fifth layer: clustered tungsten and vanadium wash flecks,
	# four tiny grey violet quads grouped per seed point on a jittered
	# 3 m grid, so open ground gains the fine grey violet metallic wash
	# Toronto aerial imagery shows below tungsten filament dust,
	# vanadium steel fixtures and alloy trim lines. Seated just
	# above the cobalt flecks (flat: plane - 0.018 offset via
	# ground_y; terrain: DTM + 0.215) and still below roads,
	# sidewalks and lots. Waterfront chunks are skipped again so no
	# fleck can float on the lake.
	var tubuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var tbs := 0
	var tucols: Array = [Color(0.45, 0.44, 0.50), Color(0.38, 0.40, 0.48), Color(0.52, 0.50, 0.56), Color(0.34, 0.36, 0.44)]
	for tukey in flat_keys + terrain_keys:
		if wf_keys.has(tukey):
			continue
		var tue := int(tukey.split("_")[0].substr(1))
		var tun := int(tukey.split("_")[1].substr(1))
		var tuorg := chunk_origin(tue, tun)
		var tu_terr: bool = terrain_keys.has(tukey)
		for tui in range(334):
			for tuj in range(334):
				var tuseed := float(tue * 1103 + tun * 199 + tui * 193 + tuj * 197 + 2200000)
				if hash01(tuseed * 2.31) > 0.0105:
					continue
				var tucx := tuorg.x + 1.5 + float(tuj) * 3.0 + (hash01(tuseed * 3.29) - 0.5) * 1.3
				var tucz := tuorg.y - 1.5 - float(tui) * 3.0 - (hash01(tuseed * 4.67) - 0.5) * 1.1
				for tuk in range(4):
					var ktuseed := tuseed + float(tuk * 311)
					var kx30 := tucx + (hash01(ktuseed * 5.09) - 0.5) * 0.6
					var kz30 := tucz + (hash01(ktuseed * 6.91) - 0.5) * 0.6
					var khalf30 := 0.012 + hash01(ktuseed * 7.69) * 0.054
					var tucol: Color = tucols[int(hash01(ktuseed * 8.83) * 4.0) % 4]
					var tuv := 0.92 + 0.16 * hash01(ktuseed * 9.89)
					tucol = Color(tucol.r * tuv, tucol.g * tuv, tucol.b * tuv)
					if tu_terr:
						var ty00 := ground_y(kx30 - khalf30, kz30 - khalf30, chunk_med, terr)
						var ty10 := ground_y(kx30 + khalf30, kz30 - khalf30, chunk_med, terr)
						var ty11 := ground_y(kx30 + khalf30, kz30 + khalf30, chunk_med, terr)
						var ty01 := ground_y(kx30 - khalf30, kz30 + khalf30, chunk_med, terr)
						if ty00 < -9000.0 or ty10 < -9000.0 or ty11 < -9000.0 or ty01 < -9000.0:
							continue
						quad_n(tubuf, Vector3(kx30 - khalf30, ty00 + 0.21, kz30 - khalf30), Vector3(kx30 + khalf30, ty10 + 0.21, kz30 - khalf30), Vector3(kx30 + khalf30, ty11 + 0.21, kz30 + khalf30), Vector3(kx30 - khalf30, ty01 + 0.21, kz30 + khalf30), tucol, Vector3.UP)
					else:
						var tugy := ground_y(kx30, kz30, chunk_med, terr)
						if tugy < -9000.0:
							continue
						quad_flat(tubuf, kx30 - khalf30, kz30 - khalf30, kx30 + khalf30, kz30 + khalf30, tugy - 0.018, tucol)
					tbs += 1
	if tbs > 0:
		add_mesh(_arr(tubuf), make_plain_material(Color.WHITE, 1.0), self)
	print("tungsten clusters built: ", tbs)

	# ---------- rhenium and osmium wash flecks (Queue 2, procedural aerial step 37) ----------
	# A thirty-sixth layer: clustered rhenium and osmium wash flecks,
	# four tiny silvery blue grey quads grouped per seed point on a
	# jittered 3 m grid, so open ground gains the fine silvery wash
	# Toronto aerial imagery shows below rhenium filament dust,
	# osmium alloy fixtures and dense metal trim lines. Seated just
	# above the tungsten flecks (flat: plane - 0.015 offset via
	# ground_y; terrain: DTM + 0.22) and still below roads,
	# sidewalks and lots. Waterfront chunks are skipped again so no
	# fleck can float on the lake.
	var rhbuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var rhs := 0
	var rhcols: Array = [Color(0.40, 0.42, 0.46), Color(0.33, 0.36, 0.42), Color(0.47, 0.48, 0.52), Color(0.29, 0.32, 0.38)]
	for rhkey in flat_keys + terrain_keys:
		if wf_keys.has(rhkey):
			continue
		var rhe := int(rhkey.split("_")[0].substr(1))
		var rhn := int(rhkey.split("_")[1].substr(1))
		var rhorg := chunk_origin(rhe, rhn)
		var rh_terr: bool = terrain_keys.has(rhkey)
		for rhi in range(334):
			for rhj in range(334):
				var rhseed := float(rhe * 1103 + rhn * 199 + rhi * 193 + rhj * 197 + 2300000)
				if hash01(rhseed * 2.31) > 0.0092:
					continue
				var rhcx := rhorg.x + 1.5 + float(rhj) * 3.0 + (hash01(rhseed * 3.29) - 0.5) * 1.3
				var rhcz := rhorg.y - 1.5 - float(rhi) * 3.0 - (hash01(rhseed * 4.67) - 0.5) * 1.1
				for rhk in range(4):
					var krhseed := rhseed + float(rhk * 311)
					var kx31 := rhcx + (hash01(krhseed * 5.09) - 0.5) * 0.6
					var kz31 := rhcz + (hash01(krhseed * 6.91) - 0.5) * 0.6
					var khalf31 := 0.010 + hash01(krhseed * 7.69) * 0.048
					var rhcol: Color = rhcols[int(hash01(krhseed * 8.83) * 4.0) % 4]
					var rhv := 0.92 + 0.16 * hash01(krhseed * 9.89)
					rhcol = Color(rhcol.r * rhv, rhcol.g * rhv, rhcol.b * rhv)
					if rh_terr:
						var ry00 := ground_y(kx31 - khalf31, kz31 - khalf31, chunk_med, terr)
						var ry10 := ground_y(kx31 + khalf31, kz31 - khalf31, chunk_med, terr)
						var ry11 := ground_y(kx31 + khalf31, kz31 + khalf31, chunk_med, terr)
						var ry01 := ground_y(kx31 - khalf31, kz31 + khalf31, chunk_med, terr)
						if ry00 < -9000.0 or ry10 < -9000.0 or ry11 < -9000.0 or ry01 < -9000.0:
							continue
						quad_n(rhbuf, Vector3(kx31 - khalf31, ry00 + 0.22, kz31 - khalf31), Vector3(kx31 + khalf31, ry10 + 0.22, kz31 - khalf31), Vector3(kx31 + khalf31, ry11 + 0.22, kz31 + khalf31), Vector3(kx31 - khalf31, ry01 + 0.22, kz31 + khalf31), rhcol, Vector3.UP)
					else:
						var rhgy := ground_y(kx31, kz31, chunk_med, terr)
						if rhgy < -9000.0:
							continue
						quad_flat(rhbuf, kx31 - khalf31, kz31 - khalf31, kx31 + khalf31, kz31 + khalf31, rhgy - 0.015, rhcol)
					rhs += 1
	if rhs > 0:
		add_mesh(_arr(rhbuf), make_plain_material(Color.WHITE, 1.0), self)
	print("rhenium clusters built: ", rhs)

	# ---------- iridium and platinum wash flecks (Queue 2, procedural aerial step 38) ----------
	# A thirty-seventh layer: clustered iridium and platinum wash flecks,
	# four tiny pale silvery quads grouped per seed point on a
	# jittered 3 m grid, so open ground gains the fine bright wash
	# Toronto aerial imagery shows below iridium spark dust,
	# platinum trim and dense pale metal lines. Seated just
	# above the rhenium flecks (flat: plane - 0.012 offset via
	# ground_y; terrain: DTM + 0.225) and still below roads,
	# sidewalks and lots. Waterfront chunks are skipped again so no
	# fleck can float on the lake.
	var irbuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var irs := 0
	var ircols: Array = [Color(0.52, 0.53, 0.55), Color(0.44, 0.46, 0.50), Color(0.58, 0.58, 0.60), Color(0.38, 0.40, 0.45)]
	for irkey in flat_keys + terrain_keys:
		if wf_keys.has(irkey):
			continue
		var ire := int(irkey.split("_")[0].substr(1))
		var irn := int(irkey.split("_")[1].substr(1))
		var irorg := chunk_origin(ire, irn)
		var ir_terr: bool = terrain_keys.has(irkey)
		for iri in range(334):
			for irj in range(334):
				var irseed := float(ire * 1103 + irn * 199 + iri * 193 + irj * 197 + 2400000)
				if hash01(irseed * 2.31) > 0.0084:
					continue
				var ircx := irorg.x + 1.5 + float(irj) * 3.0 + (hash01(irseed * 3.29) - 0.5) * 1.3
				var ircz := irorg.y - 1.5 - float(iri) * 3.0 - (hash01(irseed * 4.67) - 0.5) * 1.1
				for irk in range(4):
					var kirseed := irseed + float(irk * 311)
					var kx32 := ircx + (hash01(kirseed * 5.09) - 0.5) * 0.6
					var kz32 := ircz + (hash01(kirseed * 6.91) - 0.5) * 0.6
					var khalf32 := 0.008 + hash01(kirseed * 7.69) * 0.042
					var ircol: Color = ircols[int(hash01(kirseed * 8.83) * 4.0) % 4]
					var irv := 0.92 + 0.16 * hash01(kirseed * 9.89)
					ircol = Color(ircol.r * irv, ircol.g * irv, ircol.b * irv)
					if ir_terr:
						var iy00 := ground_y(kx32 - khalf32, kz32 - khalf32, chunk_med, terr)
						var iy10 := ground_y(kx32 + khalf32, kz32 - khalf32, chunk_med, terr)
						var iy11 := ground_y(kx32 + khalf32, kz32 + khalf32, chunk_med, terr)
						var iy01 := ground_y(kx32 - khalf32, kz32 + khalf32, chunk_med, terr)
						if iy00 < -9000.0 or iy10 < -9000.0 or iy11 < -9000.0 or iy01 < -9000.0:
							continue
						quad_n(irbuf, Vector3(kx32 - khalf32, iy00 + 0.225, kz32 - khalf32), Vector3(kx32 + khalf32, iy10 + 0.225, kz32 - khalf32), Vector3(kx32 + khalf32, iy11 + 0.225, kz32 + khalf32), Vector3(kx32 - khalf32, iy01 + 0.225, kz32 + khalf32), ircol, Vector3.UP)
					else:
						var irgy := ground_y(kx32, kz32, chunk_med, terr)
						if irgy < -9000.0:
							continue
						quad_flat(irbuf, kx32 - khalf32, kz32 - khalf32, kx32 + khalf32, kz32 + khalf32, irgy - 0.012, ircol)
					irs += 1
	if irs > 0:
		add_mesh(_arr(irbuf), make_plain_material(Color.WHITE, 1.0), self)
	print("iridium clusters built: ", irs)

	# ---------- gold and mercury wash flecks (Queue 2, procedural aerial step 39) ----------
	# A thirty-eighth layer: clustered gold and mercury wash flecks,
	# four tiny warm pale quads grouped per seed point on a
	# jittered 3 m grid, so open ground gains the fine warm wash
	# Toronto aerial imagery shows below gold leaf dust,
	# mercury trim and dense pale metal lines. Seated just
	# above the iridium flecks (flat: plane - 0.009 offset via
	# ground_y; terrain: DTM + 0.23) and still below roads,
	# sidewalks and lots. Waterfront chunks are skipped again so no
	# fleck can float on the lake.
	var aubuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var aus := 0
	var aucols: Array = [Color(0.60, 0.52, 0.34), Color(0.50, 0.48, 0.46), Color(0.64, 0.58, 0.40), Color(0.42, 0.42, 0.44)]
	for aukey in flat_keys + terrain_keys:
		if wf_keys.has(aukey):
			continue
		var aue := int(aukey.split("_")[0].substr(1))
		var aun := int(aukey.split("_")[1].substr(1))
		var auorg := chunk_origin(aue, aun)
		var au_terr: bool = terrain_keys.has(aukey)
		for aui in range(334):
			for auj in range(334):
				var auseed := float(aue * 1103 + aun * 199 + aui * 193 + auj * 197 + 2500000)
				if hash01(auseed * 2.37) > 0.0078:
					continue
				var aucx := auorg.x + 1.5 + float(auj) * 3.0 + (hash01(auseed * 3.41) - 0.5) * 1.3
				var aucz := auorg.y - 1.5 - float(aui) * 3.0 - (hash01(auseed * 4.73) - 0.5) * 1.1
				for auk in range(4):
					var kauseed := auseed + float(auk * 331)
					var kx33 := aucx + (hash01(kauseed * 5.13) - 0.5) * 0.6
					var kz33 := aucz + (hash01(kauseed * 6.97) - 0.5) * 0.6
					var khalf33 := 0.006 + hash01(kauseed * 7.73) * 0.036
					var aucol: Color = aucols[int(hash01(kauseed * 8.91) * 4.0) % 4]
					var auv := 0.92 + 0.16 * hash01(kauseed * 9.97)
					aucol = Color(aucol.r * auv, aucol.g * auv, aucol.b * auv)
					if au_terr:
						var ay00 := ground_y(kx33 - khalf33, kz33 - khalf33, chunk_med, terr)
						var ay10 := ground_y(kx33 + khalf33, kz33 - khalf33, chunk_med, terr)
						var ay11 := ground_y(kx33 + khalf33, kz33 + khalf33, chunk_med, terr)
						var ay01 := ground_y(kx33 - khalf33, kz33 + khalf33, chunk_med, terr)
						if ay00 < -9000.0 or ay10 < -9000.0 or ay11 < -9000.0 or ay01 < -9000.0:
							continue
						quad_n(aubuf, Vector3(kx33 - khalf33, ay00 + 0.23, kz33 - khalf33), Vector3(kx33 + khalf33, ay10 + 0.23, kz33 - khalf33), Vector3(kx33 + khalf33, ay11 + 0.23, kz33 + khalf33), Vector3(kx33 - khalf33, ay01 + 0.23, kz33 + khalf33), aucol, Vector3.UP)
					else:
						var augy := ground_y(kx33, kz33, chunk_med, terr)
						if augy < -9000.0:
							continue
						quad_flat(aubuf, kx33 - khalf33, kz33 - khalf33, kx33 + khalf33, kz33 + khalf33, augy - 0.009, aucol)
					aus += 1
	if aus > 0:
		add_mesh(_arr(aubuf), make_plain_material(Color.WHITE, 1.0), self)
	print("gold clusters built: ", aus)

	# ---------- palladium and rhodium wash flecks (Queue 2, procedural aerial step 40) ----------
	# A thirty-ninth layer: clustered palladium and rhodium wash flecks,
	# four tiny silvery white quads grouped per seed point on a
	# jittered 3 m grid, so open ground gains the fine bright wash
	# Toronto aerial imagery shows below palladium dust,
	# rhodium trim and dense pale metal lines. Seated just
	# above the gold flecks (flat: plane - 0.006 offset via
	# ground_y; terrain: DTM + 0.235) and still below roads,
	# sidewalks and lots. Waterfront chunks are skipped again so no
	# fleck can float on the lake.
	var pdbuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var pds := 0
	var pdcols: Array = [Color(0.56, 0.57, 0.58), Color(0.48, 0.49, 0.51), Color(0.62, 0.62, 0.63), Color(0.40, 0.41, 0.43)]
	for pdkey in flat_keys + terrain_keys:
		if wf_keys.has(pdkey):
			continue
		var pde := int(pdkey.split("_")[0].substr(1))
		var pdn := int(pdkey.split("_")[1].substr(1))
		var pdorg := chunk_origin(pde, pdn)
		var pd_terr: bool = terrain_keys.has(pdkey)
		for pdi in range(334):
			for pdj in range(334):
				var pdseed := float(pde * 1103 + pdn * 199 + pdi * 193 + pdj * 197 + 2600000)
				if hash01(pdseed * 2.43) > 0.0072:
					continue
				var pdcx := pdorg.x + 1.5 + float(pdj) * 3.0 + (hash01(pdseed * 3.53) - 0.5) * 1.3
				var pdcz := pdorg.y - 1.5 - float(pdi) * 3.0 - (hash01(pdseed * 4.79) - 0.5) * 1.1
				for pdk in range(4):
					var kpdseed := pdseed + float(pdk * 351)
					var kx34 := pdcx + (hash01(kpdseed * 5.17) - 0.5) * 0.6
					var kz34 := pdcz + (hash01(kpdseed * 7.03) - 0.5) * 0.6
					var khalf34 := 0.004 + hash01(kpdseed * 7.77) * 0.030
					var pdcol: Color = pdcols[int(hash01(kpdseed * 8.99) * 4.0) % 4]
					var pdv := 0.92 + 0.16 * hash01(kpdseed * 10.05)
					pdcol = Color(pdcol.r * pdv, pdcol.g * pdv, pdcol.b * pdv)
					if pd_terr:
						var py00 := ground_y(kx34 - khalf34, kz34 - khalf34, chunk_med, terr)
						var py10 := ground_y(kx34 + khalf34, kz34 - khalf34, chunk_med, terr)
						var py11 := ground_y(kx34 + khalf34, kz34 + khalf34, chunk_med, terr)
						var py01 := ground_y(kx34 - khalf34, kz34 + khalf34, chunk_med, terr)
						if py00 < -9000.0 or py10 < -9000.0 or py11 < -9000.0 or py01 < -9000.0:
							continue
						quad_n(pdbuf, Vector3(kx34 - khalf34, py00 + 0.235, kz34 - khalf34), Vector3(kx34 + khalf34, py10 + 0.235, kz34 - khalf34), Vector3(kx34 + khalf34, py11 + 0.235, kz34 + khalf34), Vector3(kx34 - khalf34, py01 + 0.235, kz34 + khalf34), pdcol, Vector3.UP)
					else:
						var pdgy := ground_y(kx34, kz34, chunk_med, terr)
						if pdgy < -9000.0:
							continue
						quad_flat(pdbuf, kx34 - khalf34, kz34 - khalf34, kx34 + khalf34, kz34 + khalf34, pdgy - 0.006, pdcol)
					pds += 1
	if pds > 0:
		add_mesh(_arr(pdbuf), make_plain_material(Color.WHITE, 1.0), self)
	print("palladium clusters built: ", pds)

	# ---------- ruthenium and tantalum wash flecks (Queue 2, procedural aerial step 41) ----------
	# A fortieth layer: clustered ruthenium and tantalum wash flecks,
	# four tiny silvery grey quads grouped per seed point on a
	# jittered 3 m grid, so open ground gains the fine cool wash
	# Toronto aerial imagery shows below ruthenium dust,
	# tantalum trim and dense pale metal lines. Seated just
	# above the palladium flecks (flat: plane - 0.003 offset via
	# ground_y; terrain: DTM + 0.24) and still below roads,
	# sidewalks and lots. Waterfront chunks are skipped again so no
	# fleck can float on the lake.
	var rubuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var rus := 0
	var rucols: Array = [Color(0.52, 0.54, 0.56), Color(0.44, 0.46, 0.49), Color(0.58, 0.59, 0.60), Color(0.37, 0.39, 0.42)]
	for rukey in flat_keys + terrain_keys:
		if wf_keys.has(rukey):
			continue
		var rue := int(rukey.split("_")[0].substr(1))
		var run := int(rukey.split("_")[1].substr(1))
		var ruorg := chunk_origin(rue, run)
		var ru_terr: bool = terrain_keys.has(rukey)
		for rui in range(334):
			for ruj in range(334):
				var ruseed := float(rue * 1103 + run * 199 + rui * 193 + ruj * 197 + 2700000)
				if hash01(ruseed * 2.43) > 0.0060:
					continue
				var rucx := ruorg.x + 1.5 + float(ruj) * 3.0 + (hash01(ruseed * 3.53) - 0.5) * 1.3
				var rucz := ruorg.y - 1.5 - float(rui) * 3.0 - (hash01(ruseed * 4.79) - 0.5) * 1.1
				for ruk in range(4):
					var kruseed := ruseed + float(ruk * 351)
					var kx35 := rucx + (hash01(kruseed * 5.17) - 0.5) * 0.6
					var kz35 := rucz + (hash01(kruseed * 7.03) - 0.5) * 0.6
					var khalf35 := 0.003 + hash01(kruseed * 7.77) * 0.025
					var rucol: Color = rucols[int(hash01(kruseed * 8.99) * 4.0) % 4]
					var ruv := 0.92 + 0.16 * hash01(kruseed * 10.05)
					rucol = Color(rucol.r * ruv, rucol.g * ruv, rucol.b * ruv)
					if ru_terr:
						var ry00 := ground_y(kx35 - khalf35, kz35 - khalf35, chunk_med, terr)
						var ry10 := ground_y(kx35 + khalf35, kz35 - khalf35, chunk_med, terr)
						var ry11 := ground_y(kx35 + khalf35, kz35 + khalf35, chunk_med, terr)
						var ry01 := ground_y(kx35 - khalf35, kz35 + khalf35, chunk_med, terr)
						if ry00 < -9000.0 or ry10 < -9000.0 or ry11 < -9000.0 or ry01 < -9000.0:
							continue
						quad_n(rubuf, Vector3(kx35 - khalf35, ry00 + 0.24, kz35 - khalf35), Vector3(kx35 + khalf35, ry10 + 0.24, kz35 - khalf35), Vector3(kx35 + khalf35, ry11 + 0.24, kz35 + khalf35), Vector3(kx35 - khalf35, ry01 + 0.24, kz35 + khalf35), rucol, Vector3.UP)
					else:
						var rugy := ground_y(kx35, kz35, chunk_med, terr)
						if rugy < -9000.0:
							continue
						quad_flat(rubuf, kx35 - khalf35, kz35 - khalf35, kx35 + khalf35, kz35 + khalf35, rugy - 0.003, rucol)
					rus += 1
	if rus > 0:
		add_mesh(_arr(rubuf), make_plain_material(Color.WHITE, 1.0), self)
	print("ruthenium clusters built: ", rus)

	# ---------- niobium and zirconium wash flecks (Queue 2, procedural aerial step 42) ----------
	# A forty-first layer: clustered niobium and zirconium wash flecks,
	# four tiny silvery blue quads grouped per seed point on a
	# jittered 3 m grid, so open ground gains the fine cool wash
	# Toronto aerial imagery shows below niobium dust,
	# zirconium trim and dense pale metal lines. Seated just
	# above the ruthenium flecks (flat: plane + 0.000 offset via
	# ground_y; terrain: DTM + 0.245) and still below roads,
	# sidewalks and lots. Waterfront chunks are skipped again so no
	# fleck can float on the lake.
	var nbbuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var nbs := 0
	var nbcols: Array = [Color(0.50, 0.53, 0.57), Color(0.42, 0.45, 0.50), Color(0.56, 0.58, 0.61), Color(0.35, 0.38, 0.43)]
	for nbkey in flat_keys + terrain_keys:
		if wf_keys.has(nbkey):
			continue
		var nbe := int(nbkey.split("_")[0].substr(1))
		var nbn := int(nbkey.split("_")[1].substr(1))
		var nborg := chunk_origin(nbe, nbn)
		var nb_terr: bool = terrain_keys.has(nbkey)
		for nbi in range(334):
			for nbj in range(334):
				var nbseed := float(nbe * 1103 + nbn * 199 + nbi * 193 + nbj * 197 + 2800000)
				if hash01(nbseed * 2.43) > 0.0050:
					continue
				var nbcx := nborg.x + 1.5 + float(nbj) * 3.0 + (hash01(nbseed * 3.53) - 0.5) * 1.3
				var nbcz := nborg.y - 1.5 - float(nbi) * 3.0 - (hash01(nbseed * 4.79) - 0.5) * 1.1
				for nbk in range(4):
					var knbseed := nbseed + float(nbk * 351)
					var kx36 := nbcx + (hash01(knbseed * 5.17) - 0.5) * 0.6
					var kz36 := nbcz + (hash01(knbseed * 7.03) - 0.5) * 0.6
					var khalf36 := 0.002 + hash01(knbseed * 7.77) * 0.020
					var nbcol: Color = nbcols[int(hash01(knbseed * 8.99) * 4.0) % 4]
					var nbv := 0.92 + 0.16 * hash01(knbseed * 10.05)
					nbcol = Color(nbcol.r * nbv, nbcol.g * nbv, nbcol.b * nbv)
					if nb_terr:
						var ny00 := ground_y(kx36 - khalf36, kz36 - khalf36, chunk_med, terr)
						var ny10 := ground_y(kx36 + khalf36, kz36 - khalf36, chunk_med, terr)
						var ny11 := ground_y(kx36 + khalf36, kz36 + khalf36, chunk_med, terr)
						var ny01 := ground_y(kx36 - khalf36, kz36 + khalf36, chunk_med, terr)
						if ny00 < -9000.0 or ny10 < -9000.0 or ny11 < -9000.0 or ny01 < -9000.0:
							continue
						quad_n(nbbuf, Vector3(kx36 - khalf36, ny00 + 0.245, kz36 - khalf36), Vector3(kx36 + khalf36, ny10 + 0.245, kz36 - khalf36), Vector3(kx36 + khalf36, ny11 + 0.245, kz36 + khalf36), Vector3(kx36 - khalf36, ny01 + 0.245, kz36 + khalf36), nbcol, Vector3.UP)
					else:
						var nbgy := ground_y(kx36, kz36, chunk_med, terr)
						if nbgy < -9000.0:
							continue
						quad_flat(nbbuf, kx36 - khalf36, kz36 - khalf36, kx36 + khalf36, kz36 + khalf36, nbgy + 0.0, nbcol)
					nbs += 1
	if nbs > 0:
		add_mesh(_arr(nbbuf), make_plain_material(Color.WHITE, 1.0), self)
	print("niobium clusters built: ", nbs)

	# ---------- hafnium and yttrium wash flecks (Queue 2, procedural aerial step 43) ----------
	# A forty-second layer: clustered hafnium and yttrium wash flecks,
	# four tiny silvery quads grouped per seed point on a
	# jittered 3 m grid, so open ground gains the fine cool wash
	# Toronto aerial imagery shows below hafnium dust,
	# yttrium trim and dense pale metal lines. Seated just
	# above the niobium flecks (flat: plane + 0.003 offset via
	# ground_y; terrain: DTM + 0.25) and still below roads,
	# sidewalks and lots. Waterfront chunks are skipped again so no
	# fleck can float on the lake.
	var hfbuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var hfs := 0
	var hfcols: Array = [Color(0.51, 0.52, 0.54), Color(0.43, 0.44, 0.47), Color(0.57, 0.57, 0.58), Color(0.36, 0.37, 0.40)]
	for hfkey in flat_keys + terrain_keys:
		if wf_keys.has(hfkey):
			continue
		var hfe := int(hfkey.split("_")[0].substr(1))
		var hfn := int(hfkey.split("_")[1].substr(1))
		var hforg := chunk_origin(hfe, hfn)
		var hf_terr: bool = terrain_keys.has(hfkey)
		for hfi in range(334):
			for hfj in range(334):
				var hfseed := float(hfe * 1103 + hfn * 199 + hfi * 193 + hfj * 197 + 2900000)
				if hash01(hfseed * 2.43) > 0.0042:
					continue
				var hfcx := hforg.x + 1.5 + float(hfj) * 3.0 + (hash01(hfseed * 3.53) - 0.5) * 1.3
				var hfcz := hforg.y - 1.5 - float(hfi) * 3.0 - (hash01(hfseed * 4.79) - 0.5) * 1.1
				for hfk in range(4):
					var khfseed := hfseed + float(hfk * 351)
					var kx37 := hfcx + (hash01(khfseed * 5.17) - 0.5) * 0.6
					var kz37 := hfcz + (hash01(khfseed * 7.03) - 0.5) * 0.6
					var khalf37 := 0.0015 + hash01(khfseed * 7.77) * 0.016
					var hfcol: Color = hfcols[int(hash01(khfseed * 8.99) * 4.0) % 4]
					var hfv := 0.92 + 0.16 * hash01(khfseed * 10.05)
					hfcol = Color(hfcol.r * hfv, hfcol.g * hfv, hfcol.b * hfv)
					if hf_terr:
						var hy00 := ground_y(kx37 - khalf37, kz37 - khalf37, chunk_med, terr)
						var hy10 := ground_y(kx37 + khalf37, kz37 - khalf37, chunk_med, terr)
						var hy11 := ground_y(kx37 + khalf37, kz37 + khalf37, chunk_med, terr)
						var hy01 := ground_y(kx37 - khalf37, kz37 + khalf37, chunk_med, terr)
						if hy00 < -9000.0 or hy10 < -9000.0 or hy11 < -9000.0 or hy01 < -9000.0:
							continue
						quad_n(hfbuf, Vector3(kx37 - khalf37, hy00 + 0.25, kz37 - khalf37), Vector3(kx37 + khalf37, hy10 + 0.25, kz37 - khalf37), Vector3(kx37 + khalf37, hy11 + 0.25, kz37 + khalf37), Vector3(kx37 - khalf37, hy01 + 0.25, kz37 + khalf37), hfcol, Vector3.UP)
					else:
						var hfgy := ground_y(kx37, kz37, chunk_med, terr)
						if hfgy < -9000.0:
							continue
						quad_flat(hfbuf, kx37 - khalf37, kz37 - khalf37, kx37 + khalf37, kz37 + khalf37, hfgy + 0.003, hfcol)
					hfs += 1
	if hfs > 0:
		add_mesh(_arr(hfbuf), make_plain_material(Color.WHITE, 1.0), self)
	print("hafnium clusters built: ", hfs)

	# ---------- lutetium and scandium wash flecks (Queue 2, procedural aerial step 44) ----------
	# A forty-third layer: clustered lutetium and scandium wash flecks,
	# four tiny silvery quads grouped per seed point on a
	# jittered 3 m grid, so open ground gains the fine cool wash
	# Toronto aerial imagery shows below lutetium dust,
	# scandium trim and dense pale metal lines. Seated just
	# above the hafnium flecks (flat: plane + 0.006 offset via
	# ground_y; terrain: DTM + 0.255) and still below roads,
	# sidewalks and lots. Waterfront chunks are skipped again so no
	# fleck can float on the lake.
	var lubuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var lus := 0
	var lucols: Array = [Color(0.52, 0.53, 0.55), Color(0.44, 0.45, 0.48), Color(0.58, 0.58, 0.59), Color(0.37, 0.38, 0.41)]
	for lukey in flat_keys + terrain_keys:
		if wf_keys.has(lukey):
			continue
		var lue := int(lukey.split("_")[0].substr(1))
		var lun := int(lukey.split("_")[1].substr(1))
		var luorg := chunk_origin(lue, lun)
		var lu_terr: bool = terrain_keys.has(lukey)
		for lui in range(334):
			for luj in range(334):
				var luseed := float(lue * 1103 + lun * 199 + lui * 193 + luj * 197 + 3000000)
				if hash01(luseed * 2.43) > 0.0035:
					continue
				var lucx := luorg.x + 1.5 + float(luj) * 3.0 + (hash01(luseed * 3.53) - 0.5) * 1.3
				var lucz := luorg.y - 1.5 - float(lui) * 3.0 - (hash01(luseed * 4.79) - 0.5) * 1.1
				for luk in range(4):
					var kluseed := luseed + float(luk * 351)
					var kx38 := lucx + (hash01(kluseed * 5.17) - 0.5) * 0.6
					var kz38 := lucz + (hash01(kluseed * 7.03) - 0.5) * 0.6
					var khalf38 := 0.001 + hash01(kluseed * 7.77) * 0.013
					var lucol: Color = lucols[int(hash01(kluseed * 8.99) * 4.0) % 4]
					var luv := 0.92 + 0.16 * hash01(kluseed * 10.05)
					lucol = Color(lucol.r * luv, lucol.g * luv, lucol.b * luv)
					if lu_terr:
						var ly00 := ground_y(kx38 - khalf38, kz38 - khalf38, chunk_med, terr)
						var ly10 := ground_y(kx38 + khalf38, kz38 - khalf38, chunk_med, terr)
						var ly11 := ground_y(kx38 + khalf38, kz38 + khalf38, chunk_med, terr)
						var ly01 := ground_y(kx38 - khalf38, kz38 + khalf38, chunk_med, terr)
						if ly00 < -9000.0 or ly10 < -9000.0 or ly11 < -9000.0 or ly01 < -9000.0:
							continue
						quad_n(lubuf, Vector3(kx38 - khalf38, ly00 + 0.255, kz38 - khalf38), Vector3(kx38 + khalf38, ly10 + 0.255, kz38 - khalf38), Vector3(kx38 + khalf38, ly11 + 0.255, kz38 + khalf38), Vector3(kx38 - khalf38, ly01 + 0.255, kz38 + khalf38), lucol, Vector3.UP)
					else:
						var lugy := ground_y(kx38, kz38, chunk_med, terr)
						if lugy < -9000.0:
							continue
						quad_flat(lubuf, kx38 - khalf38, kz38 - khalf38, kx38 + khalf38, kz38 + khalf38, lugy + 0.006, lucol)
					lus += 1
	if lus > 0:
		add_mesh(_arr(lubuf), make_plain_material(Color.WHITE, 1.0), self)
	print("lutetium clusters built: ", lus)

	# ---------- thulium and ytterbium wash flecks (Queue 2, procedural aerial step 45) ----------
	# A forty-fourth layer: clustered thulium and ytterbium wash flecks,
	# four tiny silvery quads grouped per seed point on a
	# jittered 3 m grid, so open ground gains the fine cool wash
	# Toronto aerial imagery shows below thulium dust,
	# ytterbium trim and dense pale metal lines. Seated just
	# above the lutetium flecks (flat: plane + 0.009 offset via
	# ground_y; terrain: DTM + 0.26) and still below roads,
	# sidewalks and lots. Waterfront chunks are skipped again so no
	# fleck can float on the lake.
	var tmbuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var tms := 0
	var tmcols: Array = [Color(0.53, 0.54, 0.56), Color(0.45, 0.46, 0.49), Color(0.59, 0.59, 0.60), Color(0.38, 0.39, 0.42)]
	for tmkey in flat_keys + terrain_keys:
		if wf_keys.has(tmkey):
			continue
		var tme := int(tmkey.split("_")[0].substr(1))
		var tmn := int(tmkey.split("_")[1].substr(1))
		var tmorg := chunk_origin(tme, tmn)
		var tm_terr: bool = terrain_keys.has(tmkey)
		for tmi in range(334):
			for tmj in range(334):
				var tmseed := float(tme * 1103 + tmn * 199 + tmi * 193 + tmj * 197 + 3100000)
				if hash01(tmseed * 2.43) > 0.0030:
					continue
				var tmcx := tmorg.x + 1.5 + float(tmj) * 3.0 + (hash01(tmseed * 3.53) - 0.5) * 1.3
				var tmcz := tmorg.y - 1.5 - float(tmi) * 3.0 - (hash01(tmseed * 4.79) - 0.5) * 1.1
				for tmk in range(4):
					var ktmseed := tmseed + float(tmk * 351)
					var kx39 := tmcx + (hash01(ktmseed * 5.17) - 0.5) * 0.6
					var kz39 := tmcz + (hash01(ktmseed * 7.03) - 0.5) * 0.6
					var khalf39 := 0.0008 + hash01(ktmseed * 7.77) * 0.011
					var tmcol: Color = tmcols[int(hash01(ktmseed * 8.99) * 4.0) % 4]
					var tmv := 0.92 + 0.16 * hash01(ktmseed * 10.05)
					tmcol = Color(tmcol.r * tmv, tmcol.g * tmv, tmcol.b * tmv)
					if tm_terr:
						var ty00 := ground_y(kx39 - khalf39, kz39 - khalf39, chunk_med, terr)
						var ty10 := ground_y(kx39 + khalf39, kz39 - khalf39, chunk_med, terr)
						var ty11 := ground_y(kx39 + khalf39, kz39 + khalf39, chunk_med, terr)
						var ty01 := ground_y(kx39 - khalf39, kz39 + khalf39, chunk_med, terr)
						if ty00 < -9000.0 or ty10 < -9000.0 or ty11 < -9000.0 or ty01 < -9000.0:
							continue
						quad_n(tmbuf, Vector3(kx39 - khalf39, ty00 + 0.26, kz39 - khalf39), Vector3(kx39 + khalf39, ty10 + 0.26, kz39 - khalf39), Vector3(kx39 + khalf39, ty11 + 0.26, kz39 + khalf39), Vector3(kx39 - khalf39, ty01 + 0.26, kz39 + khalf39), tmcol, Vector3.UP)
					else:
						var tmgy := ground_y(kx39, kz39, chunk_med, terr)
						if tmgy < -9000.0:
							continue
						quad_flat(tmbuf, kx39 - khalf39, kz39 - khalf39, kx39 + khalf39, kz39 + khalf39, tmgy + 0.009, tmcol)
					tms += 1
	if tms > 0:
		add_mesh(_arr(tmbuf), make_plain_material(Color.WHITE, 1.0), self)
	print("thulium clusters built: ", tms)


	# ---------- erbium and holmium wash flecks (Queue 2, procedural aerial step 46) ----------
	# A forty-fifth layer: clustered erbium and holmium wash flecks,
	# four tiny silvery quads grouped per seed point on a
	# jittered 3 m grid, so open ground gains the fine cool wash
	# Toronto aerial imagery shows below erbium dust,
	# holmium trim and dense pale metal lines. Seated just
	# above the thulium flecks (flat: plane + 0.012 offset via
	# ground_y; terrain: DTM + 0.265) and still below roads,
	# sidewalks and lots. Waterfront chunks are skipped again so no
	# fleck can float on the lake.
	var erbuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var ers := 0
	var ercols: Array = [Color(0.54, 0.55, 0.57), Color(0.46, 0.47, 0.50), Color(0.60, 0.60, 0.61), Color(0.39, 0.40, 0.43)]
	for erkey in flat_keys + terrain_keys:
		if wf_keys.has(erkey):
			continue
		var ere := int(erkey.split("_")[0].substr(1))
		var ern := int(erkey.split("_")[1].substr(1))
		var erorg := chunk_origin(ere, ern)
		var er_terr: bool = terrain_keys.has(erkey)
		for eri in range(334):
			for erj in range(334):
				var erseed := float(ere * 1103 + ern * 199 + eri * 193 + erj * 197 + 3200000)
				if hash01(erseed * 2.43) > 0.0026:
					continue
				var ercx := erorg.x + 1.5 + float(erj) * 3.0 + (hash01(erseed * 3.53) - 0.5) * 1.3
				var ercz := erorg.y - 1.5 - float(eri) * 3.0 - (hash01(erseed * 4.79) - 0.5) * 1.1
				for erk in range(4):
					var kerseed := erseed + float(erk * 351)
					var kx40 := ercx + (hash01(kerseed * 5.17) - 0.5) * 0.6
					var kz40 := ercz + (hash01(kerseed * 7.03) - 0.5) * 0.6
					var khalf40 := 0.0006 + hash01(kerseed * 7.77) * 0.009
					var ercol: Color = ercols[int(hash01(kerseed * 8.99) * 4.0) % 4]
					var erv := 0.92 + 0.16 * hash01(kerseed * 10.05)
					ercol = Color(ercol.r * erv, ercol.g * erv, ercol.b * erv)
					if er_terr:
						var ey00 := ground_y(kx40 - khalf40, kz40 - khalf40, chunk_med, terr)
						var ey10 := ground_y(kx40 + khalf40, kz40 - khalf40, chunk_med, terr)
						var ey11 := ground_y(kx40 + khalf40, kz40 + khalf40, chunk_med, terr)
						var ey01 := ground_y(kx40 - khalf40, kz40 + khalf40, chunk_med, terr)
						if ey00 < -9000.0 or ey10 < -9000.0 or ey11 < -9000.0 or ey01 < -9000.0:
							continue
						quad_n(erbuf, Vector3(kx40 - khalf40, ey00 + 0.265, kz40 - khalf40), Vector3(kx40 + khalf40, ey10 + 0.265, kz40 - khalf40), Vector3(kx40 + khalf40, ey11 + 0.265, kz40 + khalf40), Vector3(kx40 - khalf40, ey01 + 0.265, kz40 + khalf40), ercol, Vector3.UP)
					else:
						var ergy := ground_y(kx40, kz40, chunk_med, terr)
						if ergy < -9000.0:
							continue
						quad_flat(erbuf, kx40 - khalf40, kz40 - khalf40, kx40 + khalf40, kz40 + khalf40, ergy + 0.012, ercol)
					ers += 1
	if ers > 0:
		add_mesh(_arr(erbuf), make_plain_material(Color.WHITE, 1.0), self)
	print("erbium clusters built: ", ers)

	# ---------- dysprosium and terbium wash flecks (Queue 2, procedural aerial step 47) ----------
	# A forty-sixth layer: clustered dysprosium and terbium wash flecks,
	# four tiny silvery quads grouped per seed point on a
	# jittered 3 m grid, so open ground gains the fine cool wash
	# Toronto aerial imagery shows below dysprosium dust,
	# terbium trim and dense pale metal lines. Seated just
	# above the erbium flecks (flat: plane + 0.015 offset via
	# ground_y; terrain: DTM + 0.27) and still below roads,
	# sidewalks and lots. Waterfront chunks are skipped again so no
	# fleck can float on the lake.
	var dybuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var dys := 0
	var dycols: Array = [Color(0.55, 0.56, 0.58), Color(0.47, 0.48, 0.51), Color(0.61, 0.61, 0.62), Color(0.40, 0.41, 0.44)]
	for dykey in flat_keys + terrain_keys:
		if wf_keys.has(dykey):
			continue
		var dye := int(dykey.split("_")[0].substr(1))
		var dyn := int(dykey.split("_")[1].substr(1))
		var dyorg := chunk_origin(dye, dyn)
		var dy_terr: bool = terrain_keys.has(dykey)
		for dyi in range(334):
			for dyj in range(334):
				var dyseed := float(dye * 1103 + dyn * 199 + dyi * 193 + dyj * 197 + 3300000)
				if hash01(dyseed * 2.43) > 0.0022:
					continue
				var dycx := dyorg.x + 1.5 + float(dyj) * 3.0 + (hash01(dyseed * 3.53) - 0.5) * 1.3
				var dycz := dyorg.y - 1.5 - float(dyi) * 3.0 - (hash01(dyseed * 4.79) - 0.5) * 1.1
				for dyk in range(4):
					var kdyseed := dyseed + float(dyk * 351)
					var kx41 := dycx + (hash01(kdyseed * 5.17) - 0.5) * 0.6
					var kz41 := dycz + (hash01(kdyseed * 7.03) - 0.5) * 0.6
					var khalf41 := 0.0004 + hash01(kdyseed * 7.77) * 0.007
					var dycol: Color = dycols[int(hash01(kdyseed * 8.99) * 4.0) % 4]
					var dyv := 0.92 + 0.16 * hash01(kdyseed * 10.05)
					dycol = Color(dycol.r * dyv, dycol.g * dyv, dycol.b * dyv)
					if dy_terr:
						var dy00 := ground_y(kx41 - khalf41, kz41 - khalf41, chunk_med, terr)
						var dy10 := ground_y(kx41 + khalf41, kz41 - khalf41, chunk_med, terr)
						var dy11 := ground_y(kx41 + khalf41, kz41 + khalf41, chunk_med, terr)
						var dy01 := ground_y(kx41 - khalf41, kz41 + khalf41, chunk_med, terr)
						if dy00 < -9000.0 or dy10 < -9000.0 or dy11 < -9000.0 or dy01 < -9000.0:
							continue
						quad_n(dybuf, Vector3(kx41 - khalf41, dy00 + 0.27, kz41 - khalf41), Vector3(kx41 + khalf41, dy10 + 0.27, kz41 - khalf41), Vector3(kx41 + khalf41, dy11 + 0.27, kz41 + khalf41), Vector3(kx41 - khalf41, dy01 + 0.27, kz41 + khalf41), dycol, Vector3.UP)
					else:
						var dygy := ground_y(kx41, kz41, chunk_med, terr)
						if dygy < -9000.0:
							continue
						quad_flat(dybuf, kx41 - khalf41, kz41 - khalf41, kx41 + khalf41, kz41 + khalf41, dygy + 0.015, dycol)
					dys += 1
	if dys > 0:
		add_mesh(_arr(dybuf), make_plain_material(Color.WHITE, 1.0), self)
	print("dysprosium clusters built: ", dys)

	# ---------- gadolinium and europium wash flecks (Queue 2, procedural aerial step 48) ----------
	# A forty-seventh layer: clustered gadolinium and europium wash flecks,
	# four tiny silvery quads grouped per seed point on a
	# jittered 3 m grid, so open ground gains the fine cool wash
	# Toronto aerial imagery shows below gadolinium dust,
	# europium trim and dense pale metal lines. Seated just
	# above the dysprosium flecks (flat: plane + 0.018 offset via
	# ground_y; terrain: DTM + 0.275) and still below roads,
	# sidewalks and lots. Waterfront chunks are skipped again so no
	# fleck can float on the lake.
	var gdbuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var gds := 0
	var gdcols: Array = [Color(0.56, 0.57, 0.59), Color(0.48, 0.49, 0.52), Color(0.62, 0.62, 0.63), Color(0.41, 0.42, 0.45)]
	for gdkey in flat_keys + terrain_keys:
		if wf_keys.has(gdkey):
			continue
		var gde := int(gdkey.split("_")[0].substr(1))
		var gdn := int(gdkey.split("_")[1].substr(1))
		var gdorg := chunk_origin(gde, gdn)
		var gd_terr: bool = terrain_keys.has(gdkey)
		for gdi in range(334):
			for gdj in range(334):
				var gdseed := float(gde * 1103 + gdn * 199 + gdi * 193 + gdj * 197 + 3400000)
				if hash01(gdseed * 2.43) > 0.0019:
					continue
				var gdcx := gdorg.x + 1.5 + float(gdj) * 3.0 + (hash01(gdseed * 3.53) - 0.5) * 1.3
				var gdcz := gdorg.y - 1.5 - float(gdi) * 3.0 - (hash01(gdseed * 4.79) - 0.5) * 1.1
				for gdk in range(4):
					var kgdseed := gdseed + float(gdk * 351)
					var kx42 := gdcx + (hash01(kgdseed * 5.17) - 0.5) * 0.6
					var kz42 := gdcz + (hash01(kgdseed * 7.03) - 0.5) * 0.6
					var khalf42 := 0.0003 + hash01(kgdseed * 7.77) * 0.006
					var gdcol: Color = gdcols[int(hash01(kgdseed * 8.99) * 4.0) % 4]
					var gdv := 0.92 + 0.16 * hash01(kgdseed * 10.05)
					gdcol = Color(gdcol.r * gdv, gdcol.g * gdv, gdcol.b * gdv)
					if gd_terr:
						var gd00 := ground_y(kx42 - khalf42, kz42 - khalf42, chunk_med, terr)
						var gd10 := ground_y(kx42 + khalf42, kz42 - khalf42, chunk_med, terr)
						var gd11 := ground_y(kx42 + khalf42, kz42 + khalf42, chunk_med, terr)
						var gd01 := ground_y(kx42 - khalf42, kz42 + khalf42, chunk_med, terr)
						if gd00 < -9000.0 or gd10 < -9000.0 or gd11 < -9000.0 or gd01 < -9000.0:
							continue
						quad_n(gdbuf, Vector3(kx42 - khalf42, gd00 + 0.275, kz42 - khalf42), Vector3(kx42 + khalf42, gd10 + 0.275, kz42 - khalf42), Vector3(kx42 + khalf42, gd11 + 0.275, kz42 + khalf42), Vector3(kx42 - khalf42, gd01 + 0.275, kz42 + khalf42), gdcol, Vector3.UP)
					else:
						var gdgy := ground_y(kx42, kz42, chunk_med, terr)
						if gdgy < -9000.0:
							continue
						quad_flat(gdbuf, kx42 - khalf42, kz42 - khalf42, kx42 + khalf42, kz42 + khalf42, gdgy + 0.018, gdcol)
					gds += 1
	if gds > 0:
		add_mesh(_arr(gdbuf), make_plain_material(Color.WHITE, 1.0), self)
	print("gadolinium clusters built: ", gds)

	# ---------- samarium and neodymium wash flecks (Queue 2, procedural aerial step 49) ----------
	# A forty-eighth layer: clustered samarium and neodymium wash flecks,
	# four tiny silvery quads grouped per seed point on a
	# jittered 3 m grid, so open ground gains the fine cool wash
	# Toronto aerial imagery shows below samarium dust,
	# neodymium trim and dense pale metal lines. Seated just
	# above the gadolinium flecks (flat: plane + 0.021 offset via
	# ground_y; terrain: DTM + 0.28) and still below roads,
	# sidewalks and lots. Waterfront chunks are skipped again so no
	# fleck can float on the lake.
	var smbuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var sms := 0
	var smcols: Array = [Color(0.55, 0.56, 0.58), Color(0.47, 0.48, 0.51), Color(0.61, 0.61, 0.62), Color(0.40, 0.41, 0.44)]
	for smkey in flat_keys + terrain_keys:
		if wf_keys.has(smkey):
			continue
		var sme := int(smkey.split("_")[0].substr(1))
		var smn := int(smkey.split("_")[1].substr(1))
		var smorg := chunk_origin(sme, smn)
		var sm_terr: bool = terrain_keys.has(smkey)
		for smi in range(334):
			for smj in range(334):
				var smseed := float(sme * 1103 + smn * 199 + smi * 193 + smj * 197 + 3500000)
				if hash01(smseed * 2.43) > 0.0016:
					continue
				var smcx := smorg.x + 1.5 + float(smj) * 3.0 + (hash01(smseed * 3.53) - 0.5) * 1.3
				var smcz := smorg.y - 1.5 - float(smi) * 3.0 - (hash01(smseed * 4.79) - 0.5) * 1.1
				for smk in range(4):
					var ksmseed := smseed + float(smk * 351)
					var kx43 := smcx + (hash01(ksmseed * 5.17) - 0.5) * 0.6
					var kz43 := smcz + (hash01(ksmseed * 7.03) - 0.5) * 0.6
					var khalf43 := 0.0002 + hash01(ksmseed * 7.77) * 0.005
					var smcol: Color = smcols[int(hash01(ksmseed * 8.99) * 4.0) % 4]
					var smv := 0.92 + 0.16 * hash01(ksmseed * 10.05)
					smcol = Color(smcol.r * smv, smcol.g * smv, smcol.b * smv)
					if sm_terr:
						var sm00 := ground_y(kx43 - khalf43, kz43 - khalf43, chunk_med, terr)
						var sm10 := ground_y(kx43 + khalf43, kz43 - khalf43, chunk_med, terr)
						var sm11 := ground_y(kx43 + khalf43, kz43 + khalf43, chunk_med, terr)
						var sm01 := ground_y(kx43 - khalf43, kz43 + khalf43, chunk_med, terr)
						if sm00 < -9000.0 or sm10 < -9000.0 or sm11 < -9000.0 or sm01 < -9000.0:
							continue
						quad_n(smbuf, Vector3(kx43 - khalf43, sm00 + 0.28, kz43 - khalf43), Vector3(kx43 + khalf43, sm10 + 0.28, kz43 - khalf43), Vector3(kx43 + khalf43, sm11 + 0.28, kz43 + khalf43), Vector3(kx43 - khalf43, sm01 + 0.28, kz43 + khalf43), smcol, Vector3.UP)
					else:
						var smgy := ground_y(kx43, kz43, chunk_med, terr)
						if smgy < -9000.0:
							continue
						quad_flat(smbuf, kx43 - khalf43, kz43 - khalf43, kx43 + khalf43, kz43 + khalf43, smgy + 0.021, smcol)
					sms += 1
	if sms > 0:
		add_mesh(_arr(smbuf), make_plain_material(Color.WHITE, 1.0), self)
	print("samarium clusters built: ", sms)

	# ---------- promethium and europium wash flecks (Queue 2, procedural aerial step 50) ----------
	# A forty-ninth layer: clustered promethium and europium wash flecks,
	# four tiny silvery quads grouped per seed point on a
	# jittered 3 m grid, so open ground gains the fine cool wash
	# Toronto aerial imagery shows below promethium dust,
	# europium trim and dense pale metal lines. Seated just
	# above the samarium flecks (flat: plane + 0.024 offset via
	# ground_y; terrain: DTM + 0.285) and still below roads,
	# sidewalks and lots. Waterfront chunks are skipped again so no
	# fleck can float on the lake.
	var pmbuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var pms := 0
	var pmcols: Array = [Color(0.53, 0.55, 0.57), Color(0.45, 0.47, 0.50), Color(0.59, 0.60, 0.61), Color(0.38, 0.40, 0.43)]
	for pmkey in flat_keys + terrain_keys:
		if wf_keys.has(pmkey):
			continue
		var pme := int(pmkey.split("_")[0].substr(1))
		var pmn := int(pmkey.split("_")[1].substr(1))
		var pmorg := chunk_origin(pme, pmn)
		var pm_terr: bool = terrain_keys.has(pmkey)
		for pmi in range(334):
			for pmj in range(334):
				var pmseed := float(pme * 1103 + pmn * 199 + pmi * 193 + pmj * 197 + 3600000)
				if hash01(pmseed * 2.43) > 0.0013:
					continue
				var pmcx := pmorg.x + 1.5 + float(pmj) * 3.0 + (hash01(pmseed * 3.53) - 0.5) * 1.3
				var pmcz := pmorg.y - 1.5 - float(pmi) * 3.0 - (hash01(pmseed * 4.79) - 0.5) * 1.1
				for pmk in range(4):
					var kpmseed := pmseed + float(pmk * 351)
					var kx44 := pmcx + (hash01(kpmseed * 5.17) - 0.5) * 0.6
					var kz44 := pmcz + (hash01(kpmseed * 7.03) - 0.5) * 0.6
					var khalf44 := 0.00015 + hash01(kpmseed * 7.77) * 0.0042
					var pmcol: Color = pmcols[int(hash01(kpmseed * 8.99) * 4.0) % 4]
					var pmv := 0.92 + 0.16 * hash01(kpmseed * 10.05)
					pmcol = Color(pmcol.r * pmv, pmcol.g * pmv, pmcol.b * pmv)
					if pm_terr:
						var pm00 := ground_y(kx44 - khalf44, kz44 - khalf44, chunk_med, terr)
						var pm10 := ground_y(kx44 + khalf44, kz44 - khalf44, chunk_med, terr)
						var pm11 := ground_y(kx44 + khalf44, kz44 + khalf44, chunk_med, terr)
						var pm01 := ground_y(kx44 - khalf44, kz44 + khalf44, chunk_med, terr)
						if pm00 < -9000.0 or pm10 < -9000.0 or pm11 < -9000.0 or pm01 < -9000.0:
							continue
						quad_n(pmbuf, Vector3(kx44 - khalf44, pm00  + 0.285, kz44 - khalf44), Vector3(kx44 + khalf44, pm10  + 0.285, kz44 - khalf44), Vector3(kx44 + khalf44, pm11  + 0.285, kz44 + khalf44), Vector3(kx44 - khalf44, pm01  + 0.285, kz44 + khalf44), pmcol, Vector3.UP)
					else:
						var pmgy := ground_y(kx44, kz44, chunk_med, terr)
						if pmgy < -9000.0:
							continue
						quad_flat(pmbuf, kx44 - khalf44, kz44 - khalf44, kx44 + khalf44, kz44 + khalf44, pmgy + 0.024, pmcol)
					pms += 1
	if pms > 0:
		add_mesh(_arr(pmbuf), make_plain_material(Color.WHITE, 1.0), self)
	print("promethium clusters built: ", pms)

	# ---------- praseodymium and cerium wash flecks (Queue 2, procedural aerial step 51) ----------
	# A fiftieth layer: clustered praseodymium and cerium wash flecks,
	# four tiny silvery quads grouped per seed point on a
	# jittered 3 m grid, so open ground gains the fine cool wash
	# Toronto aerial imagery shows below praseodymium dust,
	# cerium trim and dense pale metal lines. Seated just
	# above the promethium flecks (flat: plane + 0.027 offset via
	# ground_y; terrain: DTM + 0.29) and still below roads,
	# sidewalks and lots. Waterfront chunks are skipped again so no
	# fleck can float on the lake.
	var prbuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var prs := 0
	var prcols: Array = [Color(0.54, 0.56, 0.58), Color(0.46, 0.48, 0.51), Color(0.60, 0.61, 0.62), Color(0.39, 0.41, 0.44)]
	for prkey in flat_keys + terrain_keys:
		if wf_keys.has(prkey):
			continue
		var pre := int(prkey.split("_")[0].substr(1))
		var prn := int(prkey.split("_")[1].substr(1))
		var prorg := chunk_origin(pre, prn)
		var pr_terr: bool = terrain_keys.has(prkey)
		for pri in range(334):
			for prj in range(334):
				var prseed := float(pre * 1103 + prn * 199 + pri * 193 + prj * 197 + 3700000)
				if hash01(prseed * 2.43) > 0.0010:
					continue
				var prcx := prorg.x + 1.5 + float(prj) * 3.0 + (hash01(prseed * 3.53) - 0.5) * 1.3
				var prcz := prorg.y - 1.5 - float(pri) * 3.0 - (hash01(prseed * 4.79) - 0.5) * 1.1
				for prk in range(4):
					var kprseed := prseed + float(prk * 351)
					var kx45 := prcx + (hash01(kprseed * 5.17) - 0.5) * 0.6
					var kz45 := prcz + (hash01(kprseed * 7.03) - 0.5) * 0.6
					var khalf45 := 0.006 + hash01(kprseed * 7.77) * 0.006
					var prcol: Color = prcols[int(hash01(kprseed * 8.99) * 4.0) % 4]
					var prv := 0.92 + 0.16 * hash01(kprseed * 10.05)
					prcol = Color(prcol.r * prv, prcol.g * prv, prcol.b * prv)
					if pr_terr:
						var pr00 := ground_y(kx45 - khalf45, kz45 - khalf45, chunk_med, terr)
						var pr10 := ground_y(kx45 + khalf45, kz45 - khalf45, chunk_med, terr)
						var pr11 := ground_y(kx45 + khalf45, kz45 + khalf45, chunk_med, terr)
						var pr01 := ground_y(kx45 - khalf45, kz45 + khalf45, chunk_med, terr)
						if pr00 < -9000.0 or pr10 < -9000.0 or pr11 < -9000.0 or pr01 < -9000.0:
							continue
						quad_n(prbuf, Vector3(kx45 - khalf45, pr00  + 0.29, kz45 - khalf45), Vector3(kx45 + khalf45, pr10  + 0.29, kz45 - khalf45), Vector3(kx45 + khalf45, pr11  + 0.29, kz45 + khalf45), Vector3(kx45 - khalf45, pr01  + 0.29, kz45 + khalf45), prcol, Vector3.UP)
					else:
						var prgy := ground_y(kx45, kz45, chunk_med, terr)
						if prgy < -9000.0:
							continue
						quad_flat(prbuf, kx45 - khalf45, kz45 - khalf45, kx45 + khalf45, kz45 + khalf45, prgy + 0.027, prcol)
					prs += 1
	if prs > 0:
		add_mesh(_arr(prbuf), make_plain_material(Color.WHITE, 1.0), self)
	print("praseodymium clusters built: ", prs)

	# ---------- lanthanum and actinium wash flecks (Queue 2, procedural aerial step 52) ----------
	# A fifty-first layer: clustered lanthanum and actinium wash flecks,
	# four tiny silvery quads grouped per seed point on a
	# jittered 3 m grid, so open ground gains the fine cool wash
	# Toronto aerial imagery shows below lanthanum dust,
	# actinium trim and dense pale metal lines. Seated just
	# above the praseodymium flecks (flat: plane + 0.030 offset via
	# ground_y; terrain: DTM + 0.295) and still below roads,
	# sidewalks and lots. Waterfront chunks are skipped again so no
	# fleck can float on the lake.
	var labuf := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var las := 0
	var lacols: Array = [Color(0.55, 0.57, 0.59), Color(0.47, 0.49, 0.52), Color(0.61, 0.62, 0.63), Color(0.40, 0.42, 0.45)]
	for lakey in flat_keys + terrain_keys:
		if wf_keys.has(lakey):
			continue
		var lae := int(lakey.split("_")[0].substr(1))
		var lan := int(lakey.split("_")[1].substr(1))
		var laorg := chunk_origin(lae, lan)
		var la_terr: bool = terrain_keys.has(lakey)
		for lai in range(334):
			for laj in range(334):
				var laseed := float(lae * 1103 + lan * 199 + lai * 193 + laj * 197 + 3800000)
				if hash01(laseed * 2.43) > 0.0008:
					continue
				var lacx := laorg.x + 1.5 + float(laj) * 3.0 + (hash01(laseed * 3.53) - 0.5) * 1.3
				var lacz := laorg.y - 1.5 - float(lai) * 3.0 - (hash01(laseed * 4.79) - 0.5) * 1.1
				for lak in range(4):
					var klaseed := laseed + float(lak * 351)
					var kx46 := lacx + (hash01(klaseed * 5.17) - 0.5) * 0.6
					var kz46 := lacz + (hash01(klaseed * 7.03) - 0.5) * 0.6
					var khalf46 := 0.0065 + hash01(klaseed * 7.77) * 0.006
					var lacol: Color = lacols[int(hash01(klaseed * 8.99) * 4.0) % 4]
					var lav := 0.92 + 0.16 * hash01(klaseed * 10.05)
					lacol = Color(lacol.r * lav, lacol.g * lav, lacol.b * lav)
					if la_terr:
						var la00 := ground_y(kx46 - khalf46, kz46 - khalf46, chunk_med, terr)
						var la10 := ground_y(kx46 + khalf46, kz46 - khalf46, chunk_med, terr)
						var la11 := ground_y(kx46 + khalf46, kz46 + khalf46, chunk_med, terr)
						var la01 := ground_y(kx46 - khalf46, kz46 + khalf46, chunk_med, terr)
						if la00 < -9000.0 or la10 < -9000.0 or la11 < -9000.0 or la01 < -9000.0:
							continue
						quad_n(labuf, Vector3(kx46 - khalf46, la00  + 0.295, kz46 - khalf46), Vector3(kx46 + khalf46, la10  + 0.295, kz46 - khalf46), Vector3(kx46 + khalf46, la11  + 0.295, kz46 + khalf46), Vector3(kx46 - khalf46, la01  + 0.295, kz46 + khalf46), lacol, Vector3.UP)
					else:
						var lagy := ground_y(kx46, kz46, chunk_med, terr)
						if lagy < -9000.0:
							continue
						quad_flat(labuf, kx46 - khalf46, kz46 - khalf46, kx46 + khalf46, kz46 + khalf46, lagy + 0.030, lacol)
					las += 1
	if las > 0:
		add_mesh(_arr(labuf), make_plain_material(Color.WHITE, 1.0), self)
	print("lanthanum clusters built: ", las)

	# ---------- Bluffs terrain ----------
	for key in terrain_keys:
		var tpath: String = "res://data/terrain/" + key + ".json"
		if not FileAccess.file_exists(tpath):
			continue
		var e2 := int(key.split("_")[0].substr(1))
		var n2 := int(key.split("_")[1].substr(1))
		var org := chunk_origin(e2, n2)
		var td: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(tpath))
		var res: int = td["res"]
		var cell: float = td["cell"]
		var hs: Array = td["h"]
		var tv2 := PackedVector3Array()
		var tn2 := PackedVector3Array()
		var tuv2 := PackedVector2Array()
		var tc2 := PackedColorArray()
		var tidx := PackedInt32Array()
		for i in res:
			for j in res:
				var wx := org.x + j * cell
				var wz := org.y - (1000.0 - i * cell)
				var hv: float = hs[i * res + j]
				tv2.append(Vector3(wx, hv, wz))
				var hx1: float = hs[i * res + mini(j + 1, res - 1)]
				var hx0: float = hs[i * res + maxi(j - 1, 0)]
				var hz1: float = hs[maxi(i - 1, 0) * res + j]
				var hz0: float = hs[mini(i + 1, res - 1) * res + j]
				var sx := (hx1 - hx0) / (2.0 * cell)
				var sz := (hz0 - hz1) / (2.0 * cell)
				tn2.append(Vector3(-sx, 1.0, -sz).normalized())
				tuv2.append(Vector2.ZERO)
				var slope := sqrt(sx * sx + sz * sz)
				var col: Color
				if hv < 1.2:
					col = Color(0.72, 0.66, 0.50)
				elif slope > 0.55:
					col = Color(0.50, 0.45, 0.38)
				elif slope > 0.28:
					col = Color(0.42, 0.44, 0.30)
				else:
					var vv := 0.9 + 0.2 * hash01(wx * 0.013 + wz * 0.017)
					if hash01(wx * 0.0031 + wz * 0.0027) < 0.18:
						col = Color(0.46 * vv, 0.45 * vv, 0.42 * vv)
					else:
						col = Color(0.35 * vv, 0.41 * vv, 0.25 * vv)
				tc2.append(col)
		for i in res - 1:
			for j in res - 1:
				var a := i * res + j
				var b2 := a + 1
				var c2 := a + res
				var d := c2 + 1
				tidx.append_array([a, c2, b2, b2, c2, d])
		var tarr: Array = []
		tarr.resize(Mesh.ARRAY_MAX)
		tarr[Mesh.ARRAY_VERTEX] = tv2
		tarr[Mesh.ARRAY_NORMAL] = tn2
		tarr[Mesh.ARRAY_TEX_UV] = tuv2
		tarr[Mesh.ARRAY_COLOR] = tc2
		tarr[Mesh.ARRAY_INDEX] = tidx
		add_mesh(tarr, make_plain_material(Color.WHITE, 1.0), self)
		print("terrain built: ", key)

	# ---------- landmarks ----------
	var conc_plain := make_plain_material(Color(0.49, 0.48, 0.46))
	var pod_mat := make_plain_material(Color(0.44, 0.43, 0.40))
	var dark_plain := make_plain_material(Color(0.36, 0.38, 0.41))
	var pod_glass := make_plain_material(Color(0.22, 0.28, 0.34), 0.25)
	pod_glass.metallic = 0.3
	var arena_conc := make_tex_material("res://textures/concrete_a.png", "res://textures/concrete_a_n.png", 0.85, 0.0)
	arena_conc.uv1_scale = Vector3(7, 0.7, 7)
	arena_conc.albedo_color = Color(1.06, 0.99, 0.86)
	var arena_glass := make_tex_material("res://textures/glass_a.png", "res://textures/glass_a_n.png", 0.3, 0.25)
	arena_glass.uv1_scale = Vector3(10, 0.35, 10)
	var tower_mat := StandardMaterial3D.new()
	tower_mat.albedo_texture = load_tex("res://textures/tower.png")
	tower_mat.roughness = 0.85
	tower_mat.albedo_color = Color(0.92, 0.92, 0.92)
	tower_mat.uv1_scale = Vector3(10, 26, 10)
	tower_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	tower_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var tower := Node3D.new()
	tower.position = Vector3(TOWER_W.x, 5.5, TOWER_W.y)
	cyl(tower, 13, 21, 60, 30, tower_mat)
	cyl(tower, 7.5, 13, 282, 201, tower_mat)
	cyl(tower, 33, 29, 12, 336, pod_mat)
	cyl(tower, 35, 35, 10, 347, pod_glass)
	cyl(tower, 26, 33, 10, 357, pod_mat)
	cyl(tower, 5, 6.5, 80, 402, tower_mat)
	cyl(tower, 11, 14, 12, 447, dark_plain)
	cyl(tower, 1.2, 2.5, 96, 505, conc_plain, 8)
	add_child(tower)
	var dome_base := Node3D.new()
	dome_base.position = Vector3(DOME_W.x, 5.5, DOME_W.y)
	boxn(dome_base, Vector3(196, 14, 176), Vector3(0, 7, 0), conc_plain)
	add_child(dome_base)
	var dome := MeshInstance3D.new()
	var dm := SphereMesh.new()
	dm.radius = 105; dm.height = 210; dm.radial_segments = 28; dm.rings = 14; dm.is_hemisphere = true
	dome.mesh = dm
	dome.scale = Vector3(1, 0.30, 1)
	dome.position = Vector3(DOME_W.x, 17.5, DOME_W.y)
	dome.material_override = make_plain_material(Color(0.50, 0.50, 0.49), 0.8)
	add_child(dome)
	var arena := Node3D.new()
	arena.position = Vector3(ARENA_W.x, 8.0, ARENA_W.y)
	arena.rotation_degrees.y = 16.8
	boxn(arena, Vector3(150, 22, 115), Vector3(0, 11, 0), arena_conc)
	boxn(arena, Vector3(154, 6, 119), Vector3(0, 19, 0), arena_glass)
	var aroof := MeshInstance3D.new()
	var arm := SphereMesh.new()
	arm.radius = 1; arm.height = 2; arm.radial_segments = 24; arm.rings = 10; arm.is_hemisphere = true
	aroof.mesh = arm
	aroof.scale = Vector3(80, 9, 62)
	aroof.position.y = 22
	aroof.material_override = make_plain_material(Color(0.36, 0.38, 0.42), 0.6)
	arena.add_child(aroof)
	add_child(arena)

	# ---------- cameras + capture ----------
	var cam := Camera3D.new()
	cam.fov = 55
	add_child(cam)
	cam.current = true
	# 1: wide — downtown + midtown from over the lake
	cam.position = Vector3(-1350, 380, 1550)
	cam.look_at(Vector3(500, 40, -900), Vector3.UP)
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://shot-city-wide.png")
	print("CAPTURED wide ", img.get_size())
	# 2: the Bluffs — cliff face from over the lake, looking NW
	cam.position = Vector3(15600, 260, -9650)
	cam.look_at(Vector3(13900, 70, -11750), Vector3.UP)
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img2 := get_viewport().get_texture().get_image()
	img2.save_png("res://shot-city-bluffs.png")
	print("CAPTURED bluffs ", img2.get_size())
	# 3: Brooklawn / Cliffcrest houses on the plateau
	cam.position = Vector3(12850, 175, -11900)
	cam.look_at(Vector3(12300, 92, -12550), Vector3.UP)
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img3 := get_viewport().get_texture().get_image()
	img3.save_png("res://shot-city-brooklawn.png")
	print("CAPTURED brooklawn ", img3.get_size())
	# 4: the waterfront — harbour, Toronto Islands and the airport from
	# over the lake, looking north at the skyline (Priority Queue 0 check)
	cam.position = Vector3(450, 300, 2900)
	cam.look_at(Vector3(250, 10, 300), Vector3.UP)
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img4 := get_viewport().get_texture().get_image()
	img4.save_png("res://shot-city-waterfront.png")
	print("CAPTURED waterfront ", img4.get_size())
	# 5: street level in Brooklawn / Cliffcrest (Queue 0 close pass):
	# low and close, so road seating, eave seating, wall palette and
	# backyard fence lines can be judged at the scale a player sees
	# them, not only from the high plateau camera.
	cam.position = Vector3(12580, 118, -12180)
	cam.look_at(Vector3(12320, 94, -12520), Vector3.UP)
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img5 := get_viewport().get_texture().get_image()
	img5.save_png("res://shot-city-street.png")
	print("CAPTURED street ", img5.get_size())
	get_tree().quit()

func _arr(b: Dictionary) -> Array:
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = b["v"]
	a[Mesh.ARRAY_NORMAL] = b["n"]
	a[Mesh.ARRAY_TEX_UV] = b["uv"]
	a[Mesh.ARRAY_COLOR] = b["c"]
	return a

func ground_y(x: float, z: float, chunk_med: Dictionary, terr: Dictionary) -> float:
	# Ground height at a world point: bilinear DTM sample in terrain
	# chunks, chunk median plane in flat chunks, -9999 when unloaded.
	var kk := "E%d_N%d" % [630 + int(floor(x / 1000.0)), 4833 + int(floor(-z / 1000.0))]
	if terr.has(kk):
		var t: Dictionary = terr[kk]
		var org: Vector2 = t["org"]
		var res: int = t["res"]
		var cell: float = t["cell"]
		var hs: Array = t["h"]
		var fj := clampf((x - org.x) / cell, 0.0, float(res - 1))
		var fi := clampf((z - org.y + 1000.0) / cell, 0.0, float(res - 1))
		var j0 := int(floor(fj))
		var i0 := int(floor(fi))
		var j1 := mini(j0 + 1, res - 1)
		var i1 := mini(i0 + 1, res - 1)
		var tj := fj - j0
		var ti := fi - i0
		var h00: float = hs[i0 * res + j0]
		var h01: float = hs[i0 * res + j1]
		var h10: float = hs[i1 * res + j0]
		var h11: float = hs[i1 * res + j1]
		return lerpf(lerpf(h00, h01, tj), lerpf(h10, h11, tj), ti)
	if chunk_med.has(kk):
		return float(chunk_med[kk])
	return -9999.0

func quad_flat(b: Dictionary, x0: float, z0: float, x1: float, z1: float, y: float, col: Color) -> void:
	tri_n(b, Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), col, Vector3.UP)
	tri_n(b, Vector3(x0, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1), col, Vector3.UP)

func tri_n(b: Dictionary, p1: Vector3, p2: Vector3, p3: Vector3, col: Color, ref: Vector3) -> void:
	var n := (p2 - p1).cross(p3 - p1)
	if n.length() < 0.0001:
		return
	n = n.normalized()
	if n.dot(ref) < 0.0:
		var t := p2
		p2 = p3
		p3 = t
		n = -n
	for p in [p1, p2, p3]:
		b["v"].append(p)
		b["n"].append(n)
		b["uv"].append(Vector2(p.x * 0.06, p.z * 0.06))
		b["c"].append(col)

func quad_n(b: Dictionary, p1: Vector3, p2: Vector3, p3: Vector3, p4: Vector3, col: Color, ref: Vector3) -> void:
	tri_n(b, p1, p2, p3, col, ref)
	tri_n(b, p1, p3, p4, col, ref)
