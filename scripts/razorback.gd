extends Node2D
class_name Razorback

## The winged razorback: procedural physics, tilt, wing flap animation,
## procedural drawing, and a fair circle hitbox.

const GRAVITY := 1900.0
const FLAP_VELOCITY := -470.0
const MAX_FALL := 900.0
const HITBOX_RADIUS := 16.0
const CEILING := 18.0

const COL_CARDINAL := Color("9D2235")
const COL_DARK_RED := Color("7A1A29")
const COL_WHITE := Color.WHITE
const COL_CHARCOAL := Color("1C1C1E")
const COL_WING_SHADE := Color(0.82, 0.82, 0.86)
const COL_NOSE := Color("5E1520")

var velocity := 0.0
var active := false
var wing_angle := -0.4
var _t := 0.0
var _flap_timer := 99.0


func flap() -> void:
	velocity = FLAP_VELOCITY
	_flap_timer = 0.0


func _physics_process(delta: float) -> void:
	_t += delta
	_flap_timer += delta
	if active:
		velocity = minf(velocity + GRAVITY * delta, MAX_FALL)
		position.y += velocity * delta
		if position.y < CEILING:
			position.y = CEILING
			velocity = maxf(velocity, 0.0)
	# Tilt: nose up while flapping/rising, nose down as fall speed builds.
	var target_rot := clampf(velocity / 700.0, -0.32, 0.85)
	rotation = lerpf(rotation, target_rot, 1.0 - exp(-10.0 * delta))
	# Wings: sweep through a flap cycle right after a flap, then settle
	# toward a glide angle that droops as downward velocity increases.
	var target_wing: float
	if _flap_timer < 0.45:
		var u := _flap_timer / 0.45
		target_wing = -1.35 + 2.3 * u
	else:
		target_wing = clampf(velocity / MAX_FALL, 0.0, 1.0) * 0.55
	wing_angle = lerpf(wing_angle, target_wing, 1.0 - exp(-16.0 * delta))
	queue_redraw()


## Circle hitbox test in global coordinates, slightly smaller than the
## visual silhouette so near-misses feel good.
func circle_hits_rect(rect: Rect2) -> bool:
	var c := global_position
	var p := Vector2(
		clampf(c.x, rect.position.x, rect.end.x),
		clampf(c.y, rect.position.y, rect.end.y)
	)
	return c.distance_to(p) < HITBOX_RADIUS


func _ellipse(center: Vector2, rx: float, ry: float, segments := 20) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in segments:
		var a := TAU * float(i) / float(segments)
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


func _closed(pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.append_array(pts)
	out.append(pts[0])
	return out


func _draw() -> void:
	# Far wing behind the body.
	_draw_wing(Vector2(-3.0, -7.0), wing_angle * 0.75 - 0.15, COL_WING_SHADE)
	_draw_body()
	# Near wing in front of the body.
	_draw_wing(Vector2(-4.0, -9.0), wing_angle, COL_WHITE)


func _draw_body() -> void:
	# Tail curl.
	draw_polygon(
		PackedVector2Array([
			Vector2(-22.0, -4.0), Vector2(-29.0, -9.0), Vector2(-27.0, -2.0),
			Vector2(-32.0, -1.0), Vector2(-25.0, 4.0)
		]),
		PackedColorArray([COL_DARK_RED])
	)
	# Muscular body.
	var body := _ellipse(Vector2.ZERO, 24.0, 15.0)
	draw_polygon(body, PackedColorArray([COL_CARDINAL]))
	draw_polyline(_closed(body), COL_CHARCOAL, 2.0)
	# Shoulder muscle and belly shading.
	draw_polygon(_ellipse(Vector2(-8.0, -2.0), 12.0, 9.0), PackedColorArray([COL_DARK_RED]))
	draw_polygon(_ellipse(Vector2(2.0, 7.0), 15.0, 6.0), PackedColorArray([COL_DARK_RED]))
	# Bristled razorback ridge along the spine.
	for i in 8:
		var x := -20.0 + float(i) * 4.0
		var yy := -15.0 * sqrt(maxf(0.0, 1.0 - (x * x) / (24.0 * 24.0)))
		var h := 4.0 + 2.5 * absf(sin(float(i) * 1.7))
		var col := COL_CHARCOAL if i % 2 == 0 else COL_DARK_RED
		draw_polygon(
			PackedVector2Array([
				Vector2(x, yy + 1.0), Vector2(x + 2.0, yy - 4.0 - h), Vector2(x + 4.0, yy + 2.0)
			]),
			PackedColorArray([col])
		)
	# Tucked legs.
	for lx in [-6.0, 8.0]:
		draw_polygon(
			PackedVector2Array([
				Vector2(lx, 10.0), Vector2(lx + 7.0, 10.0),
				Vector2(lx + 6.0, 18.0), Vector2(lx + 1.0, 17.0)
			]),
			PackedColorArray([COL_CHARCOAL])
		)
	# Snout and nose disc with nostrils.
	draw_polygon(_ellipse(Vector2(22.0, -2.0), 9.0, 7.5), PackedColorArray([COL_DARK_RED]))
	draw_polygon(_ellipse(Vector2(28.0, -2.0), 4.0, 5.0), PackedColorArray([COL_NOSE]))
	draw_circle(Vector2(27.0, -3.5), 1.2, COL_CHARCOAL)
	draw_circle(Vector2(28.5, -1.0), 1.2, COL_CHARCOAL)
	# Ear.
	draw_polygon(
		PackedVector2Array([Vector2(8.0, -12.0), Vector2(13.0, -21.0), Vector2(16.0, -10.0)]),
		PackedColorArray([COL_DARK_RED])
	)
	# Fierce eye and angry brow.
	draw_circle(Vector2(14.0, -6.0), 4.5, COL_WHITE)
	draw_circle(Vector2(15.5, -6.0), 2.2, COL_CHARCOAL)
	draw_polygon(
		PackedVector2Array([
			Vector2(8.0, -12.5), Vector2(20.0, -9.0), Vector2(19.0, -5.5), Vector2(8.5, -8.0)
		]),
		PackedColorArray([COL_CHARCOAL])
	)
	# Sharp white curved tusks.
	draw_polygon(
		PackedVector2Array([
			Vector2(19.0, 7.0), Vector2(23.0, 1.0), Vector2(25.0, 4.0), Vector2(21.5, 9.5)
		]),
		PackedColorArray([COL_WHITE])
	)
	draw_polygon(
		PackedVector2Array([
			Vector2(15.0, 9.0), Vector2(18.0, 4.5), Vector2(19.5, 7.0), Vector2(16.5, 11.0)
		]),
		PackedColorArray([COL_WHITE])
	)


func _draw_wing(pivot: Vector2, ang: float, col: Color) -> void:
	for k in 3:
		var fan := (float(k) - 1.0) * 0.38
		draw_set_transform(pivot, ang + fan - 0.5, Vector2.ONE)
		draw_polygon(
			PackedVector2Array([
				Vector2(0.0, 0.0), Vector2(-7.0, -6.0), Vector2(-6.5, -15.0),
				Vector2(-1.0, -20.0), Vector2(3.5, -13.0), Vector2(3.0, -4.0)
			]),
			PackedColorArray([col])
		)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
