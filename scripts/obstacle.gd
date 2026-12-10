extends Node2D
class_name Obstacle

## Cardinal-and-white stadium pillar / goalpost-style obstacle pair.
## Moves left, draws itself procedurally, and exposes collider rects
## for manual collision checks (no physics layers required).

const WIDTH := 70.0
const COLLIDER_HALF := WIDTH * 0.5 - 4.0
const CAP_H := 24.0
const CAP_EXTRA := 8.0
const VIEW_W := 480.0
const VIEW_H := 720.0
const GROUND_Y := 640.0

const COL_CARDINAL := Color("9D2235")
const COL_WHITE := Color.WHITE
const COL_CHARCOAL := Color("1C1C1E")

var speed := 170.0
var gap_y := 300.0
var gap_h := 170.0
var scored := false


func _physics_process(delta: float) -> void:
	if speed > 0.0:
		position.x -= speed * delta
		if position.x < -WIDTH:
			queue_free()
	queue_redraw()


## Collider rects in world coordinates. Slightly inset from the visual
## silhouette (narrower than the caps) so near-misses feel fair.
func get_colliders() -> Array[Rect2]:
	var half := gap_h * 0.5
	var top_end := gap_y - half
	var bot_start := gap_y + half
	var x := position.x - COLLIDER_HALF
	var w := COLLIDER_HALF * 2.0
	return [
		Rect2(Vector2(x, -300.0), Vector2(w, top_end + 300.0)),
		Rect2(Vector2(x, bot_start), Vector2(w, VIEW_H - bot_start)),
	]


func _draw() -> void:
	var half := gap_h * 0.5
	var top_end := gap_y - half
	var bot_start := gap_y + half
	var hw := WIDTH * 0.5

	# --- Top pillar ---
	var top_body := Rect2(-hw, -80.0, WIDTH, top_end - CAP_H + 80.0)
	draw_rect(top_body, COL_CARDINAL, true)
	draw_rect(Rect2(-7.0, -80.0, 14.0, top_end - CAP_H + 80.0), COL_WHITE, true)
	draw_rect(top_body, COL_CHARCOAL, false, 3.0)
	var top_cap := Rect2(-hw - CAP_EXTRA, top_end - CAP_H, WIDTH + CAP_EXTRA * 2.0, CAP_H)
	draw_rect(top_cap, COL_WHITE, true)
	draw_rect(top_cap, COL_CHARCOAL, false, 3.0)
	draw_circle(Vector2(-hw + 6.0, top_end - CAP_H * 0.5), 2.5, COL_CHARCOAL)
	draw_circle(Vector2(hw - 6.0, top_end - CAP_H * 0.5), 2.5, COL_CHARCOAL)

	# --- Bottom pillar ---
	var bot_body := Rect2(-hw, bot_start + CAP_H, WIDTH, VIEW_H - bot_start - CAP_H + 40.0)
	draw_rect(bot_body, COL_CARDINAL, true)
	draw_rect(Rect2(-7.0, bot_start + CAP_H, 14.0, VIEW_H - bot_start - CAP_H + 40.0), COL_WHITE, true)
	draw_rect(bot_body, COL_CHARCOAL, false, 3.0)
	var bot_cap := Rect2(-hw - CAP_EXTRA, bot_start, WIDTH + CAP_EXTRA * 2.0, CAP_H)
	draw_rect(bot_cap, COL_WHITE, true)
	draw_rect(bot_cap, COL_CHARCOAL, false, 3.0)
	draw_circle(Vector2(-hw + 6.0, bot_start + CAP_H * 0.5), 2.5, COL_CHARCOAL)
	draw_circle(Vector2(hw - 6.0, bot_start + CAP_H * 0.5), 2.5, COL_CHARCOAL)
