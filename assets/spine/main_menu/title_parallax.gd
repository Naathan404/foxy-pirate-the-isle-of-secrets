extends Node2D
# Gắn script này vào node cha của SpineSprite (hoặc vào chính SpineSprite, sửa đường dẫn).
# Cần spine-godot (Spine 4.x runtime). Kiểm tra tên signal/hàm theo đúng phiên bản runtime bạn dùng.

@export var spine_sprite: NodePath = ^"SpineSprite"
@export var strength := 40.0          # độ lệch tối đa (pixel Spine) của lớp gần nhất
@export var smoothing := 6.0

# Hệ số parallax: âm/dương tuỳ hướng bạn muốn. Lớp xa nhỏ, lớp gần lớn.
const LAYERS := {
	"layer_far":     0.15,
	"layer_midback": 0.40,
	"layer_mid":     0.65,
	"layer_front":   1.00,
}

var _sprite
var _offset := Vector2.ZERO

func _ready():
	_sprite = get_node(spine_sprite)
	_sprite.get_animation_state().set_animation("intro", false, 0)
	_sprite.get_animation_state().add_animation("idle", 0.0, true, 0)
	# Chạy sau khi animation được apply, trước khi tính world transform:
	_sprite.before_world_transforms_change.connect(_apply_parallax)

func _process(delta):
	var vp := get_viewport_rect().size
	var m := (get_viewport().get_mouse_position() - vp * 0.5) / (vp * 0.5)   # -1..1
	_offset = _offset.lerp(m.clamp(Vector2(-1,-1), Vector2(1,1)), 1.0 - exp(-smoothing * delta))

func _apply_parallax(_sprite_node):
	var skel = _sprite.get_skeleton()
	for bone_name in LAYERS:
		var bone = skel.find_bone(bone_name)
		if bone == null:
			continue
		var k: float = LAYERS[bone_name]
		bone.set_x(-_offset.x * strength * k)
		bone.set_y( _offset.y * strength * k)   # Spine trục Y hướng lên, Godot hướng xuống
