class_name Data
const VERSION := "3.1"
const BUILD := 5  # goes up with every update
const APK := 4  # the installed app this code was made for
const GUNS := {
	"Handgun": {"label": "Service Pistol", "anim": "pistol", "auto": false, "rate": 0.10, "dmg": 38.0, "mag": 15, "spread": 0.004, "kick": 1.0, "muzzle": Vector3(0.1038, 0.0238, 0), "palm": Vector3(-0.0295, -0.0266, -0.0148), "price": 0, "snd": "pistol", "mass": 1.0, "bolt": 0.0317, "bolt_at": Vector3(-0.0229, 0.0229, 0), "bolt_len": 0.0264, "eject": Vector3(0.0317, 0.0282, 0.0088), "holster": "hip", "zone": 0.10, "info": "Accurate sidearm. Always with you.", "sight": Vector3(-0.0194, 0.0312, 0), "sight_k": 0.62, "tip": "SuppP", "light": Vector3(0.0792, -0.0026, 0)},
	"Taser": {"label": "Taser", "anim": "pistol", "auto": false, "rate": 0.4, "dmg": 0.0, "mag": 1, "spread": 0.003, "kick": 0.3, "muzzle": Vector3(0.0903, 0.0155, 0), "palm": Vector3(-0.0321, -0.0209, -0.0110), "price": 0, "snd": "taser", "mass": 0.7, "range": 10.0, "holster": "hip", "zone": 0.10, "info": "Drops a suspect without killing. Then cuff them."},
	"Smg": {"label": "9mm Submachine Gun", "anim": "long", "auto": true, "rate": 0.075, "dmg": 25.0, "mag": 30, "spread": 0.008, "kick": 0.55, "muzzle": Vector3(0.3528, 0.0512, 0), "palm": Vector3(-0.0210, -0.0252, -0.0090), "price": 1800, "snd": "smg", "mass": 2.4, "bolt": 0.0462, "bolt_at": Vector3(0.231, 0.0848, -0.0202), "bolt_len": 0.0168, "eject": Vector3(0.1134, 0.0714, 0.0168), "holster": "back", "zone": 0.10, "info": "Fast fire for tight rooms.", "fore": Vector3(0.1848, 0.0454, 0), "run": Vector2(0.1596, 0.2604), "sight": Vector3(0.0588, 0.1025, 0), "tip": "Supp", "light": Vector3(0.2772, 0.0386, 0), "under": Vector3(0.231, 0.0386, 0)},
	"Rifle": {"label": "Patrol Carbine", "anim": "long", "auto": true, "rate": 0.092, "dmg": 36.0, "mag": 30, "spread": 0.004, "kick": 0.85, "muzzle": Vector3(0.4351, 0.0512, 0), "palm": Vector3(-0.0208, -0.0266, -0.0121), "price": 4200, "snd": "rifle", "mass": 3.4, "bolt": 0.0588, "bolt_at": Vector3(-0.037, 0.0764, 0), "bolt_len": 0.0168, "eject": Vector3(0.105, 0.0554, 0.0185), "holster": "back", "zone": 0.10, "info": "Strong at any range.", "fore": Vector3(0.2268, 0.0302, 0), "run": Vector2(0.1848, 0.3024), "sight": Vector3(0.0504, 0.0815, 0), "iron": Vector3(-0.0042, 0.0815, 0), "tip": "Supp", "light": Vector3(0.3024, 0.026, 0), "under": Vector3(0.2436, 0.026, 0)},
	"Ak": {"label": "AK Rifle", "anim": "long", "auto": true, "rate": 0.100, "dmg": 42.0, "mag": 30, "spread": 0.007, "kick": 1.05, "muzzle": Vector3(0.5309, 0.0244, 0), "palm": Vector3(-0.0231, -0.0342, -0.0156), "price": 3600, "snd": "rifle", "mass": 3.7, "bolt": 0.0672, "bolt_at": Vector3(0.1428, 0.037, 0.0319), "bolt_len": 0.0168, "eject": Vector3(0.1176, 0.0386, 0.0168), "holster": "back", "zone": 0.10, "info": "Hits hard, climbs hard. The Vipers love it.", "fore": Vector3(0.2268, 0.0118, 0), "run": Vector2(0.1974, 0.2814), "sight": Vector3(0.0252, 0.0538, 0), "tip": "Supp", "light": Vector3(0.336, 0.0084, 0), "under": Vector3(0.252, 0.0017, 0)},
	"Pump": {"label": "Pump Shotgun", "anim": "long", "auto": false, "rate": 0.30, "dmg": 17.0, "pellets": 9, "mag": 7, "spread": 0.034, "kick": 2.4, "muzzle": Vector3(0.5594, 0.0336, 0), "palm": Vector3(-0.0155, -0.0341, -0.0176), "price": 3000, "snd": "shotgun", "mass": 3.3, "bolt": 0.0714, "eject": Vector3(0.126, 0.0302, 0.0168), "holster": "back", "zone": 0.12, "info": "Pull the grip back and shove it forward after every shot.", "fore": Vector3(0.3024, -0.0084, 0), "run": Vector2(0.2814, 0.3822), "sight": Vector3(0.1008, 0.0437, 0), "light": Vector3(0.504, -0.0067, 0)},
	"Shotgun": {"label": "Sawn-off Shotgun", "anim": "shotgun", "auto": false, "rate": 0.16, "dmg": 18.0, "pellets": 9, "mag": 2, "spread": 0.055, "kick": 2.7, "muzzle": Vector3(0.3027, 0.0206, 0), "palm": Vector3(-0.0517, -0.0296, -0.0091), "price": 2600, "snd": "shotgun", "mass": 2.2, "holster": "back", "zone": 0.12, "info": "Two barrels. Break it open to reload.", "fore": Vector3(0.1376, -0.0069, 0), "run": Vector2(0.0774, 0.172)},
	"Revolver": {"label": "Magnum Revolver", "anim": "revolver", "auto": false, "rate": 0.22, "dmg": 92.0, "mag": 6, "spread": 0.003, "kick": 2.2, "muzzle": Vector3(0.1376, 0.0361, 0), "palm": Vector3(-0.0406, -0.0287, -0.0134), "price": 2200, "snd": "magnum", "mass": 1.4, "holster": "hip", "zone": 0.10, "info": "Six rounds. One is usually enough.", "sight": Vector3(0.031, 0.0451, 0), "sight_k": 0.62},
}
# things that bolt on: slot -> [id, name, price]
const FIT := {
	"sight": [["", "Iron sights", 0], ["Dot", "Red dot", 300], ["Holo", "Holographic", 500], ["Scope", "Tube sight", 450]],
	"tip": [["", "Bare muzzle", 0], ["on", "Suppressor", 700]],
	"under": [["", "No grip", 0], ["GripV", "Vertical grip", 250], ["GripA", "Tactical grip", 250]],
	"light": [["", "No light", 0], ["Light", "Light + laser", 350]],
}
# paint: name, colour, second colour (camo) or null
const PAINT := [["Factory", null, null], ["Black", Color(0.018, 0.018, 0.020), null], ["Desert tan", Color(0.33, 0.235, 0.135), null], ["Olive", Color(0.095, 0.115, 0.055), null], ["Wolf grey", Color(0.20, 0.21, 0.22), null], ["Arctic", Color(0.62, 0.64, 0.66), null], ["Police blue", Color(0.025, 0.07, 0.24), null], ["Crimson", Color(0.30, 0.012, 0.015), null], ["Gold", Color(0.62, 0.38, 0.07), null], ["Woodland", Color(0.085, 0.10, 0.045), Color(0.035, 0.028, 0.018)], ["Desert camo", Color(0.36, 0.27, 0.165), Color(0.17, 0.105, 0.055)], ["Urban camo", Color(0.28, 0.29, 0.30), Color(0.035, 0.037, 0.042)], ["Snow camo", Color(0.62, 0.65, 0.68), Color(0.20, 0.22, 0.24)], ["Viper", Color(0.03, 0.24, 0.06), Color(0.012, 0.02, 0.012)]]
static func shells(g: String) -> bool:
	return g in ["Shotgun", "Pump"]
static func scatter(g: String) -> bool:
	return GUNS.get(g, {}).get("pellets", 1) > 1
const MELEE := {
	"Baton": {"label": "Baton", "anim": "baton", "dmg": 20.0, "stun": true, "mass": 0.9, "tip": Vector3(0.40, 0, 0), "base": Vector3(0.05, 0, 0), "price": 0, "info": "Knocks suspects down so you can cuff them."},
	"Knife": {"label": "Combat Knife", "anim": "knife", "dmg": 44.0, "blade": true, "mass": 0.4, "tip": Vector3(-0.045, 0.17, 0), "base": Vector3(-0.045, 0.02, 0), "price": 500, "info": "Quiet. Nobody hears it."},
	"Bat": {"label": "Baseball Bat", "anim": "bat", "dmg": 40.0, "mass": 1.4, "tip": Vector3(-0.042, 0.62, 0), "base": Vector3(-0.042, 0.15, 0), "price": 400, "info": "Slow, heavy swing."},
	"Crowbar": {"label": "Crowbar", "anim": "bat", "dmg": 38.0, "mass": 1.8, "tip": Vector3(-0.08, 0.40, 0), "base": Vector3(-0.08, 0.08, 0), "price": 450, "info": "Swings hard."},
}
const KINDS := {
	"thug": {"name": "Vipers thug", "gun": "Handgun", "hp": 90.0, "aim": 0.055, "brave": 0.35, "speed": 3.4, "cash": 60},
	"runner": {"name": "Knife man", "gun": "Knife", "hp": 80.0, "aim": 0.0, "brave": 0.55, "speed": 4.6, "cash": 50},
	"bruiser": {"name": "Bruiser", "gun": "Bat", "hp": 170.0, "aim": 0.0, "brave": 0.75, "speed": 4.0, "cash": 80},
	"gunman": {"name": "SMG gunman", "gun": "Smg", "hp": 100.0, "aim": 0.06, "brave": 0.5, "speed": 3.6, "cash": 90},
	"rifleman": {"name": "Rifleman", "gun": "Ak", "hp": 110.0, "aim": 0.042, "brave": 0.6, "speed": 3.5, "cash": 120},
	"shotgunner": {"name": "Shotgunner", "gun": "Pump", "hp": 125.0, "aim": 0.055, "brave": 0.65, "speed": 3.8, "cash": 110, "close": true},
	"heavy": {"name": "Armoured heavy", "gun": "Rifle", "hp": 160.0, "armor": 130.0, "aim": 0.045, "brave": 0.95, "speed": 2.8, "cash": 220, "vest": true},
	"drax": {"name": "M. Drax", "gun": "Shotgun", "hp": 260.0, "armor": 120.0, "aim": 0.045, "brave": 0.7, "speed": 3.8, "cash": 800, "vest": true, "boss": true},
	"rook": {"name": "J. \"Two-Tap\" Rook", "gun": "Revolver", "hp": 260.0, "armor": 60.0, "aim": 0.03, "brave": 0.65, "speed": 4.0, "cash": 900, "boss": true},
	"kane": {"name": "\"Viper\" Kane", "gun": "Rifle", "hp": 380.0, "armor": 180.0, "aim": 0.032, "brave": 0.8, "speed": 3.8, "cash": 2500, "vest": true, "boss": true},
	"driver": {"name": "the getaway driver", "gun": "Handgun", "hp": 130.0, "aim": 0.05, "brave": 0.45, "speed": 4.4, "cash": 400},
	"swat": {"name": "Officer", "gun": "Rifle", "hp": 340.0, "armor": 160.0, "aim": 0.05, "brave": 1.0, "speed": 4.3, "cash": 0},
	"civ": {"name": "Hostage", "gun": "", "hp": 70.0, "aim": 0.0, "brave": 0.0, "speed": 3.4, "cash": 0},
}
# who can play each part, and how likely they are to hide their face
# officer: name, colour (null = as issued)
const LOOK := {
	"uni": ["Uniform", [["Navy", null], ["Black", Color(0.008, 0.008, 0.009)], ["Olive", Color(0.055, 0.065, 0.030)], ["Tan", Color(0.23, 0.165, 0.095)], ["Grey", Color(0.075, 0.08, 0.088)], ["Royal blue", Color(0.012, 0.045, 0.19)], ["Maroon", Color(0.10, 0.010, 0.014)], ["White", Color(0.50, 0.51, 0.52)]]],
	"vest": ["Vest and belt", [["Black", null], ["Olive", Color(0.050, 0.060, 0.028)], ["Tan", Color(0.22, 0.155, 0.085)], ["Grey", Color(0.09, 0.095, 0.10)], ["Navy", Color(0.012, 0.022, 0.06)], ["Red", Color(0.22, 0.012, 0.012)]]],
	"glove": ["Gloves", [["Tan and grey", null], ["Black", Color(0.012, 0.012, 0.013)], ["Olive", Color(0.055, 0.065, 0.035)], ["Desert", Color(0.26, 0.18, 0.10)], ["White", Color(0.45, 0.46, 0.47)], ["Red", Color(0.28, 0.014, 0.014)], ["Blue", Color(0.014, 0.05, 0.24)], ["Hi-vis", Color(0.42, 0.55, 0.02)]]],
	"skin": ["Skin", [["Light", null], ["Fair", Color(1.12, 1.10, 1.08)], ["Tan", Color(0.74, 0.66, 0.58)], ["Brown", Color(0.46, 0.36, 0.29)], ["Dark", Color(0.24, 0.17, 0.13)]]],
}
const CARS := {"Police": "Police cruiser", "Swat": "Armoured truck", "Ambulance": "Ambulance", "SedanSilver": "Silver sedan", "SedanGreen": "Green sedan", "SedanBlack": "Muscle car", "SedanRed": "Red pickup coupe", "Wagon": "Station wagon", "Pickup": "Off-road pickup", "Van": "Van"}
const CAST := {
	"thug": ["Male_Adult_18", "Male_Adult_20", "Male_Adult_07", "Male_Adult_09", "Male_Adult_11", "Male_Adult_16", "Male_Adult_10", "Male_Adult_17", "Male_Adult_12", "Male_Adult_06"],
	"runner": ["Male_Adult_10", "Male_Adult_17", "Male_Adult_18", "Male_Adult_04", "Male_Adult_06"],
	"bruiser": ["Delivery_Male_01", "Male_Adult_05", "Male_Adult_11", "Male_Adult_12"],
	"gunman": ["Male_Adult_07", "Male_Adult_09", "Male_Adult_20", "Male_Adult_18", "Male_Adult_12"],
	"rifleman": ["Male_Adult_11", "Male_Adult_09", "Male_Adult_20", "Male_Adult_16"],
	"shotgunner": ["Delivery_Male_01", "Male_Adult_05", "Male_Adult_07", "Male_Adult_17"],
	"heavy": ["Military_Male_03", "Military_Male_05"],
	"drax": ["Business_Male_05"], "rook": ["Business_Male_03"], "kane": ["Business_Male_01"],
	"civ": ["Female_Adult_01", "Female_Adult_03", "Female_Adult_05", "Female_Adult_07", "Female_Adult_08", "Female_Adult_09", "Business_Female_01", "Medical_Female_02", "Business_Male_06", "Male_Adult_02", "Male_Adult_13", "Male_Adult_14"],
	"swat": ["Police_Male_02"], "cop": ["Police_Male_06", "Police_Male_07", "Police_Male_03", "Police_Male_04", "Police_Male_01"],
}
const VEIL := {"thug": 0.45, "runner": 0.35, "gunman": 0.55, "rifleman": 0.8, "shotgunner": 0.4, "bruiser": 0.2, "heavy": 1.0}
const VEIL_C := [Vector3(0.012, 0.012, 0.014), Vector3(0.012, 0.012, 0.014), Vector3(0.03, 0.045, 0.02), Vector3(0.10, 0.01, 0.012), Vector3(0.05, 0.045, 0.04)]
const MAPS := {
	"Downtown": {"title": "Downtown", "sky": Vector3(0.50, 0.50, 0.78), "low": Vector3(1.0, 0.60, 0.46), "sun": Vector3(-0.75, 0.30, 0.35), "sun_c": Vector3(1, 0.60, 0.36), "fog": Vector3(0.24, 0.175, 0.20), "fog_d": 0.0042, "power": 1.4, "amb": "night", "city": 1},
	"Hub": {"title": "Precinct 17 Yard", "sky": Vector3(0.62, 0.60, 0.82), "low": Vector3(1.0, 0.62, 0.46), "sun": Vector3(-0.75, 0.32, 0.35), "sun_c": Vector3(1, 0.62, 0.36), "fog": Vector3(0.26, 0.19, 0.20), "fog_d": 0.0060, "power": 1.15, "amb": "room", "city": 1},
	"CityBlock": {"title": "Fifth & Harbor", "sky": Vector3(0.263, 0.315, 0.595), "low": Vector3(0.77, 0.455, 0.438), "sun": Vector3(0.45, 0.62, 0.35), "sun_c": Vector3(0.55, 0.66, 1), "fog": Vector3(0.075, 0.075, 0.125), "fog_d": 0.013, "power": 1.9, "wet": 1.0, "amb": "night", "city": 1},
	"PoliceStation": {"title": "Precinct 17", "sky": Vector3(0.35, 0.3, 0.45), "low": Vector3(1.06, 0.562, 0.325), "sun": Vector3(-0.75, 0.32, 0.35), "sun_c": Vector3(1, 0.55, 0.28), "fog": Vector3(0.3, 0.18, 0.15), "fog_d": 0.010, "power": 1.3, "amb": "room", "city": 1},
	"Warehouse": {"title": "Harlow Freight", "sky": Vector3(0.306, 0.425, 0.68), "low": Vector3(0.612, 0.663, 0.816), "sun": Vector3(0.3, 0.7, 0.5), "sun_c": Vector3(0.6, 0.72, 1), "fog": Vector3(0.07, 0.085, 0.115), "fog_d": 0.011, "power": 1.9, "amb": "room", "city": 1},
	"Docks": {"title": "Harbor Pier 9", "sky": Vector3(0.288, 0.448, 0.672), "low": Vector3(0.64, 0.752, 0.864), "sun": Vector3(-0.4, 0.55, -0.5), "sun_c": Vector3(0.62, 0.78, 1), "fog": Vector3(0.1, 0.135, 0.17), "fog_d": 0.012, "power": 1.9, "wet": 0.7, "amb": "sea", "city": 1},
	"Subway": {"title": "5th Ave Station", "sky": Vector3(0.05, 0.06, 0.09), "low": Vector3(0.08, 0.08, 0.1), "sun": Vector3(0.2, 0.9, 0.2), "sun_c": Vector3(0, 0, 0), "fog": Vector3(0.05, 0.057, 0.065), "fog_d": 0.014, "power": 2, "amb": "room", "city": 0},
	"Nightclub": {"title": "The Viper Room", "sky": Vector3(0.192, 0.128, 0.416), "low": Vector3(0.576, 0.208, 0.48), "sun": Vector3(0.4, 0.6, 0.4), "sun_c": Vector3(0.55, 0.55, 1), "fog": Vector3(0.085, 0.045, 0.11), "fog_d": 0.018, "power": 2, "wet": 1.0, "amb": "club", "city": 1},
	"Motel": {"title": "Starlite Motel", "sky": Vector3(0.276, 0.253, 0.483), "low": Vector3(1.15, 0.506, 0.322), "sun": Vector3(-0.8, 0.26, 0.3), "sun_c": Vector3(1, 0.5, 0.26), "fog": Vector3(0.36, 0.18, 0.18), "fog_d": 0.0075, "power": 1.4, "amb": "night", "city": 0},
	"Mansion": {"title": "Kane Estate", "sky": Vector3(0.216, 0.252, 0.54), "low": Vector3(0.504, 0.45, 0.648), "sun": Vector3(0.5, 0.6, 0.45), "sun_c": Vector3(0.62, 0.7, 1), "fog": Vector3(0.08, 0.08, 0.14), "fog_d": 0.010, "power": 1.9, "amb": "night", "city": 1},
}
const RAID := {"map": "Warehouse", "title": "Random Raid", "pay": 1400, "raid": true, "brief": "Dispatch picks the place, the crew and the job, and it's never the same twice. Half the time somebody cut the power, so bring your torch.", "enemies": {}, "goals": [{"t": "clear"}]}
const RAIDS := ["No-Knock Warrant", "Shots Fired", "Tip Line", "Midnight Service", "Cold Entry", "Snake Pit", "Last Call", "Bad Lease"]
const MISSIONS := [
	{"map": "Motel", "title": "Room Service", "pay": 700, "brief": "A Vipers crew is cooking in the Starlite Motel. Go door to door. Shout, and some of them will give up. An arrest pays double.", "enemies": {"thug": 5, "runner": 2}, "goals": [{"t": "clear"}]},
	{"map": "CityBlock", "title": "First City Bank", "pay": 1100, "brief": "Armed robbery on Fifth. The crew is inside with staff on the floor. Get the hostages free before you do anything loud.", "enemies": {"thug": 5, "gunman": 2, "shotgunner": 1}, "civs": 4, "goals": [{"t": "rescue", "n": 3}, {"t": "clear"}], "wave": {"at": 75.0, "enemies": {"runner": 2, "thug": 2}}},
	{"map": "Subway", "title": "Last Train", "pay": 1300, "brief": "They planted charges on the platform at 5th Ave Station. Find each one and cut it before the timer runs out.", "enemies": {"thug": 4, "gunman": 3, "bruiser": 2}, "civs": 3, "goals": [{"t": "defuse", "n": 3, "time": 300.0}, {"t": "clear"}]},
	{"map": "Warehouse", "title": "Harlow Freight", "pay": 1500, "brief": "Drax runs the Vipers' guns out of this warehouse. Take the ledgers and take Drax. Alive if you can.", "enemies": {"thug": 3, "gunman": 3, "rifleman": 2, "shotgunner": 1, "drax": 1}, "goals": [{"t": "collect", "n": 3, "item": "EvidenceBag", "label": "gun ledgers"}, {"t": "arrest", "kind": "drax"}]},
	{"map": "Nightclub", "title": "The Viper Room", "pay": 1700, "brief": "Rook holds court in the VIP lounge. Go through the front. Civilians are still inside, so watch your fire.", "enemies": {"thug": 3, "bruiser": 2, "gunman": 3, "shotgunner": 1, "rook": 1}, "civs": 4, "goals": [{"t": "arrest", "kind": "rook"}, {"t": "rescue", "n": 3}]},
	{"map": "Docks", "title": "Crimson Tide", "pay": 2000, "brief": "A freighter loaded with Vipers cash sails tonight. Board her, recover the money and shut the pier down.", "enemies": {"thug": 2, "gunman": 3, "rifleman": 3, "runner": 2, "heavy": 1}, "goals": [{"t": "collect", "n": 4, "item": "MoneyBag", "label": "cash bags"}, {"t": "clear"}], "wave": {"at": 100.0, "enemies": {"gunman": 2, "bruiser": 1}}},
	{"map": "PoliceStation", "title": "Hold the Line", "pay": 2400, "brief": "Kane sent everyone he has to break Rook and Drax out of Precinct 17. Lock it down and hold until backup arrives.", "enemies": {"thug": 2, "gunman": 2}, "goals": [{"t": "hold", "time": 180.0}], "stream": {"every": 13.0, "max": 6, "mix": {"thug": 3.0, "runner": 2.0, "gunman": 3.0, "bruiser": 1.0, "shotgunner": 2.0, "rifleman": 1.0, "heavy": 0.6}}},
	{"map": "Mansion", "title": "Kane Estate", "pay": 5000, "brief": "This is where it ends. Kane is somewhere in the house with his best people around him. Bring him in, or bring him down.", "enemies": {"gunman": 3, "rifleman": 4, "shotgunner": 2, "heavy": 1, "kane": 1}, "goals": [{"t": "arrest", "kind": "kane"}, {"t": "clear"}]},
	{"map": "Hub", "title": "Hot Pursuit", "pay": 1500, "brief": "A Vipers van is running the loop outside the yard. Take a cruiser, chase it down, and ram it or shoot it until it stops.", "enemies": {}, "goals": [{"t": "chase"}]},
	{"map": "Downtown", "title": "Eye in the Sky", "pay": 3200, "brief": "Vipers hit an armoured van and they're tearing through downtown. Hang out of Air One's door and shoot the truck up, then land, take a cruiser and finish it on the ground.", "enemies": {}, "goals": [{"t": "heli", "time": 130.0}, {"t": "pursue"}, {"t": "catch"}]},
]
# what each loose object does: heal, armor, cash, nade ...
const PICKUPS := {
	"Medkit": {"label": "Medkit", "heal": 60}, "Bandage": {"label": "Bandage", "heal": 25}, "PillBottle": {"label": "Painkillers", "heal": 20}, "Adrenaline": {"label": "Adrenaline", "heal": 15, "slow": 6.0}, "EnergyDrink": {"label": "Energy drink", "heal": 10}, "Coffee": {"label": "Coffee", "heal": 10}, "DonutBox": {"label": "Donuts", "heal": 30},
	"BodyArmor": {"label": "Body armour", "armor": 60, "mass": 4.0}, "RiotShield": {"label": "Riot shield", "mass": 5.0},
	"AmmoBox": {"label": "Ammo box", "ammo": 3, "mass": 2.0}, "MagRifle": {"label": "Rifle mags", "ammo": 2}, "MagPistol": {"label": "Pistol mags", "ammo": 2},
	"FragGrenade": {"label": "Frag grenade", "nade": "frag"}, "Flashbang": {"label": "Flashbang", "nade": "flash"}, "SmokeGrenade": {"label": "Smoke grenade", "nade": "smoke"}, "Molotov": {"label": "Molotov", "nade": "molotov"}, "GasCan": {"label": "Gas can", "boom": true, "mass": 5.0}, "BreachCharge": {"label": "Breach charge", "nade": "breach"},
	"MoneyBag": {"label": "Cash bag", "cash": 400, "mass": 4.0}, "CashStack": {"label": "Seized cash", "cash": 120}, "CashPile": {"label": "Seized cash", "cash": 250}, "GoldBar": {"label": "Gold bar", "cash": 500, "mass": 6.0}, "Briefcase": {"label": "Briefcase", "cash": 300, "mass": 3.0}, "EvidenceBag": {"label": "Evidence", "cash": 100}, "Watch": {"label": "Stolen watch", "cash": 90}, "Necklace": {"label": "Stolen necklace", "cash": 140}, "Wallet": {"label": "Wallet", "cash": 40}, "Phone": {"label": "Burner phone", "cash": 60}, "BurnerRadio": {"label": "Burner radio", "cash": 60}, "UsbDrive": {"label": "USB drive", "cash": 150}, "Laptop": {"label": "Laptop", "cash": 160, "mass": 2.0}, "Keycard": {"label": "Keycard", "cash": 50}, "Keys": {"label": "Keys", "cash": 30}, "Lockpicks": {"label": "Lockpicks", "cash": 40}, "Toolbox": {"label": "Toolbox", "cash": 40, "mass": 5.0}, "SpikeStrip": {"label": "Spike strip", "mass": 3.0},
}
