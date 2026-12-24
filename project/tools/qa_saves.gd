extends SceneTree
## Saves that open the campaign right where a play check is hard to reach by playing (Vig, Dec 23). Written by the
## game's own code, so they're real saves; the numbers in them are the only thing made up.
##   three_enemies.cfg     on the map's first fight with three enemies, about to be fought
##   two_bond_scenes.cfg   a fight just won, closed on its CLEAR card, with two bond scenes after it
##   godot --headless --path . --script res://tools/qa_saves.gd        writes them again
## To use one in a browser build: open the game, then in the console
##   localStorage.setItem('save:user://campaign_v1.cfg', `<the file's text>`.replace('rev=99', 'rev=' + Date.now()))
## and load the page again: The campaign, then Continue. The higher revision is what makes it win over the save there.
const State = preload("res://campaign/state.gd")
const D = preload("res://campaign/data.gd")

func _initialize() -> void:
	var st := State.new(State.fresh("vig", "normal"))
	st.start_arc(0)
	st.data.step = "field"
	for f in State.FLOORS.size():
		st.data.field.floor = f
		st.data.field.map = State.make_floor(0, f)
		st.data.field.done = [0]
		for n in st.data.field.map.nodes:
			if n.kind == "battle" and st.node_foes(n).size() == 3:
				st.data.field.at = n.id
				st.data.field.visited = [0, n.id]
				for id in D.FOXES:
					st.data.foxes[id].lv = st.node_level(n)
				write(st, "three_enemies")
				return bonds()
	push_error("no fight with three enemies")
	quit(1)

func bonds() -> void:
	var st := State.new(State.fresh("vig", "normal"))
	st.start_arc(0)
	st.data.step = "field"
	for n in st.data.field.map.nodes:
		if n.kind == "battle":
			st.data.field.at = n.id
			st.data.field.visited = [0, n.id]
			break
	st.data.stats.battles = 1
	var ranked := []
	for id in ["blitzo", "claude"]:
		ranked.append([id, "vig", st.add_bond(id, "vig", 1)])
	st.mark_won({"xp": 25, "cash": 12, "news": {}, "rank_up": ranked})
	st.data.cash += 12
	write(st, "two_bond_scenes")
	quit()

func write(st, named: String) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("run", "data", st.data)
	cfg.set_value("save", "rev", 99)
	cfg.save("res://tools/qa_saves/%s.cfg" % named)
	print(named, ": floor ", st.data.field.floor, ", node ", st.data.field.at, ", foes ", st.node_foes(st.here()))
