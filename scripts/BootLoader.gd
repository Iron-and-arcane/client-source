extends Control

# Keep BootLoader free of MatchEngine/BoardController class_name references
# so ProjectSettings.load_resource_pack(..., true) applies cleanly before MainBoard loads.

const BASE_PACK_VERSION: int = 23
const DEFAULT_SERVER_URL: String = "https://artifact-mobile.tail311fc5.ts.net"
const LEGACY_LOCAL_URL: String = "http://127.0.0.1" # sanitized local LAN dev address
const SERVER_URL_FILE: String = "user://server_url.txt"
const BETA_AUTH_FILE: String = "user://beta_auth.json"
const DEVICE_ID_FILE: String = "user://device_id.txt"
const PATCH_FILE: String = "user://game_patch.pck"
const PATCH_TMP_FILE: String = "user://game_patch.tmp"
const PATCH_VER_FILE: String = "user://patch_version.txt"

@onready var version_lbl: Label = $Center/Panel/VBox/VersionLbl
@onready var status_lbl: Label = $Center/Panel/VBox/StatusLbl
@onready var progress_bar: ProgressBar = $Center/Panel/VBox/ProgressBar
@onready var beta_box: VBoxContainer = $Center/Panel/VBox/BetaBox
@onready var code_edit: LineEdit = $Center/Panel/VBox/BetaBox/CodeEdit
@onready var activate_btn: Button = $Center/Panel/VBox/BetaBox/ActivateBtn
@onready var skip_btn: Button = $Center/Panel/VBox/SkipBtn
@onready var auth_http: HTTPRequest = $AuthHttp
@onready var version_http: HTTPRequest = $VersionHttp
@onready var pack_http: HTTPRequest = $PackHttp

var _server_url: String = DEFAULT_SERVER_URL
var _local_ver: int = BASE_PACK_VERSION
var _pending_ver: int = 0
var _pending_sha256: String = ""
var _pending_size: int = 0
var _launched: bool = false
var _downloading: bool = false
var _beta_auth: Dictionary = {}
var _lang: String = "fi"
var _lang_btn: Button = null
var _title_lbl: Label = null

func _ready() -> void:
	var all_args: Array = OS.get_cmdline_args()
	all_args.append_array(OS.get_cmdline_user_args())
	if all_args.has("--server") or (DisplayServer.get_name() == "headless" and OS.get_cmdline_user_args().has("--server")):
		get_tree().change_scene_to_file.call_deferred("res://scenes/MatchServer.tscn")
		return

	_server_url = _load_server_url()
	_lang = _load_lang()
	_local_ver = maxi(BASE_PACK_VERSION, _load_cached_patch_version())
	_setup_lang_ui()
	_apply_boot_lang()
	_style_activate_btn()
	skip_btn.pressed.connect(_on_skip_pressed)
	activate_btn.pressed.connect(_on_activate_pressed)
	code_edit.text_submitted.connect(func(_t: String): _on_activate_pressed())
	auth_http.request_completed.connect(_on_auth_completed)
	version_http.request_completed.connect(_on_version_completed)
	pack_http.request_completed.connect(_on_pack_completed)

	_beta_auth = get_beta_auth()
	if _beta_auth.is_empty():
		_show_beta_prompt(_bt("Syötä saamasi henkilökohtainen kutsukoodi.", "Enter your personal beta invite code."))
	else:
		progress_bar.value = 5.0
		status_lbl.text = _bt("Vahvistetaan beta-käyttöoikeutta...", "Verifying beta access...")
		_request_beta_auth(str(_beta_auth.get("code", "")))

func _bt(fi_txt: String, en_txt: String) -> String:
	return en_txt if _lang == "en" else fi_txt

func _load_lang() -> String:
	if FileAccess.file_exists("user://settings.json"):
		var f := FileAccess.open("user://settings.json", FileAccess.READ)
		if f != null:
			var parsed = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				var sl := str(parsed.get("lang", "")).to_lower()
				if sl == "fi" or sl == "en":
					return sl
				return "fi"
	return "fi" if OS.get_locale_language().to_lower().begins_with("fi") else "en"

func _save_lang(new_lang: String) -> void:
	var data := {"muted": true, "fastCombat": false, "lang": new_lang}
	if FileAccess.file_exists("user://settings.json"):
		var fr := FileAccess.open("user://settings.json", FileAccess.READ)
		if fr != null:
			var parsed = JSON.parse_string(fr.get_as_text())
			if parsed is Dictionary:
				data = parsed
	data["lang"] = new_lang
	var fw := FileAccess.open("user://settings.json", FileAccess.WRITE)
	if fw != null:
		fw.store_string(JSON.stringify(data))
		fw.close()

func _setup_lang_ui() -> void:
	var vbox := $Center/Panel/VBox
	_title_lbl = vbox.get_node_or_null("TitleLbl")
	if vbox == null:
		return
	var top_bar := HBoxContainer.new()
	top_bar.alignment = BoxContainer.ALIGNMENT_END
	_lang_btn = Button.new()
	_lang_btn.custom_minimum_size = Vector2(72, 34)
	_lang_btn.pressed.connect(func():
		_lang = "en" if _lang == "fi" else "fi"
		_save_lang(_lang)
		_apply_boot_lang()
	)
	top_bar.add_child(_lang_btn)
	vbox.add_child(top_bar)
	vbox.move_child(top_bar, 0)

func _apply_boot_lang() -> void:
	if _lang_btn != null:
		_lang_btn.text = "🌐 EN" if _lang == "fi" else "🌐 FI"
	version_lbl.text = _bt("Pakettiversio: %d · %s", "Pack version: %d · %s") % [_local_ver, _server_url]
	activate_btn.text = _bt("Aktivoi betakoodi", "Activate Beta Code")
	code_edit.placeholder_text = _bt("Syötä kutsukoodi (esim. BETA-XXXXXX)", "Invite code (e.g. BETA-XXXXXX)")
	skip_btn.text = _bt("Käynnistä nykyisellä versiolla", "Launch current version")
	if beta_box.visible:
		status_lbl.text = _bt("Syötä saamasi henkilökohtainen kutsukoodi.", "Enter your personal beta invite code.")

func _style_activate_btn() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.13, 0.44, 0.26, 1.0)
	sb.border_color = Color(0.38, 0.88, 0.56, 1.0)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	activate_btn.add_theme_stylebox_override("normal", sb)
	activate_btn.add_theme_stylebox_override("hover", sb)
	activate_btn.add_theme_stylebox_override("pressed", sb)
	activate_btn.add_theme_color_override("font_color", Color(1, 1, 1))

static func get_device_id() -> String:
	var hw_id := OS.get_unique_id().strip_edges()
	if not hw_id.is_empty():
		return ("dev-" + hw_id + "-artifact").sha256_text().substr(0, 32)
	if FileAccess.file_exists(DEVICE_ID_FILE):
		var f := FileAccess.open(DEVICE_ID_FILE, FileAccess.READ)
		if f != null:
			var existing := f.get_as_text().strip_edges()
			if not existing.is_empty():
				return existing
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var fallback := ("fb-%d-%d" % [Time.get_unix_time_from_system(), rng.randi()]).sha256_text().substr(0, 32)
	var fw := FileAccess.open(DEVICE_ID_FILE, FileAccess.WRITE)
	if fw != null:
		fw.store_string(fallback)
		fw.close()
	return fallback

static func get_beta_auth() -> Dictionary:
	if not FileAccess.file_exists(BETA_AUTH_FILE):
		return {}
	var f := FileAccess.open(BETA_AUTH_FILE, FileAccess.READ)
	if f == null:
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	if not (parsed is Dictionary):
		return {}
	var d: Dictionary = parsed
	if str(d.get("deviceId", "")) != get_device_id():
		return {}
	if str(d.get("code", "")).is_empty() or str(d.get("token", "")).is_empty():
		return {}
	return d

static func save_beta_auth(d: Dictionary) -> void:
	var fw := FileAccess.open(BETA_AUTH_FILE, FileAccess.WRITE)
	if fw != null:
		fw.store_string(JSON.stringify(d))
		fw.close()

static func clear_beta_auth() -> void:
	if FileAccess.file_exists(BETA_AUTH_FILE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(BETA_AUTH_FILE))

func _beta_headers() -> PackedStringArray:
	if _beta_auth.is_empty():
		return PackedStringArray()
	return PackedStringArray([
		"X-Beta-Code: %s" % str(_beta_auth.get("code", "")),
		"X-Device-Id: %s" % str(_beta_auth.get("deviceId", "")),
		"X-Beta-Token: %s" % str(_beta_auth.get("token", ""))
	])

func _show_beta_prompt(msg: String, is_err: bool = false) -> void:
	beta_box.visible = true
	progress_bar.visible = false
	skip_btn.visible = false
	activate_btn.disabled = false
	status_lbl.add_theme_color_override("font_color", Color(1.0, 0.56, 0.56) if is_err else Color(0.90, 0.94, 0.98))
	status_lbl.text = msg
	code_edit.grab_focus()

func _on_activate_pressed() -> void:
	var c := code_edit.text.strip_edges().to_upper()
	if c.is_empty():
		_show_beta_prompt(_bt("Syötä ensin kutsukoodi.", "Enter your invite code first."), true)
		return
	activate_btn.disabled = true
	status_lbl.add_theme_color_override("font_color", Color(0.90, 0.94, 0.98))
	status_lbl.text = _bt("Tarkistetaan koodia palvelimelta...", "Verifying invite code...")
	_request_beta_auth(c)

func _request_beta_auth(code: String) -> void:
	var url := _server_url.rstrip("/") + "/api/auth"
	var payload := JSON.stringify({"code": code.strip_edges().to_upper(), "deviceId": get_device_id()})
	var hdrs := PackedStringArray(["Content-Type: application/json"])
	var err := auth_http.request(url, hdrs, HTTPClient.METHOD_POST, payload)
	if err != OK:
		if not _beta_auth.is_empty():
			_fallback_launch(_bt("Offline-tila (beta vahvistettu). Käynnistetään paikallinen versio...", "Offline mode (beta verified). Launching local version..."))
		else:
			_show_beta_prompt(_bt("Yhteysvirhe (%d). Yhdistä internetiin aktivoidaksesi.", "Connection error (%d). Connect to internet to activate.") % err, true)

func _on_auth_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if _launched:
		return
	if result != HTTPRequest.RESULT_SUCCESS:
		if not _beta_auth.is_empty():
			_fallback_launch(_bt("Offline-tila (beta vahvistettu). Käynnistetään paikallinen versio...", "Offline mode (beta verified). Launching local version..."))
		else:
			_show_beta_prompt(_bt("Palvelimeen ei saatu yhteyttä. Tarkista netti ja yritä uudelleen.", "Could not reach server. Check your connection and retry."), true)
		return

	var parsed = JSON.parse_string(body.get_string_from_utf8())
	var info: Dictionary = parsed if parsed is Dictionary else {}
	if response_code == 200 and bool(info.get("ok", false)):
		_beta_auth = {
			"code": str(info.get("code", "")),
			"deviceId": str(info.get("deviceId", get_device_id())),
			"token": str(info.get("token", "")),
			"label": str(info.get("label", ""))
		}
		save_beta_auth(_beta_auth)
		beta_box.visible = false
		progress_bar.visible = true
		status_lbl.add_theme_color_override("font_color", Color(0.90, 0.94, 0.98))
		_start_ota_check()
	else:
		clear_beta_auth()
		_beta_auth = {}
		var emsg := str(info.get("error", "Kutsukoodi ei kelpaa tai on peruttu."))
		_show_beta_prompt(emsg, true)

func _start_ota_check() -> void:
	get_tree().create_timer(1.5).timeout.connect(func():
		if not _launched and not _beta_auth.is_empty() and is_instance_valid(skip_btn):
			skip_btn.visible = true
	)
	var v_url: String = _server_url.rstrip("/") + "/version.json"
	status_lbl.text = _bt("Beta: %s · Tarkistetaan päivityksiä...", "Beta: %s · Checking for updates...") % str(_beta_auth.get("label", "OK"))
	progress_bar.value = 10.0
	var err := version_http.request(v_url, _beta_headers())
	if err != OK:
		_fallback_launch("Palvelinyhteyttä ei voitu avata (%d)." % err)

func _process(_delta: float) -> void:
	if _downloading and pack_http != null:
		var total: int = pack_http.get_body_size()
		if total <= 0 and _pending_size > 0:
			total = _pending_size
		var got: int = pack_http.get_downloaded_bytes()
		if total > 0:
			var pct: float = clampf(float(got) / float(total) * 100.0, 0.0, 100.0)
			progress_bar.value = pct
			status_lbl.text = _bt("Ladataan päivitystä v%d... %.1f / %.1f MB", "Downloading update v%d... %.1f / %.1f MB") % [
				_pending_ver, float(got) / 1048576.0, float(total) / 1048576.0
			]

static func load_server_url_static() -> String:
	if FileAccess.file_exists(SERVER_URL_FILE):
		var f := FileAccess.open(SERVER_URL_FILE, FileAccess.READ)
		if f != null:
			var txt := f.get_as_text().strip_edges().rstrip("/")
			if not txt.is_empty():
				if txt == LEGACY_LOCAL_URL:
					var fw := FileAccess.open(SERVER_URL_FILE, FileAccess.WRITE)
					if fw != null:
						fw.store_string(DEFAULT_SERVER_URL)
						fw.close()
					return DEFAULT_SERVER_URL
				return txt
	return DEFAULT_SERVER_URL

func _load_server_url() -> String:
	return load_server_url_static()

func _load_cached_patch_version() -> int:
	if not FileAccess.file_exists(PATCH_FILE) or not FileAccess.file_exists(PATCH_VER_FILE):
		return BASE_PACK_VERSION
	var f := FileAccess.open(PATCH_VER_FILE, FileAccess.READ)
	if f == null:
		return BASE_PACK_VERSION
	var ver: int = int(f.get_as_text().strip_edges())
	return ver if ver > BASE_PACK_VERSION else BASE_PACK_VERSION

func _on_version_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if _launched:
		return
	if response_code == 401 or response_code == 403:
		clear_beta_auth()
		_beta_auth = {}
		_show_beta_prompt("Beta-oikeutesi on peruttu.", true)
		return
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		_fallback_launch("Offline-tila (koodi %d). Käynnistetään paikallinen versio..." % response_code)
		return
	var parsed = JSON.parse_string(body.get_string_from_utf8())
	if not (parsed is Dictionary):
		_fallback_launch("Versiotiedosto ei ole kelvollinen.")
		return
	var info: Dictionary = parsed
	var srv_ver: int = int(info.get("versionCode", 0))
	var min_base: int = int(info.get("minBaseVersion", 1))
	if min_base > BASE_PACK_VERSION:
		status_lbl.text = "Perus-APK vaatii päivityksen (v%d). Käynnistetään nykyinen..." % min_base
		_launch_game(_local_ver > BASE_PACK_VERSION)
		return
	if srv_ver <= _local_ver:
		progress_bar.value = 100.0
		status_lbl.text = _bt("Peli on ajan tasalla (v%d).", "Game is up to date (v%d).") % _local_ver
		_launch_game(_local_ver > BASE_PACK_VERSION)
		return

	_pending_ver = srv_ver
	_pending_sha256 = str(info.get("sha256", "")).to_lower()
	_pending_size = int(info.get("size", 0))
	var pck_rel: String = str(info.get("pckUrl", "game.pck"))
	var pck_url: String = pck_rel if pck_rel.begins_with("http") else (_server_url.rstrip("/") + "/" + pck_rel.lstrip("/"))

	if FileAccess.file_exists(PATCH_TMP_FILE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATCH_TMP_FILE))
	pack_http.download_file = PATCH_TMP_FILE
	_downloading = true
	progress_bar.value = 0.0
	status_lbl.text = _bt("Ladataan uutta päivitystä (v%d)...", "Downloading update (v%d)...") % _pending_ver
	var perr := pack_http.request(pck_url, _beta_headers())
	if perr != OK:
		_downloading = false
		_fallback_launch("Päivityksen lataus epäonnistui (%d)." % perr)

func _on_pack_completed(result: int, response_code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	_downloading = false
	if _launched:
		return
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200 or not FileAccess.file_exists(PATCH_TMP_FILE):
		_fallback_launch("Päivityspaketin lataus keskeytyi (%d)." % response_code)
		return
	if not _pending_sha256.is_empty():
		var actual_sha := FileAccess.get_sha256(PATCH_TMP_FILE).to_lower()
		if actual_sha != _pending_sha256:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(PATCH_TMP_FILE))
			_fallback_launch("Päivityspaketin tarkistussumma ei täsmää.")
			return
	var tmp_abs := ProjectSettings.globalize_path(PATCH_TMP_FILE)
	var dst_abs := ProjectSettings.globalize_path(PATCH_FILE)
	if FileAccess.file_exists(PATCH_FILE):
		DirAccess.remove_absolute(dst_abs)
	var mv_err := DirAccess.rename_absolute(tmp_abs, dst_abs)
	if mv_err != OK:
		_fallback_launch("Päivityksen tallennus epäonnistui (%d)." % mv_err)
		return
	var vf := FileAccess.open(PATCH_VER_FILE, FileAccess.WRITE)
	if vf != null:
		vf.store_string(str(_pending_ver))
		vf.close()
	_local_ver = _pending_ver
	progress_bar.value = 100.0
	status_lbl.text = _bt("Päivitys v%d valmis! Käynnistetään...", "Update v%d ready! Launching...") % _local_ver
	_launch_game(true)

func _on_skip_pressed() -> void:
	if _beta_auth.is_empty():
		return
	_downloading = false
	if version_http != null:
		version_http.cancel_request()
	if pack_http != null:
		pack_http.cancel_request()
	_launch_game(_local_ver > BASE_PACK_VERSION)

func _fallback_launch(msg: String) -> void:
	if _beta_auth.is_empty():
		_show_beta_prompt(msg, true)
		return
	status_lbl.text = msg
	get_tree().create_timer(0.45).timeout.connect(func():
		_launch_game(_local_ver > BASE_PACK_VERSION)
	)

func _launch_game(load_patch: bool) -> void:
	if _launched or _beta_auth.is_empty():
		return
	_launched = true
	if load_patch and FileAccess.file_exists(PATCH_FILE):
		var ok := ProjectSettings.load_resource_pack(PATCH_FILE, true)
		if not ok:
			push_warning("Patch pack load failed: " + PATCH_FILE)
	get_tree().change_scene_to_file.call_deferred("res://scenes/MainBoard.tscn")
