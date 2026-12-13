extends CharacterBody3D

const EXPLOSION_TEXTURE = preload("res://Asssets/explosion_hit.png")
const HEART_PICKUP = preload("res://heart_pickup.tscn")
const SFX_SHOOT = preload("res://Asssets/sfx/shoot.wav")
const SFX_RELOAD = preload("res://Asssets/sfx/reload_spin.wav")
const SFX_HIT = preload("res://Asssets/sfx/hitmarker.wav")
const SFX_HEAL = preload("res://Asssets/sfx/heal.wav")
const SFX_BULLET_TIME = preload("res://Asssets/sfx/bullet_time.wav")

const SPEED = 50.0
const JUMP_VELOCITY = 20.0
const MOUSE_SENS = 0.01

@onready var neck: Node3D = $neck
@onready var gun: Node3D = $neck/Gun
@onready var cam: Camera3D = get_node_or_null("neck/Eyes")
@onready var body_mesh: MeshInstance3D = get_node_or_null("MeshInstance3D")
@onready var muzzle: Node3D = get_node_or_null("neck/Gun/Muzzle")
@onready var spin_point: Node3D = get_node_or_null("neck/Gun/SpinPoint")
@onready var bullet_row: HBoxContainer = $CanvasLayer/AmmoBox/Bullets
@onready var stamina_bar: Range = get_node_or_null("CanvasLayer/Stamina")
@onready var health_bar: Range = get_node_or_null("CanvasLayer/HealthBar")
@onready var hitmarker: Control = get_node_or_null("CanvasLayer/Hitmarker")

@export var max_health := 100
@export var sfx_volume_db := -18.0
@export var shoot_volume_db := -4.0
@export var reload_volume_db := -6.0
@export var hit_volume_db := -8.0
@export var heal_volume_db := -6.0
@export var bullet_time_volume_db := -4.0

var sfx_players := {}
@export var invincible_time := 0.6
@export var knockback_force := 8.0
@export var kill_height := 0.0

@export var bullet_texture: Texture2D
@export var laser_width := 0.08
@export var laser_time := 0.12

@export var flash_texture: Texture2D
@export var flash_size := 0.01
@export var flash_time := 0.05

@export var recoil_kick_up := 0.05
@export var recoil_kick_back := 0.08
@export var recoil_tilt := 0.35
@export var recoil_return := 12.0

@export var max_ammo := 6
@export var reload_time := 1.0
@export var bullet: Texture2D
@export var bullet_empty: Texture2D
@export var bullet_icon_size := Vector2(24, 48)

@export var bullet_explosive: Texture2D
@export var bullet_shock: Texture2D
@export var bullet_cursed: Texture2D
@export var bullet_ricochet: Texture2D

@export var normal_weight := 50.0
@export var explosive_weight := 13.0
@export var shock_weight := 13.0
@export var cursed_weight := 10.0
@export var ricochet_weight := 10.0

@export var normal_damage := 10
@export var explosive_damage := 25
@export var explosion_radius := 4.0
@export var explosion_force := 12.0
@export var shock_damage := 12
@export var shock_chain_count := 3
@export var shock_chain_range := 8.0
@export var cursed_damage := 45
@export var cursed_misfire_chance := 0.5
@export var ricochet_damage := 12
@export var ricochet_bounces := 3

@export var spin_turns := 2
@export var spin_axis := Vector3(0, 0, 1)

@export var launch_force := 9.0
@export var launch_range := 4.0

@export var dash_speed := 24.0
@export var dash_time := 0.14
@export var max_stamina := 3.0
@export var stamina_regen := 1.2
@export var dash_jump_speed := 16.0
@export var dash_jump_up := 6.0
@export var dash_fov_kick := 14.0

@export var max_dashes := 3
@export var dash_recharge_time := 1.0

@export var max_speed := 30.0
@export var ground_speed := 11.0
@export var ground_acceleration := 70.0
@export var ground_friction := 7.0
@export var air_acceleration := 10.0
@export var air_friction := 0.15
@export var air_max_speed := 12.0

@export var wall_run_speed := 15.0
@export var wall_acceleration := 30.0
@export var wall_run_gravity := 2.0
@export var wall_run_max_time := 1.6
@export var wall_min_speed := 4.0
@export var wall_stick_force := 4.0
@export var wall_check_distance := 1.0
@export var wall_check_height := 0.0
@export var wall_jump_force := 10.0
@export var wall_jump_up := 8.0
@export var wall_jump_lock := 0.3
@export var wall_tilt := 10.0
@export var wall_tilt_speed := 8.0

@export var jump_buffer_time := 0.15

@export var gravity_multiplier := 2.5
@export var fall_gravity_multiplier := 3.5
@export var max_fall_speed := 65.0

var recoil := 0.0
var spin_angle := 0.0
var gun_rest_pos: Vector3
var gun_rest_rot: Vector3
var gun_rest_scale: Vector3
var spin_pivot: Vector3

var ammo := 6
var reloading := false
var ammo_icons: Array[TextureRect] = []

enum BulletType { NORMAL, EXPLOSIVE, SHOCK, CURSED, RICOCHET }
var chambers: Array[int] = []

var dash_charges := 3
var dash_recharge_timer := 0.0
var dashing := false
var dash_id := 0
var dash_dir := Vector3.ZERO

var stamina := 3.0
var base_fov := 75.0

var wall_running := false
var wall_run_timer := 0.0
var wall_normal := Vector3.ZERO
var wall_jump_lock_timer := 0.0
var last_wall_normal := Vector3.ZERO
var wall_side := 0.0

var jump_buffer_timer := 0.0

var health := 100
var invincible_timer := 0.0
var dead := false
var damage_flash: ColorRect
var hitmarker_tween: Tween


@export var heart_drop_chance := 0.05
@export var bullet_time_scale := 0.3
@export var bullet_time_base := 3.0
@export var bullet_time_per_extra := 1.0
@export var bullet_time_fade := 0.35

var bullet_time_left := 0.0
var in_bullet_time := false
var bw_rect: ColorRect
var bw_material: ShaderMaterial
var bullet_time_tween: Tween
var slow_multiplier := 1.0
var slow_timer := 0.0


func shoot() -> void:
	if reloading:
		return

	if ammo <= 0:
		reload()
		return

	var type: int = chambers[ammo - 1]
	ammo -= 1
	update_ammo()

	var ray := $neck/RayCast3D as RayCast3D
	var start: Vector3 = muzzle.global_position if muzzle else gun.global_position
	var end: Vector3 = ray.to_global(ray.target_position)
	var hit_node: Node = null

	if ray.is_colliding():
		end = ray.get_collision_point()
		hit_node = ray.get_collider()
		var normal: Vector3 = ray.get_collision_normal()
		var dist := global_position.distance_to(end)

		if normal.y > 0.6 and dist < launch_range:
			var power := 1.0 - (dist / launch_range) * 0.5
			velocity.y = maxf(velocity.y, 0.0) + launch_force * power

	recoil = 1.0
	muzzle_flash(start)
	play_sfx("shoot", randf_range(0.95, 1.05))

	match type:
		BulletType.NORMAL:
			spawn_laser(start, end, Color.WHITE, 1.0)
			damage_target(hit_node, normal_damage)
		BulletType.EXPLOSIVE:
			spawn_laser(start, end, Color("FF8A2B"), 1.2)
			if hit_node:
				explode(end)
		BulletType.SHOCK:
			spawn_laser(start, end, Color("36B8C9"), 1.0)
			damage_target(hit_node, shock_damage)
			if hit_node and hit_node.is_in_group("enemy"):
				shock_chain(hit_node as Node3D)
		BulletType.CURSED:
			if randf() < cursed_misfire_chance:
				recoil = 2.0
				spin_angle = 0.0
				var jam := create_tween()
				jam.tween_property(self, "spin_angle", -TAU, 0.35)
				jam.tween_callback(func() -> void: spin_angle = 0.0)
			else:
				spawn_laser(start, end, Color("7B4BD6"), 1.6)
				damage_target(hit_node, cursed_damage)
		BulletType.RICOCHET:
			ricochet(start, ray)

	if ammo <= 0:
		reload()


func spawn_laser(start: Vector3, end: Vector3, color: Color, width_scale: float) -> void:
	var length := start.distance_to(end)

	if length < 0.1:
		return

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.albedo_texture = bullet_texture
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission_texture = bullet_texture
	mat.emission = color
	mat.emission_energy_multiplier = 3.0

	var quad := QuadMesh.new()
	quad.size = Vector2(length, laser_width * width_scale)

	var laser := Node3D.new()
	get_tree().current_scene.add_child(laser)
	laser.global_position = start
	var up := Vector3.UP
	if absf((end - start).normalized().dot(up)) > 0.99:
		up = Vector3.RIGHT
	laser.look_at(end, up)

	var a := MeshInstance3D.new()
	a.mesh = quad
	a.material_override = mat
	a.basis = Basis(Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, -1, 0))
	a.position = Vector3(0, 0, -length / 2.0)
	laser.add_child(a)

	var b := MeshInstance3D.new()
	b.mesh = quad
	b.material_override = mat
	b.basis = Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0))
	b.position = Vector3(0, 0, -length / 2.0)
	laser.add_child(b)

	var tween := laser.create_tween().set_ignore_time_scale(true).set_parallel(true)
	tween.tween_property(laser, "scale", Vector3(0.1, 0.1, 1.0), laser_time)
	tween.tween_property(mat, "albedo_color:a", 0.0, laser_time)
	tween.chain().tween_callback(laser.queue_free)


func damage_target(target: Node, amount: int) -> void:
	if target and target.has_method("take_damage"):
		target.take_damage(amount)
		var killed: bool = "health" in target and int(target.get("health")) <= 0
		show_hitmarker(killed)
		if killed and target is Node3D and randf() < heart_drop_chance:
			drop_heart((target as Node3D).global_position)


func drop_heart(pos: Vector3) -> void:
	var heart := HEART_PICKUP.instantiate() as Node3D
	get_tree().current_scene.add_child.call_deferred(heart)
	heart.set_deferred("global_position", pos)


func show_hitmarker(killed: bool) -> void:
	play_sfx("hit", 0.8 if killed else 1.0)
	if hitmarker == null:
		return
	if hitmarker_tween:
		hitmarker_tween.kill()
	hitmarker.modulate = Color(1, 0.3, 0.3, 1) if killed else Color(1, 1, 1, 1)
	hitmarker.scale = Vector2.ONE * (1.7 if killed else 1.35)
	hitmarker_tween = create_tween().set_ignore_time_scale(true).set_parallel(true)
	hitmarker_tween.tween_property(hitmarker, "scale", Vector2.ONE, 0.1)
	hitmarker_tween.tween_property(hitmarker, "modulate:a", 0.0, 0.22).set_delay(0.08 if not killed else 0.18)


func explode(pos: Vector3) -> void:
	for enemy in get_tree().get_nodes_in_group("enemy"):
		var body := enemy as Node3D
		if body == null:
			continue
		var dist := body.global_position.distance_to(pos)
		if dist > explosion_radius:
			continue
		var falloff := 1.0 - dist / explosion_radius * 0.5
		damage_target(body, int(explosive_damage * falloff))
		if body is CharacterBody3D:
			var push := (body.global_position - pos).normalized()
			(body as CharacterBody3D).velocity += push * explosion_force + Vector3.UP * explosion_force * 0.5

	var self_dist := global_position.distance_to(pos)
	if self_dist < explosion_radius:
		var away := (global_position - pos).normalized()
		velocity += away * explosion_force * (1.0 - self_dist / explosion_radius)

	var blast := Sprite3D.new()
	blast.texture = EXPLOSION_TEXTURE
	blast.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	blast.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	blast.shaded = false
	blast.pixel_size = explosion_radius * 2.0 / 44.0
	blast.modulate = Color(2, 2, 2, 1)
	get_tree().current_scene.add_child(blast)
	blast.global_position = pos
	blast.scale = Vector3.ONE * 0.4
	var tween := blast.create_tween().set_parallel(true)
	tween.tween_property(blast, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tween.chain().tween_property(blast, "modulate:a", 0.0, 0.15)
	tween.chain().tween_callback(blast.queue_free)


func shock_chain(first: Node3D) -> void:
	var hit: Array[Node3D] = [first]
	var current := first
	for i in shock_chain_count:
		var best: Node3D = null
		var best_dist := shock_chain_range
		for enemy in get_tree().get_nodes_in_group("enemy"):
			var body := enemy as Node3D
			if body == null or hit.has(body):
				continue
			var dist := body.global_position.distance_to(current.global_position)
			if dist < best_dist:
				best_dist = dist
				best = body
		if best == null:
			return
		spawn_laser(current.global_position, best.global_position, Color("A6F5F0"), 0.6)
		damage_target(best, shock_damage)
		hit.append(best)
		current = best


func ricochet(start: Vector3, ray: RayCast3D) -> void:
	var space := get_world_3d().direct_space_state
	var origin := ray.global_position
	var dir := (ray.to_global(ray.target_position) - origin).normalized()
	var draw_from := start
	for i in ricochet_bounces + 1:
		var query := PhysicsRayQueryParameters3D.create(origin, origin + dir * 100.0)
		query.exclude = [get_rid()]
		var result := space.intersect_ray(query)
		if result.is_empty():
			spawn_laser(draw_from, origin + dir * 100.0, Color("D6E2F2"), 0.9)
			return
		var point: Vector3 = result["position"]
		var normal: Vector3 = result["normal"]
		var collider: Node = result["collider"]
		spawn_laser(draw_from, point, Color("D6E2F2"), 0.9)
		damage_target(collider, ricochet_damage)
		dir = dir.bounce(normal).normalized()
		origin = point + normal * 0.05
		draw_from = point


func roll_bullet() -> int:
	var weights := [normal_weight, explosive_weight, shock_weight, cursed_weight, ricochet_weight]
	var total := 0.0
	for w in weights:
		total += float(w)
	var r := randf() * total
	for i in weights.size():
		r -= float(weights[i])
		if r <= 0.0:
			return i
	return BulletType.NORMAL


func texture_for(type: int) -> Texture2D:
	var tex: Texture2D = null
	match type:
		BulletType.EXPLOSIVE:
			tex = bullet_explosive
		BulletType.SHOCK:
			tex = bullet_shock
		BulletType.CURSED:
			tex = bullet_cursed
		BulletType.RICOCHET:
			tex = bullet_ricochet
	if tex == null:
		tex = bullet
	return tex


func dash() -> void:
	if dashing or dash_charges <= 0:
		return

	dash_charges -= 1

	var look_direction: Vector3

	if cam:
		look_direction = -cam.global_transform.basis.z
	else:
		look_direction = -global_transform.basis.z

	dash_dir = Vector3(look_direction.x, 0.0, look_direction.z).normalized()

	if dash_dir == Vector3.ZERO:
		dash_dir = -global_transform.basis.z
		dash_dir.y = 0.0
		dash_dir = dash_dir.normalized()

	dashing = true
	dash_id += 1
	var my_id := dash_id

	if cam:
		var fov_tween := create_tween()
		fov_tween.tween_property(cam, "fov", base_fov + dash_fov_kick, dash_time * 0.5)
		fov_tween.tween_property(cam, "fov", base_fov, 0.3)

	await get_tree().create_timer(dash_time).timeout

	if my_id == dash_id and dashing:
		dashing = false
		velocity = dash_dir * dash_speed


func dash_jump() -> void:
	dashing = false
	dash_id += 1

	var flat_velocity := Vector3(velocity.x, 0, velocity.z)

	if flat_velocity.length() < dash_jump_speed:
		flat_velocity = dash_dir * dash_jump_speed

	velocity.x = flat_velocity.x
	velocity.z = flat_velocity.z
	velocity.y = dash_jump_up


func reload() -> void:
	if reloading or ammo == max_ammo:
		return

	reloading = true
	play_sfx("reload", reload_spin_pitch())

	spin_angle = 0.0
	var spin := create_tween().set_ignore_time_scale(true)
	spin.tween_property(self, "spin_angle", TAU * spin_turns, reload_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	var step := reload_time / float(max_ammo - ammo)

	while ammo < max_ammo:
		await get_tree().create_timer(step, true, false, true).timeout
		chambers[ammo] = roll_bullet()
		ammo += 1
		update_ammo()

	if spin.is_running():
		await spin.finished

	spin_angle = 0.0
	reloading = false
	check_bullet_time()


func longest_run() -> int:
	var best := 1
	var run := 1
	for i in range(1, chambers.size()):
		if chambers[i] == chambers[i - 1]:
			run += 1
			best = maxi(best, run)
		else:
			run = 1
	return best


func check_bullet_time() -> void:
	var run := longest_run()
	if run >= 3:
		start_bullet_time(bullet_time_base + (run - 3) * bullet_time_per_extra)


func start_bullet_time(duration: float) -> void:
	bullet_time_left = maxf(bullet_time_left, duration)
	if in_bullet_time:
		return
	play_sfx("bullet_time")
	in_bullet_time = true
	fade_bullet_time(bullet_time_scale, 1.0)


func end_bullet_time() -> void:
	in_bullet_time = false
	bullet_time_left = 0.0
	fade_bullet_time(1.0, 0.0)


func fade_bullet_time(target_scale: float, target_gray: float) -> void:
	if bullet_time_tween:
		bullet_time_tween.kill()
	if bw_rect and target_gray > 0.0:
		bw_rect.visible = true
	bullet_time_tween = create_tween().set_ignore_time_scale(true).set_parallel(true)
	bullet_time_tween.tween_property(Engine, "time_scale", target_scale, bullet_time_fade)
	if bw_material:
		bullet_time_tween.tween_property(bw_material, "shader_parameter/amount", target_gray, bullet_time_fade)
	if bw_rect and target_gray <= 0.0:
		bullet_time_tween.chain().tween_callback(func() -> void: bw_rect.visible = false)


func build_ammo_icons() -> void:
	for child in bullet_row.get_children():
		child.queue_free()

	ammo_icons.clear()

	for i in max_ammo:
		var icon := TextureRect.new()
		icon.texture = bullet
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = bullet_icon_size
		bullet_row.add_child(icon)
		ammo_icons.append(icon)


func update_ammo() -> void:
	for i in ammo_icons.size():
		var icon := ammo_icons[i]

		if i < ammo:
			icon.texture = texture_for(chambers[i])
			icon.visible = true
		elif bullet_empty:
			icon.texture = bullet_empty
			icon.visible = true
		else:
			icon.visible = false


func muzzle_flash(pos: Vector3) -> void:
	if flash_texture == null:
		return

	var flash := Sprite3D.new()
	flash.texture = flash_texture
	flash.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	flash.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	flash.shaded = false
	flash.no_depth_test = true
	flash.pixel_size = flash_size
	flash.flip_h = randf() > 0.5
	flash.flip_v = randf() > 0.5
	flash.modulate = Color(2, 2, 2, 1)

	gun.add_child(flash)
	flash.global_position = pos
	flash.scale = Vector3.ONE * randf_range(0.8, 1.2)

	await get_tree().create_timer(flash_time, true, false, true).timeout
	flash.queue_free()


func cast_wall(origin: Vector3, dir: Vector3) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(origin, origin + dir * wall_check_distance)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return Vector3.ZERO
	var normal: Vector3 = hit["normal"]
	if absf(normal.y) > 0.2:
		return Vector3.ZERO
	return normal


func detect_wall_normal() -> Vector3:
	var origin := global_position + Vector3.UP * wall_check_height

	if wall_running and wall_normal != Vector3.ZERO:
		return cast_wall(origin, -wall_normal)

	var right := global_transform.basis.x.normalized()

	var left_normal := cast_wall(origin, -right)
	if left_normal != Vector3.ZERO:
		wall_side = -1.0
		return left_normal

	var right_normal := cast_wall(origin, right)
	if right_normal != Vector3.ZERO:
		wall_side = 1.0
		return right_normal

	return Vector3.ZERO


func can_start_wall_run(normal: Vector3, input_dir: Vector2) -> bool:
	if normal == Vector3.ZERO:
		return false
	if input_dir.y > -0.3:
		return false
	var flat_velocity := Vector3(velocity.x, 0, velocity.z)
	if flat_velocity.length() < wall_min_speed:
		return false
	if flat_velocity.normalized().dot(normal) > 0.3:
		return false
	if last_wall_normal != Vector3.ZERO and normal.dot(last_wall_normal) > 0.9:
		return false
	return true


func wall_run(delta: float, input_dir: Vector2) -> bool:
	var detected_normal := detect_wall_normal()

	if detected_normal == Vector3.ZERO or input_dir.y > -0.1 or wall_run_timer > wall_run_max_time:
		stop_wall_run()
		return false

	wall_normal = detected_normal
	wall_run_timer += delta

	var forward := -global_transform.basis.z
	var tangent := wall_normal.cross(Vector3.UP).normalized()
	if tangent.dot(forward) < 0.0:
		tangent = -tangent

	var flat_velocity := Vector3(velocity.x, 0, velocity.z)
	var target_speed := maxf(flat_velocity.length(), wall_run_speed)
	var new_velocity := flat_velocity.move_toward(tangent * target_speed, wall_acceleration * delta)

	velocity.x = new_velocity.x - wall_normal.x * wall_stick_force
	velocity.z = new_velocity.z - wall_normal.z * wall_stick_force

	var fall := wall_run_timer / wall_run_max_time
	velocity.y = move_toward(velocity.y, -wall_run_gravity * fall * 3.0, 20.0 * delta)

	if jump_buffer_timer > 0.0:
		jump_buffer_timer = 0.0
		wall_jump()
		return false

	return true


func stop_wall_run() -> void:
	if wall_running:
		last_wall_normal = wall_normal
	wall_running = false
	wall_run_timer = 0.0


func wall_jump() -> void:
	var jump_direction := wall_normal.normalized()
	var forward := -global_transform.basis.z
	forward.y = 0.0
	forward = forward.normalized()

	stop_wall_run()
	wall_jump_lock_timer = wall_jump_lock

	var flat_velocity := Vector3(velocity.x, 0, velocity.z)
	flat_velocity -= jump_direction * flat_velocity.dot(jump_direction)
	flat_velocity += jump_direction * wall_jump_force + forward * 2.0

	velocity.x = flat_velocity.x
	velocity.z = flat_velocity.z
	velocity.y = wall_jump_up

	if dash_charges < max_dashes:
		dash_charges += 1


func accelerate_horizontal(direction: Vector3, acceleration: float, max_accel_speed: float, delta: float) -> void:
	if direction == Vector3.ZERO:
		return

	var flat_velocity := Vector3(velocity.x, 0, velocity.z)
	var current_speed := flat_velocity.dot(direction)
	var add_speed := max_accel_speed - current_speed

	if add_speed <= 0.0:
		return

	var acceleration_speed := acceleration * delta
	acceleration_speed = minf(acceleration_speed, add_speed)

	velocity.x += direction.x * acceleration_speed
	velocity.z += direction.z * acceleration_speed


func apply_ground_friction(delta: float, holding_input: bool) -> void:
	var flat_velocity := Vector3(velocity.x, 0, velocity.z)
	var speed := flat_velocity.length()

	if speed < 0.1:
		velocity.x = 0.0
		velocity.z = 0.0
		return

	var friction := ground_friction
	if holding_input and speed <= ground_speed:
		friction *= 0.3

	var new_speed := maxf(speed - maxf(speed, 4.0) * friction * delta, 0.0)
	flat_velocity = flat_velocity.normalized() * new_speed

	velocity.x = flat_velocity.x
	velocity.z = flat_velocity.z


func clamp_horizontal_speed(limit: float) -> void:
	var flat_velocity := Vector3(velocity.x, 0, velocity.z)

	if flat_velocity.length() > limit:
		flat_velocity = flat_velocity.normalized() * limit
		velocity.x = flat_velocity.x
		velocity.z = flat_velocity.z


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	if event is InputEventMouseButton and event.pressed and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()
		return

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mouse_motion: Vector2 = event.relative
		rotate_y(-(mouse_motion.x * MOUSE_SENS))
		neck.rotate_x(-(mouse_motion.y * MOUSE_SENS))
		neck.rotation.x = deg_to_rad(clamp(rad_to_deg(neck.rotation.x), -90, 50))


func take_damage(amount: int, from_pos: Vector3 = Vector3.INF) -> void:
	if dead or invincible_timer > 0.0:
		return
	health = maxi(health - amount, 0)
	invincible_timer = invincible_time
	update_health_bar()

	if damage_flash:
		damage_flash.color.a = 0.35
		var flash_tween := create_tween()
		flash_tween.tween_property(damage_flash, "color:a", 0.0, 0.3)

	if from_pos != Vector3.INF:
		var push := global_position - from_pos
		push.y = 0.0
		velocity += push.normalized() * knockback_force + Vector3.UP * knockback_force * 0.4

	if cam:
		var shake := create_tween()
		shake.tween_property(cam, "h_offset", randf_range(-0.08, 0.08), 0.04)
		shake.tween_property(cam, "v_offset", randf_range(-0.08, 0.08), 0.04)
		shake.tween_property(cam, "h_offset", 0.0, 0.06)
		shake.parallel().tween_property(cam, "v_offset", 0.0, 0.06)

	if health <= 0:
		die()


func heal(amount: int) -> void:
	if dead:
		return
	health = mini(health + amount, max_health)
	update_health_bar()
	play_sfx("heal")


func apply_slow(amount: float, duration: float) -> void:
	slow_multiplier = minf(slow_multiplier, 1.0 - amount)
	slow_timer = maxf(slow_timer, duration)


func update_health_bar() -> void:
	if health_bar == null:
		return
	var bar_tween := create_tween()
	bar_tween.tween_property(health_bar, "value", float(health), 0.15)


func die() -> void:
	dead = true
	Engine.time_scale = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if damage_flash:
		damage_flash.color = Color(0.4, 0.0, 0.0, 0.6)
	await get_tree().create_timer(1.0).timeout
	get_tree().reload_current_scene()


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func setup_sfx() -> void:
	var list := {
		"shoot": [SFX_SHOOT, shoot_volume_db, 3],
		"reload": [SFX_RELOAD, reload_volume_db, 1],
		"hit": [SFX_HIT, hit_volume_db, 1],
		"heal": [SFX_HEAL, heal_volume_db, 1],
		"bullet_time": [SFX_BULLET_TIME, bullet_time_volume_db, 1],
	}
	for key in list:
		var p := AudioStreamPlayer.new()
		p.stream = list[key][0]
		p.volume_db = sfx_volume_db + list[key][1]
		p.max_polyphony = list[key][2]
		add_child(p)
		sfx_players[key] = p


func play_sfx(key: String, pitch := 1.0) -> void:
	var p: AudioStreamPlayer = sfx_players.get(key)
	if p == null:
		return
	p.pitch_scale = pitch
	p.play()


func reload_spin_pitch() -> float:
	return clampf(0.85 / reload_time, 0.8, 1.4)


func _ready() -> void:
	Engine.time_scale = 1.0
	setup_sfx()
	health = max_health
	if health_bar:
		health_bar.max_value = max_health
		health_bar.value = max_health
	var layer := get_node_or_null("CanvasLayer")
	if layer:
		damage_flash = ColorRect.new()
		damage_flash.color = Color(0.85, 0.1, 0.1, 0.0)
		damage_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		damage_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
		layer.add_child(damage_flash)
		layer.move_child(damage_flash, 0)

		var shader := Shader.new()
		shader.code = "shader_type canvas_item;\nuniform sampler2D screen_tex : hint_screen_texture, filter_linear;\nuniform float amount = 0.0;\nvoid fragment() {\n\tvec3 c = texture(screen_tex, SCREEN_UV).rgb;\n\tfloat g = dot(c, vec3(0.299, 0.587, 0.114));\n\tCOLOR = vec4(mix(c, vec3(g), amount), 1.0);\n}\n"
		bw_material = ShaderMaterial.new()
		bw_material.shader = shader
		bw_material.set_shader_parameter("amount", 0.0)
		bw_rect = ColorRect.new()
		bw_rect.material = bw_material
		bw_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bw_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		bw_rect.visible = false
		layer.add_child(bw_rect)
		layer.move_child(bw_rect, 0)

	
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	gun_rest_pos = gun.position
	gun_rest_rot = gun.rotation
	gun_rest_scale = gun.scale

	if spin_point:
		spin_pivot = gun.transform * spin_point.position
	else:
		spin_pivot = gun_rest_pos

	if cam:
		base_fov = cam.fov
		cam.set_cull_mask_value(2, false)

	if body_mesh:
		body_mesh.layers = 0
		body_mesh.set_layer_mask_value(2, true)

	stamina = max_stamina
	dash_charges = max_dashes
	dash_recharge_timer = 0.0

	if stamina_bar:
		stamina_bar.max_value = max_stamina
		stamina_bar.step = 0.01

	ammo = max_ammo
	chambers.clear()
	for i in max_ammo:
		chambers.append(roll_bullet())
	build_ammo_icons()
	update_ammo()


func _process(delta: float) -> void:
	var real_delta := delta / maxf(Engine.time_scale, 0.01)
	if in_bullet_time:
		bullet_time_left -= real_delta
		if bullet_time_left <= 0.0:
			end_bullet_time()
	invincible_timer = maxf(invincible_timer - delta, 0.0)
	slow_timer = maxf(slow_timer - delta, 0.0)
	if slow_timer <= 0.0:
		slow_multiplier = 1.0
	if not dead and global_position.y < kill_height:
		health = 0
		update_health_bar()
		die()
	stamina = minf(stamina + stamina_regen * delta, max_stamina)

	if is_on_floor() and dash_charges < max_dashes:
		dash_recharge_timer += delta

		if dash_recharge_timer >= maxf(dash_recharge_time, 0.01):
			dash_charges += 1
			dash_recharge_timer = 0.0
	elif dash_charges >= max_dashes:
		dash_recharge_timer = 0.0

	if stamina_bar:
		stamina_bar.value = stamina

	recoil = lerp(recoil, 0.0, recoil_return * real_delta)

	var pos := gun_rest_pos + Vector3(
		0,
		recoil * recoil_kick_up,
		recoil * recoil_kick_back
	)

	var rot_basis := Basis.from_euler(
		gun_rest_rot + Vector3(recoil * recoil_tilt, 0, 0)
	).scaled(gun_rest_scale)

	if spin_angle != 0.0:
		var axis := (Basis.from_euler(gun_rest_rot) * spin_axis).normalized()
		var spin_basis := Basis(axis, spin_angle)

		pos = spin_pivot + spin_basis * (pos - spin_pivot)
		rot_basis = spin_basis * rot_basis

	gun.transform = Transform3D(rot_basis, pos)

	if cam:
		var target_tilt := 0.0
		if wall_running and wall_normal != Vector3.ZERO:
			var move_dir := Vector3(velocity.x, 0, velocity.z).normalized()
			if move_dir == Vector3.ZERO:
				move_dir = -global_transform.basis.z
			var side := signf(move_dir.cross(Vector3.UP).dot(wall_normal))
			target_tilt = -deg_to_rad(wall_tilt) * side
		cam.rotation.z = lerp_angle(cam.rotation.z, target_tilt, wall_tilt_speed * delta)


func _physics_process(delta: float) -> void:
	if dead:
		return
	if Input.is_action_just_pressed("shoot") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		shoot()

	if Input.is_action_just_pressed("reload"):
		reload()

	if Input.is_action_just_pressed("dash"):
		dash()

	if Input.is_action_just_pressed("Boung"):
		jump_buffer_timer = jump_buffer_time
	else:
		jump_buffer_timer = maxf(jump_buffer_timer - delta, 0.0)

	wall_jump_lock_timer = maxf(wall_jump_lock_timer - delta, 0.0)

	if dashing:
		if Input.is_action_just_pressed("Boung"):
			dash_jump()
		else:
			velocity = dash_dir * dash_speed
			move_and_slide()
			return

	var input_dir := Input.get_vector("Left", "Right", "Up", "Down")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()

	if is_on_floor():
		stop_wall_run()
		last_wall_normal = Vector3.ZERO

	if not is_on_floor() and not wall_running and wall_jump_lock_timer <= 0.0:
		var detected_normal := detect_wall_normal()
		if can_start_wall_run(detected_normal, input_dir):
			wall_running = true
			wall_run_timer = 0.0
			wall_normal = detected_normal
			velocity.y = maxf(velocity.y, 0.0)
			if dash_charges < max_dashes:
				dash_charges = max_dashes

	if wall_running:
		if wall_run(delta, input_dir):
			move_and_slide()
			return

	if not is_on_floor():
		velocity.y -= 9.8 * 2.5 * delta
		velocity.y = maxf(velocity.y, -65.0)

	if is_on_floor():
		if jump_buffer_timer > 0.0:
			velocity.y = JUMP_VELOCITY
			jump_buffer_timer = 0.0

		apply_ground_friction(delta, direction != Vector3.ZERO)

		if direction != Vector3.ZERO:
			accelerate_horizontal(direction, ground_acceleration, ground_speed * slow_multiplier, delta)
	else:
		if direction != Vector3.ZERO:
			accelerate_horizontal(direction, air_acceleration, air_max_speed * slow_multiplier, delta)

		var flat_velocity := Vector3(velocity.x, 0, velocity.z)
		flat_velocity = flat_velocity.move_toward(
			Vector3.ZERO,
			air_friction * delta
		)

		velocity.x = flat_velocity.x
		velocity.z = flat_velocity.z

	clamp_horizontal_speed(max_speed)

	move_and_slide()
