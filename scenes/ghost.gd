extends CharacterBody2D

enum Axis { HORIZONTAL, VERTICAL }

@export var direction: Axis = Axis.HORIZONTAL
@export var start_reversed: bool = false
@export var speed: float = 80.0
@export var interchangeable: bool = true
@export var bump_volume: float = -4.0 ## dB
@export var bump_cooldown: float = 0.15 ## s, compartido entre todos los fantasmas

static var _last_bump_ms := -100000

var _sign := 1.0

func _ready() -> void:
	_sign = -1.0 if start_reversed else 1.0
	add_to_group("ghosts")

func _physics_process(delta: float) -> void:
	var axis := Vector2.RIGHT if direction == Axis.HORIZONTAL else Vector2.DOWN
	var motion := axis * _sign * speed * delta
	var params := PhysicsTestMotionParameters2D.new()
	params.from = global_transform
	params.motion = motion
	var exclude: Array[RID] = []
	for p in get_tree().get_nodes_in_group("player"):
		exclude.append(p.get_rid())
	params.exclude_bodies = exclude
	var result := PhysicsTestMotionResult2D.new()
	if PhysicsServer2D.body_test_motion(get_rid(), params, result):
		global_position += result.get_travel()
		_sign = -_sign
		_bump()
	else:
		global_position += motion
	if direction == Axis.HORIZONTAL:
		$sprite.flip_h = _sign < 0.0
	_check_hurt()

func _bump() -> void:
	var now := Time.get_ticks_msec()
	if now - _last_bump_ms < bump_cooldown * 1000.0:
		return
	if not get_viewport_rect().has_point(get_global_transform_with_canvas().origin):
		return
	_last_bump_ms = now
	var crowd := get_tree().get_nodes_in_group("ghosts").size()
	Sfx.play("ghost_bump", randf_range(0.85, 1.15), bump_volume - 1.5 * log(maxf(crowd, 1)) / log(2.0))

func _check_hurt() -> void:
	var hurt := _shape_rect($hurtbox/collider)
	for body in $hurtbox.get_overlapping_bodies():
		if body.is_in_group("player") and body.has_method("die") \
				and hurt.intersects(_shape_rect(body.get_node("collider"))):
			body.die()

static func _shape_rect(cs: CollisionShape2D) -> Rect2:
	var size := (cs.shape as RectangleShape2D).size
	return cs.global_transform * Rect2(-size / 2.0, size)

func feet_offset() -> float:
	var shape := $collider.shape as RectangleShape2D
	return $collider.position.y + shape.size.y / 2.0
