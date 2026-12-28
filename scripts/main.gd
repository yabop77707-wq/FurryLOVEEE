extends Node3D

const JOYSTICK_SCRIPT = preload("res://scripts/virtual_joystick.gd")
const CAR_COUNT := 14
const BOOT_COST := 50
const GLOVE_COST := 80

var player: CharacterBody3D
var camera: Camera3D
var stick
var coins := 0
var boots := false
var gloves := false
var cars: Array[Node3D] = []
var buildings: Array[Dictionary] = []
var status_label: Label
var coin_label: Label
var shop_panel: Panel
var gravity := 22.0
var move_input := Vector2.ZERO
var action_lock := false

func _ready() -> void:
	_load_upgrades()
	_build_world()
	_build_player()
	_build_camera()
	_build_ui()
	_update_hud()

func _physics_process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	var input_dir := move_input
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		input_dir.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		input_dir.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		input_dir.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		input_dir.y += 1.0
	input_dir = input_dir.limit_length(1.0)
	var forward := -camera.global_transform.basis.z
	forward.y = 0
	forward = forward.normalized()
	var right := camera.global_transform.basis.x
	right.y = 0
	right = right.normalized()
	var direction := (right * input_dir.x + forward * -input_dir.y).normalized()
	var speed := 7.0 if boots else 6.0
	player.velocity.x = direction.x * speed
	player.velocity.z = direction.z * speed
	if not player.is_on_floor():
		player.velocity.y -= gravity * delta
	elif player.velocity.y < 0:
		player.velocity.y = 0
	player.move_and_slide()
	if direction.length() > 0.08:
		player.look_at(player.global_position + direction, Vector3.UP)
	camera.global_position = camera.global_position.lerp(player.global_position + Vector3(0, 7.5, 10.5), 7.0 * delta)
	camera.look_at(player.global_position + Vector3(0, 1.0, 0), Vector3.UP)

func _build_world() -> void:
	var ground := MeshInstance3D.new()
	var ground_mesh := PlaneMesh.new()
	ground_mesh.size = Vector2(100, 100)
	ground.mesh = ground_mesh
	ground.material_override = _mat(Color(0.24, 0.34, 0.27))
	add_child(ground)
	var floor_body := StaticBody3D.new()
	var floor_collision := CollisionShape3D.new()
	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(100, 0.2, 100)
	floor_collision.shape = floor_shape
	floor_collision.position.y = -0.1
	floor_body.add_child(floor_collision)
	add_child(floor_body)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_energy = 1.25
	add_child(sun)
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = Sky.new()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.66, 0.72, 0.82)
	environment.ambient_light_energy = 0.7
	env.environment = environment
	add_child(env)
	for i in range(10):
		var x := float((i % 5) * 18 - 36)
		var z := float((i / 5) * 24 - 12)
		if abs(x) < 10:
			continue
		var height := randf_range(7.0, 15.0)
		var building := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(7, height, 7)
		building.mesh = box
		building.position = Vector3(x, height * 0.5, z)
		building.material_override = _mat([Color("#78899a"), Color("#a18b79"), Color("#718c83")][i % 3])
		add_child(building)
		var windows := MeshInstance3D.new()
		var win_mesh := BoxMesh.new()
		win_mesh.size = Vector3(7.08, height * 0.55, 0.08)
		windows.mesh = win_mesh
		windows.position = building.position + Vector3(0, 0, -3.55)
		windows.material_override = _mat(Color(0.35, 0.68, 0.78, 0.65))
		add_child(windows)
		buildings.append({"node": building, "windows": windows, "health": 3, "busy": false})
	for i in range(CAR_COUNT):
		_spawn_car(Vector3(randf_range(-18, 18), 0.2, randf_range(-20, 20)))

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "FurryPlayer"
	player.position = Vector3(0, 1.1, 0)
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.48
	capsule.height = 2.0
	collision.shape = capsule
	player.add_child(collision)
	add_child(player)
	var body := MeshInstance3D.new()
	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.52
	body_mesh.height = 1.45
	body.mesh = body_mesh
	body.position.y = 0.95
	body.material_override = _mat(Color("#c47b4d"))
	player.add_child(body)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.48
	head_mesh.height = 0.9
	head.mesh = head_mesh
	head.position = Vector3(0, 1.85, -0.02)
	head.material_override = _mat(Color("#d99a68"))
	player.add_child(head)
	for side in [-1.0, 1.0]:
		var ear := MeshInstance3D.new()
		var ear_mesh := CylinderMesh.new()
		ear_mesh.top_radius = 0.0
		ear_mesh.bottom_radius = 0.19
		ear_mesh.height = 0.55
		ear.mesh = ear_mesh
		ear.position = Vector3(side * 0.29, 2.35, 0)
		ear.rotation_degrees.z = side * -14
		ear.material_override = _mat(Color("#a95f42"))
		player.add_child(ear)
		var eye := MeshInstance3D.new()
		var eye_mesh := SphereMesh.new()
		eye_mesh.radius = 0.055
		eye_mesh.height = 0.11
		eye.mesh = eye_mesh
		eye.position = Vector3(side * 0.18, 1.93, -0.43)
		eye.material_override = _mat(Color("#171a20"))
		player.add_child(eye)
	var tail := MeshInstance3D.new()
	var tail_mesh := SphereMesh.new()
	tail_mesh.radius = 0.25
	tail_mesh.height = 0.85
	tail.mesh = tail_mesh
	tail.position = Vector3(0, 0.65, 0.68)
	tail.rotation_degrees.x = 35
	tail.material_override = _mat(Color("#e2c29b"))
	player.add_child(tail)

func _build_camera() -> void:
	camera = Camera3D.new()
	camera.position = Vector3(0, 7.5, 10.5)
	camera.fov = 70
	add_child(camera)
	camera.current = true
	camera.look_at(player.global_position, Vector3.UP)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var hud := Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(hud)
	coin_label = Label.new()
	coin_label.position = Vector2(24, 20)
	coin_label.add_theme_font_size_override("font_size", 28)
	hud.add_child(coin_label)
	status_label = Label.new()
	status_label.position = Vector2(0, 76)
	status_label.anchor_left = 0.5
	status_label.anchor_right = 0.5
	status_label.offset_left = -230
	status_label.offset_right = 230
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_font_size_override("font_size", 26)
	hud.add_child(status_label)
	stick = JOYSTICK_SCRIPT.new()
	stick.position = Vector2(24, -174)
	stick.anchor_top = 1.0
	stick.anchor_bottom = 1.0
	stick.moved.connect(func(v): move_input = v)
	hud.add_child(stick)
	_add_action_button(hud, "НАСТУПИТЬ", Vector2(-310, -112), func(): _stomp())
	_add_action_button(hud, "ПРЫЖОК", Vector2(-205, -225), func(): _jump())
	_add_action_button(hud, "УДАРИТЬ", Vector2(-110, -112), func(): _attack())
	var shop_button := Button.new()
	shop_button.text = "МАГАЗИН"
	shop_button.position = Vector2(-150, 22)
	shop_button.size = Vector2(126, 48)
	shop_button.anchor_left = 1.0
	shop_button.anchor_right = 1.0
	shop_button.add_theme_font_size_override("font_size", 19)
	shop_button.pressed.connect(_toggle_shop)
	hud.add_child(shop_button)
	shop_panel = Panel.new()
	shop_panel.position = Vector2(-320, 82)
	shop_panel.size = Vector2(296, 190)
	shop_panel.anchor_left = 1.0
	shop_panel.anchor_right = 1.0
	shop_panel.visible = false
	hud.add_child(shop_panel)
	var title := Label.new()
	title.text = "УЛУЧШЕНИЯ"
	title.position = Vector2(14, 8)
	title.add_theme_font_size_override("font_size", 23)
	shop_panel.add_child(title)
	var boot_btn := Button.new()
	boot_btn.text = "Резиновые сапоги — 50"
	boot_btn.position = Vector2(12, 48)
	boot_btn.size = Vector2(270, 52)
	boot_btn.pressed.connect(func(): _buy_upgrade("boots"))
	shop_panel.add_child(boot_btn)
	var glove_btn := Button.new()
	glove_btn.text = "Боксёрские перчатки — 80"
	glove_btn.position = Vector2(12, 108)
	glove_btn.size = Vector2(270, 52)
	glove_btn.pressed.connect(func(): _buy_upgrade("gloves"))
	shop_panel.add_child(glove_btn)

func _add_action_button(parent: Control, caption: String, offset: Vector2, callback: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.size = Vector2(112, 78)
	button.position = offset
	button.anchor_left = 1.0
	button.anchor_right = 1.0
	button.anchor_top = 1.0
	button.anchor_bottom = 1.0
	button.add_theme_font_size_override("font_size", 17)
	button.pressed.connect(callback)
	parent.add_child(button)

func _spawn_car(at: Vector3) -> void:
	var car := Node3D.new()
	car.position = at
	car.rotation.y = randf_range(0, TAU)
	var body := MeshInstance3D.new()
	var body_mesh := BoxMesh.new()
	body_mesh.size = Vector3(2.6, 0.72, 1.35)
	body.mesh = body_mesh
	body.position.y = 0.58
	body.material_override = _mat([Color("#b94d42"), Color("#477c9b"), Color("#c2a34e"), Color("#777b82")][randi() % 4])
	car.add_child(body)
	var cabin := MeshInstance3D.new()
	var cabin_mesh := BoxMesh.new()
	cabin_mesh.size = Vector3(1.25, 0.55, 1.12)
	cabin.mesh = cabin_mesh
	cabin.position = Vector3(-0.15, 1.15, 0)
	cabin.material_override = _mat(Color("#9bc5ce"))
	car.add_child(cabin)
	for x in [-0.82, 0.82]:
		for z in [-0.72, 0.72]:
			var wheel := MeshInstance3D.new()
			var wheel_mesh := CylinderMesh.new()
			wheel_mesh.top_radius = 0.32
			wheel_mesh.bottom_radius = 0.32
			wheel_mesh.height = 0.18
			wheel.mesh = wheel_mesh
			wheel.position = Vector3(x, 0.34, z)
			wheel.rotation_degrees.z = 90
			wheel.material_override = _mat(Color("#202329"))
			car.add_child(wheel)
	add_child(car)
	cars.append(car)

func _stomp() -> void:
	var car := _nearest_car(3.4)
	if car:
		car.visible = false
		coins += 12
		_update_hud()
		_say("Как приятно" if boots else "Бум!")
		await get_tree().create_timer(5.0).timeout
		if is_instance_valid(car):
			car.position = Vector3(randf_range(-20, 20), 0.2, randf_range(-20, 20))
			car.visible = true
	else:
		_say("Топ!")
		_ground_effect()

func _jump() -> void:
	if player.is_on_floor():
		player.velocity.y = 9.0

func _attack() -> void:
	var target_index := -1
	var nearest := 999.0
	for i in range(buildings.size()):
		var item: Dictionary = buildings[i]
		if item["busy"]:
			continue
		var distance := player.global_position.distance_to(item["node"].global_position)
		if distance < 7.0 and distance < nearest:
			nearest = distance
			target_index = i
	if target_index >= 0:
		_damage_building(target_index)
	else:
		_say("Ещё! Ещё!" if gloves else "Удар по земле!")
		_ground_effect()

func _damage_building(index: int) -> void:
	var item: Dictionary = buildings[index]
	var node: MeshInstance3D = item["node"]
	var health: int = item["health"] - 1
	item["health"] = health
	item["busy"] = health <= 0
	buildings[index] = item
	node.scale.y = max(0.25, float(health) / 3.0)
	_say("Ещё! Ещё!" if gloves else "БАХ!")
	coins += 5
	_update_hud()
	if health <= 0:
		var win: MeshInstance3D = item["windows"]
		win.visible = false
		await get_tree().create_timer(8.0).timeout
		if is_instance_valid(node):
			node.scale = Vector3.ONE
			win.visible = true
			item["health"] = 3
			item["busy"] = false
			buildings[index] = item

func _ground_effect() -> void:
	var ring := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 2.8
	mesh.bottom_radius = 2.8
	mesh.height = 0.08
	ring.mesh = mesh
	ring.position = player.global_position + Vector3(0, 0.06, 0)
	ring.material_override = _mat(Color(0.95, 0.78, 0.35, 0.55))
	add_child(ring)
	var tween := create_tween()
	tween.tween_property(ring, "scale", Vector3(1.8, 1, 1.8), 0.35)
	tween.tween_callback(ring.queue_free)

func _nearest_car(max_distance: float) -> Node3D:
	var result: Node3D
	var best := max_distance
	for car in cars:
		if not is_instance_valid(car) or not car.visible:
			continue
		var d := player.global_position.distance_to(car.global_position)
		if d < best:
			best = d
			result = car
	return result

func _buy_upgrade(kind: String) -> void:
	if kind == "boots":
		if boots:
			_say("Сапоги уже куплены!")
		elif coins >= BOOT_COST:
			coins -= BOOT_COST
			boots = true
			_say("Сапоги куплены!")
		else:
			_say("Не хватает монет")
	elif kind == "gloves":
		if gloves:
			_say("Перчатки уже куплены!")
		elif coins >= GLOVE_COST:
			coins -= GLOVE_COST
			gloves = true
			_say("Перчатки куплены!")
		else:
			_say("Не хватает монет")
	_save_upgrades()
	_update_hud()

func _toggle_shop() -> void:
	shop_panel.visible = not shop_panel.visible

func _say(message: String) -> void:
	status_label.text = message
	var tween := create_tween()
	tween.tween_interval(2.4)
	tween.tween_callback(_clear_status)

func _clear_status() -> void:
	if is_instance_valid(status_label):
		status_label.text = ""

func _update_hud() -> void:
	coin_label.text = "Монеты: %d    %s%s" % [coins, "🥾 " if boots else "", "🥊" if gloves else ""]

func _mat(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.82
	return material

func _save_upgrades() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("player", "boots", boots)
	cfg.set_value("player", "gloves", gloves)
	cfg.set_value("player", "coins", coins)
	cfg.save("user://save.cfg")

func _load_upgrades() -> void:
	var cfg := ConfigFile.new()
	if cfg.load("user://save.cfg") == OK:
		boots = cfg.get_value("player", "boots", false)
		gloves = cfg.get_value("player", "gloves", false)
		coins = cfg.get_value("player", "coins", 0)
