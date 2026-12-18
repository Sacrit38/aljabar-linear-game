extends RefCounted
class_name LinAlg
## Manual linear algebra helpers for the flight controller.
## Everything here is computed from raw x/y/z components, without using
## Godot's built-in length(), normalized(), dot(), cross() or rotate_*().
##
## Vector operations
##   add, sub, scale        -> vector addition, subtraction, scalar multiplication
##   magnitude              -> |a| = sqrt(ax^2 + ay^2 + az^2)
##   normalize              -> a / |a|
##   dot                    -> a . b = ax*bx + ay*by + az*bz
##   cross                  -> a x b
## Linear transformations
##   rotate_local_x/y       -> B' = B * R_x(angle) / B * R_y(angle)
##
## A Basis is used only as a container for three column vectors (x, y, z).


static func add(a: Vector3, b: Vector3) -> Vector3:
	return Vector3(a.x + b.x, a.y + b.y, a.z + b.z)


static func sub(a: Vector3, b: Vector3) -> Vector3:
	return Vector3(a.x - b.x, a.y - b.y, a.z - b.z)


static func scale(v: Vector3, s: float) -> Vector3:
	return Vector3(v.x * s, v.y * s, v.z * s)


static func magnitude(v: Vector3) -> float:
	return sqrt(v.x * v.x + v.y * v.y + v.z * v.z)


static func normalize(v: Vector3) -> Vector3:
	var m := magnitude(v)
	if m < 0.00001:
		return Vector3.ZERO
	return scale(v, 1.0 / m)


static func dot(a: Vector3, b: Vector3) -> float:
	return a.x * b.x + a.y * b.y + a.z * b.z


static func cross(a: Vector3, b: Vector3) -> Vector3:
	return Vector3(
		a.y * b.z - a.z * b.y,
		a.z * b.x - a.x * b.z,
		a.x * b.y - a.y * b.x
	)


## Pitch: B' = B * R_x(angle).
## Columns of R_x are (1,0,0), (0,cos,sin), (0,-sin,cos), so the new columns are
## x' = x,  y' = cos*y + sin*z,  z' = -sin*y + cos*z.
## A positive angle tilts the nose (-Z) upward.
static func rotate_local_x(b: Basis, angle: float) -> Basis:
	var c := cos(angle)
	var s := sin(angle)
	var new_y := add(scale(b.y, c), scale(b.z, s))
	var new_z := add(scale(b.y, -s), scale(b.z, c))
	return Basis(b.x, new_y, new_z)


## Yaw: B' = B * R_y(angle).
## Columns of R_y are (cos,0,-sin), (0,1,0), (sin,0,cos), so the new columns are
## x' = cos*x - sin*z,  y' = y,  z' = sin*x + cos*z.
static func rotate_local_y(b: Basis, angle: float) -> Basis:
	var c := cos(angle)
	var s := sin(angle)
	var new_x := sub(scale(b.x, c), scale(b.z, s))
	var new_z := add(scale(b.x, s), scale(b.z, c))
	return Basis(new_x, b.y, new_z)
