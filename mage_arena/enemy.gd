extends CharacterBody3D

var health := 100.0
var cooldown := 1.0
var active := false
var home := Vector3.ZERO
var respawn_time := 0.0
var marker: Label3D
var material: StandardMaterial3D

func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 3
	home = global_position
	var shape := CapsuleShape3D.new()
	shape.radius = 0.36
	shape.height = 1.8
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.9
	add_child(collision)
	material = StandardMaterial3D.new()
	material.albedo_color = Color(0.75, 0.16, 0.12) if active else Color(0.47, 0.27, 0.17)
	var mesh := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.36
	capsule.height = 1.8
	mesh.mesh = capsule
	mesh.material_override = material
	mesh.position.y = 0.9
	add_child(mesh)
	marker = Label3D.new()
	marker.position.y = 2.15
	marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.font_size = 32
	marker.pixel_size = 0.005
	add_child(marker)
	update_label()

func _physics_process(delta: float) -> void:
	if health <= 0:
		respawn_time -= delta
		if respawn_time <= 0:
			health = 100
			global_position = home
			visible = true
			collision_layer = 4
			update_label()
		return
	cooldown -= delta
	var player: CharacterBody3D = get_parent().get_node("Mage")
	var offset: Vector3 = player.global_position - global_position
	offset.y = 0
	velocity.x = 0
	velocity.z = 0
	if active and not player.dead and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and offset.length() < 14:
		if offset.length() > 1.35:
			var direction := offset.normalized()
			velocity.x = direction.x * 2.0
			velocity.z = direction.z * 2.0
		elif cooldown <= 0:
			player.take_damage(10)
			cooldown = 1.1
	if not is_on_floor():
		velocity.y -= 20 * delta
	move_and_slide()
	if global_position.y < -10:
		global_position = home

func update_label() -> void:
	marker.text = ("СТРАЖ" if active else "МАНЕКЕН") + "  %d / 100" % health

func take_damage(amount: float) -> void:
	if health <= 0:
		return
	health = maxf(0, health - amount)
	update_label()
	material.emission_enabled = true
	material.emission = Color(1, 0.35, 0.05)
	var tween := create_tween()
	tween.tween_property(material, "emission", Color.BLACK, 0.18)
	if health <= 0:
		get_parent().kills += 1
		visible = false
		collision_layer = 0
		respawn_time = 7
