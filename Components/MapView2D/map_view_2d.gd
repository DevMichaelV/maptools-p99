class_name MapView2D extends Node2D

const MAP_PADDING := 100.0
const LABEL_THEME := preload("res://Assets/map_label_theme.tres")

var map_folder: String = Settings.eq_directory + "/maps/"
var map_file: String = Settings.default_map + ".txt"
var viewport: Viewport
var camera: Camera2D
var player_icon: Node2D

## An array of line data to be used for this map
var map_lines: Array[MapLine] = []
var lines: Array[Line2D] = []

## An array of points data (labels) to be used for this map
var map_points: Array[MapPoint] = []
var points: Array[Label] = []

var min_bound := Vector2(INF, INF)
var max_bound := Vector2(-INF, -INF)
var is_panning := false
var zoom_speed := 0.1
var min_zoom := 0.25
var max_zoom := 10.0
var line_width := 2.0
var text_size := 16.0


## Runs when node first enters scene tree
func _ready() -> void:
	viewport = get_viewport()
	if viewport:
		viewport.size_changed.connect(on_viewport_size_changed)
	
	LogReader.zone_changed.connect(change_zones)
	
	change_zones()


## Handles setting up the map when the zone is changed
func change_zones(zone: String = "") -> void:
	var shortname: String
	if zone != "" and ZoneDataLoader.zone_data.has(zone):
		shortname = zone
	elif LogReader.current_zone != "":
		shortname = LogReader.current_zone
	else:
		shortname = Settings.default_map
	
	map_file = map_folder + shortname + ".txt"
	load_map_data()
	create_map_view()
	setup_camera()


## Loads the map's data from the provided file
func load_map_data() -> void:
	clear_map_view()
	if not map_file: return
	if not FileAccess.file_exists(map_file): return
	
	var file: FileAccess = FileAccess.open(map_file, FileAccess.READ)
	if file:
		while file.get_position() < file.get_length():
			var data = file.get_line()
			if data:
				var data_type := data.substr(0, 1)
				data = data.substr(2)
				
				if data_type == "L":
					extract_map_line(data)
				elif data_type == "P":
					extract_map_point(data)


## Clears map and loaded data
func clear_map_view() -> void:
	for line: Line2D in lines: line.queue_free()
	for point: Label in points: point.queue_free()
	
	lines.clear()
	points.clear()
	map_lines.clear()
	map_points.clear()


## Adds all lines and labels to the MapView2D
func create_map_view() -> void:
	print("[MapView2D]: There are ", map_lines.size(), " MapLines.")
	for map_line: MapLine in map_lines:
		var new_line: Line2D = Line2D.new()
		new_line.add_point(map_line.start_point)
		new_line.add_point(map_line.end_point)
		new_line.default_color = map_line.color
		new_line.width = line_width
		lines.append(new_line)
		add_child(new_line)
	
	print("[MapView2D]: There are ", map_points.size(), " MapPoints.")
	for map_point: MapPoint in map_points:
		var new_point: Label = Label.new()
		new_point.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		new_point.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		new_point.add_theme_color_override("font_color", map_point.color)
		new_point.position = map_point.coords
		new_point.text = map_point.label_text
		new_point.theme = LABEL_THEME
		points.append(new_point)
		add_child(new_point)


## Extracts a set of MapLine data from a line from the file
func extract_map_line(data: String) -> void:
	var data_arr := data.split(",")
	var map_line := MapLine.new()
	map_line.start_point = extract_vector2(data_arr[0], data_arr[1]) # 0, 1 (2 is Z if we move to 3D model)
	map_line.end_point = extract_vector2(data_arr[3], data_arr[4]) # 3, 4 (5 is Z if we move to 3D model)
	map_line.color = extract_color(data_arr[6], data_arr[7], data_arr[8]) # 6, 7, 8
	map_lines.append(map_line)


## Extracts a set of MapPoint data from a line from the file
func extract_map_point(data: String) -> void:
	var data_arr := data.split(",")
	var map_point := MapPoint.new()
	map_point.coords = extract_vector2(data_arr[0], data_arr[1]) # 0, 1 (2 is Z if we move to 3D model)
	map_point.color = extract_color(data_arr[3], data_arr[4], data_arr[5]) # 3, 4, 5
	map_point.label_size = data_arr[6].to_int() # 6
	map_point.label_text = data_arr[7].replace("_", " ") # 7
	map_points.append(map_point)


## Extracts a Vector2 from a line in the file
func extract_vector2(y: String, x: String) -> Vector2:
	# NOTE: Coordinates are stored as Y, X, Z.
	# NOTE: Y = North/South; X = East/West; Z = Up/Down
	var x_val := x.strip_edges().to_float()
	var y_val := y.strip_edges().to_float()
	var vec = Vector2(y_val, x_val)
	
	# Find the map's smallest and largest X and Y values
	min_bound.x = min(min_bound.x, vec.x)
	min_bound.y = min(min_bound.y, vec.y)
	max_bound.x = max(max_bound.x, vec.x)
	max_bound.y = max(max_bound.y, vec.y)
	return vec


## Extracts a Color from a line in the file
func extract_color(r: String, g: String, b: String) -> Color:
	var r_val = r.strip_edges().to_float() / 255.0
	var g_val = g.strip_edges().to_float() / 255.0
	var b_val = b.strip_edges().to_float() / 255.0
	return Color(r_val, g_val, b_val, 1.0)


## Sets up the camera
func setup_camera() -> void:
	if map_lines.is_empty() and map_points.is_empty(): return
	
	# Create and add camera
	if not camera:
		camera = Camera2D.new()
		add_child(camera)
	center_and_fit_camera()


## Centers camera over map and sets zoom so full map is displayed
func center_and_fit_camera() -> void:
	if not camera: return
	
	var viewport_size := viewport.get_visible_rect().size
	if viewport_size.x == 0 or viewport_size.y == 0: return
	
	var map_size := max_bound - min_bound
	var map_center := min_bound + (map_size / 2.0)
	camera.position = map_center
	
	var initial_zoom := get_min_zoom()
	camera.zoom = Vector2(initial_zoom, initial_zoom)
	
	update_line_widths(initial_zoom)
	update_text_sizes(initial_zoom)


## Handles changes to camera zoom
func change_zoom(factor: float, mouse_pos: Vector2) -> void:
	var prev_zoom := camera.zoom
	
	# Find the minimum zoom to fit the map in the viewport
	var min_zoom_fit := get_min_zoom()
	
	# Clamp the zoom
	var next_zoom_val = clamp(camera.zoom.x * factor, min_zoom_fit, max_zoom)
	var next_zoom := Vector2(next_zoom_val, next_zoom_val)
	
	# Re-center the view
	var dynamic_viewport_center := viewport.get_visible_rect().size / 2.0
	var mouse_world_offset := (mouse_pos - dynamic_viewport_center) / prev_zoom.x
	var target_world_pos := camera.position + mouse_world_offset
	
	camera.zoom = next_zoom
	
	var new_mouse_world_offset := (mouse_pos - dynamic_viewport_center) / next_zoom.x
	camera.position = target_world_pos - new_mouse_world_offset
	update_line_widths(next_zoom_val)
	update_text_sizes(next_zoom_val)


## Calculates the minimum zoom level required to fit the map + MAP_PADDING in the viewport
func get_min_zoom() -> float:
	if not camera: return min_zoom
	
	var viewport_size := viewport.get_visible_rect().size
	var map_size := max_bound - min_bound
	
	# Add padding to both axes of the map
	var total_width := map_size.x + (MAP_PADDING * 2.0)
	var total_height := map_size.y + (MAP_PADDING * 2.0)
	
	# Calculate zoom needed to fit width and height
	var min_zoom_x := viewport_size.x / total_width
	var min_zoom_y := viewport_size.y / total_height
	
	# Return the smaller of the two values
	return min(min_zoom_x, min_zoom_y)


## Clamps the camera so map edges stay within the viewport bounds +/- padding.
func clamp_camera_position() -> void:
	if not camera: return

	# Get the current visible area size in world units (accounting for zoom)
	var viewport_size := viewport.get_visible_rect().size
	var view_half_size := (viewport_size / camera.zoom.x) / 2.0
	
	# Calculate the two "Extreme" positions for the camera center:
	# Point A: The camera center when the LEFT/TOP map edge is MAP_PADDING units inside the screen
	var limit_a := min_bound + view_half_size - Vector2(MAP_PADDING, MAP_PADDING)
	
	# Point B: The camera center when the RIGHT/BOTTOM map edge is MAP_PADDING units inside the screen
	var limit_b := max_bound - view_half_size + Vector2(MAP_PADDING, MAP_PADDING)
	
	# Apply the clamp using the actual min/max of those two points.
	# This automatically flips the logic if the map is smaller than the screen,
	# allowing user to slide a "skinny" map from one side of the viewport to the other.
	camera.position.x = clamp(camera.position.x, min(limit_a.x, limit_b.x), max(limit_a.x, limit_b.x))
	camera.position.y = clamp(camera.position.y, min(limit_a.y, limit_b.y), max(limit_a.y, limit_b.y))


## Scales line widths so they remain visible and consistent
func update_line_widths(current_zoom_value: float) -> void:
	var target_width := line_width / current_zoom_value
	for line in lines:
		if is_instance_valid(line):
			line.width = target_width


## Scales label font size 
# TODO: Needs refinement / better solution
func update_text_sizes(current_zoom_level: float) -> void:
	var target_size := text_size / current_zoom_level
	for point in points:
		if is_instance_valid(point):
			point.add_theme_font_size_override("font_size", target_size)


## Listens for input on this node (pan and zoom)
func _unhandled_input(event: InputEvent) -> void:
	if not camera: return
	
	if event is InputEventMouseButton:
		# Get ready to pan
		if event.button_index == MOUSE_BUTTON_LEFT:
			is_panning = event.pressed
		
		# Zoom in
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			change_zoom(1.0 + zoom_speed, event.position)
			clamp_camera_position()
		
		# Zoom out
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			change_zoom(1.0 - zoom_speed, event.position)
			clamp_camera_position()
	
	# Pan if left-click held and mouse is moving
	elif event is InputEventMouseMotion and is_panning:
		camera.position -= event.relative / camera.zoom.x
		clamp_camera_position()


## Triggers whenever application window splits, expands, or drops scale settings
func on_viewport_size_changed() -> void:
	call_deferred("center_and_fit_camera")
