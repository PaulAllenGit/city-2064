## The camera, and the touches that move it (Paul, 13 December): one finger drags to spin round (and tilt, dragging up
## and down), a pinch zooms in and out, and the on-screen arrows move round the city. A quick touch that hardly moves is
## a tap, passed on to main.gd. There is no two-finger slide.
##
## On a laptop: drag with the mouse to spin, the wheel to zoom, arrow keys or WASD to move.
class_name CameraRig
extends Node3D

signal tapped(at: Vector2)

const MIN_DIST := 9.0
const MAX_DIST := 120.0
const MIN_PITCH := deg_to_rad(22.0)
const MAX_PITCH := deg_to_rad(72.0)
const MOVE_SPEED := 0.9 ## of the view's distance, a second, while an arrow is held

var cam: Camera3D
var yaw := deg_to_rad(35.0)
var pitch := deg_to_rad(48.0)
var dist := 46.0
var target := Vector3.ZERO
var limit := 34.0 ## how far from the middle the view's centre may go
var move := Vector2.ZERO ## held arrows: x right, y forward
var touches := {}
var blocked: Callable ## at -> true when a point on screen is over a button, which takes the touch itself
var _goal_yaw := yaw ## spinning eases towards these, so a flick feels smooth
var _goal_pitch := pitch
var _goal_dist := dist


func _ready() -> void:
	cam = Camera3D.new()
	cam.fov = 50
	cam.near = 0.3
	cam.far = 600
	add_child(cam)
	_place()


func _process(dt: float) -> void:
	var keys := Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_down", "ui_up"))
	if Input.is_physical_key_pressed(KEY_A): keys.x -= 1
	if Input.is_physical_key_pressed(KEY_D): keys.x += 1
	if Input.is_physical_key_pressed(KEY_W): keys.y += 1
	if Input.is_physical_key_pressed(KEY_S): keys.y -= 1
	var m := (move + keys).limit_length(1.0)
	if m != Vector2.ZERO:
		var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
		var right := Vector3(cos(yaw), 0, -sin(yaw))
		target += (right * m.x + fwd * m.y) * dist * MOVE_SPEED * dt
		target.x = clampf(target.x, -limit, limit)
		target.z = clampf(target.z, -limit, limit)
	var k := 1.0 - exp(-14.0 * dt)
	yaw = lerp_angle(yaw, _goal_yaw, k)
	pitch = lerpf(pitch, _goal_pitch, k)
	dist = lerpf(dist, _goal_dist, k)
	_place()


func _place() -> void:
	var off := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * dist
	cam.position = target + off
	cam.look_at(target, Vector3.UP)


## Jumps the view to look at a point from a distance.
func frame(p: Vector3, d: float) -> void:
	target = p
	dist = d
	_goal_dist = d
	_place()


func spin(dx: float, dy: float) -> void:
	_goal_yaw -= dx
	_goal_pitch = clampf(_goal_pitch + dy, MIN_PITCH, MAX_PITCH)


func zoom(f: float) -> void:
	_goal_dist = clampf(_goal_dist * f, MIN_DIST, MAX_DIST)


## Where a point on screen meets the ground, or null.
func ground_at(at: Vector2) -> Variant:
	var o := cam.project_ray_origin(at)
	var d := cam.project_ray_normal(at)
	if d.y >= -0.001:
		return null
	return o + d * (-o.y / d.y)


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		if ev.pressed:
			if blocked.is_valid() and blocked.call(ev.position):
				return
			touches[ev.index] = {"start": ev.position, "pos": ev.position, "moved": false, "multi": touches.size() > 0}
			if touches.size() > 1:
				for i in touches:
					touches[i].multi = true
		else:
			var t: Dictionary = touches.get(ev.index, {})
			if not t.is_empty() and not t.moved and not t.multi:
				tapped.emit(ev.position)
			touches.erase(ev.index)
	elif ev is InputEventScreenDrag:
		if not touches.has(ev.index):
			return
		var t: Dictionary = touches[ev.index]
		if t.start.distance_to(ev.position) > 18:
			t.moved = true
		if touches.size() == 1 and t.moved:
			spin(ev.relative.x * 0.007, ev.relative.y * 0.005)
		elif touches.size() == 2:
			var other: Dictionary
			for i in touches:
				if i != ev.index:
					other = touches[i]
			var before: float = t.pos.distance_to(other.pos)
			var after: float = ev.position.distance_to(other.pos)
			if after > 1 and before > 1:
				zoom(before / after)
		t.pos = ev.position
	elif ev is InputEventMagnifyGesture:
		zoom(1.0 / ev.factor)
	elif ev is InputEventMouseButton and ev.pressed:
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom(0.9)
		elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom(1.1)
