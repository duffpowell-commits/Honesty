extends CanvasLayer
## Autoload "Updater": the phone build offers its own updates. It reads version.json from the public download
## page, and when a newer build is there it says so on the title screen: Update now or Later. Update now downloads
## the APK, checks it is the exact file the page named, and hands it to Android's installer, which asks the player.
## Off everywhere else: web, desktop, tests, and any build made without build_code.txt (the CI build number).
## On its own it never speaks during play or a story scene: the scene on screen has to say it is `on_title()`. The
## one other way in is the player pressing Check for updates in Settings, which only changes a line of text there.
## Later turns down that one build: it keeps looking, and offers the next one. The file is checked against the page's
## SHA-256 every time it is handed to Android, not only when it arrives.
##
## The page is only written by the `publish` job in .github/workflows/slop-wars-campaign.yml, for every build of main
## that passed its checks. Every build is signed with the studio key, so an update keeps the save.
## Tried without a phone by tests/updater_tests.gd against a local server.

const Kit = preload("res://episode/kit.gd")
const PAGE := "https://github.com/duffpowell-commits/Honesty/releases/download/play/"
const CODE_FILE := "res://build_code.txt"
const APK := "user://update.apk"
const AGAIN := 600.0            # seconds between looks while the game stays open
const INK := Color("#0f0e13")
const CHAR := Color("#211f2a")
const GOLD := Color("#d1a261")
const CREAM := Color("#f5ead6")

signal checked                  # a look at the page has ended, whatever it found

var page := PAGE
var on := false                 # this build can update itself
var mine := 0
var offer := {}                 # what version.json said, when it is newer than this build
var put_off := 0                # the newest build the player said Later to, until the app restarts
var state := "idle"             # idle, looking, offered, loading, asking, ready, failed
var said := ""                  # one line for the settings page
var last := -1e9
var asked_again := false        # this press has already gone back to the page once
var handed := 0                 # times a checked file went to Android
var http: HTTPRequest
var sheet: Control
var words: Label
var go: Button

func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.get_name() == "Android" and FileAccess.file_exists(CODE_FILE):
		start(FileAccess.get_file_as_string(CODE_FILE).strip_edges().to_int())

func start(code: int) -> void:
	mine = code
	on = mine > 0
	if FileAccess.file_exists(APK):       # the last update's file: installed by now, or unwanted
		DirAccess.remove_absolute(ProjectSettings.globalize_path(APK))

## A page is only believed if it names a build, a file and a checksum.
static func read_page(text: String) -> Dictionary:
	var j := JSON.new()
	var d = j.data if j.parse(text) == OK else null
	if not d is Dictionary or not (d.get("code") is float or d.get("code") is int):
		return {}
	if not d.get("sha256") is String or d.sha256.length() != 64 or not d.get("apk") is String or not d.apk.is_valid_filename():
		return {}
	return {"code": int(d.code), "sha256": d.sha256.to_lower(), "apk": d.apk}

func _process(_delta: float) -> void:
	if not on:
		return
	var here := _on_title()
	if sheet != null and not here:
		_shut()
	if state == "loading" and http != null and words != null and http.get_body_size() > 0:
		words.text = "Downloading build %d: %d%%" % [offer.code, int(100.0 * http.get_downloaded_bytes() / http.get_body_size())]
	if not here:
		return
	if state == "idle" and Time.get_ticks_msec() / 1000.0 - last > AGAIN:
		look()
	elif state == "offered" and sheet == null:
		_open()

func _on_title() -> bool:
	var s := get_tree().current_scene
	return s != null and s.has_method("on_title") and s.on_title()

## Looks at the page now. `asked`: the player pressed Check for updates, so a build put off counts again.
func look(asked := false) -> void:
	if not on or state in ["looking", "loading", "asking"]:
		return
	if asked:
		put_off = 0
		said = "Looking…"
	state = "looking"
	last = Time.get_ticks_msec() / 1000.0
	_fetch("version.json?t=%d" % int(Time.get_unix_time_from_system()), _on_page, 20.0)

func _fetch(what: String, done: Callable, wait: float, file := "") -> void:
	if http != null:
		http.queue_free()
	http = HTTPRequest.new()
	http.max_redirects = 8
	http.timeout = wait
	http.download_file = file
	# A megabyte a frame: by default it takes one 64 KB piece, which at 30 frames a second is a minute and a half for this
	# game however good the signal is. Not on a thread of its own: then calling it off waits for the thread, and the
	# thread for the other end's next byte, so Later on a dead signal would freeze the game.
	http.download_chunk_size = 1 << 20
	add_child(http)
	http.request_completed.connect(done, CONNECT_ONE_SHOT)
	if http.request(page + what) != OK:
		done.call(HTTPRequest.RESULT_CANT_CONNECT, 0, PackedStringArray(), PackedByteArray())

func _on_page(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	state = "idle"
	var d := read_page(body.get_string_from_utf8()) if result == HTTPRequest.RESULT_SUCCESS and code == 200 else {}
	if d.is_empty():
		said = "Couldn’t reach the download page."
	elif d.code > mine and d.code <= put_off:
		said = "Build %d is out. You chose Later." % d.code
	elif d.code > mine:
		offer = d
		state = "offered"
		said = "Build %d is ready on the title screen." % d.code
	else:
		said = "You have the newest build."
	checked.emit()

func _open() -> void:
	var size := get_viewport().get_visible_rect().size
	var k := size.y / 390.0 if size.x > size.y * 1.15 else size.x / 390.0
	sheet = ColorRect.new()
	sheet.color = Color(INK, 0.72)
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(sheet)
	var w := minf(330 * k, size.x - 24 * k)
	var h := 204 * k
	var p := Panel.new()
	p.position = (size - Vector2(w, h)) / 2.0
	p.size = Vector2(w, h)
	p.add_theme_stylebox_override("panel", _box(CHAR, GOLD, 14, k))
	sheet.add_child(p)
	_label(p, "New build", Rect2(16 * k, 12 * k, w - 32 * k, 30 * k), 21, GOLD, Kit.TITLE_FONT, k)
	words = _label(p, "Build %d is out. You have build %d.\nYour save stays." % [offer.code, mine], Rect2(16 * k, 46 * k, w - 32 * k, 84 * k), 14, CREAM, Kit.UI_FONT, k)
	var half := (w - 42 * k) / 2.0
	go = _button(p, "Update now", Rect2(16 * k, h - 64 * k, half, 48 * k), k, _go)
	_button(p, "Later", Rect2(26 * k + half, h - 64 * k, half, 48 * k), k, func():
		put_off = offer.code
		_shut()
		state = "idle"          # keeps looking: only this build was turned down
		offer = {}
		said = "")

func _label(on_what: Control, text: String, r: Rect2, px: int, color: Color, font: Font, k: float) -> Label:
	var l := Label.new()
	l.text = text
	l.position = r.position
	l.size = r.size
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", int(px * k))
	l.add_theme_color_override("font_color", color)
	on_what.add_child(l)
	return l

func _box(fill: Color, edge: Color, radius: float, k: float) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = edge
	sb.set_border_width_all(maxi(1, int(1.5 * k)))
	sb.set_corner_radius_all(int(radius * k))
	return sb

func _button(on_what: Control, text: String, r: Rect2, k: float, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.position = r.position
	b.size = r.size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", Kit.UI_FONT)
	b.add_theme_font_size_override("font_size", int(15 * k))
	b.add_theme_color_override("font_color", CREAM)
	for s in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(s, _box({"normal": Color("#1a1821"), "hover": Color("#2c2936"), "pressed": Color("#4a3f2c"), "disabled": INK}[s], GOLD, 9, k))
	b.pressed.connect(action)
	on_what.add_child(b)
	return b

func _shut() -> void:
	if state in ["loading", "asking"]:
		http.cancel_request()
	if state != "idle":
		state = "offered"
	if sheet != null:
		sheet.queue_free()
	sheet = null
	words = null
	go = null

func _go() -> void:
	asked_again = false
	if state == "ready":
		_install()
	elif state == "failed":
		asked_again = true
		_ask_again()
	elif not state in ["loading", "asking"]:
		_download()

func _download() -> void:
	state = "loading"
	go.disabled = true
	words.text = "Downloading build %d…" % offer.code
	_fetch(offer.apk, _on_apk, 0.0, APK)

## The offer may be old by now: a game left open, or played for a while, and the page only keeps the last two builds. So
## after a download that failed the page is read again, and whatever it names now is what gets downloaded.
func _ask_again() -> void:
	state = "asking"
	go.disabled = true
	words.text = "Looking for the newest build…"
	_fetch("version.json?t=%d" % int(Time.get_unix_time_from_system()), _on_page_again, 20.0)

func _on_page_again(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	if sheet == null:
		return
	if not _on_title():
		_shut()
		return
	var d := read_page(body.get_string_from_utf8()) if result == HTTPRequest.RESULT_SUCCESS and code == 200 else {}
	if d.is_empty():
		go.disabled = false
		state = "failed"
		words.text = "The download stopped. Check your signal, then press Update now again."
	elif d.code <= mine:           # taken back since: there is nothing to update to
		_shut()
		state = "idle"
		offer = {}
		said = "You have the newest build."
	else:
		offer = d
		_download()

func _on_apk(result: int, code: int, _h: PackedStringArray, _b: PackedByteArray) -> void:
	if sheet == null:
		return
	if not _on_title():
		_shut()
		return
	go.disabled = false
	if result == HTTPRequest.RESULT_SUCCESS and code == 404 and not asked_again:
		asked_again = true          # once a press, so a broken page can't send it round and round
		_ask_again()
	elif result != HTTPRequest.RESULT_SUCCESS or code != 200:
		state = "failed"
		words.text = "The download stopped. Check your signal, then press Update now again."
	else:
		state = "ready"
		_install()

## Hands the file to Android, but only while the title is still up (the scene can change in the very frame a download
## ends or a button is pressed) and only if it is still, byte for byte, the one the page named.
func _install() -> bool:
	if not _on_title():
		_shut()
		return false
	if not FileAccess.file_exists(APK) or FileAccess.get_sha256(APK) != offer.sha256:
		if FileAccess.file_exists(APK):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(APK))
		state = "failed"
		go.text = "Update now"
		words.text = "The file isn’t whole, so I didn’t open it. Press Update now to download it again."
		return false
	go.text = "Install"
	words.text = "Android will ask you to confirm. The first time, allow Total Foxup to install apps, then come back and press Install."
	handed += 1
	if OS.get_name() == "Android" and OS.shell_open(ProjectSettings.globalize_path(APK)) != OK:
		words.text = "Android didn’t open the installer. Press Install to try again."
	return true
