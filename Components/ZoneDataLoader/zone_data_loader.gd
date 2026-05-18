# IMPORTANT NOTE: ZoneDataLoader is a Global autoload
extends Node

## An enum of continents found in Project1999's EverQuest
enum CONTINENTS { Antonica, Faydwer, Odus, Planes, Kunark, Velious }
const ZoneDataPath := "res://ZoneData/"

const ZONES: Dictionary[CONTINENTS, Array] = {
	# Antonica
	CONTINENTS.Antonica: [
		"arena", "befallen", "beholder", "blackburrow", "cazicthule",
		"commons", "eastkarana", "ecommons", "everfrost", "feerrott", "freporte",
		"freportn", "freportw", "grobb", "gukbottom", "guktop", "halas",
		"highkeep", "highpass", "innothule", "kithicor", "lakerathe", "lavastorm",
		"misty", "najena", "nektulos", "neriaka", "neriakb", "neriakc",
		"neriakd", "northkarana", "nro", "oasis", "oggok", "oot",
		"paw", "permafrost", "qcat", "qey2hh1", "qeynos", "qeynos2",
		"qeytoqrg", "qrg", "rathemtn", "rivervale", "runnyeye", "soldunga",
		"soldungb", "soltemple", "southkarana", "sro", 
],
	# Faydwer
	CONTINENTS.Faydwer: [
		"akanon", "butcher", "cauldron", "crushbone", "felwithea", "felwitheb",
		"gfaydark", "kaladima", "kaladimb", "kedge", "lfaydark", "mistmoore",
		"steamfont", "unrest"
],
	# Odus
	CONTINENTS.Odus: [
		"erudnext", "erudnint", "erudsxing", "hole", "kerraridge", "paineel",
		"stonebrunt", "tox", "warrens"
],
	# Planes
	CONTINENTS.Planes: [ 
		"airplane", "fearplane", "growthplane", "hateplane", "mischiefplane"
],
	# Kunark
	CONTINENTS.Kunark: [
		"burningwood", "cabeast", "cabwest", "charasis", "chardok", "citymist",
		"dalnir", "dreadlands", "droga", "emeraldjungle", "fieldofbone", "firiona",
		"frontiermtns", "kaesora", "karnor", "kurn", "lakeofillomen", "nurga",
		"overthere", "sebilis", "skyfire", "swampofnohope", "timorous", "trakanon",
		"veeshan", "warslikswood"
	],
	# Velious
	CONTINENTS.Velious: [
		"cobaltscar", "crystal", "eastwastes", "frozenshadow", "greatdivide", "iceclad",
		"kael", "necropolis", "sirens", "skyshrine", "sleeper", "templeveeshan",
		"thurgadina", "thurgadinb", "velketor", "wakening", "westwastes"
	]
}

var zone_data: Dictionary[String, Dictionary]= {}
var zone_name_dict: Dictionary[String, String] = {} # {"kithicor":"Kithicor Forest"},{"misty":"Misty Thicket"},etc.

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	load_zone_data_resources()
	build_zone_name_dictionary()


## Load data from resource files into memory for quick access
func load_zone_data_resources() -> void:
	print("[ZoneDataLoader]: Loading zone data. ")
	if not DirAccess.dir_exists_absolute(ZoneDataPath):
		print("[ZoneDataLoader]: Warning: Unable to find ZoneData directory. ")
		print_debug("[ZoneDataLoader]: Warning: Unable to find ZoneData directory. ")
		return
	
	# Get the subdirectories in the ZoneData directory
	var data_root := DirAccess.open(ZoneDataPath)
	var subdirs := data_root.get_directories()
	
	# Loop through the subdirectories and load the resources from each
	# NOTE: This requires the subdirectories to be precisely named like the CONTINENTS enum keys
	for dir in subdirs:
		# Skip directories with names not found in CONTINENTS enum keys
		if not dir in CONTINENTS.keys(): continue
		
		# For every zone that belongs to the continent, load the zone's .tres file
		for zone in ZONES[CONTINENTS[dir]]:
			var file_path: String = ZoneDataPath + dir + "/" + zone + ".tres"
			if not FileAccess.file_exists(file_path):
				print("[ZoneDataLoader]: Warning: No .tres file found for '" + zone + "'")
				continue
			
			var rsc := load(file_path)
			var data: Dictionary = {}
			var props := rsc.get_property_list()
			
			# Retrieve all the properties that are added by the custom script
			for prop in props:
				if prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
					var prop_name = prop.name
					data[prop_name] = rsc.get(prop_name)
			
			# Store the data in a dictionary for later use
			zone_data[zone] = data
	print("[ZoneDataLoader]: Finished loading zone data.")


## Create dictionary to quickly lookup zone short_name -> name conversions.
func build_zone_name_dictionary() -> void:
	for zone in zone_data:
		var zone_name = zone_data[zone].get("zone_name")
		if zone_name:
			zone_name_dict[zone_name] = zone
