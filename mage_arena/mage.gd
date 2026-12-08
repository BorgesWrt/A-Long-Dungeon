extends CharacterBody3D

var health := 100.0
var attack_cd := 0.0
var fireball_cd := 0.0
var target: Node3D
var dead := false
var yaw := 0.0
var pitch := -0.13
var walk_time := 0.0
@onready var pivot: Node3D = $AimPivot
@onready var camera: Camera3D = $AimPivot/SpringArm3D/Camera3D
@onready var visual: Node3D = $Visual

func _ready() -> void:
	$AimPivot/SpringArm3D.add_excluded_object(get_rid())
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.physical_keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
		if event.physical_keycode == KEY_R:
			get_tree().reload_current_scene()
		if event.physical_keycode == KEY_Q and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			cast_fireball()
	if event is InputEventMouseButton and event.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif event.button_index == MOUSE_BUTTON_LEFT:
			shoot()
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not dead:
		yaw -= event.relative.x * 0.0025
		pitch = clampf(pitch - event.relative.y * 0.0025, -1.05, 0.65)
		pivot.rotation = Vector3(pitch, yaw, 0)

func _physics_process(delta: float) -> void:
	attack_cd = maxf(0, attack_cd - delta)
	fireball_cd = maxf(0, fireball_cd - delta)
	if dead:
		return
	var move := Vector2.ZERO
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		move = Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)), float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))).normalized()
	var direction := Basis(Vector3.UP, yaw) * Vector3(move.x, 0, move.y)
	var speed := 7.5 if Input.is_physical_key_pressed(KEY_SHIFT) else 4.5
	velocity.x = move_toward(velocity.x, direction.x * speed, delta * 24)
	velocity.z = move_toward(velocity.z, direction.z * speed, delta * 24)
	if not is_on_floor():
		velocity.y -= 20 * delta
	elif Input.is_physical_key_pressed(KEY_SPACE) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		velocity.y = 7
	move_and_slide()
	visual.rotation.y = lerp_angle(visual.rotation.y, yaw + PI / 2, delta * 14)
	walk_time += delta * 10
	visual.position.y = absf(sin(walk_time)) * 0.035 * move.length()
	if global_position.y < -12:
		take_damage(100)
	target = find_target()
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		shoot()

func find_target() -> Node3D:
	var best: Node3D = null
	var best_distance := 115.0
	var screen_center := get_viewport().get_visible_rect().size / 2
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.health <= 0:
			continue
		var point: Vector3 = enemy.global_position + Vector3.UP * 0.9
		if camera.is_position_behind(point) or global_position.distance_to(point) > 32:
			continue
		var screen_distance := camera.unproject_position(point).distance_to(screen_center)
		if screen_distance < best_distance and can_see(enemy):
			best_distance = screen_distance
			best = enemy
	return best

func can_see(enemy: Node3D) -> bool:
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, enemy.global_position + Vector3.UP * 0.9, 1)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func shoot() -> void:
	if dead or attack_cd > 0:
		return
	attack_cd = 0.28
	var start := global_position + Vector3.UP * 1.25 + Basis(Vector3.UP, yaw) * Vector3(0.35, 0, -0.5)
	var end := camera.global_position - camera.global_basis.z * 32
	if is_instance_valid(target) and target.health > 0 and can_see(target):
		end = target.global_position + Vector3.UP * 0.9
		target.take_damage(18)
	else:
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(camera.global_position, end, 1))
		if not hit.is_empty():
			end = hit.position
	get_parent().beam(start, end, Color(0.5, 0.45, 1.0))

func cast_fireball() -> void:
	if dead or fireball_cd > 0:
		return
	fireball_cd = 5.0
	var end := camera.global_position - camera.global_basis.z * 30
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(camera.global_position, end, 1))
	if not hit.is_empty():
		end = hit.position
	if is_instance_valid(target) and target.health > 0 and can_see(target):
		end = target.global_position + Vector3.UP * 0.8
	get_parent().launch_fireball(global_position + Vector3.UP * 1.3 - pivot.global_basis.z * 0.65, end)

func take_damage(amount: float) -> void:
	if dead:
		return
	health = maxf(0, health - amount)
	get_parent().hud.flash = 0.3
	if health <= 0:
		dead = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
