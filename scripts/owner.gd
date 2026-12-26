extends Node
# Store build only: Meta asks games to check within ten seconds of the start that the player owns them.
const APP_ID := "1564658256729923"
# While the game is being tested it goes on when Meta says no: installing the file by hand always gets a no.
# Set this to true before selling it, then only people who got it from the store can play.
const CLOSE := false
var java = null
var t := 0.0
var said := false
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.get_name() != "Android" or not Engine.has_singleton("AndroidRuntime"):
		set_process(false)
		return
	java = JavaClassWrapper.wrap("com.viperdistrict.Owner")
	if java == null:
		refuse("check missing")
		return
	java.start(Engine.get_singleton("AndroidRuntime").getActivity(), APP_ID)
func _process(dt: float) -> void:
	if said:
		t += dt
		if t > 9.0:
			get_tree().quit()
		return
	match int(java.state()):
		1:
			print("owner: confirmed")
			set_process(false)
		2:
			refuse(str(java.why()))
func refuse(why: String) -> void:
	print("owner: not confirmed, ", why)
	if not CLOSE:
		set_process(false)
		return
	said = true
	G.game.toast_q.clear()
	G.game.toast("Meta couldn't confirm that you own this game. Get it from the Meta store and start it again. Closing now.")
