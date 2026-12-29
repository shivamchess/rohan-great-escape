extends Node

## Central game state, item metadata, 12-ending catalog, dynamic run tags, and save persistence.

signal state_changed(new_state: String)
signal hearts_changed(hearts: int, max_hearts: int)
signal inventory_changed(items: Array, selected_idx: int)
signal toast_requested(message: String, color_key: String)
signal ending_triggered(ending_data: Dictionary)
signal status_updated()

const SAVE_PATH := "user://endings_save.json"

enum Mode { TITLE, PLAYING, PAUSED, ENDING }

const ITEM_DEFS := {
	"key_main": {
		"name": "Main Door Key",
		"icon": "res://assets/icons/key_main.svg",
		"color": Color("#FFD166"),
		"hint": "Unlocks the front main door"
	},
	"key_back": {
		"name": "Back Door Key",
		"icon": "res://assets/icons/key_back.svg",
		"color": Color("#4ECDC4"),
		"hint": "Unlocks the kitchen back door"
	},
	"key_gate": {
		"name": "Gate Key",
		"icon": "res://assets/icons/key_gate.svg",
		"color": Color("#FF6B6B"),
		"hint": "Unlocks the yard front gate"
	},
	"biscuits": {
		"name": "Biscuit Pack",
		"icon": "res://assets/icons/biscuits.svg",
		"color": Color("#E9A85B"),
		"hint": "[F] Toss yummy biscuits for Sheru!"
	},
	"milk": {
		"name": "Warm Milk",
		"icon": "res://assets/icons/milk.svg",
		"color": Color("#74B9FF"),
		"hint": "[F] Give Sheru milk to make him sleepy!"
	},
	"ball": {
		"name": "Cricket Ball",
		"icon": "res://assets/icons/ball.svg",
		"color": Color("#FF5E57"),
		"hint": "[F] Throw far to distract Sheru!"
	},
	"alarm": {
		"name": "Alarm Clock",
		"icon": "res://assets/icons/alarm.svg",
		"color": Color("#FF9F43"),
		"hint": "[F] Toss to ring loudly & lure Mom!"
	},
	"squeaky": {
		"name": "Squeaky Toy",
		"icon": "res://assets/icons/squeaky.svg",
		"color": Color("#FF78C4"),
		"hint": "[F] Squeak & toss to call Sheru!"
	},
	"notes": {
		"name": "Study Notes",
		"icon": "res://assets/icons/notes.svg",
		"color": Color("#FFF3B0"),
		"hint": "Use at Rohan's desk to fix marks!"
	},
	"bedsheet": {
		"name": "Bedsheet Rope",
		"icon": "res://assets/icons/bedsheet.svg",
		"color": Color("#A29BFE"),
		"hint": "Tie to Rohan's bedroom window!"
	},
	"ladder": {
		"name": "Wooden Ladder",
		"icon": "res://assets/icons/ladder.svg",
		"color": Color("#D38B45"),
		"hint": "Place under bedroom window!"
	},
}

const ENDINGS := {
	"front_door_escape": {
		"id": "front_door_escape",
		"title": "Front Door Ninja!",
		"subtitle": "Smooth Sneak Escape",
		"icon": "res://assets/icons/key_main.svg",
		"accent": Color("#4ECDC4"),
		"type": "escape",
		"stars": 3,
		"story": "Rohan unlocked the main door and the front gate without waking the neighborhood. Aarav saved the biggest slice of chocolate cake!",
		"hint": "Unlock the Main Door and Front Gate to slip out."
	},
	"back_door_escape": {
		"id": "back_door_escape",
		"title": "Back Door Sneak!",
		"subtitle": "Garden Shortcut Pro",
		"icon": "res://assets/icons/key_back.svg",
		"accent": Color("#55EFC4"),
		"type": "escape",
		"stars": 3,
		"story": "Out through the kitchen, past the mango tree, and straight down the lane! Not even the neighbors saw Rohan vanish.",
		"hint": "Unlock the Kitchen Back Door and escape via the gate."
	},
	"ladder_escape": {
		"id": "ladder_escape",
		"title": "Ladder Escape Pro!",
		"subtitle": "Safety First Engineer",
		"icon": "res://assets/icons/ladder.svg",
		"accent": Color("#FFB347"),
		"type": "escape",
		"stars": 3,
		"story": "Found the wooden ladder, lined it up under the bedroom window, and climbed down like a cartoon secret agent!",
		"hint": "Grab the Wooden Ladder and place it at Rohan's window."
	},
	"rope_escape": {
		"id": "rope_escape",
		"title": "Bedsheet Commando!",
		"subtitle": "Classic Movie Escape",
		"icon": "res://assets/icons/bedsheet.svg",
		"accent": Color("#A29BFE"),
		"type": "escape",
		"stars": 3,
		"story": "Tied a purple bedsheet rope straight to the window grill and rappelled right into the sunny front yard. Hollywood style!",
		"hint": "Take the Bedsheet from Rohan's bed and tie it to the window."
	},
	"window_fall": {
		"id": "window_fall",
		"title": "Oops! Forgot the Ladder!",
		"subtitle": "Soft Bush Bounce Ending",
		"icon": "res://assets/icons/window.svg",
		"accent": Color("#FF9F43"),
		"type": "funny",
		"stars": 1,
		"story": "Rohan tried jumping straight from the upstairs window without a ladder or rope... BOING! Straight into the soft garden bushes with spinning cartoon stars!",
		"hint": "Try climbing out Rohan's bedroom window with nothing."
	},
	"flying_chappal": {
		"id": "flying_chappal",
		"title": "Flying Chappal Bullseye!",
		"subtitle": "Legendary Mom Aim",
		"icon": "res://assets/icons/chappal.svg",
		"accent": Color("#FF6B6B"),
		"type": "funny",
		"stars": 1,
		"story": "WHOOSH! Mom's aerodynamic pink Hawai Chappal curved around the corner and scored a direct comic BONK! Instant return to the study desk.",
		"hint": "Get caught by Mom's spinning flying chappal throw!"
	},
	"mom_locked_bathroom": {
		"id": "mom_locked_bathroom",
		"title": "Mom Locked in Bathroom!",
		"subtitle": "Ultimate Prank Master",
		"icon": "res://assets/icons/shower.svg",
		"accent": Color("#5FA8D3"),
		"type": "prank",
		"stars": 3,
		"story": "'ROHAN! OPEN THIS DOOR RIGHT NOW!' With the shower running and the outer latch snapped shut, Mom was safely stuck while Rohan strolled off!",
		"hint": "Run the bathroom shower, wait for Mom inside, then latch the bolt!"
	},
	"sheru_party": {
		"id": "sheru_party",
		"title": "Sheru Came to the Party!",
		"subtitle": "Best Friends Forever",
		"icon": "res://assets/icons/dog.svg",
		"accent": Color("#FFD166"),
		"type": "wholesome",
		"stars": 3,
		"story": "Who needs to sneak past the guard dog when you can befriend him with biscuits and cricket balls? Sheru stole the show at Aarav's birthday!",
		"hint": "Max out Sheru's friendship and leave the front gate together."
	},
	"bicycle_escape": {
		"id": "bicycle_escape",
		"title": "Bicycle Zoom Escape!",
		"subtitle": "Turbo Party Express",
		"icon": "res://assets/icons/bicycle.svg",
		"accent": Color("#FF7675"),
		"type": "escape",
		"stars": 3,
		"story": "Ringing the bell — TRING TRING! — Rohan hopped on his bicycle and zoomed down the fairy-lit party lane before Mom could blink!",
		"hint": "Unlock the Main Gate, then hop on Rohan's bicycle in the yard."
	},
	"good_kid_study": {
		"id": "good_kid_study",
		"title": "Good Kid Redemption!",
		"subtitle": "Honors Student Ending",
		"icon": "res://assets/icons/notes.svg",
		"accent": Color("#00B894"),
		"type": "wholesome",
		"stars": 3,
		"story": "Plot twist! Rohan actually finished his Maths practice with the Study Notes, showed Mom his corrected sheet, and she handed him the gate key with a proud smile!",
		"hint": "Collect Study Notes, fix marks at Rohan's desk, then talk to Mom."
	},
	"puppy_jail": {
		"id": "puppy_jail",
		"title": "Sheru's Puppy Jail!",
		"subtitle": "Slobbery Security Guard",
		"icon": "res://assets/icons/dog.svg",
		"accent": Color("#FDCB6E"),
		"type": "funny",
		"stars": 1,
		"story": "WOOF! Sheru didn't fall for it today. He tackled Rohan with twenty happy face licks and barked until Mom came running with extra homework!",
		"hint": "Let an unbefriended Sheru catch you when you run out of hearts."
	},
	"caught_messy": {
		"id": "caught_messy",
		"title": "Busted at the Finish Line!",
		"subtitle": "So Close, Yet Grounded!",
		"icon": "res://assets/icons/mom.svg",
		"accent": Color("#E17055"),
		"type": "funny",
		"stars": 2,
		"story": "Mom caught Rohan practically waving goodbye at the front yard with the whole house noisy and upside down. Double homework and zero cake!",
		"hint": "Get caught by alerted Mom after unlocking a door or reaching the yard."
	},
}

var mode: Mode = Mode.TITLE
var difficulty: String = "cozy" # "cozy" or "normal"
var max_hearts: int = 3
var hearts: int = 3
var elapsed_time: float = 0.0
var run_seed: int = 1
var current_noise: float = 0.0

# Inventory (4 slots max)
const MAX_SLOTS := 4
var inventory: Array[String] = []
var selected_slot: int = 0

# World dynamic states
var main_door_unlocked: bool = false
var back_door_unlocked: bool = false
var gate_unlocked: bool = false
var window_ladder_placed: bool = false
var window_rope_tied: bool = false
var tv_on: bool = false
var shower_on: bool = false
var bathroom_door_closed: bool = false
var bathroom_latched: bool = false
var mom_in_bathroom: bool = false
var cooker_triggered_count: int = 0
var drawers_opened: int = 0
var noises_made: int = 0
var chappals_thrown: int = 0
var chappals_dodged: int = 0
var study_fixed: bool = false
var sheru_mood: String = "Guarding"
var sheru_trust: float = 15.0
var mom_status: String = "Patrolling"
var player_crouching: bool = false
var player_hiding: bool = false
var player_in_yard: bool = false
var objective_text: String = "Find a way out to Aarav's party!"

var discovered_endings: Dictionary = {}
var last_ending_payload: Dictionary = {}

# Prevent duplicate triggers in same run
var _ending_fired: bool = false


func _ready() -> void:
	load_save()


func _process(delta: float) -> void:
	if mode == Mode.PLAYING:
		elapsed_time += delta
		current_noise = max(0.0, current_noise - delta * 0.45)


func reset_run(new_seed: int = -1) -> void:
	if new_seed < 0:
		run_seed = int(Time.get_ticks_msec()) % 100000
	else:
		run_seed = new_seed
	max_hearts = 4 if difficulty == "cozy" else 3
	hearts = max_hearts
	elapsed_time = 0.0
	current_noise = 0.0
	inventory.clear()
	selected_slot = 0
	main_door_unlocked = false
	back_door_unlocked = false
	gate_unlocked = false
	window_ladder_placed = false
	window_rope_tied = false
	tv_on = false
	shower_on = false
	bathroom_door_closed = false
	bathroom_latched = false
	mom_in_bathroom = false
	cooker_triggered_count = 0
	drawers_opened = 0
	noises_made = 0
	chappals_thrown = 0
	chappals_dodged = 0
	study_fixed = false
	sheru_mood = "Guarding"
	sheru_trust = 20.0 if difficulty == "cozy" else 10.0
	mom_status = "Patrolling"
	player_crouching = false
	player_hiding = false
	player_in_yard = false
	objective_text = "Explore drawers, distract Sheru & Mom, and reach the party!"
	_ending_fired = false
	hearts_changed.emit(hearts, max_hearts)
	inventory_changed.emit(inventory, selected_slot)
	status_updated.emit()


func set_mode(new_mode: Mode) -> void:
	mode = new_mode
	match mode:
		Mode.TITLE:
			state_changed.emit("title")
		Mode.PLAYING:
			state_changed.emit("playing")
		Mode.PAUSED:
			state_changed.emit("paused")
		Mode.ENDING:
			state_changed.emit("ending")


func add_item(item_id: String) -> bool:
	if not ITEM_DEFS.has(item_id):
		return false
	if inventory.size() >= MAX_SLOTS:
		toast_requested.emit("Pockets full! Press [Q] to drop an item.", "warn")
		return false
	inventory.append(item_id)
	selected_slot = inventory.size() - 1
	inventory_changed.emit(inventory, selected_slot)
	toast_requested.emit("Picked up: %s" % ITEM_DEFS[item_id]["name"], "good")
	return true


func has_item(item_id: String) -> bool:
	return inventory.has(item_id)


func remove_item(item_id: String) -> bool:
	var idx := inventory.find(item_id)
	if idx == -1:
		return false
	inventory.remove_at(idx)
	selected_slot = clampi(selected_slot, 0, max(0, inventory.size() - 1))
	inventory_changed.emit(inventory, selected_slot)
	return true


func get_selected_item() -> String:
	if inventory.is_empty():
		return ""
	selected_slot = clampi(selected_slot, 0, inventory.size() - 1)
	return inventory[selected_slot]


func select_slot(idx: int) -> void:
	if idx >= 0 and idx < MAX_SLOTS:
		selected_slot = idx
		inventory_changed.emit(inventory, selected_slot)


func damage_heart(reason: String, instant_ending: String = "") -> bool:
	if mode != Mode.PLAYING or _ending_fired:
		return false
	hearts = max(0, hearts - 1)
	hearts_changed.emit(hearts, max_hearts)
	if hearts <= 0:
		if instant_ending != "":
			trigger_ending(instant_ending)
		else:
			trigger_ending("caught_messy")
		return true
	toast_requested.emit("%s (%d heart%s left!)" % [reason, hearts, "" if hearts == 1 else "s"], "warn")
	return false


func build_dynamic_tags(ending_id: String) -> Array[String]:
	var tags: Array[String] = []
	if tv_on:
		tags.append("Left TV Blasting Cartoons")
	if shower_on:
		tags.append("Left Shower Running!")
	if mom_in_bathroom and bathroom_latched:
		tags.append("Mom Trapped in Bathroom")
	if sheru_trust >= 80.0:
		tags.append("Sheru's Best Friend")
	elif sheru_trust >= 45.0:
		tags.append("Snack Giver")
	if cooker_triggered_count > 0:
		tags.append("Cooker Whistle Prankster")
	if drawers_opened >= 5:
		tags.append("Curious Drawer Detective")
	elif drawers_opened <= 1 and ending_id in ["ladder_escape", "rope_escape", "good_kid_study"]:
		tags.append("Minimalist Genius")
	if noises_made <= 5:
		tags.append("Silent Ghost Mode")
	elif noises_made >= 18:
		tags.append("Chaos Maker")
	if chappals_dodged > 0:
		tags.append("Dodged %d Chappal%s!" % [chappals_dodged, "" if chappals_dodged == 1 else "s"])
	if window_rope_tied:
		tags.append("Bedsheet Tailor")
	if window_ladder_placed:
		tags.append("Ladder Pro")
	if study_fixed:
		tags.append("Fixed 28/100 Maths!")
	if elapsed_time > 0.0 and elapsed_time < 75.0:
		tags.append("Speedrunner (%.0fs)" % elapsed_time)
	if tags.is_empty():
		tags.append("Classic Rohan Moment")
	return tags


func trigger_ending(ending_id: String) -> void:
	if _ending_fired:
		return
	if not ENDINGS.has(ending_id):
		ending_id = "caught_messy"
	_ending_fired = true
	var info: Dictionary = ENDINGS[ending_id].duplicate(true)
	info["time"] = elapsed_time
	info["tags"] = build_dynamic_tags(ending_id)
	info["new_discovery"] = not discovered_endings.has(ending_id)
	info["discovered_count"] = discovered_endings.size() + (1 if info["new_discovery"] else 0)
	info["total_endings"] = ENDINGS.size()
	discovered_endings[ending_id] = true
	save_data()
	last_ending_payload = info
	set_mode(Mode.ENDING)
	ending_triggered.emit(info)


func load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		if parsed.has("discovered") and typeof(parsed["discovered"]) == TYPE_DICTIONARY:
			discovered_endings = parsed["discovered"]
		if parsed.has("difficulty"):
			difficulty = str(parsed["difficulty"])


func save_data() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({
		"discovered": discovered_endings,
		"difficulty": difficulty,
	}, "\t"))


func set_difficulty(diff: String) -> void:
	difficulty = "normal" if diff == "normal" else "cozy"
	save_data()


func format_time(sec: float) -> String:
	var total := int(max(0.0, sec))
	return "%02d:%02d" % [total / 60, total % 60]
