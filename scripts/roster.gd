extends RefCounted

const PALETTE := preload("res://assets/characters/palette.gdshader")
const MARA_TEXTURE := preload("res://assets/characters/mara.png")
const NICO_TEXTURE := preload("res://assets/characters/nico.png")
const MARA_COLOR := Color("#53f1d4")
const NICO_COLOR := Color("#ff785c")

# The campaign follows this order. Append new rivals to preserve existing saves.
const IDS := [
	"mara", "nico", "iris", "gael", "luna", "dante", "vera", "tadeo",
	"alma", "bruno", "kiara", "leon", "ines", "ramon", "noa", "iker",
	"zaira", "elias", "sara", "marco", "ada", "rene",
]
const NAMES := [
	"Mara", "Nico", "Iris", "Gael", "Luna", "Dante", "Vera", "Tadeo",
	"Alma", "Bruno", "Kiara", "León", "Inés", "Ramón", "Noa", "Iker",
	"Zaira", "Elías", "Sara", "Marco", "Ada", "René",
]
const COLORS := [
	MARA_COLOR, NICO_COLOR, Color("#95abff"), Color("#fcc46b"), Color("#ba90f0"),
	Color("#e85973"), Color("#9bd878"), Color("#4ed3e6"), Color("#ef8fbd"),
	Color("#c0ae6e"), Color("#7ce0a5"), Color("#f4a44c"), Color("#9385e0"),
	Color("#e57391"), Color("#71c6f4"), Color("#bde47b"), Color("#e099ec"),
	Color("#ed7964"), Color("#6ce2c4"), Color("#5caeff"), Color("#f5b18e"),
	Color("#d6aa62"),
]
const STARTERS := 2

static func scene(index: int) -> PackedScene:
	var directory := "res://scenes/characters/" if index < STARTERS else "res://scenes/characters/roster/"
	return load(directory + IDS[index] + ".tscn") as PackedScene

static func palette(original: Color, accent: Color, locked := false) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = PALETTE
	material.set_shader_parameter("original_accent", original)
	material.set_shader_parameter("new_accent", accent)
	material.set_shader_parameter("silhouette", locked)
	return material

static func portrait(index: int) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = MARA_TEXTURE if index % 2 == 0 else NICO_TEXTURE
	texture.region = Rect2(58, 3, 122, 137)
	texture.filter_clip = true
	return texture

static func open_selection(tree: SceneTree, local: bool) -> void:
	var selection = load("res://scenes/character_select.tscn").instantiate()
	selection.local_multiplayer = local
	var error := tree.change_scene_to_node(selection)
	if error != OK:
		selection.free()
		push_error("No se pudo abrir la selección: %s" % error_string(error))
