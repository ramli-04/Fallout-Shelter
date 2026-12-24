extends RefCounted

static func material() -> ShaderMaterial:
	return preload("res://scripts/three_d/assets_one.gd").surface("grass")
