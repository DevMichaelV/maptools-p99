#@tool
class_name PlayerIcon extends Node2D

enum DIRECTIONS { North, NorthEast, East, SouthEast, South, SouthWest, West, NorthWest}
const directions: Dictionary[DIRECTIONS, Vector2]= {
	DIRECTIONS.North: Vector2(0, -1), # Up
	DIRECTIONS.NorthEast: Vector2(1, -1), # Up and to the Right
	DIRECTIONS.East: Vector2(1, 0), # Right
	DIRECTIONS.SouthEast: Vector2(1, 1), # Down and to the Right
	DIRECTIONS.South: Vector2(0, 1), # Down
	DIRECTIONS.SouthWest: Vector2(-1, 1), # Down and to the Right
	DIRECTIONS.West: Vector2(-1, 0), # Left
	DIRECTIONS.NorthWest: Vector2(-1, -1), # Up and to the Left
}


@export var facing: DIRECTIONS = DIRECTIONS.East

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	LogReader.heading_changed.connect(
		func(dir: String) -> void:
			if DIRECTIONS.keys().has(dir):
				facing = DIRECTIONS[dir]
				rotation = directions[facing].angle()
	)
	
	LogReader.loc_changed.connect(
		func(loc: Vector2) -> void:
			position = loc
	)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
#	if Engine.is_editor_hint():
#		rotation = directions[facing].angle()
	pass

func rotate_player_icon() -> void:
	rotation = directions[facing].angle()
