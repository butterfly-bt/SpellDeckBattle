extends Control
class_name MainMenuScene

## 主菜单、角色选择、七章入口与最小局外存档（便携路径优先：exe同级 saves/ → user://saves/）。
## 仅保存局外进度：解锁章节、最后角色、已完成章节、最后游玩章节；不保存局内牌组/地图/战斗状态。

enum Screen { MAIN_MENU, CHARACTER_SELECT, CHAPTER_SELECT, CODEX, SETTINGS, CHAPTER_RESULT, IN_GAME }

const CHAPTER_NAMES: Array[String] = [
	"地下回廊", "幽暗林径", "寒雾禁地", "争锋迷宫", "暗影议厅", "幽湖遗器", "终局堡垒"
]
const DATA_DIR := "res://data/"
const SAVE_REL_PATH := "saves/save.json"
const LEGACY_SAVE_PATH := "user://save.json"
const SAVE_VERSION := 1
## 外置图片目录：背景与角色立绘（与 Battle 四级优先链一致）。
const BG_DIR := "art/bg/"
const CHARACTER_ART_DIR := "art/characters/"

## 当前进程内的解锁进度（启动时由存档覆盖；重置存档时回到 1）。
static var unlocked_chapter: int = 1
static var selected_character_id: String = ""
static var dev_mode: bool = false

## 局外存档字段（与 save.json 一一对应）。
var save_exists: bool = false
var last_character_id: String = "victor"
var completed_chapters: Array[int] = []
var last_played_chapter: int = 1
var dev_mode_enabled: bool = false

@onready var menu_hint_label: Label = $MainMenuPanel/MenuHintLabel
@onready var start_button: Button = $MainMenuPanel/StartButton
@onready var continue_button: Button = $MainMenuPanel/ContinueButton
@onready var codex_button: Button = $MainMenuPanel/CodexButton
@onready var settings_button: Button = $MainMenuPanel/SettingsButton
@onready var quit_button: Button = $MainMenuPanel/QuitButton

@onready var character_panel: Panel = $CharacterPanel
@onready var character_info_label: Label = $CharacterPanel/CharacterInfoLabel
@onready var character_choices: VBoxContainer = $CharacterPanel/CharacterChoices
@onready var character_back_button: Button = $CharacterPanel/CharacterBackButton

@onready var chapter_panel: Panel = $ChapterPanel
@onready var chapter_info_label: Label = $ChapterPanel/ChapterInfoLabel
@onready var chapter_hint_label: Label = $ChapterPanel/ChapterHintLabel
@onready var chapter_choices: VBoxContainer = $ChapterPanel/ChapterChoices
@onready var chapter_back_button: Button = $ChapterPanel/ChapterBackButton

@onready var codex_panel: Panel = $CodexPanel
@onready var codex_close_button: Button = $CodexPanel/CodexCloseButton
@onready var settings_panel: Panel = $SettingsPanel
@onready var settings_save_label: Label = $SettingsPanel/SettingsSaveLabel
@onready var dev_mode_check: CheckButton = $SettingsPanel/DevModeCheck
@onready var reset_save_button: Button = $SettingsPanel/ResetSaveButton
@onready var settings_close_button: Button = $SettingsPanel/SettingsCloseButton

@onready var result_panel: Panel = $ResultPanel
@onready var result_label: Label = $ResultPanel/ResultLabel
@onready var result_chapters_button: Button = $ResultPanel/ResultChaptersButton
@onready var result_menu_button: Button = $ResultPanel/ResultMenuButton

@onready var battle_host: Control = $BattleHost

var config: Dictionary = {}
var character_list: Array[Dictionary] = []
var current_screen: Screen = Screen.MAIN_MENU
var _current_battle: Control = null

## F11 在全屏与最大化窗口间切换（菜单与战斗共用同一窗口）。
func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_F11:
		var win := get_window()
		if win.mode == Window.MODE_FULLSCREEN or win.mode == Window.MODE_EXCLUSIVE_FULLSCREEN:
			win.mode = Window.MODE_MAXIMIZED
		else:
			win.mode = Window.MODE_FULLSCREEN
		return
	if key != null and key.pressed and not key.echo and (key.keycode == KEY_ESCAPE or key.physical_keycode == KEY_ESCAPE):
		# 主菜单按 ESC 不打开暂停菜单，也不退出；仅消费按键。
		get_viewport().set_input_as_handled()

## Android 系统返回键在主菜单不做任何操作（不打开暂停菜单、不误退出）。
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		pass

func _ready() -> void:
	var cfg_rows := _load_csv(DATA_DIR + "config.csv")
	config = cfg_rows[0] if not cfg_rows.is_empty() else {}
	character_list = _load_csv(DATA_DIR + "characters.csv")
	_load_save()
	start_button.pressed.connect(func(): _show_screen(Screen.CHARACTER_SELECT))
	continue_button.pressed.connect(_on_continue_pressed)
	codex_button.pressed.connect(func(): _show_screen(Screen.CODEX))
	settings_button.pressed.connect(func(): _show_screen(Screen.SETTINGS))
	quit_button.pressed.connect(_on_quit_pressed)
	codex_close_button.pressed.connect(func(): _show_screen(Screen.MAIN_MENU))
	settings_close_button.pressed.connect(func(): _show_screen(Screen.MAIN_MENU))
	dev_mode_check.toggled.connect(_on_dev_mode_toggled)
	reset_save_button.pressed.connect(_reset_save)
	character_back_button.pressed.connect(func(): _show_screen(Screen.MAIN_MENU))
	chapter_back_button.pressed.connect(func(): _show_screen(Screen.MAIN_MENU))
	result_chapters_button.pressed.connect(func(): _show_screen(Screen.CHAPTER_SELECT))
	result_menu_button.pressed.connect(func(): _show_screen(Screen.MAIN_MENU))
	_apply_menu_background()
	_build_character_buttons()
	_show_screen(Screen.MAIN_MENU)
	_apply_safe_area_margins()


# ---------------- 局外存档（user://save.json） ----------------

func _parse_save_int(value, fallback: int) -> int:
	if typeof(value) == TYPE_INT:
		return int(value)
	if typeof(value) == TYPE_FLOAT:
		return int(value)
	if typeof(value) == TYPE_STRING:
		var s := str(value).strip_edges()
		if s.is_valid_int():
			return int(s)
	return fallback

func _default_character_id() -> String:
	if not _character_by_id("victor").is_empty():
		return "victor"
	if not character_list.is_empty():
		return str(character_list[0].get("id", "victor"))
	return "victor"

## exe 同级便携目录：导出后与 game.pck、art/、saves/ 同级；开发期为 Godot 可执行文件所在目录。
func _exe_dir() -> String:
	return OS.get_executable_path().get_base_dir()

# ---------------- 外置图片（背景 / 角色立绘，四级优先链与 Battle 一致） ----------------

const PNG_MAGIC: Array = [137, 80, 78, 71, 13, 10, 26, 10]
var _menu_texture_cache: Dictionary = {}

## 平台判断：Android 跳过 exe 同级 art/。
func _is_android() -> bool:
	return OS.has_feature("android") or OS.get_name() == "Android"

## 外置图片候选路径：桌面 exe 同级 → user:// → res://；Android user:// → res://（已导入/打包）。
func texture_candidates_for_platform(rel_path: String, android: bool) -> Array[String]:
	var out: Array[String] = []
	if android:
		out.append("user://" + rel_path)
		out.append("res://" + rel_path)
		return out
	out.append(_exe_dir().path_join(rel_path))
	out.append("user://" + rel_path)
	out.append("res://" + rel_path)
	return out

func _menu_texture_candidates(rel_path: String) -> Array[String]:
	return texture_candidates_for_platform(rel_path, _is_android())

## 校验 PNG 头尾（魔数 + IEND），损坏/截断文件判无效。
func _menu_png_valid(bytes: PackedByteArray) -> bool:
	if bytes.size() < 16:
		return false
	for i in 8:
		if bytes[i] != PNG_MAGIC[i]:
			return false
	var start := maxi(0, bytes.size() - 16)
	for i in range(start, bytes.size() - 3):
		if bytes[i] == 0x49 and bytes[i + 1] == 0x45 and bytes[i + 2] == 0x4E and bytes[i + 3] == 0x44:
			return true
	return false

## 优先级：exe 同级 art/ → user://art/ → res://（已导入）→ null（回退默认绘制）。
func _menu_file_stamp(path: String) -> String:
	if path.begins_with("res://") or not FileAccess.file_exists(path):
		return ""
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	var sz := f.get_length()
	f.close()
	return "%d:%d" % [FileAccess.get_modified_time(path), sz]

func _menu_texture(rel_path: String) -> Texture2D:
	if _menu_texture_cache.has(rel_path):
		var cached: Texture2D = _menu_texture_cache[rel_path]
		var cached_src := str(_menu_texture_cache.get(rel_path + "|src", ""))
		var valid := cached != null and cached_src != ""
		if valid and not cached_src.begins_with("res://"):
			if not FileAccess.file_exists(cached_src) or str(_menu_texture_cache.get(rel_path + "|stamp", "")) != _menu_file_stamp(cached_src):
				valid = false
		if valid:
			for cand in _menu_texture_candidates(rel_path):
				if cand == cached_src:
					break
				if not cand.begins_with("res://") and FileAccess.file_exists(cand):
					valid = false
					break
		if valid:
			return cached
		_menu_texture_cache.erase(rel_path)
		_menu_texture_cache.erase(rel_path + "|src")
		_menu_texture_cache.erase(rel_path + "|stamp")
	for path in _menu_texture_candidates(rel_path):
		var tex: Texture2D = null
		if path.begins_with("res://"):
			if ResourceLoader.exists(path):
				tex = load(path) as Texture2D
		elif FileAccess.file_exists(path):
			var file := FileAccess.open(path, FileAccess.READ)
			if file != null:
				var bytes := file.get_buffer(maxi(0, file.get_length()))
				file.close()
				if _menu_png_valid(bytes):
					var img := Image.new()
					if img.load_png_from_buffer(bytes) == OK and not img.is_empty():
						tex = ImageTexture.create_from_image(img)
		if tex != null:
			_menu_texture_cache[rel_path] = tex
			_menu_texture_cache[rel_path + "|src"] = path
			_menu_texture_cache[rel_path + "|stamp"] = _menu_file_stamp(path)
			return tex
	return null

## 安全区边距（设计分辨率 1280x720）；无安全区信息或桌面环境返回 0 回退。
func _safe_area_margins() -> Vector4:
	if DisplayServer.get_name() == "Headless":
		return Vector4.ZERO
	var win := get_window()
	if win == null:
		return Vector4.ZERO
	var win_size := win.size
	if win_size.x <= 0 or win_size.y <= 0:
		return Vector4.ZERO
	var safe := DisplayServer.get_display_safe_area()
	if safe.size.x <= 0 or safe.size.y <= 0:
		return Vector4.ZERO
	var win_pos := win.position
	var left_px := maxi(0, safe.position.x - win_pos.x)
	var top_px := maxi(0, safe.position.y - win_pos.y)
	var right_px := maxi(0, (win_pos.x + win_size.x) - (safe.position.x + safe.size.x))
	var bottom_px := maxi(0, (win_pos.y + win_size.y) - (safe.position.y + safe.size.y))
	if left_px == 0 and top_px == 0 and right_px == 0 and bottom_px == 0:
		return Vector4.ZERO
	var sx := 1280.0 / float(win_size.x)
	var sy := 720.0 / float(win_size.y)
	return Vector4(float(left_px) * sx, float(top_px) * sy, float(right_px) * sx, float(bottom_px) * sy)

func _apply_safe_area_margins() -> void:
	var margins := _safe_area_margins()
	if margins == Vector4.ZERO:
		return
	var title := get_node_or_null("TitleLabel") as Label
	if title != null:
		title.offset_left += margins.x
		title.offset_top += margins.y

## 主菜单背景：art/bg/bg_menu.png，存在时覆盖默认深色底（保持宽高比 cover）。
func _apply_menu_background() -> void:
	var tex := _menu_texture(BG_DIR + "bg_menu.png")
	if tex == null:
		return
	var tr := TextureRect.new()
	tr.name = "BgImage"
	tr.texture = tex
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tr)
	move_child(tr, 1)
	tr.position = Vector2.ZERO
	tr.size = Vector2(1280, 720)

func _portable_save_path() -> String:
	return _exe_dir().path_join(SAVE_REL_PATH)

func _user_save_path() -> String:
	return "user://" + SAVE_REL_PATH

## 存档路径优先级：桌面 exe 同级 saves/save.json → user://saves/save.json → 旧版 user://save.json；
## Android 固定 user://saves/save.json（不读取 exe 同级，也不申请外部存储权限）。
func save_path_priority(android: bool) -> Array[String]:
	var out: Array[String] = []
	if not android:
		out.append(_portable_save_path())
	out.append(_user_save_path())
	if not android:
		out.append(LEGACY_SAVE_PATH)
	return out

func save_write_candidates(android: bool) -> Array[String]:
	var out: Array[String] = []
	if not android:
		out.append(_portable_save_path())
	out.append(_user_save_path())
	return out

func _save_read_path() -> String:
	for p in save_path_priority(_is_android()):
		if FileAccess.file_exists(p):
			return p
	return ""

## 读取存档；缺失、损坏或字段缺失时逐项回退默认值，不报错、不阻塞启动。
func _load_save() -> void:
	save_exists = false
	unlocked_chapter = 1
	last_character_id = _default_character_id()
	completed_chapters.clear()
	last_played_chapter = 1
	dev_mode_enabled = false
	dev_mode = false
	selected_character_id = last_character_id
	var read_path := _save_read_path()
	if read_path == "":
		return
	var file := FileAccess.open(read_path, FileAccess.READ)
	if file == null:
		return
	var text := file.get_as_text()
	file.close()
	# 使用 JSON 实例解析：损坏内容返回错误码而不向引擎输出报错。
	var json := JSON.new()
	if json.parse(text) != OK:
		return
	var parsed = json.data
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var data: Dictionary = parsed
	save_exists = true
	unlocked_chapter = clampi(_parse_save_int(data.get("unlocked_chapter", 1), 1), 1, CHAPTER_NAMES.size())
	var cid := str(data.get("last_character_id", ""))
	if cid == "" or _character_by_id(cid).is_empty():
		cid = _default_character_id()
	last_character_id = cid
	selected_character_id = cid
	var raw_completed = data.get("completed_chapters", [])
	if typeof(raw_completed) == TYPE_ARRAY:
		for item in raw_completed:
			var chapter := _parse_save_int(item, 0)
			if chapter >= 1 and chapter <= CHAPTER_NAMES.size() and not completed_chapters.has(chapter):
				completed_chapters.append(chapter)
	completed_chapters.sort()
	last_played_chapter = clampi(_parse_save_int(data.get("last_played_chapter", 1), 1), 1, CHAPTER_NAMES.size())
	var raw_dev = data.get("dev_mode", false)
	dev_mode_enabled = (raw_dev == true) or (str(raw_dev).strip_edges().to_lower() == "true")
	dev_mode = dev_mode_enabled
	if is_instance_valid(dev_mode_check):
		dev_mode_check.set_pressed_no_signal(dev_mode_enabled)

func _on_dev_mode_toggled(pressed: bool) -> void:
	dev_mode_enabled = pressed
	dev_mode = pressed
	# 若战斗场景已存在，立即同步开关状态（设置切换即时生效）。
	if _current_battle != null and is_instance_valid(_current_battle):
		_current_battle.set("dev_mode", pressed)
		if _current_battle.has_method("_update_dev_visibility"):
			_current_battle.call("_update_dev_visibility")
	_write_save()
	_refresh_settings_label("开发者模式已%s" % ("开启" if pressed else "关闭"))

## 写回仅含局外进度的存档；局内牌组/地图/战斗状态一律不写入。
## 路径优先级：exe 同级 saves/（目录自动创建）→ user://saves/；两者都不可写时保留内存默认值，不崩溃。
func _write_save() -> bool:
	var data := {
		"version": SAVE_VERSION,
		"unlocked_chapter": unlocked_chapter,
		"last_character_id": last_character_id,
		"completed_chapters": completed_chapters,
		"last_played_chapter": last_played_chapter,
		"dev_mode": dev_mode_enabled
	}
	var text := JSON.stringify(data, "\t")
	for path in save_write_candidates(_is_android()):
		var dir_path := path.get_base_dir()
		if dir_path.begins_with("user://") or dir_path.begins_with("res://"):
			DirAccess.make_dir_recursive_absolute(dir_path)
		else:
			var dir := DirAccess.open(dir_path.get_base_dir())
			if dir == null or dir.make_dir_recursive(dir_path.get_file()) != OK:
				continue
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file != null:
			file.store_string(text)
			file.close()
			save_exists = true
			return true
	return false

## 有效存档判定：文件成功解析，或内存/文件中已有解锁或完成章节记录。
func _has_valid_save() -> bool:
	return save_exists or unlocked_chapter > 1 or not completed_chapters.is_empty()

func _on_continue_pressed() -> void:
	if not _has_valid_save():
		menu_hint_label.text = "暂无可用存档，请开始游戏"
		return
	_load_save()
	selected_character_id = last_character_id
	_refresh_main_menu_state()
	_show_screen(Screen.CHAPTER_SELECT)

## 重置存档：写回默认值并刷新主菜单、角色与章节状态。
func _reset_save() -> void:
	unlocked_chapter = 1
	last_character_id = _default_character_id()
	selected_character_id = last_character_id
	completed_chapters.clear()
	last_played_chapter = 1
	dev_mode_enabled = false
	dev_mode = false
	if is_instance_valid(dev_mode_check):
		dev_mode_check.set_pressed_no_signal(false)
	_write_save()
	_build_character_buttons()
	_refresh_main_menu_state()
	if chapter_panel.visible:
		_refresh_chapter_view()
	_refresh_settings_label("已重置存档：第 1 章解锁，完成章节已清空")

func _refresh_settings_label(prefix: String = "") -> void:
	var cname := _character_name(last_character_id)
	var done_text := "无" if completed_chapters.is_empty() else str(completed_chapters)
	var base := "存档：%s｜已解锁至第 %d 章｜最后角色 %s｜已完成章节 %s｜最后游玩第 %d 章｜开发者模式 %s" % [
		"已存在" if _has_valid_save() else "无", unlocked_chapter, cname, done_text, last_played_chapter,
		"开启" if dev_mode_enabled else "关闭"
	]
	settings_save_label.text = base if prefix == "" else "%s\n%s" % [prefix, base]

func _refresh_main_menu_state() -> void:
	var can_continue := _has_valid_save()
	continue_button.disabled = not can_continue
	continue_button.text = "继续游戏"
	if can_continue:
		menu_hint_label.text = "存档已就绪：角色 %s｜已解锁至第 %d 章" % [
			_character_name(last_character_id), unlocked_chapter
		]
	else:
		menu_hint_label.text = "选择入口开始本局挑战（暂无可用存档）"

func _on_quit_pressed() -> void:
	if DisplayServer.get_name() == "headless":
		menu_hint_label.text = "退出游戏占位：当前环境无桌面窗口"
	else:
		get_tree().quit()

func _show_screen(scr: Screen) -> void:
	current_screen = scr
	for panel in [character_panel, chapter_panel, codex_panel, settings_panel, result_panel]:
		panel.visible = false
	$MainMenuPanel.visible = false
	battle_host.visible = false
	match scr:
		Screen.MAIN_MENU:
			$MainMenuPanel.visible = true
			_refresh_main_menu_state()
		Screen.CHARACTER_SELECT:
			character_panel.visible = true
			_build_character_buttons()
		Screen.CHAPTER_SELECT:
			chapter_panel.visible = true
			_refresh_chapter_view()
		Screen.CODEX:
			codex_panel.visible = true
		Screen.SETTINGS:
			settings_panel.visible = true
			_refresh_settings_label()
		Screen.CHAPTER_RESULT:
			result_panel.visible = true
		Screen.IN_GAME:
			battle_host.visible = true

func _build_character_buttons() -> void:
	for child in character_choices.get_children():
		character_choices.remove_child(child)
		child.queue_free()
	var total_cards := 0
	for ch in character_list:
		var cid := str(ch.get("id", ""))
		var cname := str(ch.get("name_cn", ""))
		var hp := int(ch.get("hp", 0))
		var passive_key := str(ch.get("passive", "")).split(":")[0].strip_edges()
		var deck_count := _starter_deck_total(str(ch.get("starter_deck", "")))
		total_cards += deck_count
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(640, 44)
		btn.text = "%s｜HP %d｜被动 %s｜初始牌组 %d 张" % [cname, hp, passive_key, deck_count]
		# 角色立绘：art/characters/{character_id}.png，兼容 art 列自定义文件名；缺图回退纯文本按钮。
		var portrait := _menu_character_texture(ch)
		btn.set_meta("character_id", cid)
		btn.set_meta("portrait_path", CHARACTER_ART_DIR + cid + ".png")
		if portrait != null:
			btn.icon = portrait
			btn.expand_icon = true
			btn.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var chosen: Dictionary = ch
		btn.pressed.connect(func(): _select_character(chosen))
		character_choices.add_child(btn)
	character_info_label.text = "从 characters.csv 读取 %d 名角色，共 %d 张初始牌" % [character_list.size(), total_cards]

func _menu_character_texture(ch: Dictionary) -> Texture2D:
	var cid := str(ch.get("id", "")).strip_edges()
	if cid != "":
		var tex := _menu_texture(CHARACTER_ART_DIR + cid + ".png")
		if tex != null:
			return tex
	var art_id := str(ch.get("art", "")).strip_edges()
	if art_id != "" and art_id != cid:
		return _menu_texture(CHARACTER_ART_DIR + art_id + ".png")
	return null

func _starter_deck_total(text: String) -> int:
	var total := 0
	for entry in text.split(";", false):
		var parts := entry.strip_edges().split(":", false)
		if parts.size() >= 2:
			total += int(parts[1].strip_edges())
	return total

func _select_character(ch: Dictionary) -> void:
	selected_character_id = str(ch.get("id", ""))
	last_character_id = selected_character_id
	_write_save()
	_show_screen(Screen.CHAPTER_SELECT)

func _character_by_id(cid: String) -> Dictionary:
	for ch in character_list:
		if str(ch.get("id", "")) == cid:
			return ch
	return {}

func _character_name(cid: String) -> String:
	var ch := _character_by_id(cid)
	if ch.is_empty():
		return cid if cid != "" else "--"
	return str(ch.get("name_cn", cid))

func _chapter_name(index: int) -> String:
	if index >= 1 and index <= CHAPTER_NAMES.size():
		return CHAPTER_NAMES[index - 1]
	return ""

func _refresh_chapter_view() -> void:
	for child in chapter_choices.get_children():
		chapter_choices.remove_child(child)
		child.queue_free()
	var ch := _character_by_id(selected_character_id)
	var cname := str(ch.get("name_cn", "未选择")) if not ch.is_empty() else "未选择"
	chapter_info_label.text = "当前角色：%s｜已解锁：第 %d 章 / 共 %d 章" % [cname, unlocked_chapter, CHAPTER_NAMES.size()]
	chapter_hint_label.text = "选择已解锁章节开始；锁定章节完成前置章节 Boss 后解锁"
	for i in range(1, CHAPTER_NAMES.size() + 1):
		var unlocked := i <= unlocked_chapter
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(640, 44)
		btn.text = "第%d章：%s%s" % [i, _chapter_name(i), "" if unlocked else "（未解锁）"]
		var idx := i
		btn.pressed.connect(func(): _on_chapter_pressed(idx))
		chapter_choices.add_child(btn)

func _on_chapter_pressed(index: int) -> void:
	if index > unlocked_chapter:
		chapter_hint_label.text = "未解锁：请先完成第 %d 章 Boss" % (index - 1)
		return
	chapter_hint_label.text = ""
	last_character_id = selected_character_id
	last_played_chapter = clampi(index, 1, CHAPTER_NAMES.size())
	_write_save()
	_enter_chapter(index)

func _clear_battle() -> void:
	if _current_battle != null and is_instance_valid(_current_battle):
		battle_host.remove_child(_current_battle)
		_current_battle.queue_free()
	_current_battle = null

func _enter_chapter(index: int) -> void:
	_clear_battle()
	var ch := _character_by_id(selected_character_id)
	if ch.is_empty() and not character_list.is_empty():
		ch = character_list[0]
	var packed := load("res://scenes/Battle.tscn") as PackedScene
	var battle = packed.instantiate()
	battle.configure_run_character = ch
	battle.configure_run_chapter = index
	battle.configure_run_chapter_name = _chapter_name(index)
	battle.embedded_in_menu = true
	battle.dev_mode = dev_mode_enabled
	battle_host.add_child(battle)
	_current_battle = battle
	battle.chapter_finished.connect(_on_chapter_finished)
	battle.exit_to_menu.connect(_on_exit_to_menu)
	_show_screen(Screen.IN_GAME)

func _on_chapter_finished(index: int, chapter_name: String, character_name: String) -> void:
	# 仅在 Boss 通关结算时进入此回调：立即解锁下一章并写入存档。
	if index >= 1 and index <= CHAPTER_NAMES.size() and not completed_chapters.has(index):
		completed_chapters.append(index)
		completed_chapters.sort()
	last_played_chapter = clampi(index, 1, CHAPTER_NAMES.size())
	if selected_character_id != "":
		last_character_id = selected_character_id
	var unlock_text := ""
	if index + 1 <= CHAPTER_NAMES.size():
		if index + 1 > unlocked_chapter:
			unlocked_chapter = index + 1
		unlock_text = "已解锁：第%d章：%s" % [index + 1, _chapter_name(index + 1)]
	else:
		unlock_text = "全部章节已完成"
	_write_save()
	result_label.text = "章节：第%d章：%s\n角色：%s\n%s" % [index, chapter_name, character_name, unlock_text]
	_clear_battle()
	_show_screen(Screen.CHAPTER_RESULT)

func _on_exit_to_menu() -> void:
	# 中途返回：丢弃当前局，不解锁、不写 completed_chapters。
	_clear_battle()
	_show_screen(Screen.MAIN_MENU)

## 支持 BOM / CRLF / 引号字段与逗号嵌入的轻量 CSV 解析。
func _load_csv(path: String) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("无法读取 CSV：%s" % path)
		return rows
	var text := file.get_as_text()
	file.close()
	# 用 char(65279) 生成 UTF-8 BOM：导出环境下 "\ufeff" 转义会被解析为空串，导致误剥 CSV 首字符。
	if text.begins_with(char(65279)):
		text = text.substr(1)
	text = text.replace("\r\n", "\n").replace("\r", "\n")
	var lines := text.split("\n", false)
	if lines.is_empty():
		return rows
	var headers := _parse_csv_line(str(lines[0]))
	for i in range(1, lines.size()):
		var cells := _parse_csv_line(str(lines[i]))
		if cells.is_empty():
			continue
		var row: Dictionary = {}
		for j in range(mini(headers.size(), cells.size())):
			row[str(headers[j])] = str(cells[j])
		rows.append(row)
	return rows

func _parse_csv_line(line: String) -> Array[String]:
	var out: Array[String] = []
	var cur := ""
	var quoted := false
	for i in line.length():
		var ch := line[i]
		if ch == "\"":
			if quoted and i + 1 < line.length() and line[i + 1] == "\"":
				cur += "\""
				i += 1
			else:
				quoted = not quoted
		elif ch == "," and not quoted:
			out.append(cur)
			cur = ""
		else:
			cur += ch
	out.append(cur)
	return out
