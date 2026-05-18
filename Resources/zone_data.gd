class_name ZoneData extends Resource

enum Eras { CLASSIC, KUNARK, VELIOUS }
enum Continents { ANTONICA, FAYDWER, ODUS, PLANES, KUNARK, VELIOUS }
enum Types { OUTDOOR, INDOOR }

## The truncated name for this zone; used heavily by the client/server but also for /who.  This is also used to store and load map data.
@export var short_name: String

## This zone's full name.  This is what we look for in the logs to determine which zone the player is in.
@export var zone_name: String

## The continent on which this zone exists.
@export var continent: Continents = Continents.ANTONICA

## Indicates the expansion this zone was originally added to the game.
@export var era: Eras = Eras.CLASSIC

## Indicates whether Outdoor-only spells can be cast in this zone.
@export var type: Types = Types.OUTDOOR

## Time in seconds for most NPCs to respawn.  This is not necessarily true for all NPCs in the zone.
@export var respawn_time: int

## The coordinates that spells like Evacuate, Egress, and Succor transport players to in this zone.
@export var succor_coords: Vector2 = Vector2.INF

## Indicates monster level ranges for this zone.  Multiple ranges may be included.  Likely does not reflect every NPC in the zone.
@export var level_ranges: Array[String]

## Adjacent zones and approximate locations for where they connect to this zone.  Used primarily for creating interactive maps.
@export var connections: Array[ZoneConnection] = []
