extends CharacterBody3D
## Arcade flight controller for a ship flying around a small spherical planet.
## All vector math goes through LinAlg (linalg.gd), our own implementation.
##
## Linear algebra used here:
##   - Local basis vectors (columns of the rotation matrix) -> forward / right / up
##   - Magnitude and normalization                           -> distance, radial direction
##   - Linear combination                                    -> desired direction
##   - Dot product                                           -> alignment, angles
##   - Rotation matrices (LinAlg.rotate_local_x/y)           -> yaw and pitch
##   - Cross product + orthonormal basis                     -> keeping the body level
##
## Scene requirements (the ship must not be scaled):
##   Ship (CharacterBody3D, this script)
##   |- CollisionShape3D
##   |- Model (Node3D holding the mesh)   -> assign to `model`
##   |- Camera3D (child of the body, NOT of Model)
##   Planet center (Node3D)               -> assign to `origin`

@export_group("References")
@export var origin: Node3D ## Planet center
@export var model: Node3D ## Visual model, child of this body. Only this banks.

@export_group("Flight")
@export var cruise_speed: float = 25.0
@export var turn_rate: float = 2.5 ## Radians/sec, yaw and pitch response
@export var max_climb_angle: float = 0.6 ## Radians (~34 deg) reached by holding up/down
@export var turn_boost_gain: float = 0.8 ## Extra turn speed when sharply off-axis

@export_group("Banking")
@export var bank_angle: float = 0.65 ## Max visual roll in radians (~37 deg)
@export var bank_smooth: float = 5.0


func _ready() -> void:
	# Default "Grounded" mode treats world Y as up, which breaks on a sphere.
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING


func _physics_process(delta: float) -> void:
	if origin == null:
		return

	# --- 1. Input ---------------------------------------------------------
	var turn_input := Input.get_axis("move_left", "move_right")
	var pitch_input := Input.get_axis("move_down", "move_up")

	# --- 2. Current frame (columns of the rotation matrix) and radial direction
	var b: Basis = global_transform.basis
	var forward: Vector3 = LinAlg.scale(b.z, -1.0)
	var right: Vector3 = b.x
	var up: Vector3 = b.y

	var to_ship := LinAlg.sub(global_position, origin.global_position)
	var length := LinAlg.magnitude(to_ship)
	if length < 0.001:
		return
	var radial_up := LinAlg.normalize(to_ship) # unit vector pointing away from the planet

	# --- 3. Desired direction (linear combination) and alignment (dot product)
	var wish_dir := LinAlg.normalize(
		LinAlg.add(forward, LinAlg.add(LinAlg.scale(right, turn_input), LinAlg.scale(up, pitch_input)))
	)
	var forward_dot := LinAlg.dot(forward, wish_dir) # 1.0 = on target
	var right_dot := LinAlg.dot(right, wish_dir)     # + right, - left

	# Turn a bit faster when sharply off-axis
	var turn_boost := 1.0 + (1.0 - forward_dot) * turn_boost_gain

	# Speed is computed ONCE so the pitch code and the velocity agree.
	var speed := cruise_speed * clampf(0.6 + 0.4 * forward_dot, 0.5, 1.0)

	# --- 4a. Yaw: B' = B * R_y(angle) ---------------------------------------
	b = LinAlg.rotate_local_y(b, -right_dot * turn_rate * turn_boost * delta)

	# --- 4b. Pitch: input chooses a climb angle, the code steers toward it ----
	# Re-read forward after yawing so the climb angle is up to date.
	forward = LinAlg.scale(b.z, -1.0)
	var climb := asin(clampf(LinAlg.dot(radial_up, forward), -1.0, 1.0)) # nose above local horizon
	var target_climb := pitch_input * max_climb_angle
	# Feed-forward: following a sphere needs a constant nose-down rotation.
	var curve_rate := speed * cos(climb) / length
	var pitch_rate := (target_climb - climb) * turn_rate - curve_rate
	b = LinAlg.rotate_local_x(b, pitch_rate * delta) # B' = B * R_x(angle)

	# --- 5. Bank the MODEL only ----------------------------------------------
	if model != null:
		model.rotation.z = lerp_angle(model.rotation.z, -right_dot * bank_angle, bank_smooth * delta)

	# --- 6. Keep the physics body level with the planet's surface -------------
	# right = forward x radial_up, up = right x forward, then (x, y, z) is
	# an orthonormal, right-handed basis again (removes roll and numeric drift).
	var fwd := LinAlg.scale(b.z, -1.0)
	var level_right := LinAlg.cross(fwd, radial_up)
	if LinAlg.magnitude(level_right) > 0.01:
		level_right = LinAlg.normalize(level_right)
		var level_up := LinAlg.cross(level_right, fwd)
		b = Basis(level_right, level_up, LinAlg.scale(fwd, -1.0))
	global_transform.basis = b

	# --- 7. Thrust along the nose ---------------------------------------------
	velocity = LinAlg.scale(b.z, -speed)
	move_and_slide()
