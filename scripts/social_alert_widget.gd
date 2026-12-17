extends PanelContainer

var manager: Node
var text := Label.new()
var sound := AudioStreamPlayer.new()
var delivered := 0
var remaining := 0.0
var states := {}
var active := false
var pending: Array[String] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_theme_font_size_override("font_size", 18)
	text.add_theme_color_override("font_color", Color.BLACK)
	text.add_theme_color_override("font_outline_color", Color(1, 1, 1, 0.85))
	text.add_theme_constant_override("outline_size", 4)
	add_child(text)
	manager.run_initialized.connect(_reset)
	manager.social_notice.connect(_social_notice)
	manager.event_logged.connect(_event)
	_setup_audio()
	_reset()

func _reset() -> void:
	pending.clear()
	states.clear()
	delivered = 0
	remaining = 0
	active = false
	hide()

func _event(entry: Dictionary) -> void:
	if entry.category == "ADMITTED":
		_notify(str(entry.message).split("entered")[0].strip_edges() + " entered a shelter.")

func _social_notice(kind: String, source: String, payload: Dictionary) -> void:
	match kind:
		"social.post_created": _notify(source + " shared a post.")
		"vehicle.accident": _notify("Traffic accident reported.")
		"authority.deserted": _notify(source + " left their post.")
		"police.task_state", "police.roadblock_state":
			if payload.get("state") == "DISPATCHED":
				_notify("Police dispatched.")

func _notify(message: String, urgent := false) -> void:
	if urgent:
		pending.clear()
	elif remaining > 0:
		if message != text.text and message not in pending and pending.size() < 2:
			pending.append(message)
		return
	text.text = message
	remaining = 5.0
	show()

func _process(delta: float) -> void:
	if remaining > 0:
		remaining -= delta
		if remaining <= 0:
			hide()
			if not pending.is_empty():
				_notify(pending.pop_front())
	var now_active := false
	var failed := false
	for siren in manager.sirens:
		now_active = now_active or siren.state == "ACTIVE"
		if states.get(siren.id) != siren.state:
			states[siren.id] = siren.state
			failed = failed or siren.state in ["DAMAGED", "DESTROYED"]
	if active != now_active:
		active = now_active
		_notify("Sirens activated." if active else "Sirens stopped.", true)
	if failed:
		_notify("Siren damage reported.")
	if manager.social != null:
		var count: int = manager.social.counters.get("alerts_delivered", 0)
		if count > delivered and not manager.social.replaying:
			sound.play()
		delivered = count

func _setup_audio() -> void:
	sound.volume_db = -20
	add_child(sound)
	var stream:=AudioStreamWAV.new(); stream.format=AudioStreamWAV.FORMAT_16_BITS; stream.mix_rate=22050
	var data:=PackedByteArray(); data.resize(4410*2)
	for i in range(4410):
		var t:=float(i)/22050
		var wave: float=sin(TAU*(880 if t<.1 else 1175)*t)*.3*sin(PI*t/.2)
		data.encode_s16(i*2,int(wave*32767))
	stream.data=data; sound.stream=stream
