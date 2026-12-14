extends Node
## Звуки и музыка. Автозагрузка «Sound»: Sound.play("shoot") из любого скрипта.
## Звуки — паки Kenney (CC0) и свои (синтез tools/sound/*.py), музыка — своя, синтез tools/sound/make_music.py.
## Источники в CREDITS.md.

## Сколько вариантов у каждого звука: audio/sfx/<имя>_<номер>.ogg. Случайный вариант = меньше повторов.
const VARIANTS := {
	"shoot": [1, 2, 3], "hit": [0, 1, 2], "death": [0, 1, 2], "xp": [1, 2, 3], "shell": [1],
	"levelup": [1], "hurt": [0, 1], "warning": [1], "slam": [1], "win": [1], "lose": [1], "click": [1],
	"beacon": [1],  # свет маяка у Кракена: синтез tools/sound/make_beacon.py
	# Свои, синтез tools/sound/make_music.py:
	"harpoon": [1, 2, 3], "zap": [1, 2, 3], "squeak": [1, 2, 3], "song": [1, 2, 3],  # оружие героев
	"leader": [1],  # выход вожака: удар и низкий колокол после секунды тишины
	"phase": [1],  # Кракен переходит во 2-ю фазу
	"story": [1], "buy": [1], "nope": [1],  # табличка сюжета, покупка, не хватает ракушек
}
## Цельные дорожки, все — циклы по 20 с (96 ударов в минуту).
const MUSIC := {"menu": "res://audio/music/menu.ogg", "camp": "res://audio/music/camp.ogg",
		"leader": "res://audio/music/leader.ogg", "kraken": "res://audio/music/kraken.ogg",
		"kraken_lit": "res://audio/music/kraken_lit.ogg"}
## «sortie» — музыка вылазки из слоёв одной длины, играют вместе; громкость слоёв растёт с тьмой (set_darkness).
const SORTIE := "sortie"
const LAYERS := ["sea", "wind", "pad", "bass", "arp", "drums", "dark"]
## Громкость треков выровнена по замерам средней громкости (ffmpeg volumedetect), цель около -21,5 дБ.
## У вылазки — при полной тьме, в начале она тише и растёт. Привал нарочно тише.
const MUSIC_DB := {"menu": -1.0, "camp": 0.0, "leader": -3.5, "kraken": -5.5, "kraken_lit": -3.5, SORTIE: -3.5}
const POOL_SIZE := 14
## Поправка громкости каждого звука (дБ), чтобы паки звучали ровно.
const TRIM := {"win": -3.0, "lose": -3.0, "warning": -5.0, "shell": -4.0, "slam": 4.0, "click": 2.0,
		"harpoon": -6.0, "zap": -6.0, "squeak": -6.0, "song": -6.0, "story": -6.0, "buy": -4.0, "nope": -4.0,
		"leader": -1.0}
## Частые звуки не чаще раза в столько секунд, чтобы не было каши.
const MIN_GAP := {"shoot": 0.06, "hit": 0.04, "death": 0.05, "xp": 0.04,
		"harpoon": 0.07, "zap": 0.08, "squeak": 0.06, "song": 0.3}

var _streams := {}
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _last_played := {}
var _music: AudioStreamPlayer
var _music_name := ""
var _music_tween: Tween
var _dark := 0.0  ## 0..1, сколько слоёв вылазки звучит
var _layers_db := {}  ## последняя выставленная громкость слоя, чтобы не трогать поток каждый кадр
var _fade_in := 1.0
var _holding := false  ## музыка ждёт хвост звука заставки


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # звуки меню работают и на паузе
	for sound_name in VARIANTS:
		var list: Array[AudioStream] = []
		for v in VARIANTS[sound_name]:
			list.append(load("res://audio/sfx/%s_%d.ogg" % [sound_name, v]))
		_streams[sound_name] = list
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	_music = AudioStreamPlayer.new()
	add_child(_music)
	Settings.changed.connect(_apply_settings)
	# Щелчок и пружинка на любой кнопке в игре, без подключения в каждом меню.
	get_tree().node_added.connect(_on_node_added)
	# Первая сцена (меню) попадает в дерево раньше, чем этот _ready: её кнопки подключаем вручную.
	_hook_existing.call_deferred(get_tree().root)


func play(sound_name: String, volume_db := 0.0) -> void:
	if not Settings.sound_on or not _streams.has(sound_name):
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_played.get(sound_name, -1.0) < MIN_GAP.get(sound_name, 0.0):
		return
	_last_played[sound_name] = now
	var p := _pool[_next]
	_next = (_next + 1) % POOL_SIZE
	p.stream = (_streams[sound_name] as Array).pick_random()
	p.volume_db = volume_db + TRIM.get(sound_name, 0.0)
	p.pitch_scale = randf_range(0.94, 1.06)  # чуть разная высота, чтобы не надоедало
	p.play()


## Сменить музыку с плавным переходом. Тот же трек не перезапускается.
func play_music(track: String) -> void:
	if track == _music_name:
		return
	_music_name = track
	if _music_tween:
		_music_tween.kill()
	_music_tween = create_tween().set_ignore_time_scale()
	if _music.playing:
		_music_tween.tween_property(_music, "volume_db", -40.0, 0.6)
	_music_tween.tween_callback(_start_track)


## Выход вожака: музыка на секунду стихает, удар с колоколом, и вступает тема вожака.
func boss_entrance(track: String) -> void:
	_music_name = track
	if _music_tween:
		_music_tween.kill()
	_music_tween = create_tween().set_ignore_time_scale()
	if _music.playing:
		_music_tween.tween_property(_music, "volume_db", -60.0, 0.25)
	_music_tween.tween_interval(0.55)
	_music_tween.tween_callback(play.bind("leader"))
	_music_tween.tween_interval(0.35)
	_music_tween.tween_callback(_start_track)


## Музыка не начнётся раньше, чем через sec секунд: так хвост звука заставки не накладывается на меню.
func hold_music(sec: float, fade_in := 2.0) -> void:
	_fade_in = fade_in
	_holding = true
	get_tree().create_timer(sec, true, false, true).timeout.connect(func() -> void:
		_holding = false
		if _music_name != "":
			_start_track())


## Насколько сгустилась тьма (0..1): в вылазке от неё зависят слои музыки.
func set_darkness(x: float) -> void:
	_dark = clampf(x, 0.0, 1.0)
	if _music_name == SORTIE:
		_apply_layers()


## Громкость слоя вылазки (0..1) при тьме x: море и чистый синтезатор с самого начала, дальше бас,
## арпеджио, гул тьмы и барабаны; море и светлый слой немного отступают.
static func layer_gain(layer: String, x: float) -> float:
	match layer:
		"sea": return 1.0 - 0.35 * x
		"wind": return 0.2 + 0.8 * x
		"pad": return 1.0 - 0.45 * x
		"bass": return smoothstep(0.05, 0.2, x)
		"arp": return smoothstep(0.25, 0.4, x)
		"dark": return smoothstep(0.35, 0.9, x)
		"drums": return smoothstep(0.45, 0.55, x)
	return 1.0


func _apply_layers() -> void:
	var s := _music.stream as AudioStreamSynchronized
	if s == null:
		return
	for i in s.stream_count:
		var layer: String = s.get_sync_stream(i).get_meta("layer", "")
		var db := linear_to_db(maxf(layer_gain(layer, _dark), 0.0005))
		if absf(db - float(_layers_db.get(layer, 999.0))) > 0.3:
			_layers_db[layer] = db
			s.set_sync_stream_volume(i, db)


func _load_track(track: String) -> AudioStream:
	if track == SORTIE:
		var layers: Array[AudioStreamOggVorbis] = []
		for layer in LAYERS:
			var path := "res://audio/music/sortie_%s.ogg" % layer
			if ResourceLoader.exists(path):
				var ogg := load(path) as AudioStreamOggVorbis
				ogg.loop = true
				ogg.set_meta("layer", layer)
				layers.append(ogg)
		if layers.is_empty():
			return null
		var sync := AudioStreamSynchronized.new()
		sync.stream_count = layers.size()
		for i in layers.size():
			sync.set_sync_stream(i, layers[i])
		return sync
	if not MUSIC.has(track) or not ResourceLoader.exists(MUSIC[track]):
		return null
	var stream := load(MUSIC[track]) as AudioStreamOggVorbis
	stream.loop = true
	return stream


func _start_track() -> void:
	if _holding:
		return  # ждём хвост заставки: трек, выбранный последним, запустит таймер hold_music
	var stream := _load_track(_music_name)
	if stream == null:
		_music.stop()
		return  # облегчённая сборка для проверки: этой дорожки в ней нет
	_music.stream = stream
	_layers_db.clear()
	_apply_layers()
	_music.volume_db = -30.0
	if Settings.music_on:
		_music.play()
	create_tween().set_ignore_time_scale().tween_property(_music, "volume_db", MUSIC_DB[_music_name], _fade_in)
	_fade_in = 1.0


## Приглушить музыку на время особого события (открытие сундука) и вернуть громкость.
func duck_music(on: bool) -> void:
	if not _music.stream:
		return
	var target: float = MUSIC_DB.get(_music_name, -10.0) + (-18.0 if on else 0.0)
	create_tween().set_ignore_time_scale().tween_property(_music, "volume_db", target, 0.5 if on else 1.2)


## Пауза музыки на время ролика (аутро), потом продолжается с того же места.
func set_music_paused(paused: bool) -> void:
	_music.stream_paused = paused


func _apply_settings() -> void:
	if Settings.music_on and not _music.playing and _music.stream:
		_music.volume_db = MUSIC_DB.get(_music_name, -10.0)
		_music.play()
	elif not Settings.music_on:
		_music.stop()


func _hook_existing(node: Node) -> void:
	_on_node_added(node)
	for child in node.get_children():
		_hook_existing(child)


func _on_node_added(node: Node) -> void:
	if node is BaseButton and not node.has_meta("sound_hooked"):
		node.set_meta("sound_hooked", true)
		(node as BaseButton).pressed.connect(play.bind("click", -6.0))
		UiFx.add_press_feedback(node as BaseButton)
