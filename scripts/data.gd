class_name Data
const VERSION := "4.1.1"
const BUILD := 10  # goes up with every update
const APK := 4  # the installed app this code was made for
const GUNS := {
	"Handgun": {"label": "Service Pistol", "anim": "pistol", "auto": false, "rate": 0.10, "dmg": 38.0, "mag": 15, "spread": 0.004, "kick": 1.0, "muzzle": Vector3(0.1038, 0.0238, 0), "palm": Vector3(-0.0276, -0.0289, 0.0000), "price": 0, "snd": "g_ppq", "mass": 1.0, "bolt": 0.0317, "bolt_at": Vector3(-0.0229, 0.0229, 0), "bolt_len": 0.0264, "eject": Vector3(0.0317, 0.0282, 0.0088), "holster": "hip", "zone": 0.10, "grip_mag": true, "info": "Accurate sidearm. Always with you.", "sight": Vector3(-0.0194, 0.0312, 0), "sight_k": 0.62, "tip": "SuppP", "light": Vector3(0.0792, -0.0026, 0)},
	"Taser": {"label": "Taser", "anim": "pistol", "auto": false, "rate": 0.4, "dmg": 0.0, "mag": 1, "spread": 0.003, "kick": 0.3, "muzzle": Vector3(0.0903, 0.0155, 0), "palm": Vector3(-0.0306, -0.0259, 0.0000), "price": 0, "snd": "taser", "mass": 0.7, "range": 10.0, "holster": "hip", "zone": 0.10, "info": "Drops a suspect without killing. Then cuff them."},
	"Smg": {"label": "9mm SMG", "anim": "long", "auto": true, "rate": 0.075, "dmg": 25.0, "mag": 30, "spread": 0.008, "kick": 0.55, "muzzle": Vector3(0.3528, 0.0512, 0), "palm": Vector3(-0.0238, -0.0254, 0.0000), "price": 1800, "snd": "g_smg", "mass": 2.4, "bolt": 0.0462, "bolt_at": Vector3(0.231, 0.0848, -0.0202), "bolt_len": 0.0168, "eject": Vector3(0.1134, 0.0714, 0.0168), "holster": "back", "zone": 0.10, "fall": [1.15, 70.0, 0.5, 1.0], "info": "Fast fire for tight rooms.", "fore": Vector3(0.1848, 0.0454, 0), "run": Vector2(0.1596, 0.2604), "sight": Vector3(0.0588, 0.1025, 0), "tip": "Supp", "light": Vector3(0.2772, 0.0386, 0), "under": Vector3(0.231, 0.0386, 0)},
	"Rifle": {"label": "Patrol Carbine", "anim": "long", "auto": true, "rate": 0.092, "dmg": 36.0, "mag": 30, "spread": 0.004, "kick": 0.85, "muzzle": Vector3(0.4351, 0.0512, 0), "palm": Vector3(-0.0269, -0.0302, 0.0000), "price": 4200, "snd": "g_ar", "mass": 3.4, "bolt": 0.0588, "bolt_at": Vector3(-0.037, 0.0764, 0), "bolt_len": 0.0168, "eject": Vector3(0.105, 0.0554, 0.0185), "holster": "back", "zone": 0.10, "case": "case7", "pen": true, "info": "Strong at any range.", "fore": Vector3(0.2268, 0.0302, 0), "run": Vector2(0.1848, 0.3024), "sight": Vector3(0.0504, 0.0815, 0), "iron": Vector3(-0.0042, 0.0815, 0), "tip": "Supp", "light": Vector3(0.3024, 0.026, 0), "under": Vector3(0.2436, 0.026, 0)},
	"Ak": {"label": "AK Rifle", "anim": "long", "auto": true, "rate": 0.100, "dmg": 42.0, "mag": 30, "spread": 0.007, "kick": 1.05, "muzzle": Vector3(0.5309, 0.0244, 0), "palm": Vector3(-0.0196, -0.0299, 0.0000), "price": 3600, "snd": "g_ak", "mass": 3.7, "bolt": 0.0672, "bolt_at": Vector3(0.1428, 0.037, 0.0319), "bolt_len": 0.0168, "eject": Vector3(0.1176, 0.0386, 0.0168), "holster": "back", "zone": 0.10, "case": "case7", "pen": true, "info": "Hits hard, climbs hard. The Vipers love it.", "fore": Vector3(0.2268, 0.0118, 0), "run": Vector2(0.1974, 0.2814), "sight": Vector3(0.0252, 0.0538, 0), "tip": "Supp", "light": Vector3(0.336, 0.0084, 0), "under": Vector3(0.252, 0.0017, 0)},
	"Pump": {"label": "Pump Shotgun", "anim": "long", "auto": false, "rate": 0.30, "dmg": 17.0, "pellets": 9, "mag": 7, "spread": 0.034, "kick": 2.4, "muzzle": Vector3(0.5594, 0.0336, 0), "palm": Vector3(-0.0130, -0.0339, 0.0000), "price": 3000, "snd": "g_pump", "mass": 3.3, "bolt": 0.0714, "eject": Vector3(0.126, 0.0302, 0.0168), "holster": "back", "zone": 0.12, "case": "shell", "fall": [1.25, 30.0, 0.2, 1.1], "info": "Pull the grip back and shove it forward after every shot.", "fore": Vector3(0.3024, -0.0084, 0), "run": Vector2(0.2814, 0.3822), "sight": Vector3(0.1008, 0.0437, 0), "light": Vector3(0.504, -0.0067, 0)},
	"Shotgun": {"label": "Sawn-off Shotgun", "anim": "shotgun", "auto": false, "rate": 0.16, "dmg": 18.0, "pellets": 9, "mag": 2, "spread": 0.055, "kick": 2.7, "muzzle": Vector3(0.3027, 0.0206, 0), "palm": Vector3(-0.0517, -0.0296, -0.0091), "price": 2600, "snd": "g_sawn", "mass": 2.2, "holster": "back", "zone": 0.12, "case": "shell", "fall": [1.25, 22.0, 0.15, 1.1], "info": "Two barrels. Break it open to reload.", "fore": Vector3(0.1376, -0.0069, 0), "run": Vector2(0.0774, 0.172)},
	"Revolver": {"label": "Magnum Revolver", "anim": "revolver", "auto": false, "rate": 0.22, "dmg": 92.0, "mag": 6, "spread": 0.003, "kick": 2.2, "muzzle": Vector3(0.1376, 0.0361, 0), "palm": Vector3(-0.0372, -0.0334, 0.0000), "price": 2200, "snd": "g_revolver", "mass": 1.4, "holster": "hip", "zone": 0.10, "pen": true, "info": "Six rounds. One is usually enough.", "sight": Vector3(0.031, 0.0451, 0), "sight_k": 0.62},
	"Colt": {"label": "Colt .45", "anim": "pistol", "auto": false, "rate": 0.13, "dmg": 50.0, "mag": 8, "spread": 0.0035, "kick": 1.35, "muzzle": Vector3(0.1417, 0.0229, 0), "palm": Vector3(-0.0162, -0.0273, 0.0000), "price": 900, "snd": "g_colt", "mass": 1.1, "bolt": 0.036, "bolt_at": Vector3(-0.005, 0.022, 0), "bolt_len": 0.026, "eject": Vector3(0.045, 0.030, 0.008), "holster": "hip", "zone": 0.10, "grip_mag": true, "info": "Eight big slow rounds. Old, loved, loud.", "tip": "SuppP"},
	"Eagle": {"label": "Desert Eagle", "anim": "pistol", "auto": false, "rate": 0.20, "dmg": 82.0, "mag": 8, "spread": 0.0035, "kick": 2.3, "muzzle": Vector3(0.1772, 0.0241, 0), "palm": Vector3(-0.0219, -0.0310, 0.0000), "price": 2800, "snd": "g_eagle", "mass": 1.8, "bolt": 0.040, "bolt_at": Vector3(0.010, 0.024, 0), "bolt_len": 0.030, "eject": Vector3(0.040, 0.034, 0.010), "holster": "hip", "zone": 0.10, "grip_mag": true, "pen": true, "info": "Fifty calibre hand cannon. Hold on with both hands.", "sight": Vector3(0.085, 0.0350, 0), "sight_k": 0.62, "light": Vector3(0.105, -0.0085, 0)},
	"Tec9": {"label": "Tec-9", "anim": "pistol", "auto": true, "rate": 0.066, "dmg": 21.0, "mag": 32, "spread": 0.015, "kick": 0.62, "muzzle": Vector3(0.2180, 0.0154, 0), "palm": Vector3(-0.0259, -0.0378, 0.0000), "price": 1500, "snd": "g_tec", "mass": 1.5, "bolt": 0.050, "bolt_at": Vector3(0.085, 0.034, 0), "bolt_len": 0.020, "eject": Vector3(0.060, 0.036, 0.016), "holster": "hip", "zone": 0.10, "fall": [1.15, 45.0, 0.4, 1.0], "info": "Sprays from the hip and fits on it too.", "fore": Vector3(0.088, -0.040, 0), "run": Vector2(0.080, 0.096), "tip": "SuppP"},
	"Vector": {"label": "Vector SMG", "anim": "long", "auto": true, "rate": 0.050, "dmg": 24.0, "mag": 33, "spread": 0.007, "kick": 0.32, "muzzle": Vector3(0.2962, -0.0200, 0), "palm": Vector3(-0.0058, -0.0264, 0.0000), "price": 4000, "snd": "g_vector", "mass": 2.6, "bolt": 0.050, "bolt_at": Vector3(0.200, -0.006, -0.022), "bolt_len": 0.024, "eject": Vector3(0.110, 0.004, 0.020), "holster": "back", "zone": 0.10, "fall": [1.15, 60.0, 0.45, 1.0], "info": "Twenty rounds a second and hardly any climb.", "fore": Vector3(0.2305, -0.068, 0), "run": Vector2(0.226, 0.236), "sight": Vector3(0.080, 0.0230, 0), "tip": "Supp"},
	"Scar": {"label": "SCAR Battle Rifle", "anim": "long", "auto": true, "rate": 0.104, "dmg": 48.0, "mag": 20, "spread": 0.0035, "kick": 1.05, "muzzle": Vector3(0.5245, 0.0507, 0), "palm": Vector3(-0.0139, -0.0268, 0.0000), "price": 5200, "snd": "g_scar", "mass": 3.6, "bolt": 0.055, "bolt_at": Vector3(0.199, 0.074, -0.020), "bolt_len": 0.016, "eject": Vector3(0.110, 0.052, 0.022), "holster": "back", "zone": 0.10, "case": "case7", "pen": true, "info": "Heavy rounds that go through people and doors.", "fore": Vector3(0.240, 0.026, 0), "run": Vector2(0.185, 0.300), "sight": Vector3(0.060, 0.0880, 0), "tip": "Supp", "light": Vector3(0.300, 0.0190, 0), "under": Vector3(0.250, 0.0190, 0)},
	"Dmr": {"label": "Marksman Rifle", "anim": "long", "auto": false, "rate": 0.15, "dmg": 74.0, "mag": 20, "spread": 0.0012, "kick": 1.45, "muzzle": Vector3(0.5339, 0.0351, 0), "palm": Vector3(-0.0114, -0.0271, 0.0000), "price": 6000, "snd": "g_dmr", "mass": 4.2, "bolt": 0.055, "bolt_at": Vector3(-0.020, 0.055, 0), "bolt_len": 0.016, "eject": Vector3(0.110, 0.042, 0.018), "holster": "back", "zone": 0.10, "case": "case7", "pen": true, "fall": [1.1, 400.0, 0.8, 1.0], "info": "Working 4x scope. Put your eye right up to it.", "fore": Vector3(0.240, 0.014, 0), "run": Vector2(0.185, 0.330), "tip": "Supp", "light": Vector3(0.340, 0.0100, 0), "under": Vector3(0.250, 0.0100, 0), "zoom": {"at": Vector3(-0.0585, 0.0951, 0), "r": 0.0165, "fov": 9.0}},
	"Sniper": {"label": "Bolt-action Sniper", "anim": "long", "auto": false, "manual": true, "rate": 0.30, "dmg": 190.0, "mag": 5, "spread": 0.0003, "kick": 3.0, "muzzle": Vector3(0.7117, 0.0317, 0), "palm": Vector3(-0.0136, -0.0306, 0.0000), "price": 7500, "snd": "g_sniper", "mass": 5.4, "bolt": 0.055, "bolt_at": Vector3(0.040, 0.006, 0.036), "bolt_len": 0.014, "eject": Vector3(0.110, 0.036, 0.012), "holster": "back", "zone": 0.10, "case": "case7", "pen": true, "fall": [1.0, 1000.0, 1.0, 1.0], "info": "One shot, one bolt pull. Working 8x scope.", "fore": Vector3(0.240, -0.004, 0), "run": Vector2(0.175, 0.320), "zoom": {"at": Vector3(-0.0050, 0.0755, 0), "r": 0.0125, "fov": 4.6}},
	"Lmg": {"label": "M249 Machine Gun", "anim": "long", "auto": true, "rate": 0.074, "dmg": 35.0, "mag": 100, "spread": 0.010, "kick": 0.80, "muzzle": Vector3(0.5392, 0.0390, 0), "palm": Vector3(-0.0054, -0.0295, 0.0000), "price": 9000, "snd": "g_lmg", "mass": 6.8, "bolt": 0.070, "bolt_at": Vector3(0.060, 0.040, 0.022), "bolt_len": 0.024, "eject": Vector3(0.110, 0.020, 0.030), "holster": "back", "zone": 0.10, "case": "case7", "pen": true, "info": "A hundred rounds in the box. Lean into it.", "fore": Vector3(0.250, -0.018, 0), "run": Vector2(0.200, 0.300), "sight": Vector3(0.045, 0.0655, 0), "under": Vector3(0.240, -0.0200, 0)},
	"Auto12": {"label": "Auto Shotgun", "anim": "long", "auto": false, "rate": 0.20, "dmg": 15.5, "pellets": 9, "mag": 7, "spread": 0.036, "kick": 2.3, "muzzle": Vector3(0.5624, 0.0290, 0), "palm": Vector3(-0.0124, -0.0404, 0.0000), "price": 4800, "snd": "g_auto", "mass": 3.7, "bolt": 0.065, "bolt_at": Vector3(0.170, 0.030, 0.026), "bolt_len": 0.022, "eject": Vector3(0.140, 0.032, 0.016), "holster": "back", "zone": 0.12, "case": "shell", "fall": [1.25, 28.0, 0.2, 1.1], "info": "No pumping. Seven shells as fast as you can pull.", "fore": Vector3(0.290, -0.010, 0), "run": Vector2(0.240, 0.370), "sight": Vector3(0.115, 0.0515, 0), "light": Vector3(0.470, -0.0050, 0)},
}
# things that bolt on: slot -> [id, name, price]
const FIT := {
	"sight": [["", "Iron sights", 0], ["Dot", "Red dot", 300], ["Holo", "Holographic", 500], ["Scope", "Tube sight", 450], ["Acog", "4x scope", 900]],
	"tip": [["", "Bare muzzle", 0], ["on", "Suppressor", 700], ["CanS", "Short can", 500], ["Comp", "Compensator", 300], ["Brake", "Muzzle brake", 400], ["Prong", "Flash hider", 200]],
	"under": [["", "No grip", 0], ["GripV", "Vertical grip", 250], ["GripA", "Tactical grip", 250], ["Stop", "Hand stop", 150], ["Bipod", "Bipod", 400]],
	"light": [["", "No light", 0], ["Light", "Light + laser", 350], ["LaserG", "Green laser", 300]],
	"mag": [["", "Standard", 0], ["Ext", "Extended", 600]],
	"trig": [["", "Single shot", 0], ["Auto", "Full-auto switch", 1500]],
	"ammo": [["", "Standard", 0], ["hp", "Hollow point", 300], ["ap", "Armour piercing", 500], ["less", "Rubber", 300], ["fire", "Dragon's breath", 700]],
	"charm": [["", "None", 0], ["Dice", "Dice", 50], ["Donut", "Donut", 50], ["Bullet", "Bullet", 50], ["Badge", "Badge", 100], ["Skull", "Skull", 150]],
}
const FIT_INFO := {"Dot": "Quick to pick up, no zoom", "Holo": "Big ring, best up close", "Scope": "Clear tube with a dot", "Acog": "Really zooms: put your eye behind it", "on": "Very quiet, longer gun", "CanS": "Quiet, stays short", "Comp": "Less muzzle climb", "Brake": "Least kick, very loud", "Prong": "Hardly any flash, tighter shots", "GripV": "Steadier in two hands", "GripA": "Steadier in two hands", "Stop": "A bit steadier", "Bipod": "Rest it on something: almost no kick", "Light": "Your front hand's trigger switches it", "LaserG": "Always on, easy to see by day",
	"Ext": "Half as many rounds again", "Auto": "Hold the trigger. Hard to control", "hp": "More damage, bad against armour", "ap": "Goes through armour, people and cars", "less": "Hurts, doesn't kill: they give up", "fire": "Sets them on fire at short range"}
# which parts make sense on which gun
static func can_fit(g: String, slot: String, v: String) -> bool:
	var D: Dictionary = GUNS[g]
	match slot:
		"sight", "tip", "under", "light":
			return D.has(slot) and not (v == "Acog" and D.sight.x < 0.04)
		"mag":
			return D.has("eject") and not shells(g) and not g in ["Sniper", "Lmg", "Taser"]
		"trig":
			return g in ["Handgun", "Colt", "Eagle"]
		"ammo":
			return g != "Taser" and (v != "fire" or shells(g)) and (not shells(g) or v != "hp")
	return g != "Taser"
# a gun's numbers with everything that is bolted on it
static func tuned(g: String, f: Dictionary) -> Dictionary:
	var D: Dictionary = GUNS[g]
	if f.is_empty():
		return D
	D = D.duplicate()
	if f.get("mag", "") == "Ext" and can_fit(g, "mag", "Ext"):
		D.mag = int(ceil(D.mag * 1.5))
		D.ext = true
	if f.get("trig", "") == "Auto" and can_fit(g, "trig", "Auto"):
		D.auto = true
		D.rate = 0.058 if g != "Eagle" else 0.10
	if D.has("tip"):
		D.kick *= {"on": 0.85, "CanS": 0.90, "Comp": 0.78, "Brake": 0.66}.get(f.get("tip", ""), 1.0)
		if f.get("tip", "") == "Prong":
			D.spread *= 0.8
	var a := str(f.get("ammo", ""))
	if a != "" and can_fit(g, "ammo", a):
		D.ammo = a
		if a == "hp":
			D.dmg *= 1.25
		elif a == "ap":
			D.pen = true
			D.dmg *= 0.94
		elif a == "fire":
			D.dmg *= 0.7
	return D
# paint: name, colour, second colour (camo) or null
const PAINT := [["Factory", null, null], ["Black", Color(0.018, 0.018, 0.020), null], ["Desert tan", Color(0.33, 0.235, 0.135), null], ["Olive", Color(0.095, 0.115, 0.055), null], ["Wolf grey", Color(0.20, 0.21, 0.22), null], ["Arctic", Color(0.62, 0.64, 0.66), null], ["Police blue", Color(0.025, 0.07, 0.24), null], ["Crimson", Color(0.30, 0.012, 0.015), null], ["Gold", Color(0.62, 0.38, 0.07), null], ["Woodland", Color(0.085, 0.10, 0.045), Color(0.035, 0.028, 0.018)], ["Desert camo", Color(0.36, 0.27, 0.165), Color(0.17, 0.105, 0.055)], ["Urban camo", Color(0.28, 0.29, 0.30), Color(0.035, 0.037, 0.042)], ["Snow camo", Color(0.62, 0.65, 0.68), Color(0.20, 0.22, 0.24)], ["Viper", Color(0.03, 0.24, 0.06), Color(0.012, 0.02, 0.012)]]
static func shells(g: String) -> bool:
	return GUNS.get(g, {}).get("case", "") == "shell"
# spare magazines, shells or loaders a gun brings to the belt
static func spares(g: String) -> int:
	return {"Handgun": 5, "Taser": 3, "Revolver": 5, "Shotgun": 9, "Pump": 12, "Auto12": 14, "Sniper": 7, "Lmg": 2, "Eagle": 5}.get(g, 6)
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
	"sprayer": {"name": "Tec-9 kid", "gun": "Tec9", "hp": 85.0, "aim": 0.085, "brave": 0.35, "speed": 4.0, "cash": 80, "burst": [4, 9]},
	"slinger": {"name": "Hand-cannon", "gun": "Eagle", "hp": 110.0, "aim": 0.045, "brave": 0.55, "speed": 3.6, "cash": 130},
	"suit": {"name": "Casino muscle", "gun": "Colt", "hp": 115.0, "aim": 0.042, "brave": 0.6, "speed": 3.6, "cash": 110},
	"operator": {"name": "Contractor", "gun": "Vector", "hp": 125.0, "armor": 70.0, "aim": 0.050, "brave": 0.75, "speed": 4.3, "cash": 170, "vest": true, "close": true, "burst": [3, 7]},
	"elite": {"name": "Black-badge rifleman", "gun": "Scar", "hp": 135.0, "armor": 90.0, "aim": 0.036, "brave": 0.85, "speed": 3.8, "cash": 220, "vest": true, "nade": "FragGrenade"},
	"gunner": {"name": "Machine gunner", "gun": "Lmg", "hp": 190.0, "armor": 150.0, "aim": 0.070, "brave": 0.95, "speed": 2.4, "cash": 300, "vest": true, "burst": [12, 26]},
	"sniper": {"name": "Sniper", "gun": "Sniper", "hp": 85.0, "aim": 0.012, "brave": 0.45, "speed": 3.4, "cash": 260, "scope": true, "far": 95.0},
	"shield": {"name": "Shield man", "gun": "Colt", "hp": 120.0, "aim": 0.060, "brave": 0.85, "speed": 2.6, "cash": 240, "shield": true},
	"torcher": {"name": "Firebug", "gun": "Handgun", "hp": 95.0, "aim": 0.070, "brave": 0.5, "speed": 3.8, "cash": 150, "nade": "Molotov"},
	"vale": {"name": "Dominic Vale", "gun": "Eagle", "hp": 280.0, "armor": 90.0, "aim": 0.034, "brave": 0.7, "speed": 3.8, "cash": 1200, "boss": true},
	"cole": {"name": "\"Copperhead\" Cole", "gun": "Lmg", "hp": 320.0, "armor": 160.0, "aim": 0.055, "brave": 0.85, "speed": 3.0, "cash": 1300, "vest": true, "boss": true, "burst": [10, 22]},
	"marsh": {"name": "Dr. Marsh", "gun": "Vector", "hp": 240.0, "armor": 60.0, "aim": 0.040, "brave": 0.55, "speed": 4.2, "cash": 1200, "boss": true, "burst": [3, 7]},
	"sterling": {"name": "Augusta Sterling", "gun": "Scar", "hp": 340.0, "armor": 200.0, "aim": 0.032, "brave": 0.85, "speed": 3.8, "cash": 3000, "vest": true, "boss": true, "nade": "FragGrenade"},
	"driver": {"name": "the getaway driver", "gun": "Handgun", "hp": 130.0, "aim": 0.05, "brave": 0.45, "speed": 4.4, "cash": 400},
	"moss": {"name": "Silas Moss", "gun": "Scar", "hp": 320.0, "armor": 170.0, "aim": 0.034, "brave": 0.85, "speed": 3.8, "cash": 1600, "vest": true, "boss": true, "nade": "FragGrenade"},
	"swat": {"name": "SWAT officer", "gun": "Rifle", "hp": 340.0, "armor": 160.0, "aim": 0.05, "brave": 1.0, "speed": 4.3, "cash": 0, "cop": true},
	"breacher": {"name": "Breacher", "gun": "Pump", "hp": 380.0, "armor": 200.0, "aim": 0.055, "brave": 1.0, "speed": 4.2, "cash": 0, "cop": true},
	"medic": {"name": "Tactical medic", "gun": "Smg", "hp": 320.0, "armor": 140.0, "aim": 0.055, "brave": 1.0, "speed": 4.5, "cash": 0, "cop": true},
	"marksman": {"name": "Police marksman", "gun": "Dmr", "hp": 280.0, "armor": 100.0, "aim": 0.022, "brave": 1.0, "speed": 4.0, "cash": 0, "cop": true},
	"patrol": {"name": "Patrol officer", "gun": "Handgun", "hp": 220.0, "armor": 60.0, "aim": 0.05, "brave": 1.0, "speed": 4.3, "cash": 0, "cop": true},
	"detective": {"name": "Detective", "gun": "Colt", "hp": 200.0, "armor": 50.0, "aim": 0.045, "brave": 1.0, "speed": 4.1, "cash": 0, "cop": true},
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
const CARS := {"Police": "Police cruiser", "PoliceSUV": "Police SUV", "Swat": "Armoured truck", "Ambulance": "Ambulance", "SedanSilver": "Silver sedan", "SedanGreen": "Green sedan", "SedanBlack": "Black sedan", "Muscle": "Muscle car", "Coupe": "Drift coupe", "GWagon": "Black G-Wagon", "SedanRed": "Red pickup coupe", "Wagon": "Station wagon", "Pickup": "Off-road pickup", "Van": "Van"}
const CAST := {
	"thug": ["Male_Adult_18", "Male_Adult_20", "Male_Adult_07", "Male_Adult_09", "Male_Adult_11", "Male_Adult_16", "Male_Adult_10", "Male_Adult_17", "Male_Adult_12", "Male_Adult_06"],
	"runner": ["Male_Adult_10", "Male_Adult_17", "Male_Adult_18", "Male_Adult_04", "Male_Adult_06"],
	"bruiser": ["Delivery_Male_01", "Male_Adult_05", "Male_Adult_11", "Male_Adult_12"],
	"gunman": ["Male_Adult_07", "Male_Adult_09", "Male_Adult_20", "Male_Adult_18", "Male_Adult_12"],
	"rifleman": ["Male_Adult_11", "Male_Adult_09", "Male_Adult_20", "Male_Adult_16"],
	"shotgunner": ["Delivery_Male_01", "Male_Adult_05", "Male_Adult_07", "Male_Adult_17"],
	"heavy": ["Military_Male_03", "Military_Male_05"],
	"drax": ["Business_Male_05"], "rook": ["Business_Male_03"], "kane": ["Business_Male_01"],
	"sprayer": ["Male_Adult_18", "Male_Adult_10", "Male_Adult_17", "Male_Adult_01", "Male_Adult_06", "Male_Adult_04"],
	"slinger": ["Male_Adult_03", "Male_Adult_08", "Male_Adult_12", "Male_Adult_16"],
	"suit": ["Business_Male_02", "Business_Male_04", "Security_Male_01", "Security_Female_01"],
	"operator": ["Security_Male_01", "Security_Female_01", "Military_Male_03"],
	"elite": ["Military_Male_01", "Military_Male_04", "Military_Male_05"],
	"gunner": ["Military_Male_04", "Military_Male_03"],
	"sniper": ["Military_Male_01", "Male_Adult_09", "Male_Adult_20"],
	"shield": ["Construction_Male_01", "Male_Adult_05", "Male_Adult_11"],
	"torcher": ["Construction_Male_04", "Delivery_Male_01", "Male_Adult_06", "Male_Adult_10"],
	"vale": ["Business_Male_04"], "cole": ["Construction_Male_01"], "marsh": ["Medical_Male_01"], "sterling": ["Business_Female_02"],
	"civ": ["Female_Adult_01", "Female_Adult_03", "Female_Adult_05", "Female_Adult_07", "Female_Adult_08", "Female_Adult_09", "Business_Female_01", "Medical_Female_02", "Business_Male_06", "Male_Adult_02", "Male_Adult_13", "Male_Adult_14", "Female_Adult_02", "Female_Adult_14", "Male_Adult_08", "Male_Adult_03"],
	"moss": ["Business_Male_05"], "breacher": ["Police_Female_01"], "medic": ["Police_Male_04"], "marksman": ["Police_Male_02"], "patrol": ["Police_Male_03", "Police_Male_01"], "detective": ["Police_Male_06", "Police_Male_07"],
	"swat": ["Police_Male_02"], "cop": ["Police_Male_06", "Police_Male_07", "Police_Male_03", "Police_Male_04", "Police_Male_01"],
}
# who you would expect to meet there
const LOCALS := {
	"Hospital": ["Medical_Male_01", "Medical_Male_02", "Medical_Female_01", "Medical_Female_02", "Female_Adult_05", "Male_Adult_02"],
	"Casino": ["Business_Male_06", "Business_Female_01", "Female_Adult_14", "Female_Adult_02", "Male_Adult_03", "Chef_Female_01"],
	"Skyline": ["Business_Female_01", "Business_Male_06", "Business_Male_02", "Male_Adult_08", "Female_Adult_14", "Female_Adult_02"],
	"Junkyard": ["Construction_Male_04", "Construction_Male_01", "Male_Adult_01", "Delivery_Male_01"],
	"Docks": ["Construction_Male_04", "Construction_Male_01", "Pilot_Male_01", "Male_Adult_13"],
}
const BOSSES := ["drax", "rook", "kane", "vale", "cole", "marsh", "sterling", "moss"]
const VEIL := {"sprayer": 0.5, "slinger": 0.25, "elite": 1.0, "operator": 0.7, "gunner": 1.0, "sniper": 1.0, "shield": 0.6, "torcher": 0.7, "thug": 0.45, "runner": 0.35, "gunman": 0.55, "rifleman": 0.8, "shotgunner": 0.4, "bruiser": 0.2, "heavy": 1.0}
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
	"Casino": {"title": "The Golden Cobra", "sky": Vector3(0.24, 0.19, 0.46), "low": Vector3(0.80, 0.42, 0.40), "sun": Vector3(0.45, 0.55, 0.45), "sun_c": Vector3(0.60, 0.62, 1), "fog": Vector3(0.10, 0.065, 0.10), "fog_d": 0.0085, "power": 1.7, "wet": 0.8, "amb": "room", "city": 1},
	"Hospital": {"title": "St. Mary's Hospital", "sky": Vector3(0.24, 0.32, 0.52), "low": Vector3(0.55, 0.60, 0.70), "sun": Vector3(0.35, 0.65, 0.45), "sun_c": Vector3(0.60, 0.74, 1), "fog": Vector3(0.075, 0.095, 0.115), "fog_d": 0.010, "power": 1.7, "wet": 1.0, "amb": "room", "city": 1},
	"Skyline": {"title": "Apex Tower", "sky": Vector3(0.30, 0.30, 0.62), "low": Vector3(1.10, 0.56, 0.42), "sun": Vector3(-0.72, 0.30, 0.40), "sun_c": Vector3(1, 0.56, 0.32), "fog": Vector3(0.20, 0.145, 0.19), "fog_d": 0.0060, "power": 1.5, "amb": "night", "city": 1},
	"Junkyard": {"title": "Copperhead Yard", "sky": Vector3(0.62, 0.82, 1.18), "low": Vector3(1.05, 0.88, 0.68), "sun": Vector3(-0.50, 0.62, 0.42), "sun_c": Vector3(1.30, 1.06, 0.78), "fog": Vector3(0.62, 0.50, 0.38), "fog_d": 0.0034, "power": 1.25, "amb": "night", "city": 0},
}
# what lies beyond the edge: skyline, clouds, how many lights are on, how dark the sky is, colour of the land
const BACK := {
	"Downtown": ["city", "gold", 0.55, 0.92], "Hub": ["city", "fire", 0.45, 0.95], "PoliceStation": ["city", "fire", 0.6, 0.9],
	"CityBlock": ["city", "star", 1.0, 0.62], "Warehouse": ["harbor", "grey", 1.0, 0.62], "Docks": ["harbor", "grey", 1.0, 0.7],
	"Nightclub": ["city", "star", 1.0, 0.6], "Casino": ["city", "gold", 1.0, 0.65], "Hospital": ["city", "grey", 1.0, 0.65],
	"Skyline": ["high", "gold", 0.75, 0.92], "Mansion": ["hills", "star", 1.0, 0.62, Vector3(0.75, 0.85, 0.70)],
	"Motel": ["desert", "fire", 0.6, 0.95, Vector3(1.25, 0.85, 0.65)], "Junkyard": ["desert", "day", 0.0, 1.0, Vector3(1.45, 1.05, 0.72)],
}
const RAID := {"map": "Warehouse", "title": "Random Raid", "pay": 1400, "raid": true, "brief": "Dispatch picks the place, the crew and the job, and it's never the same twice. Half the time somebody cut the power, so bring your torch.", "enemies": {}, "goals": [{"t": "clear"}]}
const RAID_MAPS := ["Motel", "CityBlock", "Subway", "Warehouse", "Nightclub", "Docks", "PoliceStation", "Mansion", "Casino", "Hospital", "Skyline", "Junkyard"]
const RAIDS := ["No-Knock Warrant", "Shots Fired", "Tip Line", "Midnight Service", "Cold Entry", "Snake Pit", "Last Call", "Bad Lease"]
const RAID_ID := 99  # the raid keeps its own number, so missions can be added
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
	{"map": "Downtown", "title": "Eye in the Sky", "pay": 4200, "brief": "Vipers hit an armoured van and they're tearing through downtown with two escort cars. Stop the escorts from Air One's door, shoot the truck up, then land, take a cruiser and finish it on the ground.", "enemies": {}, "goals": [{"t": "escort", "n": 2}, {"t": "heli", "time": 240.0}, {"t": "pursue"}, {"t": "catch"}, {"t": "evac"}]},
	{"map": "Casino", "title": "The House Loses", "pay": 2600, "brief": "The Golden Cobra washes every dollar the Vipers make, and Dominic Vale runs the floor. Get the guests out, bag the money and bring Vale in.", "enemies": {"suit": 5, "thug": 2, "slinger": 1, "sprayer": 2, "shield": 1, "vale": 1}, "civs": 5, "goals": [{"t": "arrest", "kind": "vale"}, {"t": "collect", "n": 4, "item": "MoneyBag", "label": "cash bags"}, {"t": "rescue", "n": 3}]},
	{"map": "Hospital", "title": "Code Black", "pay": 2800, "brief": "They came to finish off a witness and locked the whole floor down. Three charges are ticking between the wards. Cut them, then clear the building.", "enemies": {"thug": 2, "gunman": 3, "operator": 2, "shotgunner": 1, "torcher": 1}, "civs": 5, "goals": [{"t": "defuse", "n": 3, "time": 330.0}, {"t": "rescue", "n": 3}, {"t": "clear"}], "wave": {"at": 110.0, "enemies": {"gunman": 2, "shield": 1}}},
	{"map": "Junkyard", "title": "Copperhead", "pay": 3000, "brief": "The Vipers chop cars and hide guns at a scrap yard out in the desert. There's a sniper in the tower and Cole has a machine gun. Move from wreck to wreck.", "enemies": {"thug": 2, "sprayer": 3, "rifleman": 2, "torcher": 1, "sniper": 1, "cole": 1}, "goals": [{"t": "arrest", "kind": "cole"}, {"t": "collect", "n": 3, "item": "EvidenceBag", "label": "gun parts"}, {"t": "clear"}]},
	{"map": "Skyline", "title": "Forty Floors Up", "pay": 3600, "brief": "Apex Tower pays for all of it. Take the lift up, get the ledgers out of the offices and hold off their contractors.", "enemies": {"suit": 3, "operator": 4, "elite": 2, "shield": 1}, "civs": 4, "goals": [{"t": "collect", "n": 4, "item": "EvidenceBag", "label": "ledgers"}, {"t": "rescue", "n": 2}, {"t": "clear"}], "wave": {"at": 95.0, "enemies": {"operator": 2, "elite": 1}}},
	{"map": "Docks", "title": "Dead Calm", "pay": 3200, "brief": "Shooters have the pier covered and nobody can get near the freighter. Bring something with a scope, stay off the skyline and take the pier back.", "enemies": {"sniper": 2, "rifleman": 3, "sprayer": 2, "gunner": 1, "shield": 1}, "goals": [{"t": "clear"}], "wave": {"at": 120.0, "enemies": {"elite": 1, "gunman": 2}}},
	{"map": "Hospital", "title": "Bad Medicine", "pay": 3400, "brief": "Dr. Marsh patches up Vipers and sells the rest of the pharmacy out the back door. Collect the records and put the doctor in cuffs. The lights are out.", "enemies": {"operator": 3, "suit": 2, "gunman": 2, "slinger": 1, "marsh": 1}, "civs": 3, "dark": true, "goals": [{"t": "arrest", "kind": "marsh"}, {"t": "collect", "n": 3, "item": "EvidenceBag", "label": "patient records"}]},
	{"map": "Junkyard", "title": "High Noon", "pay": 3800, "brief": "Cole's crew wants the yard back and they're coming with everything. Pick your spot, stack your mags and hold until backup gets there.", "enemies": {"sprayer": 2, "thug": 2}, "goals": [{"t": "hold", "time": 210.0}], "stream": {"every": 11.0, "max": 7, "mix": {"thug": 2.0, "sprayer": 3.0, "runner": 1.5, "rifleman": 2.0, "torcher": 1.0, "shotgunner": 1.5, "shield": 0.8, "elite": 0.7, "gunner": 0.4}}},
	{"map": "Casino", "title": "Cash Out", "pay": 3300, "brief": "A crew with body armour hit the vault while the floor was full. They have the staff on their knees. Nobody gets shot tonight except them.", "enemies": {"operator": 4, "elite": 2, "shield": 2, "gunner": 1}, "civs": 6, "goals": [{"t": "rescue", "n": 4}, {"t": "clear"}]},
	{"map": "Skyline", "title": "Snake's Head", "pay": 8000, "brief": "Kane worked for somebody. Augusta Sterling is on the top floor with a private army and a helipad. Go up the stairs and end it.", "enemies": {"elite": 4, "operator": 3, "gunner": 1, "shield": 1, "sniper": 1, "sterling": 1}, "goals": [{"t": "arrest", "kind": "sterling"}, {"t": "clear"}]},
	{"map": "Docks", "title": "Black Water", "pay": 4200, "brief": "The freighter is back with shooters all over the deck. Air One circles while you clean them off, then it's down the rope and onto the ship.", "enemies": {"gunman": 3, "sprayer": 2, "rifleman": 2, "shotgunner": 1, "shield": 1}, "evac": Vector3(18.6, 0, -6.1), "rope": {"at": Vector3(9.0, 0.0, 25.1), "ring": Vector3(0, 0, 4), "r": 34.0, "h": 19.0, "from": 0.6}, "air": ["rifleman", "gunman", "rifleman", "gunman", "sprayer"], "goals": [{"t": "cover", "n": 4, "time": 75.0}, {"t": "rope"}, {"t": "clear"}, {"t": "evac"}], "wave": {"at": 170.0, "enemies": {"gunman": 2, "elite": 1}}},
	{"map": "Downtown", "title": "Runaway", "pay": 3400, "brief": "Three stolen cars, three drivers who think nobody can stop them. Tuck your nose behind their back wheel and steer in. They spin, you win.", "enemies": {}, "goals": [{"t": "pit", "n": 3}, {"t": "clear"}], "pit": ["Coupe", "Muscle", "GWagon"]},
	{"map": "Mansion", "title": "Estate Sale", "pay": 5200, "brief": "Kane's house has a new owner. Silas Moss is packing up the files tonight. Rope into the garden, take Moss, take the files, and get back to the bird.", "enemies": {"operator": 3, "elite": 2, "rifleman": 2, "suit": 2, "gunner": 1, "moss": 1}, "rope": {"at": Vector3(-7.8, 0.0, 19.4), "from": 1.3}, "goals": [{"t": "rope"}, {"t": "arrest", "kind": "moss"}, {"t": "collect", "n": 3, "item": "EvidenceBag", "label": "case files"}, {"t": "evac"}], "evac": Vector3(-19.8, 0, 25.0)},
	{"map": "Downtown", "title": "Convoy", "pay": 4600, "brief": "Moss is moving the money with an escort. Stop every car from Air One's door, then rope onto the street and take the cash before they carry it off.", "enemies": {}, "goals": [{"t": "escort", "n": 2}, {"t": "heli", "time": 210.0}, {"t": "rope"}, {"t": "collect", "n": 3, "item": "MoneyBag", "label": "cash bags"}, {"t": "clear"}, {"t": "evac"}]},
	{"map": "Junkyard", "title": "Scrap Run", "pay": 4400, "brief": "They're stripping stolen police guns in the yard. Thin them out from the air, rope in, get the guns and hold the wrecks until Air One can pick you up.", "enemies": {"sprayer": 3, "thug": 2, "rifleman": 2, "torcher": 1}, "rope": {"at": Vector3(-15.7, 0.0, 9.9), "ring": Vector3(-4, 0, 2), "r": 32.0, "h": 18.0, "from": 2.4}, "air": ["rifleman", "sprayer", "gunman", "sprayer"], "goals": [{"t": "cover", "n": 3, "time": 65.0}, {"t": "rope"}, {"t": "collect", "n": 3, "item": "EvidenceBag", "label": "stolen guns"}, {"t": "hold", "time": 75.0}, {"t": "evac"}], "evac": Vector3(2.7, 0.0, -8.5), "stream": {"every": 12.0, "max": 6, "mix": {"thug": 2.0, "sprayer": 2.0, "runner": 1.0, "rifleman": 1.5, "shotgunner": 1.0}}},
	{"map": "Skyline", "title": "Glass Ceiling", "pay": 5600, "brief": "The lifts are locked, so you're going in from the top. Rope onto the roof of Apex Tower, work your way down and free the office staff.", "enemies": {"operator": 4, "elite": 2, "suit": 3, "shield": 1}, "civs": 4, "rope": {"at": Vector3(8.2, 4.0, -1.2), "from": 4.0}, "goals": [{"t": "rope"}, {"t": "rescue", "n": 3}, {"t": "clear"}, {"t": "evac"}], "evac": Vector3(18.6, 4.2, -2.4), "wave": {"at": 110.0, "enemies": {"operator": 2, "elite": 1}}},
	{"map": "Hub", "title": "Street King", "pay": 2600, "brief": "The fastest car in the city is doing laps round our own yard. It takes three good PITs to stop it. Try not to dent the cruiser.", "enemies": {}, "goals": [{"t": "pit", "n": 1}, {"t": "clear"}], "pit": ["Muscle"], "pits": 3},
]
# what each loose object does: heal, armor, cash, nade ...
const PICKUPS := {
	"Medkit": {"label": "Medkit", "heal": 60}, "Bandage": {"label": "Bandage", "heal": 25}, "PillBottle": {"label": "Painkillers", "heal": 20}, "Adrenaline": {"label": "Adrenaline", "heal": 15, "slow": 6.0}, "EnergyDrink": {"label": "Energy drink", "heal": 10}, "Coffee": {"label": "Coffee", "heal": 10}, "DonutBox": {"label": "Donuts", "heal": 30},
	"BodyArmor": {"label": "Body armour", "armor": 60, "mass": 4.0}, "RiotShield": {"label": "Riot shield", "mass": 5.0},
	"AmmoBox": {"label": "Ammo box", "ammo": 3, "mass": 2.0}, "MagRifle": {"label": "Rifle mags", "ammo": 2}, "MagPistol": {"label": "Pistol mags", "ammo": 2},
	"FragGrenade": {"label": "Frag grenade", "nade": "frag"}, "Flashbang": {"label": "Flashbang", "nade": "flash"}, "SmokeGrenade": {"label": "Smoke grenade", "nade": "smoke"}, "Molotov": {"label": "Molotov", "nade": "molotov"}, "GasCan": {"label": "Gas can", "boom": true, "mass": 5.0}, "BreachCharge": {"label": "Breach charge", "nade": "breach"},
	"MoneyBag": {"label": "Cash bag", "cash": 400, "mass": 4.0}, "CashStack": {"label": "Seized cash", "cash": 120}, "CashPile": {"label": "Seized cash", "cash": 250}, "GoldBar": {"label": "Gold bar", "cash": 500, "mass": 6.0}, "Briefcase": {"label": "Briefcase", "cash": 300, "mass": 3.0}, "EvidenceBag": {"label": "Evidence", "cash": 100}, "Watch": {"label": "Stolen watch", "cash": 90}, "Necklace": {"label": "Stolen necklace", "cash": 140}, "Wallet": {"label": "Wallet", "cash": 40}, "Phone": {"label": "Burner phone", "cash": 60}, "BurnerRadio": {"label": "Burner radio", "cash": 60}, "UsbDrive": {"label": "USB drive", "cash": 150}, "Laptop": {"label": "Laptop", "cash": 160, "mass": 2.0}, "Keycard": {"label": "Keycard", "cash": 50}, "Keys": {"label": "Keys", "cash": 30}, "Lockpicks": {"label": "Lockpicks", "cash": 40}, "Toolbox": {"label": "Toolbox", "cash": 40, "mass": 5.0}, "SpikeStrip": {"label": "Spike strip", "mass": 3.0},
}
