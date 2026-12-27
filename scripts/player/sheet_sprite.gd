@tool
class_name SheetSprite
extends AnimatedSprite3D
## Builds SpriteFrames from a sprite sheet at load time, so swapping the PNG
## (e.g. a Pixelorama export) needs no re-authoring.
##
## Sheet layout: rows = directions S, SE, E, NE, N (west side is flip_h),
##               cols = idle, walk1..walk4.
## Animations created: idle_<dir>, walk_<dir>  (dir = s, se, e, ne, n)

const DIR_NAMES: Array[String] = ["s", "se", "e", "ne", "n"]
const WALK_COLS: Array[int] = [1, 2, 3, 4]

@export var sheet: Texture2D:
	set(v):
		sheet = v
		_rebuild()
@export var frame_size := Vector2i(32, 56):
	set(v):
		frame_size = v
		_rebuild()
@export var walk_fps := 8.0:
	set(v):
		walk_fps = v
		_rebuild()


func _ready() -> void:
	pixel_size = PixelConst.SIZE
	_rebuild()


func _rebuild() -> void:
	if sheet == null:
		return
	var sf := SpriteFrames.new()
	for row in DIR_NAMES.size():
		for kind: String in ["idle", "walk"]:
			var anim := "%s_%s" % [kind, DIR_NAMES[row]]
			sf.add_animation(anim)
			sf.set_animation_loop(anim, true)
			sf.set_animation_speed(anim, walk_fps if kind == "walk" else 1.0)
			var cols: Array[int] = WALK_COLS
			if kind == "idle":
				cols = [0]
			for c in cols:
				var at := AtlasTexture.new()
				at.atlas = sheet
				at.region = Rect2(c * frame_size.x, row * frame_size.y, frame_size.x, frame_size.y)
				sf.add_frame(anim, at)
	sf.remove_animation(&"default")
	sprite_frames = sf
	animation = &"idle_s"


## dir8: 0=S 1=SE 2=E 3=NE 4=N 5=NW 6=W 7=SW (screen space, S = toward camera)
func show_state(moving: bool, dir8: int) -> void:
	var row := dir8
	flip_h = false
	if dir8 > 4:
		row = 8 - dir8
		flip_h = true
	var anim := StringName(("walk_" if moving else "idle_") + DIR_NAMES[row])
	if animation != anim or not is_playing():
		play(anim)


## Screen-space input vector (x right, y down) -> dir8 index.
static func dir8_from_screen(v: Vector2) -> int:
	return wrapi(roundi(atan2(v.x, v.y) / (PI / 4.0)), 0, 8)
