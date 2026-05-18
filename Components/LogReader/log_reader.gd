# IMPORTANT NOTE: LogReader is a Global autoload
# LogReader reads the EQ chat logs and retrieves the required lines.
extends Node

signal toon_changed
signal zone_changed
signal loc_changed
signal heading_changed
signal camping_changed
signal no_log_folder_found
signal no_log_found

const CHECK_FREQ: float = 5.0
const READ_FREQ: float = 0.2

var log_folder: String = Settings.eq_directory + "/Logs/"
var log_folder_exists: bool = false
var ready_to_read: bool = false
var last_position: int = 0
var log_check_timer: float = 0.0
var log_read_timer: float = 0.0

var current_log: String = "":
	set(value):
		current_log = value
		print("[LogReader]: Current log: ", value)
		if value != "":
			extract_toon_name()

var current_toon: String = "":
	set(value):
		current_toon = value
		print("[LogReader]: Current toon: ", value)
		toon_changed.emit(value)

var current_zone: String = Settings.default_map:
	set(value):
		current_zone = value
		print("[LogReader]: Current zone: ", value)
		zone_changed.emit(value)

var current_loc: Vector2 = Vector2.INF:
	set(value):
		current_loc = value
		#print("[LogReader]: Current loc: ", str(value))
		loc_changed.emit(value)

var current_heading: String = "":
	set(value):
		current_heading = value
		#print("[LogReader]: Current heading: ", str(value))
		heading_changed.emit(value)


func _ready() -> void:
	if not DirAccess.dir_exists_absolute(log_folder):
		no_log_folder_found.emit()
		print("[LogReader]: Warning: Cannot find log folder.")
		return
	
	log_folder_exists = true
	print("[LogReader]: Found log folder.")
	find_latest_log()


func _process(delta: float) -> void:
	if not log_folder_exists: return
	
	# Periodically check to ensure we're using the most recently modified log file
	log_check_timer += delta
	if log_check_timer >= CHECK_FREQ:
		log_check_timer = 0.0
		find_latest_log()
	
	# Exit early if log is not loaded
	if not ready_to_read: return
	
	# Exit early if not enough time has elapsed
	log_read_timer += delta
	if log_read_timer < READ_FREQ: return
	
	# Didn't exit early, so read the log
	log_read_timer = 0.0
	read_log()


## Discover the most recently modified log file
func find_latest_log() -> void:
	# Find all the "eqlog_" files in the log folder
	var all_files: PackedStringArray = DirAccess.get_files_at(log_folder)
	var files: Array = Array(all_files).filter(
		func(file_name: String) -> bool:
			return file_name.begins_with("eqlog_")
	)
	
	# If no log files found, set to default and exit early
	if files.is_empty():
		ready_to_read = false
		current_log = ""
		current_toon = ""
		current_zone = ""
		current_loc = Vector2.INF
		no_log_found.emit()
		print("[LogReader]: Warning: No log files found.")
		return
	
	var last_modified_file: String = current_log
	var last_modified_time: int = -1
	
	# Check all of the log files to determine which is most recently modified
	for file_name in files:
		var time = FileAccess.get_modified_time(log_folder + file_name)
		if time > last_modified_time:
			last_modified_file = file_name
			last_modified_time = time
	
	# Switch log files only if we're not using the latest one
	if current_log != last_modified_file:
		current_log = last_modified_file
	
	# A log file has been found and selected, so we're ready to begin reading
	ready_to_read = true


## Read the most recent lines in the log file
func read_log() -> void:
	var file = FileAccess.open(log_folder + current_log, FileAccess.READ)
	if not file:
		ready_to_read = false
		print("[LogReader]: Warning: Cannot read log file.")
		return
	
	var current_length = file.get_length()
	if current_length < last_position:
		last_position = 0
	
	elif current_length > last_position:
		file.seek(last_position)
		
		while file.get_position() < current_length:
			var line = file.get_line()
			if not line.is_empty():
				parse_line(line)
		
		last_position = file.get_position()


## Parse a line of text, from the log file
func parse_line(line: String) -> void:
	var text: String = line.get_slice("]", 1).strip_edges()
	
	# Zone
	if text.begins_with("You have entered "):
		extract_zone(text.substr(17, text.length() - 18))
		return
	
	# Location
	if text.begins_with("Your Location is "):
		extract_loc(text.substr(17))
		return
	
	# Heading
	if text.begins_with("You think you are heading "):
		current_heading = text.substr(26, text.length() - 27)
		return
	
	# Camping
	if text.ends_with(" seconds to prepare your camp."):
		camping_changed.emit()
		return


## Discover the name of the character being played
func extract_toon_name() -> void:
	if current_log.begins_with("eqlog_"):
		current_toon = current_log.get_slice("_", 1)


## Discover the zone the player is in
func extract_zone(text: String) -> void:
	if ZoneDataLoader.zone_name_dict.has(text):
		current_zone = ZoneDataLoader.zone_name_dict[text]


## Discover the player's coordinates
func extract_loc(text: String) -> void:
	# NOTE: Coordinates are stored as Y, X, Z.
	# NOTE: Y = North/South; X = East/West; Z = Up/Down
	# NOTE: This could extended to include the z-axis by using a Vector3
	var text_arr := text.split(",")
	var x_val := text_arr[1].strip_edges().to_float()
	var y_val := text_arr[0].strip_edges().to_float()
	current_loc = Vector2(y_val, x_val)
