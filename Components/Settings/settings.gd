# IMPORTANT NOTE: Settings is a Global autoload.
extends Node

const settings_path := "user://MapTools_Settings.ini"

# NOTE: These are the settings variables
# ------------------------------------------
var eq_directory: String = "D:/Games/EQ-P99"
var log_read_frequency: float = 0.5
var purge_log: bool = false
var app_bg_color: Color = Color(0, 0, 0, 1.0)
var default_map: String = "ecommons"
var follow_player: bool = true
# ------------------------------------------


## Called when the node enters the scene tree for the first time.
func _ready() -> void:
	load_settings()


## Loads settings from a ConfigFile in the user:// folder.
func load_settings() -> void:
	# Look for ini file.  If does not exist, create one.
	if not FileAccess.file_exists(settings_path):
		print("[Settings]: No config file found.")
		save_settings()
		return
	
	print("[Settings]: Config file found.")
	var config: ConfigFile = ConfigFile.new()
	var error: Error = config.load(settings_path)
	
	if error == OK:
		var temp_settings := {}
		for section in config.get_sections():
			for setting in config.get_section_keys(section):
				#print("[Settings]: Found: ", setting)
				temp_settings[setting] = config.get_value(section, setting)
		print("[Settings]: temp_settings: \n", temp_settings)
		print("\nTODO: Finish 'func load_settings' in settings.gd\n")


## Saves settings to a ConfigFile in the user:// folder.
func save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("main", "eq_directory", eq_directory)
	config.set_value("main", "log_read_frequency", log_read_frequency)
	config.set_value("main", "purge_log", purge_log)
	config.set_value("theme", "app_bg_color", app_bg_color)
	config.set_value("map", "default_map", default_map)
	config.set_value("map", "follow_player", follow_player)
	
	var error = config.save(settings_path)
	if error != OK:
		print("[Settings]: An error occurred while saving: ", error)
		return
	print("[Settings]: Settings saved.")
