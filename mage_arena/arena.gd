extends Node3D

const EnemyScript = preload("res://mage_arena/enemy.gd")
const HudScript = preload("res://mage_arena/hud.gd")
var kills := 0
var hud: Control
var projectiles: Array[Dictionary] = []
var last_blast_hits := 0

func _ready() -> void:
	add_collisions($TrainingLocation)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color(0.09, 0.12, 0.18)
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color(0.68, 0.76, 1)
	environment.environment.ambient_light_energy = 0.65
	add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -35, 0)
	sun.light_color = Color(1, 0.84, 0.66)
	sun.light_energy = 1.4
	sun.shadow_enabled = true
	add_child(sun)
	# The supplied training ground has a flat floor at y=0.
	for point in [Vector3(-1.1, 0.15, 0), Vector3(1.1, 0.15, 0), Vector3(0, 0.15, -1.5), Vector3(5, 0.15, -5), Vector3(-5, 0.15, -6), Vector3(6, 0.15, 5)]:
		var enemy := CharacterBody3D.new()
		enemy.set_script(EnemyScript)
		enemy.position = point
		enemy.active = get_tree().get_nodes_in_group("enemies").size() >= 3
		add_child(enemy)
	var canvas := CanvasLayer.new()
	add_child(canvas)
	hud = Control.new()
	hud.set_script(HudScript)
	hud.arena = self
	canvas.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE

func add_collisions(node: Node) -> void:
	if node is MeshInstance3D and node.mesh:
		node.create_trimesh_collision()
	for child in node.get_children():
		if not child is StaticBody3D:
			add_collisions(child)

func glow_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	return material

func orb(point: Vector3, radius: float, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2
	node.mesh = mesh
	node.material_override = glow_material(color)
	add_child(node)
	node.global_position = point
	return node

func beam(start: Vector3, end: Vector3, color: Color) -> void:
	var node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.025
	mesh.bottom_radius = 0.045
	mesh.height = maxf(0.01, start.distance_to(end))
	node.mesh = mesh
	node.material_override = glow_material(color)
	add_child(node)
	node.global_position = (start + end) / 2
	var direction := (end - start).normalized()
	if absf(direction.dot(Vector3.UP)) < 0.99:
		node.look_at(end, Vector3.UP)
		node.rotate_object_local(Vector3.RIGHT, PI / 2)
	var tween := create_tween()
	tween.tween_property(node, "scale", Vector3(0.01, 1, 0.01), 0.13)
	tween.tween_callback(node.queue_free)
	var spark := orb(end, 0.14, color)
	var flash := create_tween()
	flash.tween_property(spark, "scale", Vector3.ZERO, 0.18)
	flash.tween_callback(spark.queue_free)

func launch_fireball(start: Vector3, end: Vector3) -> void:
	var node := orb(start, 0.22, Color(1, 0.27, 0.025))
	var light := OmniLight3D.new()
	light.light_color = Color(1, 0.25, 0.04)
	light.light_energy = 3
	light.omni_range = 5
	node.add_child(light)
	projectiles.append({"node": node, "end": end, "direction": (end - start).normalized(), "life": 2.5})

func _physics_process(delta: float) -> void:
	for i in range(projectiles.size() - 1, -1, -1):
		var projectile := projectiles[i]
		var node: MeshInstance3D = projectile.node
		var next: Vector3 = node.global_position + projectile.direction * 22 * delta
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(node.global_position, next, 5))
		projectile.life -= delta
		if not hit.is_empty() or next.distance_to(projectile.end) < 0.5 or projectile.life <= 0:
			var impact: Vector3 = hit.position if not hit.is_empty() else next
			explode(impact)
			node.queue_free()
			projectiles.remove_at(i)
		else:
			node.global_position = next

func explode(point: Vector3) -> void:
	last_blast_hits = 0
	for enemy in get_tree().get_nodes_in_group("enemies"):
		var center: Vector3 = enemy.global_position + Vector3.UP * 0.8
		if enemy.health > 0 and center.distance_to(point) <= 3.5:
			var query := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 0.04, center, 1)
			if get_world_3d().direct_space_state.intersect_ray(query).is_empty():
				enemy.take_damage(65)
				last_blast_hits += 1
	var sphere := orb(point, 1, Color(1, 0.38, 0.05))
	var material: StandardMaterial3D = sphere.material_override
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color.a = 0.55
	var tween := create_tween().set_parallel(true)
	tween.tween_property(sphere, "scale", Vector3.ONE * 3.5, 0.32)
	tween.tween_property(material, "albedo_color:a", 0.0, 0.4)
	tween.chain().tween_callback(sphere.queue_free)
