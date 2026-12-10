extends Node
## Реклама за награду и сундук дня. Автозагрузка «Ads».
##
## Реклама в игре только по желанию игрока: он сам нажимает «▶ … за рекламу» и получает награду.
## Места: второй шанс после поражения (раз за ночь), удвоение ракушек в конце ночи,
## замена задания дня (раз в день) и сундук дня. Принудительной рекламы нет.
##
## Игра зовёт rewarded(reason, on_done). Откуда берётся ролик, решает этот файл:
## — есть плагин AdMob (сборка для телефона через Gradle) — настоящий ролик Google;
## — плагина нет (редактор, ПК) — имитация окном «ТЕСТОВАЯ РЕКЛАМА».
## Номера приложения и блока рекламы — в res://addons/AdmobPlugin/android_export.cfg.
## Перед показом рекламы в Европе спрашивается согласие (Google UMP), как требует закон.

const CONFIG := "res://addons/AdmobPlugin/android_export.cfg"
const CHESTS_PER_DAY := 3  ## сундуков за рекламу в день: обычный, редкий, золотой
## Ракушки в сундуке по редкости [от, до]; плюс CHEST_PER_CHAPTER за каждую пройденную главу.
## Скромно: три сундука за день ~10% дневного дохода (экономика 0.29.0, ~600–700 в день).
const CHEST_RANGE := [[10, 20], [15, 25], [20, 35]]
const CHEST_PER_CHAPTER := 3
const CHEST_UPGRADE_CHANCE := 0.2  ## шанс, что сундук при открытии станет на ступень реже
const RETRY_DELAYS := [5.0, 15.0, 30.0, 60.0, 120.0]  ## повторная загрузка ролика, если не пришёл

var _admob: Node  ## узел Admob из плагина, только на телефоне
var _is_real := false
## Блоки рекламы AdMob по местам: второй шанс, удвоение, задания дня (замена и сундук).
const SLOTS := ["revive", "double", "daily"]
const SLOT_OF := {"revive": "revive", "double": "double", "reroll": "daily", "quest": "daily", "chest": "daily"}
const TEST_UNIT := "ca-app-pub-3940256099942544/5224354917"  ## тестовый блок Google «за награду»
var _units := {}  ## место -> номер блока
var _ready_ads := {}  ## место -> ad_id загруженного ролика
var _loading_slot := ""  ## грузим по одному месту за раз, чтобы знать, чей пришёл ролик
var _retry := 0
var _initialized := false
var _consent_required := false  ## игрок в зоне, где нужно согласие (ЕС, Великобритания…)
var _privacy_reopen := false  ## игрок сам открыл окно согласия из настроек
## Текущий показ: причина, колбэк и заработана ли награда.
var _pending_reason := ""
var _pending_done := Callable()
var _earned := false


func _ready() -> void:
	_read_config()
	if Engine.has_singleton("AdmobPlugin"):
		_start_admob.call_deferred()


## Настоящая реклама подключена (сборка для телефона с плагином)?
func is_live() -> bool:
	return _admob != null


## Нужна ли кнопка «Настройки конфиденциальности рекламы» (только там, где закон требует согласия).
func privacy_options_required() -> bool:
	return is_live() and _consent_required


## Показать ролик и по его окончании вызвать on_done(true), если награда положена.
## reason — место в игре (revive, double, reroll, chest): для статистики.
func rewarded(reason: String, on_done: Callable) -> void:
	Analytics.design("Ads:%s:Offer" % reason.capitalize())
	if not is_live():
		_fake_ad(reason, on_done)
		return
	# Свой блок места, а если его ролик не успел загрузиться — любой готовый.
	var slot: String = SLOT_OF.get(reason, "daily")
	if not _ready_ads.has(slot) and not _ready_ads.is_empty():
		slot = _ready_ads.keys()[0]
	if not _ready_ads.has(slot):
		# Ролик не загрузился (нет сети или нет рекламы). Игрок не виноват: награда всё равно выдаётся.
		Analytics.design("Ads:%s:NoFill" % reason.capitalize())
		_load()
		on_done.call(true)
		return
	var ad_id: String = _ready_ads[slot]
	_ready_ads.erase(slot)
	_pending_reason = reason
	_pending_done = on_done
	_earned = false
	Sound.set_music_paused(true)
	_admob.show_rewarded_ad(ad_id)


## Окно согласия ещё раз (кнопка в настройках). Нужна по правилам GDPR: согласие можно отозвать.
func show_privacy_options() -> void:
	if not is_live():
		return
	_privacy_reopen = true
	_admob.reset_consent_info()
	_admob.update_consent_info()


# --- Сундуки за рекламу ---------------------------------------------------

## Сколько сундуков уже открыто сегодня.
func chests_today() -> int:
	return SaveData.chest_count if SaveData.chest_day == Daily.today() else 0


func chest_ready() -> bool:
	return chests_today() < CHESTS_PER_DAY


## Редкость следующего сундука: 0 обычный, 1 редкий, 2 золотой (по порядку за день).
func chest_tier() -> int:
	return mini(chests_today(), CHESTS_PER_DAY - 1)


## Пределы награды сундука этой редкости, с поправкой на главу, до которой дошёл игрок.
func chest_range(tier: int) -> Vector2i:
	var bonus := maxi(Nights.CHAPTERS.find(Nights.progress_chapter()), 0) * CHEST_PER_CHAPTER
	var r: Array = CHEST_RANGE[clampi(tier, 0, CHEST_RANGE.size() - 1)]
	return Vector2i(r[0] + bonus, r[1] + bonus)


## Открыть сундук за ролик. on_done(result): {} если не вышло, иначе
## {"amount": ракушки, "tier": редкость после открытия, "from_tier": исходная редкость}.
## Ракушки уже начислены: окно сундука только показывает.
func open_chest(on_done: Callable) -> void:
	if not chest_ready():
		on_done.call({})
		return
	rewarded("chest", func(ok: bool) -> void:
		if not ok:
			on_done.call({})
			return
		var from_tier := chest_tier()
		var tier := from_tier
		if tier < CHESTS_PER_DAY - 1 and randf() < CHEST_UPGRADE_CHANCE:
			tier += 1
		var r := chest_range(tier)
		var amount := randi_range(r.x, r.y)
		SaveData.chest_count = chests_today() + 1
		SaveData.chest_day = Daily.today()
		SaveData.add_shells(amount)
		Analytics.design("Economy:Chest:%d" % (tier + 1), amount)
		on_done.call({"amount": amount, "tier": tier, "from_tier": from_tier}))


# --- AdMob ---------------------------------------------------------------

func _read_config() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CONFIG) != OK:
		return
	var app_id: String = cfg.get_value("Release", "app_id", "")
	_is_real = cfg.get_value("General", "is_real", false) and not app_id.is_empty()
	# APK для своего телефона (особенность test_ads в пресете) — всегда тестовая реклама:
	# нажимать на свою настоящую рекламу AdMob запрещает.
	if OS.has_feature("test_ads") or OS.is_debug_build():
		_is_real = false
	for slot in SLOTS:
		var unit: String = cfg.get_value("Release", "rewarded_" + slot, "")
		_units[slot] = unit if _is_real and not unit.is_empty() else TEST_UNIT


func _start_admob() -> void:
	var script: Script = load("res://addons/AdmobPlugin/Admob.gd")
	_admob = script.new()
	_admob.name = "Admob"
	_admob.is_real = _is_real
	_admob.android_debug_rewarded_id = TEST_UNIT
	_admob.android_real_rewarded_id = TEST_UNIT
	_admob.max_ad_content_rating = 1  ## AdmobConfig.ContentRating.PG
	_admob.remove_rewarded_ads_after_displayed = true
	add_child(_admob)
	_admob.consent_info_updated.connect(_on_consent_info_updated)
	_admob.consent_info_update_failed.connect(func(_e) -> void: _init_ads())
	_admob.consent_form_loaded.connect(func() -> void: _admob.show_consent_form())
	_admob.consent_form_failed_to_load.connect(func(_e) -> void: _init_ads())
	_admob.consent_form_dismissed.connect(func(_e) -> void: _init_ads())
	_admob.initialization_completed.connect(_on_initialized)
	_admob.rewarded_ad_loaded.connect(_on_loaded)
	_admob.rewarded_ad_failed_to_load.connect(_on_failed_to_load)
	_admob.rewarded_ad_user_earned_reward.connect(func(_info, _reward) -> void: _earned = true)
	_admob.rewarded_ad_dismissed_full_screen_content.connect(func(_info) -> void: _finish_show())
	_admob.rewarded_ad_failed_to_show_full_screen_content.connect(func(_info, _e) -> void:
		_earned = true  # не показалось не по вине игрока
		_finish_show())
	# Сначала согласие (Google UMP), потом запуск рекламы.
	_admob.update_consent_info()


func _on_consent_info_updated() -> void:
	var consent = _admob.get_consent_status()
	var status: int = consent.status if consent else 0
	# UserConsent.Status: UNKNOWN 0, NOT_REQUIRED 1, REQUIRED 2, OBTAINED 3.
	_consent_required = status == 2 or status == 3
	if (status == 2 or _privacy_reopen) and _admob.is_consent_form_available():
		_privacy_reopen = false
		_admob.load_consent_form()
	else:
		_init_ads()


func _init_ads() -> void:
	if _initialized:
		return
	_initialized = true
	_admob.initialize()


func _on_initialized(_status) -> void:
	_load()


## Загрузить ролик для первого места, у которого его нет.
func _load() -> void:
	if not is_live() or not _loading_slot.is_empty() or not _initialized:
		return
	for slot in SLOTS:
		if not _ready_ads.has(slot):
			_loading_slot = slot
			var request = _admob.create_rewarded_ad_request()
			request.set_ad_unit_id(_units[slot])
			_admob.load_rewarded_ad(request)
			return


func _on_loaded(info, _response) -> void:
	if not _loading_slot.is_empty():
		_ready_ads[_loading_slot] = info.get_ad_id()
	_loading_slot = ""
	_retry = 0
	_load()


func _on_failed_to_load(_info, _error) -> void:
	_loading_slot = ""
	var delay: float = RETRY_DELAYS[mini(_retry, RETRY_DELAYS.size() - 1)]
	_retry += 1
	get_tree().create_timer(delay, true, false, true).timeout.connect(_load)


func _finish_show() -> void:
	Sound.set_music_paused(false)
	var cb := _pending_done
	var reason := _pending_reason
	_pending_done = Callable()
	_pending_reason = ""
	Analytics.design("Ads:%s:%s" % [reason.capitalize(), "Rewarded" if _earned else "Closed"])
	_load()
	if cb.is_valid():
		cb.call(_earned)


# --- Имитация на ПК -------------------------------------------------------

func _fake_ad(reason: String, on_done: Callable) -> void:
	var ad := FakeAd.new()
	get_tree().root.add_child(ad)
	ad.finished.connect(func(ok: bool) -> void:
		Analytics.design("Ads:%s:%s" % [reason.capitalize(), "Rewarded" if ok else "Closed"])
		on_done.call(ok))
