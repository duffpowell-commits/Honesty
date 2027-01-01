extends SceneTree
## The updater against a small web server of its own: what it believes, when it speaks, what it refuses to open.
##   godot --headless --path . --script res://tests/updater_tests.gd
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 390x844 --script res://tests/updater_tests.gd -- <folder>
##       the same on the real title screen, with pictures
## Last line: UPDATER PASS or UPDATER FAIL.

var port := 18473

class Stage extends Node:      # stands in for a scene: only the title lets the updater speak
	var title := false
	func on_title() -> bool:
		return title

var server := TCPServer.new()
var peers: Array = []          # [peer, what it has asked so far]
var files := {}                # path -> bytes
var asked: Array = []
var fails := 0
var up: Node

func _initialize() -> void:
	while server.listen(port, "127.0.0.1") != OK:      # two runs side by side each get their own
		port += 1
	_run.call_deferred()

func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		print("FAIL  ", what)

func _process(_delta: float) -> bool:
	while server.is_connection_available():
		peers.append([server.take_connection(), ""])
	for p in peers.duplicate():
		p[0].poll()
		if p[0].get_status() != StreamPeerTCP.STATUS_CONNECTED:      # hung up before it asked
			peers.erase(p)
			continue
		if p[0].get_available_bytes() > 0:
			p[1] += p[0].get_utf8_string(p[0].get_available_bytes())
		if "\r\n\r\n" in p[1]:
			var path: String = p[1].split(" ")[1].split("?")[0].trim_prefix("/")
			asked.append(path)
			if mute:
				peers.erase(p)
				held.append(p[0])
				continue
			var body: PackedByteArray = files.get(path, PackedByteArray())
			var head := "HTTP/1.1 %s\r\nContent-Length: %d\r\nConnection: close\r\n\r\n" % ["200 OK" if files.has(path) else "404 Not Found", body.size()]
			peers.erase(p)
			sending.append([p[0], head.to_utf8_buffer() + body, 0])
	for s in sending:
		s[0].poll()
		while s[2] < s[1].size():             # as fast as the other end takes it
			var sent: Array = s[0].put_partial_data(s[1].slice(s[2], s[2] + (1 << 20)))
			if sent[0] != OK or sent[1] == 0:
				break
			s[2] += sent[1]
	return false
var sending: Array = []
var held: Array = []
var mute := false              # takes the question and never answers, like a signal that died

func post(code: int, sum: String) -> void:
	files["version.json"] = JSON.stringify({"code": code, "apk": "slop-wars-%d.apk" % code, "sha256": sum}).to_utf8_buffer()

func until(what: Callable, secs := 8.0) -> bool:
	var t := Time.get_ticks_msec()
	while not what.call():
		if Time.get_ticks_msec() - t > secs * 1000.0:
			return false
		await process_frame
	return true

func frames(n := 10) -> void:
	for i in n:
		await process_frame

func fresh(code: int) -> void:
	if up != null:
		up.queue_free()
	up = load("res://updater.gd").new()
	up.page = "http://127.0.0.1:%d/" % port
	root.add_child(up)
	up.start(code)

func _run() -> void:
	var Up = load("res://updater.gd")
	var apk := "not really an app, but every byte of it counts".to_utf8_buffer()
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(apk)
	var sum := ctx.finish().hex_encode()
	for bad in ["", "[]", "{}", "<html>", '{"code": 9}', '{"code": "9", "apk": "a.apk", "sha256": "%s"}' % sum,
			'{"code": 9, "apk": "a.apk", "sha256": "abc"}', '{"code": 9, "apk": "../a.apk", "sha256": "%s"}' % sum]:
		check(Up.read_page(bad).is_empty(), "believed a page that says: " + bad)
	check(Up.read_page('{"code": 9, "apk": "a.apk", "sha256": "%s"}' % sum).get("code") == 9, "a good page wasn't read")

	var args := OS.get_cmdline_user_args()
	var shots: String = args[0] if args.size() > 0 else ""
	var stage: Node
	if shots == "":
		stage = Stage.new()
		root.add_child(stage)
		current_scene = stage
	else:
		DirAccess.make_dir_recursive_absolute(shots)
		var Episode = load("res://episode/episode.gd")
		Episode.save_path = "user://updater_tests.cfg"
		Episode.splashed = true
		change_scene_to_file("res://episode/episode.tscn")
		check(await until(func(): return current_scene != null and current_scene.has_method("on_title") and current_scene.on_title(), 30.0), "the real title never said it was the title")

	# A build with no number in it leaves the network alone.
	post(50, sum)
	fresh(0)
	await frames(30)
	check(asked.is_empty() and up.sheet == null, "a build without a number looked for updates")

	fresh(44)
	if shots == "":
		await frames(30)
		check(asked.is_empty(), "it looked while a scene was playing")
		stage.title = true
	check(await until(func(): return up.sheet != null), "a newer build was never offered on the title")
	check("50" in up.words.text and "44" in up.words.text, "the offer doesn't name both builds: " + up.words.text)
	var size: Vector2 = up.get_viewport().get_visible_rect().size
	for b in up.sheet.find_children("*", "Button", true, false):
		var r: Rect2 = b.get_global_rect()
		var px: float = r.size.y * root.get_final_transform().get_scale().y
		check(Rect2(Vector2.ZERO, size).encloses(r), "%s is off the screen" % b.text)
		if shots != "":
			check(px >= 44.0, "%s is only %.0f px tall" % [b.text, px])
	if shots != "":
		await create_timer(1.0).timeout
		root.get_texture().get_image().save_png("%s/offer_%dx%d.png" % [shots, root.size.x, root.size.y])

	# A file that isn't the one the page named is thrown away.
	files["slop-wars-50.apk"] = "something else".to_utf8_buffer()
	up.go.pressed.emit()
	check(await until(func(): return up.state in ["failed", "ready"]), "the download never ended")
	check(up.state == "failed" and not FileAccess.file_exists(Up.APK), "a file with the wrong checksum was kept")
	files.erase("slop-wars-50.apk")
	up.go.pressed.emit()
	await until(func(): return up.state in ["failed", "ready"] and not up.go.disabled)
	check(up.state == "failed", "a missing file counted as a download")
	files["slop-wars-50.apk"] = apk
	up.go.pressed.emit()
	check(await until(func(): return up.state == "ready"), "the right file wasn't accepted: " + up.words.text)
	check(FileAccess.file_exists(Up.APK) and FileAccess.get_sha256(Up.APK) == sum, "the file on disk isn't the one the page named")
	check(up.go.text == "Install", "nothing to press to install it")
	check(up.get("handed") == 1, "a checked file went to Android %s times" % [up.get("handed")])
	up.go.pressed.emit()
	check(up.get("handed") == 2, "pressing Install again didn't open it again")
	if shots != "":
		await create_timer(0.5).timeout
		root.get_texture().get_image().save_png("%s/install_%dx%d.png" % [shots, root.size.x, root.size.y])

	# The file is checked again at every press: one that changed on the phone since is refused, then fetched afresh.
	FileAccess.open(Up.APK, FileAccess.WRITE).store_string("changed since")
	up.go.pressed.emit()
	check(up.get("handed") == 2 and up.state == "failed" and not FileAccess.file_exists(Up.APK), "a file that changed after the download went to Android")
	check(up.go.text == "Update now", "after a refused file the button says " + up.go.text)
	up.go.pressed.emit()
	check(await until(func(): return up.state == "ready"), "it couldn't be downloaded again after a refused file")
	check(up.get("handed") == 3, "the fresh file wasn't handed over")

	# Play starts in the very frame the download ends, or Install is pressed: nothing goes to Android, the offer goes.
	if shots == "":
		var before: int = up.handed
		stage.title = false
		up.go.pressed.emit()
		check(up.handed == before and up.sheet == null, "Install opened Android's installer over play")
		stage.title = true
		check(await until(func(): return up.sheet != null), "the offer didn't come back after play")
		up.go.pressed.emit()
		stage.title = false
		up._on_apk(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), PackedByteArray())
		check(up.handed == before and up.sheet == null, "a download that ended as play began went to Android")
		stage.title = true

	# A big file isn't held to a piece a frame: 24 MB is 384 pieces of the default size.
	var big := PackedByteArray()
	big.resize(24 << 20)
	var c := HashingContext.new()
	c.start(HashingContext.HASH_SHA256)
	c.update(big)
	files["slop-wars-50.apk"] = big
	post(50, c.finish().hex_encode())
	fresh(44)
	await until(func(): return up.sheet != null)
	Engine.max_fps = 30
	var from := Engine.get_process_frames()
	up.go.pressed.emit()
	check(await until(func(): return up.state == "ready", 30.0), "a 24 MB file never arrived")
	var took := Engine.get_process_frames() - from
	Engine.max_fps = 0
	check(took < 150, "a 24 MB file took %d frames" % took)
	files["slop-wars-50.apk"] = apk
	post(50, sum)

	# The page moved on while the offer was up, and the build it names is gone: the newest one is fetched instead.
	fresh(44)
	await until(func(): return up.sheet != null)
	files.erase("slop-wars-50.apk")
	files["slop-wars-52.apk"] = apk
	post(52, sum)
	var looked := asked.count("version.json")
	up.go.pressed.emit()
	check(await until(func(): return up.state == "ready"), "an offer whose file is gone never found the newer build: " + up.words.text)
	check(up.offer.code == 52 and up.get("handed") == 1, "it handed over build %s" % [up.offer.get("code")])
	check(asked.count("version.json") == looked + 1, "it read the page %d times for one press" % (asked.count("version.json") - looked))
	# Gone with nothing newer on the page: it says so and can be pressed again, and doesn't go round and round.
	fresh(44)
	await until(func(): return up.sheet != null)
	files.erase("slop-wars-52.apk")
	looked = asked.count("version.json")
	up.go.pressed.emit()
	await until(func(): return up.state == "failed")
	check(up.state == "failed" and not up.go.disabled, "a page with a missing file left the button dead: " + up.state)
	check(asked.count("version.json") == looked + 1, "a page with a missing file was read %d times for one press" % (asked.count("version.json") - looked))
	looked = asked.count("version.json")
	up.go.pressed.emit()
	await until(func(): return up.state == "failed")
	check(asked.count("version.json") == looked + 1, "pressed again, it read the page %d times for one press" % (asked.count("version.json") - looked))
	# No page at all, then a page that took the build back.
	files.erase("version.json")
	up.go.pressed.emit()
	await until(func(): return up.state == "failed")
	check(up.state == "failed" and not up.go.disabled, "no page left the button dead: " + up.state)
	post(44, sum)
	up.go.pressed.emit()
	check(await until(func(): return up.sheet == null), "an offer the page took back stayed up")
	check("newest" in up.said and up.offer.is_empty(), "after a build was taken back it says: " + up.said)
	if shots == "":
		post(50, sum)
		fresh(44)
		await until(func(): return up.sheet != null)
		up.go.pressed.emit()
		await until(func(): return up.state == "asking")
		stage.title = false
		await frames(30)
		check(up.sheet == null and up.get("handed") == 0, "it went on looking for a build over play")
		stage.title = true
	files["slop-wars-50.apk"] = apk
	post(50, sum)

	# The signal dies in the middle: Later lets go at once. (On a thread of its own the request froze the game here.)
	fresh(44)
	await until(func(): return up.sheet != null)
	mute = true
	up.go.pressed.emit()
	await until(func(): return not held.is_empty())
	await frames(5)
	check(up.state == "loading", "it isn't waiting for an answer that never comes: " + up.state)
	var t := Time.get_ticks_msec()
	up.sheet.find_children("*", "Button", true, false)[1].pressed.emit()
	check(up.sheet == null and Time.get_ticks_msec() - t < 200, "calling off a dead download took %d ms" % (Time.get_ticks_msec() - t))
	mute = false

	# Later holds until the player asks.
	fresh(44)
	check(not FileAccess.file_exists(Up.APK), "the last update's file was left behind")
	await until(func(): return up.sheet != null)
	up.sheet.find_children("*", "Button", true, false)[1].pressed.emit()
	await frames(60)
	check(up.sheet == null, "Later didn't hold")
	# Only that build was turned down: it goes on looking by itself, stays quiet about 50, and offers 51.
	var looks := asked.count("version.json")
	up.last = -1e9
	check(await until(func(): return asked.count("version.json") > looks), "after Later it stopped looking")
	await frames(30)
	check(up.sheet == null and "Later" in up.said, "the build put off was offered again: " + up.said)
	post(51, sum)
	up.last = -1e9
	check(await until(func(): return up.sheet != null), "a newer build than the one put off was never offered")
	check(up.sheet == null or "51" in up.words.text, "the offer after Later is for the wrong build")
	if up.sheet != null:
		up.sheet.find_children("*", "Button", true, false)[1].pressed.emit()
	await frames()
	post(50, sum)
	up.look(true)
	check(await until(func(): return up.sheet != null), "asking for updates didn't bring the offer back")
	if shots == "":
		stage.title = false
		await frames()
		check(up.sheet == null, "the offer stayed up over play")
		stage.title = true
		check(await until(func(): return up.sheet != null, 2.0), "the offer didn't come back on the title")

	# The same build, an older one, and a page that is gone: nothing to say.
	for code in [44, 43]:
		post(code, sum)
		fresh(44)
		await up.checked
		await frames()
		check(up.sheet == null and "newest" in up.said, "build %d was offered to build 44" % code)
	files.clear()
	fresh(44)
	await up.checked
	check(up.sheet == null and "reach" in up.said, "a missing page said: " + up.said)
	print("UPDATER PASS" if fails == 0 else "UPDATER FAIL (%d)" % fails)
	quit(0 if fails == 0 else 1)
