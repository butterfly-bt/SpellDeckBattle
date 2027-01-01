extends Control
class_name BattleScene

## 最小回合制牌组战斗骨架：单脚本承载场景 UI、状态机、CSV 加载、牌堆、顺序效果结算与拖拽出牌。
## 所有战斗数值均来自 data/ 下四个 CSV，不额外生成管理器或空模块。

signal state_changed(new_state: TurnState)
signal chapter_finished(chapter_index: int, chapter_name: String, character_name: String)
signal exit_to_menu

enum TurnState { PLAYER_TURN, ENEMY_TURN, WIN, LOSE }

const DATA_DIR := "res://data/"
const EFFECT_KEYS: Array[String] = [
	"damage", "ward", "disarm", "stun", "draw", "heal", "burn",
	"attack_down", "vulnerable", "fortitude", "mana_power",
	"corruption", "self_damage", "summon", "mana"
]

## 视觉槽位预留纹理路径：文件不存在时自动回退占位绘制，不报错。
const FRAME_DIR := "art/frames/"
const ART_DIR := "art/cards/"
## 背景 / 角色 / 敌怪外置图片目录（同样走四级优先链）。
const BG_DIR := "art/bg/"
const CHARACTER_ART_DIR := "art/characters/"
const ENEMY_ART_DIR := "art/enemies/"
const UI_ICON_DIR := "art/ui/"
## UI 图标语义 key → 文件名（art/ui/ 下），缺图时回退原文字/数值占位。
const UI_ICON_FILES := {
	"attack": "icon_attack.png",
	"ward": "icon_ward.png",
	"channeling": "icon_channeling.png",
	"control": "icon_control.png",
	"summon": "icon_summon.png",
	"mana": "icon_mana.png",
	"ward_stat": "icon_ward_stat.png",
	"vulnerable": "icon_vulnerable.png",
	"attack_down": "icon_attack_down.png",
	"burn": "icon_burn.png",
	"corruption": "icon_corruption.png",
	"gold": "icon_gold.png"
}
const EFFECT_TEXT_TEMPLATES := {
	"damage": "造成 {v} 点伤害",
	"ward": "获得 {v} 点护盾",
	"disarm": "缴械 {v} 层",
	"stun": "眩晕 {v} 回合",
	"draw": "抽 {v} 张牌",
	"heal": "回复 {v} 点生命",
	"burn": "施加 {v} 层灼烧",
	"attack_down": "施加 {v} 层虚弱",
	"vulnerable": "施加 {v} 层易伤",
	"fortitude": "获得 {v} 层坚韧",
	"mana_power": "获得 {v} 层魔力",
	"corruption": "增加 {v} 点蚀值",
	"self_damage": "自损 {v} 点生命",
	"summon": "召唤 {v} 个石像",
	"mana": "回复 {v} 点费用魔力"
}

const ANIM_DRAW := 0.18
const ANIM_DRAW_STAGGER := 0.04
const ANIM_REFLOW := 0.15
const ANIM_HOVER := 0.1
const ANIM_RETURN := 0.12
const ANIM_PLAY := 0.15
const ANIM_PLAY_FADE := 0.1
const ANIM_FLOAT := 0.4
const ANIM_FLASH := 0.1
const ANIM_SHAKE := 0.1
const ANIM_SHAKE_AMPLITUDE := 5.0

@onready var state_label: Label = $StateLabel
@onready var type_bar: HBoxContainer = $TypeBar
@onready var enemy_panel: Panel = $EnemyPanel
@onready var enemy_intent_label: Label = $EnemyPanel/EnemyIntentLabel
@onready var enemy_label: Label = $EnemyPanel/EnemyLabel
@onready var drop_zone: Panel = $DropZone
@onready var drop_zone_highlight: ColorRect = $DropZone/DropZoneHighlight
@onready var drop_zone_label: Label = $DropZone/DropZoneLabel
@onready var summon_label: Label = $SummonLabel
@onready var pile_label: Label = $PileLabel
@onready var player_panel: Panel = $PlayerPanel
@onready var player_label: Label = $PlayerPanel/PlayerLabel
@onready var hand_container: Control = $HandContainer
@onready var end_turn_button: Button = $EndTurnButton
@onready var log_label: Label = $LogLabel
@onready var result_panel: Panel = $ResultPanel
@onready var result_label: Label = $ResultPanel/ResultLabel
@onready var reward_choices: HBoxContainer = $ResultPanel/RewardChoices
@onready var reward_skip_button: Button = $ResultPanel/RewardSkipButton
@onready var result_button: Button = $ResultPanel/ResultButton
@onready var drag_layer: Control = $DragLayer
@onready var run_label: Label = $RunLabel
@onready var map_panel: Panel = $MapPanel
@onready var map_label: Label = $MapPanel/MapLabel
@onready var map_node_list: GridContainer = $MapPanel/MapNodeList
@onready var shop_panel: Panel = $ShopPanel
@onready var shop_label: Label = $ShopPanel/ShopLabel
@onready var shop_cards: HBoxContainer = $ShopPanel/ShopCards
@onready var shop_refresh_button: Button = $ShopPanel/ShopRefreshButton
@onready var shop_delete_button: Button = $ShopPanel/ShopDeleteButton
@onready var shop_potion_button: Button = $ShopPanel/ShopPotionButton
@onready var shop_exit_button: Button = $ShopPanel/ShopExitButton
@onready var shop_choice_list: VBoxContainer = $ShopPanel/ShopChoiceList
@onready var shop_back_button: Button = $ShopPanel/ShopBackButton
@onready var rest_panel: Panel = $RestPanel
@onready var rest_label: Label = $RestPanel/RestLabel
@onready var rest_heal_button: Button = $RestPanel/RestHealButton
@onready var rest_upgrade_button: Button = $RestPanel/RestUpgradeButton
@onready var rest_choices: ScrollContainer = $RestPanel/RestChoices
@onready var rest_list: VBoxContainer = $RestPanel/RestChoices/RestList
@onready var rest_back_button: Button = $RestPanel/RestBackButton
@onready var event_panel: Panel = $EventPanel
@onready var event_label: Label = $EventPanel/EventLabel
@onready var event_options: VBoxContainer = $EventPanel/EventOptions
@onready var character_bar: HBoxContainer = $CharacterBar
@onready var deck_button: Button = $DeckButton
@onready var deck_panel: Panel = $DeckPanel
@onready var deck_label: Label = $DeckPanel/DeckLabel
@onready var deck_close_button: Button = $DeckPanel/DeckCloseButton
@onready var menu_return_button: Button = $MenuReturnButton
@onready var feedback_layer: Control = $FeedbackLayer

## 由主菜单注入的本章配置（为空时保持任务1/2/3独立运行行为）。
@export var configure_run_character: Dictionary = {}
@export var configure_run_chapter: int = 1
@export var configure_run_chapter_name: String = ""
@export var embedded_in_menu: bool = false

var config: Dictionary = {}
var card_pool: Array[Dictionary] = []
var character_list: Array[Dictionary] = []
var character_data: Dictionary = {}
var enemy_templates: Array[Dictionary] = []

var state: TurnState = TurnState.PLAYER_TURN
var turn_index: int = 0
var first_break_done: bool = false

var player: Dictionary = {}
var enemies: Array[Dictionary] = []
var active_enemy: Dictionary = {}
var summons: Array[Dictionary] = []

## 本局牌组：本局永久持有，休息升级 / 商店买卖 / 奖励选牌修改这里。
var run_deck: Array[Dictionary] = []
## 本场战斗牌组：战斗开始时从 run_deck 深拷贝，战斗结束丢弃且不写回。
var battle_deck: Array[Dictionary] = []
var spell_deck: Array[Dictionary] = []
var hand_cards: Array[Dictionary] = []
var discard_pile: Array[Dictionary] = []
var sealed_pile: Array[Dictionary] = []

var drag_card: CardView = null
var drag_offset: Vector2 = Vector2.ZERO
var drag_start_mouse: Vector2 = Vector2.ZERO
var drag_valid_target: bool = false
var log_lines: Array[String] = []
var uid_counter: int = 0

## 视觉与动画状态：只影响表现层，不参与任何规则或数值结算。
var _pending_draw_uids: Array[int] = []
var _frame_textures: Dictionary = {}
var _art_textures: Dictionary = {}
var _bg_textures: Dictionary = {}
var _enemy_art_textures: Dictionary = {}
var _char_art_textures: Dictionary = {}
var _ui_icon_textures: Dictionary = {}
var _bg_layer: BattleScene.SceneBackground = null
var _enemy_art_view: BattleScene.EnemyArtView = null
var _player_art_view: BattleScene.EnemyArtView = null
var _intent_icon_rect: TextureRect = null
var _summon_art_rect: TextureRect = null
var _ui_icon_slots: Dictionary = {}
var _intent_icon_key: String = ""
var _float_texts: Array[Label] = []
var _shake_tween: Tween = null
var _shake_origin: Vector2 = Vector2.ZERO
var _flash_tweens: Dictionary = {}
var _shake_count: int = 0
var _flash_count: int = 0
var _interrupt_flash_count: int = 0
var _draw_anim_count: int = 0
var _reflow_anim_count: int = 0
var _play_anim_count: int = 0
var _return_anim_count: int = 0

var _in_run: bool = false
var _pending_node_advance: bool = false
## true：当前节点已完成，地图显示可点击节点，等待玩家选择下一个节点。
var _awaiting_node_select: bool = false
var map_nodes: Array[Dictionary] = []
var run_node_index: int = -1
var shop_offered: Array[Dictionary] = []
var shop_refresh_streak: int = 0
var shop_delete_count: int = 0
var potion_count: int = 0


## 插画槽：上部约 60%，预留 res://art/cards/{card_id}.png；缺图时绘制占位。
class CardArtSlot extends Control:
	var texture: Texture2D = null
	var rarity: String = "common"

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		if texture != null:
			draw_texture_rect(texture, rect, false)
		else:
			draw_rect(rect, Color(0.20, 0.23, 0.31, 1.0), true)
			var accent := Color(0.38, 0.44, 0.58, 0.35)
			if rarity == "rare":
				accent = Color(0.56, 0.68, 0.96, 0.35)
			elif rarity == "legend":
				accent = Color(0.96, 0.78, 0.36, 0.35)
			draw_rect(Rect2(Vector2.ZERO, size), accent, false, 1.0)
			draw_line(Vector2(6, size.y - 10), Vector2(size.x - 6, 10), accent, 1.0)
			draw_line(Vector2(6, 10), Vector2(size.x - 6, size.y - 10), accent, 1.0)
			draw_string(ThemeDB.fallback_font, Vector2(6, size.y - 5), "插画槽", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.68, 0.73, 0.82, 1.0))

## 全屏背景层：绘制 art/bg/bg_ch{章节}.png，缺失时回退深色底。置于所有节点之下。
class SceneBackground extends Control:
	var texture: Texture2D = null

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		if texture != null:
			# cover 模式：等比放大至铺满并居中裁切。
			var ts := texture.get_size()
			if ts.x > 0.0 and ts.y > 0.0:
				var scale := maxf(size.x / ts.x, size.y / ts.y)
				var draw_size := ts * scale
				var draw_pos := (size - draw_size) * 0.5
				draw_texture_rect(texture, Rect2(draw_pos, draw_size), false)
			else:
				draw_rect(rect, Color(0.08, 0.09, 0.13, 1.0), true)
		else:
			draw_rect(rect, Color(0.08, 0.09, 0.13, 1.0), true)

## 敌怪立绘视图：绘制 art/enemies/{art}.png，缺失时回退占位剪影。
class EnemyArtView extends Control:
	var texture: Texture2D = null

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		if texture != null:
			var ts := texture.get_size()
			if ts.x > 0.0 and ts.y > 0.0:
				var fit_scale := minf(size.x / ts.x, size.y / ts.y)
				var draw_size := ts * fit_scale
				var draw_pos := (size - draw_size) * 0.5
				draw_texture_rect(texture, Rect2(draw_pos, draw_size), false)
				return
		draw_rect(rect, Color(0.16, 0.19, 0.27, 1.0), true)
		draw_arc(rect.get_center(), minf(size.x, size.y) * 0.32, 0.0, TAU, 24, Color(0.42, 0.48, 0.60, 0.55), 2.0)
		draw_circle(rect.get_center() + Vector2(0, -12), 10.0, Color(0.42, 0.48, 0.60, 0.55))
		draw_rect(Rect2(rect.get_center() + Vector2(-14, 4), Vector2(28, 16)), Color(0.42, 0.48, 0.60, 0.55), true)

## 边框覆盖层：将外置 frame_{rarity}.png 绘制于整卡，叠于插画之上、文本之下。
class CardFrameOverlay extends Control:
	var texture: Texture2D = null

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if texture != null:
			draw_texture_rect(texture, Rect2(Vector2.ZERO, size), false)

## 费用圆：左上角显示当前实例 cost。
class CardCostCircle extends Control:
	var cost_text: String = "0"

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.45
		draw_circle(c, r, Color(0.11, 0.26, 0.48, 1.0))
		draw_arc(c, r, 0.0, TAU, 24, Color(0.68, 0.84, 1.0, 1.0), 1.5)
		draw_string(ThemeDB.fallback_font, Vector2(0, c.y + 4), cost_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, Color(0.98, 0.99, 1.0, 1.0))

## 2:3 固定槽位卡面：费用圆 / 插画槽 / 名称条 / 类型稀有度色条 / 底部效果文本区。
class CardView extends Control:
	var card: Dictionary = {}
	var on_press: Callable = Callable()
	var on_hover: Callable = Callable()
	var dragging: bool = false
	var hovered: bool = false
	var returning: bool = false
	var base_pos: Vector2 = Vector2.ZERO
	var art_slot: CardArtSlot = null
	var frame_overlay: CardFrameOverlay = null
	var cost_circle: CardCostCircle = null
	var name_bar: Label = null
	var rarity_bar: ColorRect = null
	var effect_area: Label = null
	var frame_texture: Texture2D = null
	var _anim_tween: Tween = null

	func _start_tween() -> Tween:
		if _anim_tween != null and _anim_tween.is_valid():
			_anim_tween.kill()
		_anim_tween = create_tween()
		return _anim_tween

	func _ready() -> void:
		custom_minimum_size = Vector2(104, 156)
		mouse_filter = Control.MOUSE_FILTER_STOP
		art_slot = CardArtSlot.new()
		add_child(art_slot)
		frame_overlay = CardFrameOverlay.new()
		add_child(frame_overlay)
		cost_circle = CardCostCircle.new()
		add_child(cost_circle)
		name_bar = Label.new()
		name_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_bar.add_theme_font_size_override("font_size", 12)
		name_bar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_bar.clip_text = true
		add_child(name_bar)
		rarity_bar = ColorRect.new()
		rarity_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(rarity_bar)
		effect_area = Label.new()
		effect_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
		effect_area.add_theme_font_size_override("font_size", 11)
		effect_area.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		add_child(effect_area)
		mouse_entered.connect(_on_enter)
		mouse_exited.connect(_on_exit)
		refresh()

	func _on_enter() -> void:
		if on_hover.is_valid():
			on_hover.call(self, true)

	func _on_exit() -> void:
		if on_hover.is_valid():
			on_hover.call(self, false)

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed and not dragging:
				if on_press.is_valid():
					on_press.call(self, mb.position)
				get_viewport().set_input_as_handled()

	func refresh() -> void:
		var data: Dictionary = card.get("data", {})
		var rarity := str(data.get("rarity", "common"))
		if art_slot != null:
			art_slot.rarity = rarity
			art_slot.texture = card.get("art_texture", null)
			art_slot.queue_redraw()
		# 边框：从卡牌实例同步外置 frame_{rarity}.png 纹理（此前缺失导致边框永不渲染）。
		frame_texture = card.get("frame_texture", null)
		if frame_overlay != null:
			frame_overlay.texture = frame_texture
			frame_overlay.queue_redraw()
		if cost_circle != null:
			cost_circle.cost_text = str(data.get("cost", "0"))
			cost_circle.queue_redraw()
		if name_bar != null:
			name_bar.text = str(data.get("name_cn", ""))
		if rarity_bar != null:
			var bar_color := Color(0.55, 0.58, 0.66, 1.0)
			if rarity == "rare":
				bar_color = Color(0.48, 0.68, 0.98, 1.0)
			elif rarity == "legend":
				bar_color = Color(0.98, 0.76, 0.28, 1.0)
			rarity_bar.color = bar_color
			rarity_bar.tooltip_text = "%s｜%s" % [str(data.get("type", "")), rarity]
		if effect_area != null:
			effect_area.text = str(card.get("effect_text", str(data.get("effects", ""))))
		layout_slots()
		queue_redraw()

	func layout_slots() -> void:
		var w := size.x
		var h := size.y
		var art_h := h * 0.6
		if art_slot != null:
			art_slot.position = Vector2.ZERO
			art_slot.size = Vector2(w, art_h)
		if frame_overlay != null:
			frame_overlay.position = Vector2.ZERO
			frame_overlay.size = Vector2(w, h)
		if cost_circle != null:
			cost_circle.position = Vector2(3, 3)
			cost_circle.size = Vector2(24, 24)
		if name_bar != null:
			name_bar.position = Vector2(3, art_h + 1)
			name_bar.size = Vector2(w - 6, 15)
		if rarity_bar != null:
			rarity_bar.position = Vector2(3, art_h + 16)
			rarity_bar.size = Vector2(w - 6, 4)
		if effect_area != null:
			effect_area.position = Vector2(4, art_h + 22)
			effect_area.size = Vector2(w - 8, maxf(12.0, h - art_h - 24))

	func _draw() -> void:
		var data: Dictionary = card.get("data", {})
		var rect := Rect2(Vector2.ZERO, size)
		var rarity := str(data.get("rarity", ""))
		var border := Color(0.55, 0.58, 0.66, 1.0)
		if rarity == "rare":
			border = Color(0.72, 0.80, 0.98, 1.0)
		elif rarity == "legend":
			border = Color(0.98, 0.78, 0.32, 1.0)
		if frame_texture != null:
			draw_texture_rect(frame_texture, rect, false)
		else:
			draw_rect(rect, Color(0.15, 0.17, 0.23, 1.0), true)
		draw_rect(rect, border, false, 2.0)


func _ready() -> void:
	_load_config()
	card_pool = _load_csv(DATA_DIR + "cards.csv")
	character_list = _load_csv(DATA_DIR + "characters.csv")
	if not character_list.is_empty():
		character_data = character_list[0]
	enemy_templates = _load_csv(DATA_DIR + "enemies.csv")
	_build_type_buttons()
	_build_character_buttons()
	end_turn_button.pressed.connect(_end_player_turn)
	reward_skip_button.pressed.connect(_skip_reward)
	result_button.pressed.connect(_return_to_menu)
	shop_refresh_button.pressed.connect(_refresh_shop)
	shop_delete_button.pressed.connect(_begin_shop_delete)
	shop_potion_button.pressed.connect(_buy_potion_placeholder)
	shop_exit_button.pressed.connect(_exit_shop)
	shop_back_button.pressed.connect(_show_shop_main)
	rest_heal_button.pressed.connect(_rest_heal)
	rest_upgrade_button.pressed.connect(_begin_rest_upgrade)
	rest_back_button.pressed.connect(_show_rest_main)
	deck_button.pressed.connect(_toggle_deck_panel)
	deck_close_button.pressed.connect(func(): deck_panel.visible = false)
	menu_return_button.visible = embedded_in_menu
	menu_return_button.pressed.connect(func(): exit_to_menu.emit())
	_build_background_layer()
	_build_enemy_art_view()
	_build_extra_art_and_icons()
	start_run()

## 创建全屏背景层（置于最底层 index 0），按当前章节加载 art/bg/bg_ch{n}.png。
func _build_background_layer() -> void:
	_bg_layer = SceneBackground.new()
	_bg_layer.name = "SceneBackground"
	_bg_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_layer.texture = _bg_texture_for(configure_run_chapter)
	add_child(_bg_layer)
	# 置于最底层 index 0；原场景纯色 Background ColorRect 隐藏，避免遮挡外置背景图。
	move_child(_bg_layer, 0)
	var bg_rect := get_node_or_null("Background") as ColorRect
	if bg_rect != null:
		bg_rect.visible = false
	# Battle 根使用固定偏移布局（根 size 可能为 0），背景层显式铺满设计分辨率。
	_bg_layer.position = Vector2.ZERO
	_bg_layer.size = Vector2(1280, 720)
	_bg_layer.queue_redraw()

## 创建敌怪立绘控件（位于敌怪面板内）。
func _build_enemy_art_view() -> void:
	_enemy_art_view = EnemyArtView.new()
	_enemy_art_view.name = "EnemyArt"
	enemy_panel.add_child(_enemy_art_view)
	_enemy_art_view.position = Vector2(12, 42)
	_enemy_art_view.size = Vector2(110, 130)
	enemy_panel.move_child(_enemy_art_view, 0)
	_enemy_art_view.queue_redraw()

## 创建玩家角色立绘、意图图标、召唤物立绘与状态数值图标槽（均在弹层面板之下，不遮挡地图/商店）。
func _build_extra_art_and_icons() -> void:
	_player_art_view = EnemyArtView.new()
	_player_art_view.name = "PlayerArt"
	add_child(_player_art_view)
	_player_art_view.position = Vector2(24, 210)
	_player_art_view.size = Vector2(108, 116)
	_place_below_popups(_player_art_view)

	_intent_icon_rect = TextureRect.new()
	_intent_icon_rect.name = "IntentIcon"
	_intent_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_intent_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_intent_icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intent_icon_rect.visible = false
	enemy_panel.add_child(_intent_icon_rect)
	_intent_icon_rect.position = Vector2(352, 5)
	_intent_icon_rect.size = Vector2(28, 28)

	_summon_art_rect = TextureRect.new()
	_summon_art_rect.name = "SummonArt"
	_summon_art_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_summon_art_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_summon_art_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_summon_art_rect.visible = false
	add_child(_summon_art_rect)
	_summon_art_rect.position = Vector2(140, 288)
	_summon_art_rect.size = Vector2(40, 36)
	_place_below_popups(_summon_art_rect)

	# 状态数值图标槽：key -> (图标文件名, 相对路径)。缺图时隐藏图标、保留数值文本与原面板文字。
	var status_keys := ["mana", "ward_stat", "gold", "vulnerable", "attack_down", "burn", "corruption"]
	for i in status_keys.size():
		var key: String = status_keys[i]
		var col := i % 3
		var row := i / 3
		var pos := Vector2(140 + col * 92, 210 + row * 25)
		var rect := TextureRect.new()
		rect.name = "Icon_" + key
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rect.visible = false
		add_child(rect)
		rect.position = pos
		rect.size = Vector2(22, 22)
		_place_below_popups(rect)
		var lab := Label.new()
		lab.name = "IconValue_" + key
		lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lab.add_theme_font_size_override("font_size", 12)
		lab.text = "--"
		add_child(lab)
		lab.position = pos + Vector2(24, -1)
		lab.size = Vector2(64, 24)
		_place_below_popups(lab)
		var rel := UI_ICON_DIR + str(UI_ICON_FILES.get(key, ""))
		rect.set_meta("icon_key", key)
		rect.set_meta("icon_path", rel)
		_ui_icon_slots[key] = {"rect": rect, "label": lab, "path": rel}

func _place_below_popups(node: Node) -> void:
	## 插到 DeckPanel 之前：保证地图/商店/休息/事件/结算等弹层打开时盖住这些内嵌图标与立绘。
	if deck_panel != null and node.get_parent() == self:
		var target := deck_panel.get_index()
		if node.get_index() > target:
			move_child(node, target)

## 刷新敌怪立绘（敌人变化/召唤/章节变化后调用）。
func _refresh_enemy_art() -> void:
	if _enemy_art_view == null:
		return
	var target: Dictionary = {}
	for e in enemies:
		if int(e.get("hp", 0)) > 0:
			target = e
			break
	if target.is_empty() and not enemies.is_empty():
		target = enemies[0]
	var tex: Texture2D = _enemy_art_texture_for_entity(target)
	if not target.is_empty():
		target["art_texture"] = tex
	_enemy_art_view.texture = tex
	_enemy_art_view.queue_redraw()

## 刷新全部外置图像/UI 绑定（只更新表现层纹理与图标值标签，不改动原战斗文本与数值）。
func _refresh_visual_bindings() -> void:
	if _bg_layer != null:
		_bg_layer.texture = _bg_texture_for(configure_run_chapter)
		_bg_layer.queue_redraw()
	if _player_art_view != null:
		_player_art_view.texture = _character_art_texture_for(character_data)
		_player_art_view.queue_redraw()
	_intent_icon_key = ""
	if _intent_icon_rect != null:
		_intent_icon_rect.texture = null
		_intent_icon_rect.visible = false
		_intent_icon_rect.set_meta("icon_key", "")
		_intent_icon_rect.set_meta("icon_path", "")
		if not active_enemy.is_empty():
			var kind := str(_current_intent(active_enemy).get("type", ""))
			match kind:
				"attack", "ward", "channeling", "summon":
					_intent_icon_key = kind
				"control", "disarm", "stun":
					_intent_icon_key = "control"
			if _intent_icon_key != "":
				var itex := _ui_icon_texture_for(_intent_icon_key)
				_intent_icon_rect.texture = itex
				_intent_icon_rect.visible = itex != null
				_intent_icon_rect.set_meta("icon_key", _intent_icon_key)
				_intent_icon_rect.set_meta("icon_path", UI_ICON_DIR + str(UI_ICON_FILES.get(_intent_icon_key, "")))
	for key in _ui_icon_slots.keys():
		var slot: Dictionary = _ui_icon_slots[key]
		var rect := slot.get("rect", null) as TextureRect
		var lab := slot.get("label", null) as Label
		if rect == null or lab == null:
			continue
		var tex := _ui_icon_texture_for(str(key))
		rect.texture = tex
		rect.visible = tex != null
		match str(key):
			"mana":
				lab.text = "%d/%d" % [int(player.get("mana", 0)), int(player.get("max_mana", 0))]
			"ward_stat":
				lab.text = str(int(player.get("ward", 0)))
			"gold":
				lab.text = str(int(player.get("gold", 0)))
			"vulnerable":
				lab.text = str(int(player.get("vulnerable", 0)))
			"attack_down":
				lab.text = str(int(player.get("attack_down", 0)))
			"burn":
				lab.text = str(int(player.get("burn", 0)))
			"corruption":
				lab.text = "%d/%d" % [int(player.get("corruption", 0)), _cfg_int("corruption_max")]
	var sum_tex := _summon_art_texture_for()
	for s in summons:
		s["art_id"] = "summon_statue"
		s["art_texture"] = sum_tex
	if _summon_art_rect != null:
		_summon_art_rect.texture = sum_tex
		_summon_art_rect.visible = sum_tex != null and not summons.is_empty()
		_summon_art_rect.set_meta("icon_path", ENEMY_ART_DIR + "summon_statue.png")


# ---------------- CSV 与解析 ----------------

func _load_csv(path: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("无法读取 CSV：%s（错误码 %d）" % [path, FileAccess.get_open_error()])
		return result
	var text := file.get_as_text()
	file.close()
	# 用 char(65279) 生成 UTF-8 BOM：导出环境下 "\uFEFF" 转义会被解析为空串，导致误剥 CSV 首字符。
	if text.begins_with(char(65279)):
		text = text.substr(1)
	text = text.replace("\r\n", "\n").replace("\r", "\n")
	var lines := text.split("\n")
	var rows: Array[Array] = []
	var current: Array[String] = []
	var field := ""
	var in_quotes := false
	for line in lines:
		var j := 0
		while j < line.length():
			var ch := line[j]
			if in_quotes:
				if ch == "\"":
					if j + 1 < line.length() and line[j + 1] == "\"":
						field += "\""
						j += 1
					else:
						in_quotes = false
				else:
					field += ch
			else:
				if ch == "\"":
					in_quotes = true
				elif ch == ",":
					current.append(field)
					field = ""
				else:
					field += ch
			j += 1
		if in_quotes:
			field += "\n"
		else:
			current.append(field)
			if current.size() > 1 or str(current[0]).strip_edges() != "":
				rows.append(current.duplicate())
			current.clear()
			field = ""
	if current.size() > 0 or field != "":
		current.append(field)
		rows.append(current.duplicate())
	if rows.is_empty():
		return result
	var headers: Array[String] = []
	for h in rows[0]:
		headers.append(str(h).strip_edges())
	for r in range(1, rows.size()):
		var row: Dictionary = {}
		for c in range(headers.size()):
			var value := ""
			if c < rows[r].size():
				value = str(rows[r][c]).strip_edges()
			row[headers[c]] = value
		if str(row.get(headers[0], "")).strip_edges() != "":
			result.append(row)
	return result

func _load_config() -> void:
	for row in _load_csv(DATA_DIR + "config.csv"):
		config[str(row.get("key", ""))] = str(row.get("value", ""))

func _cfg_int(key: String, fallback: int = 0) -> int:
	return int(config.get(key, fallback))

func _cfg_float(key: String, fallback: float = 0.0) -> float:
	return float(config.get(key, fallback))

func _cfg_str(key: String, fallback: String = "") -> String:
	return str(config.get(key, fallback))

func _split_list(text: String, sep: String) -> Array[String]:
	var out: Array[String] = []
	for token in text.split(sep, false):
		var t := str(token).strip_edges()
		if t != "":
			out.append(t)
	return out

func _parse_pairs(text: String, sep: String) -> Dictionary:
	var out: Dictionary = {}
	for token in text.split(sep, false):
		var t := str(token).strip_edges()
		if t == "":
			continue
		var parts := t.split(":", false)
		if parts.size() >= 2:
			out[str(parts[0]).strip_edges()] = str(parts[1]).strip_edges()
	return out

## 按字符串从左到右解析 effects，返回有序数组；绝不使用字典导致同名 key 覆盖。
func _parse_effect_list(text: String) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for token in text.split(";", false):
		var t := str(token).strip_edges()
		if t == "":
			continue
		var parts := t.split(":", false)
		if parts.size() < 2:
			push_warning("效果格式不完整：%s" % t)
			continue
		var key := str(parts[0]).strip_edges()
		if not EFFECT_KEYS.has(key):
			push_warning("未支持的效果 key：%s" % key)
		entries.append({"key": key, "value": int(str(parts[1]).strip_edges())})
	return entries

func _has_tag(data: Dictionary, tag: String) -> bool:
	return _split_list(str(data.get("tags", "")), ",").has(tag)

func _make_card_instance(data: Dictionary) -> Dictionary:
	uid_counter += 1
	var raw_limit := str(data.get("limit", "")).strip_edges()
	var limit_left := int(raw_limit) if raw_limit != "" else -1
	var inst_data := data.duplicate(true)
	var inst := {
		"uid": uid_counter,
		"data": inst_data,
		"limit_left": limit_left,
		"upgrade_level": 0,
		"base_name_cn": str(inst_data.get("name_cn", ""))
	}
	_decorate_card_instance(inst)
	return inst

## 按 rules_anim.md 的 15 条模板，从当前实例 effects 动态生成中文效果文本。
func _effect_description(data: Dictionary) -> String:
	var parts: Array[String] = []
	for entry in _parse_effect_list(str(data.get("effects", ""))):
		var key := str(entry["key"])
		var tpl := str(EFFECT_TEXT_TEMPLATES.get(key, ""))
		if tpl != "":
			parts.append(tpl.format({"v": int(entry["value"])}))
	var raw_limit := str(data.get("limit", "")).strip_edges()
	var limit := int(raw_limit) if raw_limit != "" else 0
	if limit > 0:
		parts.append("每场限 %d 次" % limit)
	return "；".join(parts)

## exe 同级目录：导出后与 game.pck、art/、saves/ 同级；开发期为 Godot 可执行文件所在目录。
func _exe_dir() -> String:
	return OS.get_executable_path().get_base_dir()

## 外部纹理候选路径（按 rules_assets.md 优先级）：exe 同级 → user:// → res:// 已导入资源。
func _texture_candidates(rel_path: String) -> Array[String]:
	var out: Array[String] = [
		_exe_dir().path_join(rel_path),
		"user://" + rel_path,
		"res://" + rel_path
	]
	return out

## PNG 魔数（文件头 8 字节）。
const PNG_MAGIC: Array = [137, 80, 78, 71, 13, 10, 26, 10]

## 校验 PNG 文件头与 IEND 结尾，损坏/截断文件直接判无效，不触发解码报错。
func _png_bytes_valid(bytes: PackedByteArray) -> bool:
	if bytes.size() < 16:
		return false
	for i in 8:
		if bytes[i] != PNG_MAGIC[i]:
			return false
	# 在文件尾部搜索 IEND 块（截断文件不含该块）
	var start := maxi(0, bytes.size() - 16)
	for i in range(start, bytes.size() - 3):
		if bytes[i] == 0x49 and bytes[i + 1] == 0x45 and bytes[i + 2] == 0x4E and bytes[i + 3] == 0x44:
			return true
	return false

## 外部 PNG 读取：FileAccess 读字节后经缓冲解码，避免对未导入路径使用 load()。
func _load_external_png(abs_path: String) -> Texture2D:
	var file := FileAccess.open(abs_path, FileAccess.READ)
	if file == null:
		return null
	var bytes := file.get_buffer(maxi(0, file.get_length()))
	file.close()
	if not _png_bytes_valid(bytes):
		return null
	var img := Image.new()
	if img.load_png_from_buffer(bytes) != OK or img.is_empty():
		return null
	return ImageTexture.create_from_image(img)

## 外部文件缓存签名：修改时间 + 文件大小；用于检测覆盖损坏/替换文件。
func _file_stamp(path: String) -> String:
	if path.begins_with("res://") or not FileAccess.file_exists(path):
		return ""
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	var sz := f.get_length()
	f.close()
	return "%d:%d" % [FileAccess.get_modified_time(path), sz]

func _optional_texture(rel_path: String, cache: Dictionary) -> Texture2D:
	## 读取优先级：exe 同级 → user:// → res:// 已导入 → 程序化占位。
	## 缺失/损坏/读取失败自动回退下一优先级，不报错；缓存随源文件删除/覆盖损坏或高优先级新增自动失效。
	if cache.has(rel_path):
		var cached: Texture2D = cache[rel_path]
		var cached_src := str(cache.get(rel_path + "|src", ""))
		var valid := cached != null and cached_src != ""
		if valid and not cached_src.begins_with("res://"):
			if not FileAccess.file_exists(cached_src) or str(cache.get(rel_path + "|stamp", "")) != _file_stamp(cached_src):
				valid = false
		if valid:
			# 若更高优先级的目录后来放入了同名 PNG，重新走完整候选链。
			for cand in _texture_candidates(rel_path):
				if cand == cached_src:
					break
				if not cand.begins_with("res://") and FileAccess.file_exists(cand):
					valid = false
					break
		if valid:
			return cached
		cache.erase(rel_path)
		cache.erase(rel_path + "|src")
		cache.erase(rel_path + "|stamp")
	for path in _texture_candidates(rel_path):
		var tex: Texture2D = null
		if path.begins_with("res://"):
			# 仅接受已在导入缓存中的资源，避免对未导入 res:// 使用 load()。
			if ResourceLoader.exists(path):
				tex = load(path) as Texture2D
		elif FileAccess.file_exists(path):
			tex = _load_external_png(path)
		if tex != null:
			cache[rel_path] = tex
			cache[rel_path + "|src"] = path
			cache[rel_path + "|stamp"] = _file_stamp(path)
			return tex
	return null

func _frame_texture_for(rarity: String) -> Texture2D:
	var name := "frame_common.png"
	if rarity == "rare":
		name = "frame_rare.png"
	elif rarity == "legend":
		name = "frame_legend.png"
	return _optional_texture(FRAME_DIR + name, _frame_textures)

func _art_texture_for(card_id: String) -> Texture2D:
	if card_id == "":
		return null
	return _optional_texture(ART_DIR + card_id + ".png", _art_textures)

## 敌怪外置立绘：art/enemies/{id}.png（兼容传入 art 标签或 enemy_id）。
func _enemy_art_texture_for(art_id: String) -> Texture2D:
	if art_id == "":
		return null
	return _optional_texture(ENEMY_ART_DIR + art_id + ".png", _enemy_art_textures)

## 敌怪立绘实体解析：第7章 Boss 优先 boss_ch7.png → art 标签（若有自定义）→ {enemy_id}.png（如 dummy_boss.png）。
func _enemy_art_texture_for_entity(e: Dictionary) -> Texture2D:
	if e.is_empty():
		return null
	var eid := str(e.get("id", "")).strip_edges()
	var art_id := str(e.get("art_id", "")).strip_edges()
	var is_boss := str(e.get("type", "")) == "boss" or eid == "dummy_boss"
	if maxi(1, configure_run_chapter) == 7 and is_boss:
		var ch7_tex := _enemy_art_texture_for("boss_ch7")
		if ch7_tex != null:
			return ch7_tex
	if art_id != "" and art_id != eid:
		var art_tex := _enemy_art_texture_for(art_id)
		if art_tex != null:
			return art_tex
	if eid != "":
		var id_tex := _enemy_art_texture_for(eid)
		if id_tex != null:
			return id_tex
	if art_id != "":
		return _enemy_art_texture_for(art_id)
	return null

## 召唤物立绘：art/enemies/summon_statue.png。
func _summon_art_texture_for() -> Texture2D:
	return _enemy_art_texture_for("summon_statue")

## 角色立绘：优先 art/characters/{character_id}.png，兼容 art 列自定义文件名。
func _character_art_texture_for(ch: Dictionary) -> Texture2D:
	if ch.is_empty():
		return null
	var cid := str(ch.get("id", "")).strip_edges()
	if cid != "":
		var tex := _optional_texture(CHARACTER_ART_DIR + cid + ".png", _char_art_textures)
		if tex != null:
			return tex
	var art_id := str(ch.get("art", "")).strip_edges()
	if art_id != "" and art_id != cid:
		return _optional_texture(CHARACTER_ART_DIR + art_id + ".png", _char_art_textures)
	return null

## UI 图标：art/ui/{icon_xxx}.png，缺图/坏图返回 null（调用方保留文本/数值占位）。
func _ui_icon_texture_for(key: String) -> Texture2D:
	if not UI_ICON_FILES.has(key):
		return null
	return _optional_texture(UI_ICON_DIR + str(UI_ICON_FILES[key]), _ui_icon_textures)

## 章节背景：art/bg/bg_ch{章}.png（章节号限制在 1..7）。
func _bg_texture_for(chapter: int) -> Texture2D:
	return _optional_texture(BG_DIR + "bg_ch%d.png" % clampi(chapter, 1, 7), _bg_textures)

## 刷新实例的动态卡面文本与预留纹理引用（升级 / 临时强化后必须调用）。
func _decorate_card_instance(inst: Dictionary) -> void:
	var data: Dictionary = inst.get("data", {})
	inst["effect_text"] = _effect_description(data)
	inst["frame_texture"] = _frame_texture_for(str(data.get("rarity", "common")))
	inst["art_texture"] = _art_texture_for(str(data.get("id", "")))

func _make_enemy(tpl: Dictionary) -> Dictionary:
	var actions := _parse_pairs(str(tpl.get("actions", "")), ";")
	var pattern: Array[Dictionary] = []
	for token in str(tpl.get("intent_pattern", "")).split(">", false):
		var t := str(token).strip_edges()
		var raw_kind := ""
		var digits := ""
		for c in t:
			if (c >= "a" and c <= "z") or (c >= "A" and c <= "Z"):
				raw_kind += c.to_lower()
			elif c >= "0" and c <= "9":
				digits += c
		if raw_kind == "":
			continue
		var kind := "channeling" if raw_kind == "channel" else raw_kind
		var action_key := "channel" if raw_kind == "channel" else raw_kind
		var value_str := str(actions.get(action_key, digits))
		pattern.append({"type": kind, "value": int(value_str)})
	if pattern.is_empty():
		for k in actions.keys():
			var raw := str(k)
			pattern.append({"type": "channeling" if raw == "channel" else raw, "value": int(actions[k])})
	var enemy := {
		"id": str(tpl.get("id", "")),
		"name_cn": str(tpl.get("name_cn", "")),
		"art_id": str(tpl.get("art", "")).strip_edges() if str(tpl.get("art", "")).strip_edges() != "" else str(tpl.get("id", "")),
		"hp": int(tpl.get("hp", 0)),
		"max_hp": int(tpl.get("max_hp", tpl.get("hp", 0))),
		"type": str(tpl.get("type", "")),
		"pattern": pattern,
		"actions": actions,
		"weakness": _split_list(str(tpl.get("weakness", "")), ","),
		"summon_id": str(tpl.get("summon_id", "")),
		"ward": 0,
		"stun_left": 0,
		"channeling": false,
		"channel_power": 0,
		"damage_bonus": 0.0,
		"vulnerable": 0,
		"attack_down": 0,
		"burn": 0,
		"disarm": 0,
		"fortitude": 0,
		"intent_index": 0
	}
	enemy["art_texture"] = _enemy_art_texture_for_entity(enemy)
	return enemy

## 章节成长：Boss 血量与攻击随章节递增（config：boss_chapter_hp_growth / boss_chapter_damage_growth），
## 解决后期 Boss 过于简单的问题；normal / elite 不受影响，第 1 章保持原始数值。
func _apply_chapter_scaling(enemy: Dictionary) -> void:
	if enemy == null or enemy.is_empty():
		return
	var chapter := maxi(1, configure_run_chapter)
	if chapter <= 1 or str(enemy.get("type", "")) != "boss":
		return
	var hp_mult := 1.0 + float(chapter - 1) * _cfg_float("boss_chapter_hp_growth", 0.0)
	var dmg_mult := 1.0 + float(chapter - 1) * _cfg_float("boss_chapter_damage_growth", 0.0)
	enemy["hp"] = maxi(1, int(round(float(enemy["hp"]) * hp_mult)))
	enemy["max_hp"] = int(enemy["hp"])
	for p in enemy.get("pattern", []):
		if str(p.get("type", "")) == "attack":
			p["value"] = maxi(1, int(round(float(p.get("value", 0)) * dmg_mult)))
	_log("Boss 章节成长：第 %d 章 HP×%.2f（%d）、攻击×%.2f" % [chapter, hp_mult, int(enemy["hp"]), dmg_mult])

func _build_type_buttons() -> void:
	var seen: Array[String] = []
	for tpl in enemy_templates:
		var t := str(tpl.get("type", ""))
		if t == "" or seen.has(t):
			continue
		seen.append(t)
		var btn := Button.new()
		btn.text = "开战：%s" % t
		var chosen_type := t
		btn.pressed.connect(func(): start_battle(chosen_type))
		type_bar.add_child(btn)

func _build_character_buttons() -> void:
	_clear_container(character_bar)
	for ch in character_list:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(126, 32)
		btn.text = "角色：%s" % str(ch.get("name_cn", ""))
		var chosen: Dictionary = ch
		btn.pressed.connect(func(): switch_character(chosen))
		character_bar.add_child(btn)

func switch_character(ch: Dictionary) -> void:
	character_data = ch
	configure_run_character = ch
	start_run()

func _passive_value(key: String) -> int:
	var passive := _parse_pairs(str(player.get("passive", "")), ";")
	return int(passive.get(key, 0))

func _find_card_data(card_id: String) -> Dictionary:
	for c in card_pool:
		if str(c.get("id", "")) == card_id:
			return c
	return {}

func _card_max_copies(data: Dictionary) -> int:
	var raw := str(data.get("max_copies", "")).strip_edges()
	if raw == "":
		return -1
	return int(raw)

func _run_deck_count(card_id: String) -> int:
	var n := 0
	for inst in run_deck:
		if str(inst.get("data", {}).get("id", "")) == card_id:
			n += 1
	return n

func _is_at_max_copies(data: Dictionary) -> bool:
	var cap := _card_max_copies(data)
	if cap < 0:
		return false
	return _run_deck_count(str(data.get("id", ""))) >= cap

## 本局可选卡池：过滤掉 run_deck 中已达到 max_copies 的卡牌。
func _available_card_pool() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for c in card_pool:
		if not _is_at_max_copies(c):
			out.append(c)
	return out

func _add_card_to_run(data: Dictionary) -> Dictionary:
	var inst := _make_card_instance(data)
	run_deck.append(inst)
	return inst

func _remove_card_from_run(inst: Dictionary) -> void:
	run_deck.erase(inst)

## 战斗开始时从 run_deck 深拷贝生成本场战斗牌组；战斗牌堆只引用 battle_deck 实例。
func _build_battle_deck() -> void:
	battle_deck.clear()
	for inst in run_deck:
		var copy: Dictionary = inst.duplicate(true)
		# 重新解析外置卡框/插画，保证删图/放图后再次进入战斗立即生效。
		_decorate_card_instance(copy)
		battle_deck.append(copy)
	spell_deck.assign(battle_deck)
	spell_deck.shuffle()

## 战斗结束丢弃 battle_deck，不写回 run_deck。
func _discard_battle_deck() -> void:
	battle_deck.clear()
	spell_deck.clear()
	hand_cards.clear()
	discard_pile.clear()
	sealed_pile.clear()
	_pending_draw_uids.clear()
	_clear_container(drag_layer)
	_clear_container(feedback_layer)
	_clear_container(hand_container)
	_float_texts.clear()

func _sync_run_deck() -> void:
	_discard_battle_deck()

func _toggle_deck_panel() -> void:
	deck_panel.visible = not deck_panel.visible
	if deck_panel.visible:
		_render_deck_overview()

func _render_deck_overview() -> void:
	var counts: Dictionary = {}
	var names: Dictionary = {}
	for inst in run_deck:
		var data: Dictionary = inst.get("data", {})
		var cid := str(data.get("id", ""))
		counts[cid] = int(counts.get(cid, 0)) + 1
		names[cid] = str(data.get("name_cn", ""))
	var ids := counts.keys()
	ids.sort()
	var lines: Array[String] = []
	lines.append("本局牌组 run_deck：共 %d 张" % run_deck.size())
	for cid in ids:
		var cap := _card_max_copies(_find_card_data(str(cid)))
		var cap_text := "/%d" % cap if cap >= 0 else ""
		lines.append("%s × %d%s｜%s" % [str(cid), int(counts[cid]), cap_text, str(names[cid])])
	if lines.size() == 1:
		lines.append("（空）")
	deck_label.text = "\n".join(lines)


# ---------------- 战斗与状态机 ----------------

func start_battle(enemy_type: String = "", in_run: bool = false) -> void:
	_clear_drag()
	state = TurnState.PLAYER_TURN
	turn_index = 0
	first_break_done = false
	log_lines.clear()
	summons.clear()
	var run_player: Dictionary = player.duplicate(true) if in_run else {}
	_in_run = in_run
	_pending_node_advance = false
	_discard_battle_deck()
	if not in_run:
		run_deck.clear()
		for c in card_pool:
			run_deck.append(_make_card_instance(c))
	_build_battle_deck()
	player = _make_fresh_player()
	if in_run and not run_player.is_empty():
		for k in ["hp", "gold", "corruption", "corruption_triggered"]:
			player[k] = run_player[k]
	enemies.clear()
	active_enemy = {}
	for tpl in enemy_templates:
		if enemy_type == "" or str(tpl.get("type", "")) == enemy_type:
			active_enemy = _make_enemy(tpl)
			enemies.append(active_enemy)
			break
	_apply_chapter_scaling(active_enemy)
	result_panel.visible = false
	_clear_result_choices()
	_log("读取 CSV 完成：config=%d 项，敌人模板=%d，卡牌=%d" % [config.size(), enemy_templates.size(), card_pool.size()])
	_start_player_turn()

func _start_player_turn() -> void:
	state = TurnState.PLAYER_TURN
	turn_index += 1
	player["mana"] = int(player["max_mana"])
	for e in enemies:
		e["damage_bonus"] = 0.0
	_tick_burn(player, str(player["name_cn"]))
	if state != TurnState.PLAYER_TURN:
		_update_ui()
		return
	_summons_attack()
	if state != TurnState.PLAYER_TURN:
		_update_ui()
		return
	player["first_attack_bonus_used"] = false
	_draw_cards(int(player["draw_count"]))
	_apply_turn_start_random_upgrade()
	_log("第 %d 回合 · PLAYER_TURN：魔力重置为 %d，抽牌 %d" % [turn_index, int(player["mana"]), int(player["draw_count"])])
	_render_hand()
	_update_ui()
	state_changed.emit(state)

## victor 被动：玩家回合开始抽牌完成后，从手牌随机强化 1 张可强化牌（只用当前实例）。
func _apply_turn_start_random_upgrade() -> void:
	var times := _passive_value("turn_start_random_upgrade")
	for _i in maxi(0, times):
		var candidates: Array[Dictionary] = []
		for inst in hand_cards:
			if _can_upgrade_instance(inst):
				candidates.append(inst)
		if candidates.is_empty():
			return
		var chosen: Dictionary = candidates[randi() % candidates.size()]
		_upgrade_instance(chosen)

func _end_player_turn() -> void:
	if state != TurnState.PLAYER_TURN:
		return
	_clear_drag()
	for inst in hand_cards:
		discard_pile.append(inst)
	hand_cards.clear()
	player["ward"] = 0
	player["mana_power"] = 0
	player["fortitude"] = 0
	_tick_player_turn_end_status()
	_render_hand()
	state = TurnState.ENEMY_TURN
	state_changed.emit(state)
	_log("结束回合：弃掉手牌，护盾 / 魔力 / 坚韧清零，玩家虚弱与敌人易伤各减 1 层")
	_update_ui()
	_run_enemy_turn()

## 玩家回合结束：玩家虚弱（影响出牌攻击）与敌人易伤（影响受击）各减 1 层。
func _tick_player_turn_end_status() -> void:
	player["attack_down"] = maxi(0, int(player["attack_down"]) - 1)
	for e in enemies:
		e["vulnerable"] = maxi(0, int(e["vulnerable"]) - 1)

## 敌人回合结束：敌人虚弱（影响其攻击）与玩家易伤（影响其受击）各减 1 层。
func _tick_enemy_turn_end_status() -> void:
	player["vulnerable"] = maxi(0, int(player["vulnerable"]) - 1)
	for e in enemies:
		e["attack_down"] = maxi(0, int(e["attack_down"]) - 1)

func _run_enemy_turn() -> void:
	for e in enemies:
		if state != TurnState.ENEMY_TURN:
			break
		if int(e["hp"]) <= 0:
			continue
		e["ward"] = 0
		_tick_burn(e, str(e["name_cn"]))
		if int(e["hp"]) <= 0 or state != TurnState.ENEMY_TURN:
			continue
		if int(e["stun_left"]) > 0:
			e["stun_left"] = int(e["stun_left"]) - 1
			_log("%s 处于眩晕，跳过本次行动" % str(e["name_cn"]))
			continue
		if bool(e["channeling"]):
			var power := int(e["channel_power"])
			e["channeling"] = false
			e["channel_power"] = 0
			_deal_damage_to_player(power, "蓄力释放", str(e["name_cn"]), e)
			if state != TurnState.ENEMY_TURN:
				break
		var intent := _current_intent(e)
		_execute_intent(e, intent)
		e["intent_index"] = int(e["intent_index"]) + 1
	if state == TurnState.ENEMY_TURN:
		_tick_enemy_turn_end_status()
		_start_player_turn()

func _current_intent(e: Dictionary) -> Dictionary:
	var pattern: Array = e.get("pattern", [])
	if pattern.is_empty():
		return {"type": "none", "value": 0}
	return pattern[int(e["intent_index"]) % pattern.size()]

func _execute_intent(e: Dictionary, intent: Dictionary) -> void:
	var kind := str(intent.get("type", ""))
	var value := int(intent.get("value", 0))
	var name := str(e.get("name_cn", ""))
	match kind:
		"attack":
			if int(e["disarm"]) > 0:
				e["disarm"] = int(e["disarm"]) - 1
				_log("%s 攻击被缴械失效" % name)
			else:
				_deal_damage_to_player(value, "攻击", name, e)
		"ward":
			_gain_ward(e, value)
		"channeling":
			e["channeling"] = true
			e["channel_power"] = value
			_log("%s 开始蓄力 %d（可用缴械或眩晕打断）" % [name, value])
		"control", "summon":
			_log("%s 意图占位：%s %d" % [name, kind, value])
		_:
			_log("%s 意图占位：%s %d" % [name, kind, value])

func _alive_enemies() -> Array[Dictionary]:
	var alive: Array[Dictionary] = []
	for e in enemies:
		if int(e["hp"]) > 0:
			alive.append(e)
	return alive

func _check_battle_end() -> void:
	if int(player["hp"]) <= 0:
		state = TurnState.LOSE
		state_changed.emit(state)
		_clear_drag()
		_discard_battle_deck()
		_clear_result_choices()
		result_label.text = "战斗失败\n玩家 HP 归零，进入主菜单 / 结算占位"
		result_button.text = "重新开始本局" if _in_run else "返回主菜单（占位）"
		result_panel.visible = true
		_log("战斗失败")
		return
	if _alive_enemies().is_empty():
		_on_win()

func _on_win() -> void:
	state = TurnState.WIN
	state_changed.emit(state)
	_clear_drag()
	_discard_battle_deck()
	var enemy_type := str(active_enemy.get("type", ""))
	var min_gold := _cfg_int(enemy_type + "_gold_min")
	var max_gold := _cfg_int(enemy_type + "_gold_max")
	var gold := randi_range(min_gold, max_gold) if max_gold >= min_gold else min_gold
	player["gold"] = int(player["gold"]) + gold
	_log("战斗胜利：金币 +%d（总计 %d）" % [gold, int(player["gold"])])
	var guarantee_key := enemy_type + "_guarantee_rarity"
	var reward_note := ""
	if config.has(guarantee_key):
		reward_note = _show_reward_choices(guarantee_key, str(config[guarantee_key]))
	result_label.text = "战斗胜利\n金币 +%d（总计 %d）%s" % [gold, int(player["gold"]), reward_note]
	result_panel.visible = true
	if _in_run:
		_pending_node_advance = true
		if reward_note == "":
			_complete_after_reward()


# ---------------- 伤害、护盾、状态与召唤 ----------------

## 独立乘区依次乘算：打断增伤 × 易伤；攻击方加成仅作用于攻击伤害。
func _attack_damage_value(base: int, attacker: Dictionary, target: Dictionary, use_attacker_bonus: bool) -> int:
	var value := float(base)
	if use_attacker_bonus:
		value += float(attacker.get("mana_power", 0)) * _cfg_float("mana_power_per_stack")
		value -= float(attacker.get("attack_down", 0)) * _cfg_float("attack_down_per_stack")
	value = maxf(0.0, value)
	var break_bonus := float(target.get("damage_bonus", 0.0))
	if break_bonus > 0.0:
		value *= (1.0 + break_bonus)
	var vulnerable := int(target.get("vulnerable", 0))
	if vulnerable > 0:
		value *= (1.0 + float(vulnerable) * _cfg_float("vulnerable_damage_bonus"))
	return maxi(0, int(round(value)))

func _deal_damage_to_enemy(e: Dictionary, base: int, use_attacker_bonus: bool = true, source: String = "卡牌") -> void:
	var dmg := _attack_damage_value(base, player, e, use_attacker_bonus)
	var blocked := mini(int(e["ward"]), dmg)
	e["ward"] = int(e["ward"]) - blocked
	dmg -= blocked
	e["hp"] = maxi(0, int(e["hp"]) - dmg)
	_log("%s 对 %s 造成 %d 伤害（护盾抵挡 %d，打断加成 %.0f%%，易伤 %d 层）" % [
		source, str(e["name_cn"]), dmg, blocked,
		float(e["damage_bonus"]) * 100.0, int(e["vulnerable"])
	])
	if dmg > 0:
		_spawn_float_text("-%d" % dmg, _panel_float_anchor(enemy_panel), Color(1.0, 0.42, 0.42, 1.0))
		_flash_panel(enemy_panel)
		if dmg >= _cfg_int("anim_heavy_damage_threshold", 12):
			_shake_screen()
	elif blocked > 0:
		_spawn_float_text("护盾 -%d" % blocked, _panel_float_anchor(enemy_panel), Color(0.52, 0.80, 1.0, 1.0))
	_check_battle_end()

func _deal_damage_to_player(base: int, source: String, enemy_name: String, attacker: Dictionary = {}) -> void:
	var dmg := _attack_damage_value(base, attacker, player, true)
	var blocked := mini(int(player["ward"]), dmg)
	player["ward"] = int(player["ward"]) - blocked
	dmg -= blocked
	player["hp"] = maxi(0, int(player["hp"]) - dmg)
	_log("%s %s：造成 %d 伤害（护盾抵挡 %d），玩家 HP %d" % [enemy_name, source, dmg, blocked, int(player["hp"])])
	if dmg > 0:
		_spawn_float_text("-%d" % dmg, _panel_float_anchor(player_panel), Color(1.0, 0.42, 0.42, 1.0))
		_flash_panel(player_panel)
		if dmg >= _cfg_int("anim_heavy_damage_threshold", 12):
			_shake_screen()
	elif blocked > 0:
		_spawn_float_text("护盾 -%d" % blocked, _panel_float_anchor(player_panel), Color(0.52, 0.80, 1.0, 1.0))
	_check_battle_end()

func _apply_self_damage(value: int) -> void:
	player["hp"] = maxi(0, int(player["hp"]) - maxi(0, value))
	_log("自损 %d，玩家 HP 变为 %d" % [value, int(player["hp"])])
	_spawn_float_text("-%d" % maxi(0, value), _panel_float_anchor(player_panel), Color(1.0, 0.42, 0.42, 1.0))
	_flash_panel(player_panel)
	_check_battle_end()

func _gain_ward(entity: Dictionary, base: int) -> void:
	var bonus := int(round(float(entity.get("fortitude", 0)) * _cfg_float("fortitude_per_stack")))
	var gained := maxi(0, base + bonus)
	entity["ward"] = int(entity["ward"]) + gained
	_log("%s 获得护盾 +%d（基础 %d + 坚韧加成 %d）" % [str(entity.get("name_cn", "单位")), gained, base, bonus])
	if gained > 0:
		var target_panel := player_panel if entity == player else enemy_panel
		_spawn_float_text("护盾 +%d" % gained, _panel_float_anchor(target_panel), Color(0.48, 0.80, 1.0, 1.0))

func _heal_player(value: int) -> void:
	var healed := mini(maxi(0, value), maxi(0, int(player["max_hp"]) - int(player["hp"])))
	player["hp"] = int(player["hp"]) + healed
	_log("玩家治疗 +%d（HP %d/%d）" % [healed, int(player["hp"]), int(player["max_hp"])])
	if healed > 0:
		_spawn_float_text("+%d 生命" % healed, _panel_float_anchor(player_panel), Color(0.48, 0.95, 0.60, 1.0))

## 灼烧在持有者回合开始结算，无视护盾，随后减 1 层。
func _tick_burn(entity: Dictionary, name: String) -> void:
	var stacks := int(entity.get("burn", 0))
	if stacks <= 0:
		return
	var dmg := maxi(0, int(round(float(stacks) * _cfg_float("burn_damage_per_turn"))))
	entity["hp"] = maxi(0, int(entity["hp"]) - dmg)
	entity["burn"] = maxi(0, stacks - 1)
	_log("%s 灼烧受到 %d 点伤害（剩余 %d 层）" % [name, dmg, int(entity["burn"])])
	if dmg > 0:
		var target_panel := player_panel if entity == player else enemy_panel
		_spawn_float_text("-%d" % dmg, _panel_float_anchor(target_panel), Color(1.0, 0.55, 0.35, 1.0))
		_flash_panel(target_panel)
	_check_battle_end()

func _spawn_summons(count: int) -> void:
	for i in maxi(0, count):
		uid_counter += 1
		var hp := _cfg_int("summon_hp")
		var atk := _cfg_int("summon_attack")
		summons.append({
			"id": "summon_%d" % uid_counter,
			"name_cn": "占位石像",
			"art_id": "summon_statue",
			"hp": hp,
			"max_hp": hp,
			"attack": atk
		})
		_log("召唤占位石像：HP %d，攻击 %d" % [hp, atk])

func _summons_attack() -> void:
	for s in summons:
		if state == TurnState.WIN or state == TurnState.LOSE:
			break
		if int(s["hp"]) <= 0:
			continue
		var alive := _alive_enemies()
		if alive.is_empty():
			break
		_deal_damage_to_enemy(alive[0], int(s["attack"]), false, str(s["name_cn"]))

func on_corruption_full() -> void:
	## 占位函数：仅显示提示，不产生实际效果。
	_log("on_corruption_full()：蚀值达到 %d，禁咒反噬占位提示（无实际效果）" % _cfg_int("corruption_max"))

func _try_interrupt(e: Dictionary, effect_key: String) -> bool:
	if not bool(e["channeling"]):
		return false
	var weakness: Array[String] = e["weakness"]
	if not weakness.has(effect_key):
		return false
	e["channeling"] = false
	e["channel_power"] = 0
	e["stun_left"] = maxi(int(e["stun_left"]), _cfg_int("stun_turns"))
	e["damage_bonus"] = _cfg_float("channel_break_damage_bonus")
	_log("打断成功：%s 眩晕 %d 回合，本回合受伤加成 %.0f%%" % [
		str(e["name_cn"]), int(e["stun_left"]), float(e["damage_bonus"]) * 100.0
	])
	_interrupt_flash_count += 1
	_flash_panel(enemy_intent_label, Color(1.8, 1.8, 1.8, 1.0))
	_spawn_float_text("打断", _panel_float_anchor(enemy_panel) + Vector2(0, -18), Color(1.0, 0.96, 0.65, 1.0))
	_shake_screen()
	var heal_amount := _passive_value("break_heal")
	if heal_amount > 0:
		_heal_player(heal_amount)
		_log("被动 break_heal：打断成功回复 %d HP" % heal_amount)
	if not first_break_done:
		first_break_done = true
		_apply_first_break_passive()
	return true

func _apply_first_break_passive() -> void:
	var passive := _parse_pairs(str(player["passive"]), ";")
	if passive.has("first_break_draw"):
		var extra := int(passive["first_break_draw"])
		_draw_cards(extra)
		_log("首次打断被动：额外抽 %d 张" % extra)


# ---------------- 牌堆与顺序效果结算 ----------------

func _draw_cards(count: int) -> void:
	for n in maxi(0, count):
		if hand_cards.size() >= int(player["hand_limit"]):
			_log("手牌达上限 %d，停止抽牌" % int(player["hand_limit"]))
			break
		if spell_deck.is_empty():
			if discard_pile.is_empty():
				break
			var recycled: Array[Dictionary] = []
			for inst in discard_pile:
				recycled.append(inst)
			discard_pile.clear()
			spell_deck = recycled
			spell_deck.shuffle()
			_log("牌堆耗尽：弃牌堆洗回牌堆")
		var top: Dictionary = spell_deck.pop_back()
		hand_cards.append(top)
		_pending_draw_uids.append(int(top["uid"]))

func _hand_card_size() -> Vector2:
	var n := maxi(1, hand_cards.size())
	var gap := 6.0
	var avail := maxf(120.0, hand_container.size.x)
	var w := mini(104.0, (avail - gap * float(n - 1)) / float(n))
	w = maxf(64.0, w)
	return Vector2(w, w * 1.5)

func _hand_slot_position(index: int, card_size: Vector2) -> Vector2:
	var n := maxi(1, hand_cards.size())
	var gap := 6.0
	var total_w := float(n) * card_size.x + gap * float(n - 1)
	var x0 := maxf(0.0, (hand_container.size.x - total_w) * 0.5)
	var y0 := maxf(0.0, hand_container.size.y - card_size.y - 2.0)
	return Vector2(x0 + float(index) * (card_size.x + gap), y0)

## 增量重建手牌视图：复用已有实例实现 0.15s 平滑重排，新抽牌 0.18s 错开飞入。
func _render_hand() -> void:
	var wanted: Dictionary = {}
	for inst in hand_cards:
		wanted[int(inst["uid"])] = inst
	var existing: Dictionary = {}
	for child in hand_container.get_children():
		var view := child as CardView
		if view == null:
			continue
		var uid := int(view.card.get("uid", -1))
		if wanted.has(uid) and not view.dragging and not view.returning:
			existing[uid] = view
		else:
			hand_container.remove_child(view)
			view.queue_free()
	var card_size := _hand_card_size()
	var draw_origin: Vector2 = pile_label.get_global_rect().get_center() - hand_container.get_global_position() - card_size * 0.5
	var draw_index := 0
	for i in hand_cards.size():
		var inst: Dictionary = hand_cards[i]
		var uid := int(inst["uid"])
		var view: CardView = existing.get(uid, null)
		var is_new := view == null
		if view == null:
			view = CardView.new()
			view.card = inst
			view.on_press = Callable(self, "begin_drag")
			view.on_hover = Callable(self, "_on_card_hover")
			hand_container.add_child(view)
		else:
			view.card = inst
		view.custom_minimum_size = card_size
		view.size = card_size
		view.base_pos = _hand_slot_position(i, card_size)
		view.refresh()
		if is_new:
			var freshly_drawn := _pending_draw_uids.has(uid)
			if freshly_drawn:
				view.position = draw_origin
				view.scale = Vector2(0.3, 0.3)
				view.modulate.a = 0.0
				var tw := view._start_tween()
				tw.set_parallel(true)
				tw.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
				tw.tween_property(view, "position", view.base_pos, ANIM_DRAW).set_delay(ANIM_DRAW_STAGGER * float(draw_index))
				tw.tween_property(view, "scale", Vector2.ONE, ANIM_DRAW).set_delay(ANIM_DRAW_STAGGER * float(draw_index))
				tw.tween_property(view, "modulate:a", 1.0, ANIM_DRAW).set_delay(ANIM_DRAW_STAGGER * float(draw_index))
				draw_index += 1
				_draw_anim_count += 1
			else:
				view.position = view.base_pos
				view.scale = Vector2.ONE
				view.modulate.a = 1.0
		elif not view.dragging and not view.hovered:
			if view.position.distance_to(view.base_pos) > 0.5:
				var tw := view._start_tween()
				tw.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
				tw.tween_property(view, "position", view.base_pos, ANIM_REFLOW)
				_reflow_anim_count += 1
			else:
				view.position = view.base_pos
	_pending_draw_uids.clear()

## 悬停 0.1s 放大至 1.12 并上移 40px；移出恢复，不阻塞输入。
func _on_card_hover(view: CardView, entered: bool) -> void:
	if drag_card != null or view.dragging or view.returning or state != TurnState.PLAYER_TURN:
		return
	if view.get_parent() != hand_container:
		return
	var tw := view._start_tween()
	tw.set_parallel(true)
	tw.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	if entered:
		view.hovered = true
		view.z_index = 10
		tw.tween_property(view, "scale", Vector2(1.12, 1.12), ANIM_HOVER)
		tw.tween_property(view, "position", view.base_pos + Vector2(0, -40), ANIM_HOVER)
	else:
		view.hovered = false
		tw.tween_property(view, "scale", Vector2.ONE, ANIM_HOVER)
		tw.tween_property(view, "position", view.base_pos, ANIM_HOVER)
		tw.chain().tween_callback(func():
			if is_instance_valid(view) and not view.hovered:
				view.z_index = 0
		)

func begin_drag(view: CardView, _local_pos: Vector2) -> void:
	if state != TurnState.PLAYER_TURN or drag_card != null:
		return
	drag_card = view
	drag_start_mouse = get_global_mouse_position()
	drag_offset = view.get_global_position() - drag_start_mouse
	view.dragging = true
	view.reparent(drag_layer)
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.global_position = drag_start_mouse + drag_offset
	_update_drag_target()

## F11 在全屏与最大化窗口间切换。
func _toggle_fullscreen() -> void:
	var win := get_window()
	if win.mode == Window.MODE_FULLSCREEN or win.mode == Window.MODE_EXCLUSIVE_FULLSCREEN:
		win.mode = Window.MODE_MAXIMIZED
	else:
		win.mode = Window.MODE_FULLSCREEN

func _is_map_shortcut(k: InputEventKey) -> bool:
	var key_name := _cfg_str("map_shortcut_key", "M").strip_edges().to_upper()
	if key_name == "":
		return false
	var code := OS.find_keycode_from_string(key_name)
	if code == KEY_UNKNOWN:
		return false
	return k.keycode == code or k.physical_keycode == code

func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and k.keycode == KEY_F11:
			_toggle_fullscreen()
			get_viewport().set_input_as_handled()
			return
		if k.pressed and not k.echo and _is_map_shortcut(k):
			if deck_panel.visible:
				deck_panel.visible = false
			else:
				_toggle_map_overview()
			get_viewport().set_input_as_handled()
			return
	if map_panel.visible or deck_panel.visible or shop_panel.visible or rest_panel.visible or event_panel.visible:
		return
	if drag_card == null:
		return
	if event is InputEventMouseMotion:
		var m := event as InputEventMouseMotion
		var pos: Vector2 = m.position if m.position != Vector2.ZERO else get_global_mouse_position()
		drag_card.global_position = pos + drag_offset
		_update_drag_target_at(pos)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
			var pos: Vector2 = mb.position if mb.position != Vector2.ZERO else get_global_mouse_position()
			_finish_drag(pos)

func _drop_target_at(pos: Vector2, target_type: String) -> String:
	var enemy_hit := enemy_panel.get_global_rect().has_point(pos) or drop_zone.get_global_rect().has_point(pos)
	var self_hit := player_panel.get_global_rect().has_point(pos) or drop_zone.get_global_rect().has_point(pos)
	match target_type:
		"self":
			return "self" if self_hit else ""
		"all_enemies":
			return "all_enemies" if enemy_hit else ""
		_:
			return "enemy" if enemy_hit else ""

func _update_drag_target() -> void:
	_update_drag_target_at(get_global_mouse_position())

func _update_drag_target_at(pos: Vector2) -> void:
	if drag_card == null:
		drag_valid_target = false
		return
	var data: Dictionary = drag_card.card.get("data", {})
	var target := _drop_target_at(pos, str(data.get("target", "")))
	var cost := int(data.get("cost", 0))
	drag_valid_target = target != "" and cost <= int(player["mana"]) and int(drag_card.card["limit_left"]) != 0
	drop_zone_highlight.modulate.a = 0.35 if drag_valid_target else 0.0
	if drag_valid_target:
		drop_zone_label.text = "松开打出：%s（消耗魔力 %d）" % [str(data.get("name_cn", "")), cost]
	else:
		drop_zone_label.text = "拖到敌人区域或此区域打出\n当前魔力 %d" % int(player["mana"])

func _detach_drag() -> void:
	drag_card = null
	drag_offset = Vector2.ZERO
	drag_valid_target = false
	drop_zone_highlight.modulate.a = 0.0
	drop_zone_label.text = "拖拽出牌区\n将手牌拖到敌人区域或此区域打出"

func _clear_drag() -> void:
	if drag_card != null and is_instance_valid(drag_card):
		var parent := drag_card.get_parent()
		if parent != null:
			parent.remove_child(drag_card)
		drag_card.queue_free()
	_detach_drag()

## 非法拖拽 / 点击：0.12s 回到手牌位，立即释放 drag_card，不阻塞下一次操作。
func _animate_card_return(view: CardView, inst: Dictionary) -> void:
	if not is_instance_valid(view):
		return
	var idx := hand_cards.find(inst)
	var card_size := _hand_card_size()
	var local_target := _hand_slot_position(maxi(0, idx), card_size)
	var global_target: Vector2 = hand_container.get_global_position() + local_target + card_size * 0.5 - view.size * 0.5
	view.dragging = false
	view.returning = true
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_return_anim_count += 1
	var tw := view._start_tween()
	tw.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(view, "global_position", global_target, ANIM_RETURN)
	tw.tween_callback(func():
		if not is_instance_valid(view):
			return
		var uid := int(view.card.get("uid", -1))
		for child in hand_container.get_children():
			var existing := child as CardView
			if existing != null and int(existing.card.get("uid", -1)) == uid:
				view.queue_free()
				return
		view.returning = false
		view.dragging = false
		view.hovered = false
		view.scale = Vector2.ONE
		view.modulate = Color.WHITE
		view.z_index = 0
		view.reparent(hand_container)
		view.position = local_target
		view.size = card_size
		view.base_pos = local_target
		view.mouse_filter = Control.MOUSE_FILTER_STOP
		view.refresh()
	)

## 打出动画：0.15s 飞向目标/中央，随后 0.1s 缩小至 0.8 并淡出；与逻辑结算并行。
func _animate_card_play(view: CardView, target: String) -> void:
	if not is_instance_valid(view):
		return
	var dest: Control = drop_zone
	if target == "self":
		dest = player_panel
	elif target in ["enemy", "all_enemies"]:
		dest = enemy_panel
	var dest_center: Vector2 = dest.get_global_rect().get_center() if dest != null else get_global_rect().get_center()
	var fly_target: Vector2 = dest_center - view.size * 0.4
	view.dragging = false
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_play_anim_count += 1
	var tw := view._start_tween()
	tw.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(view, "global_position", fly_target, ANIM_PLAY)
	tw.set_parallel(true)
	tw.tween_property(view, "scale", Vector2(0.8, 0.8), ANIM_PLAY_FADE)
	tw.tween_property(view, "modulate:a", 0.0, ANIM_PLAY_FADE)
	tw.chain().tween_callback(func():
		if is_instance_valid(view):
			view.queue_free()
	)

# ---------------- 战斗反馈动画 ----------------

## 伤害 / 护盾 / 治疗飘字：上移 36px 淡出，约 0.4s，不阻塞输入。
func _spawn_float_text(text: String, world_pos: Vector2, color: Color) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", color)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.position = world_pos + Vector2(randf_range(-12.0, 12.0), 0.0)
	feedback_layer.add_child(lbl)
	_float_texts.append(lbl)
	var tw := lbl.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position", lbl.position + Vector2(0, -36), ANIM_FLOAT)
	tw.tween_property(lbl, "modulate:a", 0.0, ANIM_FLOAT)
	tw.chain().tween_callback(func():
		_float_texts.erase(lbl)
		if is_instance_valid(lbl):
			lbl.queue_free()
	)

func _panel_float_anchor(panel: Control) -> Vector2:
	return panel.get_global_position() + Vector2(panel.size.x * 0.5, 10.0)

## 受击闪烁：目标节点 0.1s 闪红/闪白。
func _flash_panel(panel: Control, flash_color: Color = Color(1.4, 0.55, 0.55, 1.0)) -> void:
	if panel == null:
		return
	var key := panel.get_instance_id()
	var old: Tween = _flash_tweens.get(key, null)
	if old != null and old.is_valid():
		old.kill()
	panel.modulate = Color.WHITE
	_flash_count += 1
	var tw := panel.create_tween()
	_flash_tweens[key] = tw
	tw.tween_property(panel, "modulate", flash_color, ANIM_FLASH * 0.5)
	tw.tween_property(panel, "modulate", Color.WHITE, ANIM_FLASH * 0.5)

## 重击 / 打断轻震屏：0.1s，幅度 5px。
func _shake_screen() -> void:
	var active := _shake_tween != null and _shake_tween.is_valid()
	if active:
		_shake_tween.kill()
	else:
		_shake_origin = position
	_shake_tween = create_tween()
	var steps := 4
	var step_time := ANIM_SHAKE / float(steps + 1)
	for _i in steps:
		var off := Vector2(
			randf_range(-ANIM_SHAKE_AMPLITUDE, ANIM_SHAKE_AMPLITUDE),
			randf_range(-ANIM_SHAKE_AMPLITUDE, ANIM_SHAKE_AMPLITUDE)
		)
		_shake_tween.tween_property(self, "position", _shake_origin + off, step_time)
	_shake_tween.tween_property(self, "position", _shake_origin, step_time)
	_shake_count += 1

func _finish_drag(drop_pos: Vector2) -> void:
	if drag_card == null:
		return
	var view := drag_card
	var inst: Dictionary = view.card
	var data: Dictionary = inst.get("data", {})
	var clicked := drop_pos.distance_to(drag_start_mouse) < 8.0
	_detach_drag()
	if clicked:
		_animate_card_return(view, inst)
		_log("仅支持拖拽出牌，点击不会出牌")
		_update_ui()
		return
	var target := _drop_target_at(drop_pos, str(data.get("target", "")))
	var cost := int(data.get("cost", 0))
	var remaining_limit := int(inst.get("limit_left", -1))
	var reason := ""
	if target == "":
		reason = "目标区域无效，牌回到手牌"
	elif state != TurnState.PLAYER_TURN:
		reason = "当前非玩家回合，牌回到手牌"
	elif cost > int(player["mana"]):
		reason = "魔力不足（需要 %d，当前 %d），牌回到手牌" % [cost, int(player["mana"])]
	elif remaining_limit == 0:
		reason = "禁咒限次已用尽，牌回到手牌"
	if reason != "":
		_animate_card_return(view, inst)
		_log(reason)
		_update_ui()
		return
	player["mana"] = int(player["mana"]) - cost
	hand_cards.erase(inst)
	if remaining_limit > 0:
		inst["limit_left"] = remaining_limit - 1
	var sealed := _has_tag(data, "sealed") or int(inst["limit_left"]) == 0
	if sealed:
		sealed_pile.append(inst)
	else:
		discard_pile.append(inst)
	_log("打出 %s（费用 %d）" % [str(data.get("name_cn", "")), cost])
	_animate_card_play(view, target)
	_resolve_card(data, target)
	_render_hand()
	_update_ui()

func _effect_targets(card_target: String) -> Array[Dictionary]:
	if card_target == "self":
		return [player]
	var alive := _alive_enemies()
	if card_target == "all_enemies" or alive.is_empty():
		return alive
	return [alive[0]]

func _apply_status_to_targets(card_target: String, key: String, value: int) -> void:
	for entity in _effect_targets(card_target):
		entity[key] = int(entity.get(key, 0)) + maxi(0, value)
		_log("%s 获得 %s %d 层（当前 %d）" % [str(entity.get("name_cn", "单位")), key, value, int(entity[key])])

## 严格按 effects 字符串从左到右逐条执行；同名 key 多次出现时逐次独立结算。
func _resolve_card(data: Dictionary, target: String) -> void:
	var card_target := str(data.get("target", ""))
	var first_attack_bonus := _passive_value("first_attack_bonus")
	var first_damage_boosted := false
	for entry in _parse_effect_list(str(data.get("effects", ""))):
		if state == TurnState.WIN or state == TurnState.LOSE:
			break
		var key := str(entry["key"])
		var value := int(entry["value"])
		match key:
			"damage":
				if first_attack_bonus > 0 and not first_damage_boosted and not bool(player.get("first_attack_bonus_used", false)):
					value += first_attack_bonus
					first_damage_boosted = true
					player["first_attack_bonus_used"] = true
					_log("被动 first_attack_bonus：本回合首个 damage +%d" % first_attack_bonus)
				for entity in _effect_targets(card_target):
					if entity == player:
						_deal_damage_to_player(value, "卡牌伤害", str(player["name_cn"]), player)
					else:
						_deal_damage_to_enemy(entity, value, true, str(data.get("name_cn", "卡牌")))
			"ward":
				_gain_ward(player, value)
			"disarm", "stun":
				var interrupted := false
				if card_target != "self":
					for e in _effect_targets(card_target):
						if _try_interrupt(e, key):
							interrupted = true
				if not interrupted:
					_apply_status_to_targets(card_target, key, value)
			"draw":
				_draw_cards(value)
			"heal":
				_heal_player(value)
			"burn", "attack_down", "vulnerable":
				_apply_status_to_targets(card_target, key, value)
			"fortitude", "mana_power":
				player[key] = int(player[key]) + maxi(0, value)
				_log("玩家获得 %s %d 层（当前 %d）" % [key, value, int(player[key])])
			"corruption":
				var before := int(player["corruption"])
				var threshold := _cfg_int("corruption_max")
				player["corruption"] = before + maxi(0, value)
				_log("蚀值 +%d（当前 %d/%d）" % [value, int(player["corruption"]), threshold])
				if before < threshold and int(player["corruption"]) >= threshold:
					player["corruption_triggered"] = true
					on_corruption_full()
			"self_damage":
				_apply_self_damage(value)
			"summon":
				_spawn_summons(value)
			"mana":
				player["mana"] = int(player["mana"]) + maxi(0, value)
				_log("回复魔力 +%d（当前 %d，可超过上限 %d）" % [value, int(player["mana"]), int(player["max_mana"])])
			_:
				_log("未实现效果占位：%s:%d" % [key, value])


# ---------------- 局内地图与节点流程 ----------------

func _make_fresh_player() -> Dictionary:
	return {
		"id": str(character_data.get("id", "")),
		"name_cn": str(character_data.get("name_cn", "")),
		"hp": int(character_data.get("hp", 0)),
		"max_hp": int(character_data.get("hp", 0)),
		"mana": int(character_data.get("max_mana", 0)),
		"max_mana": int(character_data.get("max_mana", 0)),
		"ward": 0,
		"gold": int(character_data.get("start_gold", 0)),
		"corruption": 0,
		"corruption_triggered": false,
		"draw_count": int(character_data.get("draw_count", 0)),
		"hand_limit": int(character_data.get("hand_limit", 0)),
		"passive": str(character_data.get("passive", "")),
		"first_attack_bonus_used": false,
		"mana_power": 0,
		"fortitude": 0,
		"vulnerable": 0,
		"attack_down": 0,
		"burn": 0,
		"disarm": 0
	}

func _clear_container(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()

func _hide_node_panels() -> void:
	shop_panel.visible = false
	rest_panel.visible = false
	event_panel.visible = false
	_clear_container(shop_cards)
	_clear_container(shop_choice_list)
	_clear_container(rest_list)
	_clear_container(event_options)
	shop_back_button.visible = false
	rest_back_button.visible = false

func _build_map_nodes() -> void:
	map_nodes.clear()
	var types := _split_list(_cfg_str("map_node_types", ""), ",")
	var expected := _cfg_int("map_node_count", 10)
	if types.size() != expected:
		push_error("map_node_types 数量 %d 与 map_node_count %d 不一致" % [types.size(), expected])
		return
	for i in types.size():
		map_nodes.append({"index": i, "type": types[i], "completed": false})
	if not map_nodes.is_empty() and str(map_nodes.back()["type"]) != "boss":
		push_warning("最后一个节点不是 boss")

func start_run() -> void:
	_clear_drag()
	_in_run = true
	_pending_node_advance = false
	map_panel.visible = false
	result_panel.visible = false
	_clear_result_choices()
	_hide_node_panels()
	_build_map_nodes()
	run_node_index = -1
	shop_refresh_streak = 0
	shop_delete_count = 0
	potion_count = 0
	log_lines.clear()
	if not configure_run_character.is_empty():
		character_data = configure_run_character
	player = _make_fresh_player()
	run_deck.clear()
	_discard_battle_deck()
	summons.clear()
	enemies.clear()
	active_enemy = {}
	_build_starter_run_deck()
	_log("开始新的一局：角色 %s，初始牌组 %d 张，地图 %d 节点" % [
		str(player["name_cn"]), run_deck.size(), map_nodes.size()
	])
	run_node_index = 0
	_awaiting_node_select = true
	_show_node_select_map()
	_update_ui()

func _build_starter_run_deck() -> void:
	var starter := _parse_pairs(str(character_data.get("starter_deck", "")), ";")
	for card_id in starter.keys():
		var count := int(starter[card_id])
		var data := _find_card_data(str(card_id))
		if data.is_empty():
			push_error("starter_deck 引用了不存在的 card_id：%s" % card_id)
			continue
		var cap := _card_max_copies(data)
		if cap >= 0 and count > cap:
			push_warning("starter_deck 中 %s 数量 %d 超过 max_copies %d" % [card_id, count, cap])
		for _i in maxi(0, count):
			run_deck.append(_make_card_instance(data))

func enter_node(index: int) -> bool:
	if index < 0 or index >= map_nodes.size():
		return false
	if bool(map_nodes[index]["completed"]):
		_log("节点 %d 已完成，不可再次进入" % (index + 1))
		return false
	run_node_index = index
	_awaiting_node_select = false
	map_panel.visible = false
	var node_type := str(map_nodes[index]["type"])
	_hide_node_panels()
	result_panel.visible = false
	_clear_result_choices()
	_log("进入节点 %d/%d：%s" % [index + 1, map_nodes.size(), node_type])
	match node_type:
		"normal", "elite", "boss":
			start_battle(node_type, true)
		"shop":
			_enter_shop()
		"rest":
			_enter_rest()
		"event":
			_enter_event()
		_:
			complete_current_node()
	_update_ui()
	return true

## 节点完成：标记完成并打开地图等待玩家点击下一个节点（不再自动推进）。
func complete_current_node() -> void:
	if run_node_index < 0 or run_node_index >= map_nodes.size():
		return
	map_nodes[run_node_index]["completed"] = true
	result_panel.visible = false
	_clear_result_choices()
	_hide_node_panels()
	run_node_index += 1
	if run_node_index >= map_nodes.size():
		_show_run_end("本章结束\n已通过全部 %d 个节点（Boss 胜利）" % map_nodes.size())
		return
	_awaiting_node_select = true
	_log("节点 %d 完成，请在地图中点击节点 %d 进入" % [run_node_index, run_node_index + 1])
	_show_node_select_map()

func _show_run_end(text: String) -> void:
	result_label.text = text
	result_panel.visible = true
	result_button.text = "重新开始本局"
	_log(text.replace("\n", " "))
	if embedded_in_menu:
		chapter_finished.emit(configure_run_chapter, configure_run_chapter_name, str(player.get("name_cn", "")))

func _toggle_map_overview() -> void:
	map_panel.visible = not map_panel.visible
	if map_panel.visible:
		_render_map_overview()

## 打开地图并等待玩家点击下一个节点。
func _show_node_select_map() -> void:
	map_panel.visible = true
	_render_map_overview()

func _on_map_node_pressed(index: int) -> void:
	if not _awaiting_node_select or index != run_node_index:
		return
	map_panel.visible = false
	enter_node(index)

func _render_map_overview() -> void:
	var total := map_nodes.size()
	var boss_pos := total
	for n in map_nodes:
		if str(n["type"]) == "boss":
			boss_pos = int(n["index"]) + 1
			break
	var cur_type := "--"
	if run_node_index >= 0 and run_node_index < total:
		cur_type = str(map_nodes[run_node_index]["type"])
	var awaiting := _awaiting_node_select and run_node_index >= 0 and run_node_index < total
	var head := "地图概览｜按 %s 关闭" % _cfg_str("map_shortcut_key", "M")
	if awaiting:
		head = "地图｜点击下方高亮节点进入（按 %s 暂时收起，再按重新打开）" % _cfg_str("map_shortcut_key", "M")
	var text := "%s\n下一个节点：%d/%d（%s）\nBoss 位置：第 %d 节点\n" % [
		head, run_node_index + 1, total, cur_type, boss_pos
	]
	var upcoming: Array[String] = []
	for n in map_nodes:
		var idx := int(n["index"]) + 1
		var t := str(n["type"])
		if idx > run_node_index + 1:
			upcoming.append("%d.%s" % [idx, t])
	text += "后续节点类型：" + (" → ".join(upcoming) if not upcoming.is_empty() else "无") + "\n节点状态见下方按钮："
	map_label.text = text
	## 节点按钮：仅“等待选择”状态下、当前索引（下一个未完成节点）可点击。
	_clear_container(map_node_list)
	for n in map_nodes:
		var idx := int(n["index"])
		var t := str(n["type"])
		var completed := bool(n["completed"])
		var selectable := awaiting and not completed and idx == run_node_index
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 30)
		var status := "已完成" if completed else ("可进入（点击）" if idx == run_node_index else "待解锁")
		btn.text = "%2d. %-6s [%s]%s" % [idx + 1, t, status, " ← BOSS" if t == "boss" else ""]
		btn.disabled = not selectable
		if selectable:
			var target := idx
			btn.pressed.connect(func(): _on_map_node_pressed(target))
		map_node_list.add_child(btn)

func _normalize_run_deck() -> void:
	_sync_run_deck()

# ---------------- 商店 ----------------

func _shop_price_for(rarity: String) -> int:
	match rarity:
		"rare":
			return _cfg_int("shop_card_price_rare")
		"legend":
			return _cfg_int("shop_card_price_legend")
		_:
			return _cfg_int("shop_card_price_common")

func _roll_shop_rarity() -> String:
	var w_common := maxf(0.0, _cfg_float("shop_rarity_common", 75.0))
	var w_rare := maxf(0.0, _cfg_float("shop_rarity_rare", 20.0))
	var w_legend := maxf(0.0, _cfg_float("shop_rarity_legend", 5.0))
	var total := w_common + w_rare + w_legend
	if total <= 0.0:
		return "common"
	var r := randf_range(0.0, total)
	if r < w_common:
		return "common"
	if r < w_common + w_rare:
		return "rare"
	return "legend"

func _pick_random_shop_card(rarity: String, used_ids: Array[String], available: Array[Dictionary]) -> Dictionary:
	var preferred: Array = []
	var fallback: Array = []
	for c in available:
		if str(c.get("id", "")) in used_ids:
			continue
		if str(c.get("rarity", "")) == rarity:
			preferred.append(c)
		else:
			fallback.append(c)
	if not preferred.is_empty():
		return _pick_random_card(preferred)
	if not fallback.is_empty():
		return _pick_random_card(fallback)
	# 本商店已展示过所有可选卡：允许在同一批中重复展示（仍受 max_copies 过滤约束）。
	var any_pool: Array = []
	for c in available:
		if str(c.get("rarity", "")) == rarity:
			any_pool.append(c)
	return _pick_random_card(any_pool if not any_pool.is_empty() else available)

func _roll_shop_cards(force_legend: bool) -> void:
	shop_offered.clear()
	var available := _available_card_pool()
	if available.is_empty():
		_log("商店可选卡池为空（已达拥有上限），本次不生成卡牌")
		return
	var count := mini(_cfg_int("shop_card_count", 5), available.size())
	var used_ids: Array[String] = []
	for i in count:
		var rarity := "legend" if (force_legend and i == 0) else _roll_shop_rarity()
		var c := _pick_random_shop_card(rarity, used_ids, available)
		if c.is_empty():
			continue
		var cid := str(c.get("id", ""))
		if cid != "" and not used_ids.has(cid):
			used_ids.append(cid)
		shop_offered.append({
			"data": c,
			"price": _shop_price_for(str(c.get("rarity", "common"))),
			"bought": false
		})
	if force_legend:
		var has_legend := false
		for offer in shop_offered:
			if str(offer.get("data", {}).get("rarity", "")) == "legend":
				has_legend = true
				break
		if not has_legend:
			_log("legend 已达拥有上限，本次刷新保底降级为可选卡池")

func _enter_shop() -> void:
	shop_panel.visible = true
	shop_refresh_streak = 0
	shop_delete_count = 0
	shop_offered.clear()
	_normalize_run_deck()
	_roll_shop_cards(false)
	_show_shop_main()

func _show_shop_main() -> void:
	shop_back_button.visible = false
	shop_choice_list.visible = true
	shop_cards.visible = true
	shop_refresh_button.visible = true
	shop_delete_button.visible = true
	shop_potion_button.visible = true
	shop_exit_button.visible = true
	_clear_container(shop_choice_list)
	_update_shop_ui()

func _render_shop_cards() -> void:
	_clear_container(shop_cards)
	for i in shop_offered.size():
		var offer: Dictionary = shop_offered[i]
		var data: Dictionary = offer.get("data", {})
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(160, 130)
		var at_cap := _is_at_max_copies(data)
		btn.text = "%s\n%s｜%d 金币%s" % [
			str(data.get("name_cn", "")), str(data.get("rarity", "")), int(offer["price"]),
			"\n已达拥有上限" if at_cap else ""
		]
		btn.disabled = bool(offer["bought"]) or at_cap or int(player["gold"]) < int(offer["price"])
		var idx := i
		btn.pressed.connect(func(): _buy_shop_card(idx))
		shop_cards.add_child(btn)

func _buy_shop_card(idx: int) -> void:
	if idx < 0 or idx >= shop_offered.size():
		return
	var offer: Dictionary = shop_offered[idx]
	if bool(offer["bought"]):
		return
	var data: Dictionary = offer.get("data", {})
	var price := int(offer["price"])
	var name := str(data.get("name_cn", ""))
	if _is_at_max_copies(data):
		_log("%s 已达拥有上限 %d，无法购买" % [name, _card_max_copies(data)])
		return
	if int(player["gold"]) < price:
		_log("金币不足，无法购买 %s（需要 %d）" % [name, price])
		return
	player["gold"] = int(player["gold"]) - price
	offer["bought"] = true
	_add_card_to_run(data)
	_log("购买卡牌 %s（花费 %d 金币）" % [name, price])
	_update_shop_ui()

func _shop_delete_cost() -> int:
	if shop_delete_count <= 0:
		return _cfg_int("shop_delete_cost_1", 50)
	return _cfg_int("shop_delete_cost_2", 100)

func _refresh_shop() -> void:
	var cost := _cfg_int("shop_refresh_cost")
	if int(player["gold"]) < cost:
		_log("金币不足，无法刷新商店（需要 %d）" % cost)
		return
	player["gold"] = int(player["gold"]) - cost
	shop_refresh_streak += 1
	var guarantee := maxi(1, _cfg_int("shop_refresh_guarantee", 3))
	var force_legend := shop_refresh_streak >= guarantee
	if force_legend:
		shop_refresh_streak = 0
	_roll_shop_cards(force_legend)
	_log("刷新商店（花费 %d 金币）%s" % [cost, "，本次保底 1 张 legend" if force_legend else ""])
	_show_shop_main()

func _render_deck_choice_list(container: Node, callback: Callable, mark_bound: bool = false) -> void:
	_clear_container(container)
	for inst in run_deck:
		var data: Dictionary = inst.get("data", {})
		var bound := _has_tag(data, "bound")
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(180, 36)
		btn.text = "%s｜%s%s" % [
			str(data.get("name_cn", "")), str(data.get("rarity", "")),
			"｜bound 不可删" if bound and mark_bound else ""
		]
		if bound and mark_bound:
			btn.disabled = true
		else:
			var chosen_inst: Dictionary = inst
			btn.pressed.connect(func(): callback.call(chosen_inst))
		container.add_child(btn)

func _begin_shop_delete() -> void:
	var limit := _cfg_int("shop_delete_limit", 2)
	if shop_delete_count >= limit:
		_log("本商店删牌次数已用尽（%d/%d）" % [shop_delete_count, limit])
		return
	var cost := _shop_delete_cost()
	if int(player["gold"]) < cost:
		_log("金币不足，无法删牌（需要 %d）" % cost)
		return
	shop_cards.visible = false
	shop_refresh_button.visible = false
	shop_delete_button.visible = false
	shop_potion_button.visible = false
	shop_exit_button.visible = false
	shop_back_button.visible = true
	_clear_container(shop_choice_list)
	_render_deck_choice_list(shop_choice_list, Callable(self, "_delete_deck_card"), true)

func _delete_deck_card(inst: Dictionary) -> void:
	if shop_delete_count >= _cfg_int("shop_delete_limit", 2):
		return
	if _has_tag(inst.get("data", {}), "bound"):
		_log("bound 标签卡牌不可删除")
		return
	var cost := _shop_delete_cost()
	if int(player["gold"]) < cost:
		_log("金币不足，无法删牌（需要 %d）" % cost)
		_show_shop_main()
		return
	player["gold"] = int(player["gold"]) - cost
	_remove_card_from_run(inst)
	shop_delete_count += 1
	_log("删牌 %s（花费 %d 金币，本商店已删 %d/%d）" % [
		str(inst.get("data", {}).get("name_cn", "")), cost,
		shop_delete_count, _cfg_int("shop_delete_limit", 2)
	])
	_show_shop_main()

func _buy_potion_placeholder() -> void:
	var price := _cfg_int("potion_price")
	if int(player["gold"]) < price:
		_log("金币不足，无法购买魔药（需要 %d）" % price)
		return
	player["gold"] = int(player["gold"]) - price
	potion_count += 1
	_log("购买魔药占位（花费 %d 金币，效果留空；商店为唯一获取途径）" % price)
	_update_shop_ui()

func _update_shop_ui() -> void:
	var refresh_cost := _cfg_int("shop_refresh_cost")
	var limit := _cfg_int("shop_delete_limit", 2)
	var del_cost := _shop_delete_cost() if shop_delete_count < limit else -1
	var potion_price := _cfg_int("potion_price")
	shop_label.text = "金币 %d｜刷新 %d 金币（保底每 %d 次，累计 %d）｜删牌 %d/%d（下次 %s）｜魔药 %d 金币（已购 %d，效果留空）" % [
		int(player["gold"]), refresh_cost, maxi(1, _cfg_int("shop_refresh_guarantee", 3)),
		shop_refresh_streak, shop_delete_count, limit,
		("%d 金币" % del_cost) if del_cost >= 0 else "不可删",
		potion_price, potion_count
	]
	shop_refresh_button.text = "刷新（%d 金币）" % refresh_cost
	shop_refresh_button.disabled = int(player["gold"]) < refresh_cost
	shop_delete_button.text = "删牌（%s）" % (("%d 金币" % del_cost) if del_cost >= 0 else "已达上限")
	shop_delete_button.disabled = del_cost < 0 or int(player["gold"]) < del_cost
	shop_potion_button.text = "购买魔药（%d 金币）" % potion_price
	shop_potion_button.disabled = int(player["gold"]) < potion_price
	_render_shop_cards()

func _exit_shop() -> void:
	_log("退出商店")
	complete_current_node()

# ---------------- 休息与升级 ----------------

func _enter_rest() -> void:
	rest_panel.visible = true
	_show_rest_main()

func _rest_heal_amount() -> int:
	return int(ceil(float(int(player["max_hp"])) * _cfg_float("rest_heal_percent", 0.25)))

func _show_rest_main() -> void:
	rest_back_button.visible = false
	rest_heal_button.visible = true
	rest_upgrade_button.visible = true
	rest_choices.visible = true
	_clear_container(rest_list)
	var amount := _rest_heal_amount()
	rest_label.text = "HP %d/%d｜二选一：回复最大生命 %d%%（向上取整，%d 点），或升级一张牌" % [
		int(player["hp"]), int(player["max_hp"]), int(round(_cfg_float("rest_heal_percent", 0.25) * 100.0)), amount
	]
	rest_heal_button.text = "回复 %d 点生命" % amount
	rest_upgrade_button.text = "升级一张牌"

func _rest_heal() -> void:
	var amount := _rest_heal_amount()
	var before := int(player["hp"])
	player["hp"] = mini(int(player["max_hp"]), before + amount)
	_log("休息回复 %d 点生命（HP %d→%d）" % [int(player["hp"]) - before, before, int(player["hp"])])
	complete_current_node()

func _can_upgrade_instance(inst: Dictionary) -> bool:
	var data: Dictionary = inst.get("data", {})
	var lvl := int(inst.get("upgrade_level", 0))
	if str(data.get("upgrade", "")).strip_edges() == "":
		return false
	if _has_tag(data, "repeat_upgrade"):
		return lvl == 0 or str(data.get("upgrade_step", "")).strip_edges() != ""
	return lvl == 0

func _add_effect_step(effects_text: String, step_text: String) -> String:
	var base_entries := _parse_effect_list(effects_text)
	var step_entries := _parse_effect_list(step_text)
	var values: Dictionary = {}
	for entry in base_entries:
		values[str(entry["key"])] = int(entry["value"])
	for entry in step_entries:
		var k := str(entry["key"])
		values[k] = int(values.get(k, 0)) + int(entry["value"])
	var parts: Array[String] = []
	for entry in base_entries:
		var k := str(entry["key"])
		parts.append("%s:%d" % [k, int(values[k])])
		values.erase(k)
	for k in values.keys():
		parts.append("%s:%d" % [str(k), int(values[k])])
	return ";".join(parts)

func _upgrade_instance(inst: Dictionary) -> bool:
	if not _can_upgrade_instance(inst):
		return false
	var data: Dictionary = inst["data"]
	var lvl := int(inst.get("upgrade_level", 0)) + 1
	inst["upgrade_level"] = lvl
	var base_name := str(inst.get("base_name_cn", data.get("name_cn", "")))
	data["name_cn"] = "%s+%d" % [base_name, lvl]
	if lvl == 1:
		data["effects"] = str(data.get("upgrade", ""))
	else:
		data["effects"] = _add_effect_step(str(data.get("effects", "")), str(data.get("upgrade_step", "")))
	_decorate_card_instance(inst)
	_log("升级 %s：effects=%s" % [str(data["name_cn"]), str(data["effects"])])
	return true

func _apply_card_upgrade(inst: Dictionary) -> void:
	if not _upgrade_instance(inst):
		return
	complete_current_node()

func _begin_rest_upgrade() -> void:
	_sync_run_deck()
	rest_heal_button.visible = false
	rest_upgrade_button.visible = false
	rest_back_button.visible = true
	_clear_container(rest_list)
	var options := 0
	for inst in run_deck:
		if not _can_upgrade_instance(inst):
			continue
		options += 1
		var chosen_inst: Dictionary = inst
		var data: Dictionary = chosen_inst.get("data", {})
		var lvl := int(chosen_inst.get("upgrade_level", 0))
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(180, 36)
		btn.text = "%s（+%d → +%d）｜%s" % [
			str(chosen_inst.get("base_name_cn", data.get("name_cn", ""))), lvl, lvl + 1,
			str(data.get("rarity", ""))
		]
		btn.pressed.connect(func(): _apply_card_upgrade(chosen_inst))
		rest_list.add_child(btn)
	if options == 0:
		rest_label.text = "无可升级的卡牌，请选择回复生命或返回"
	else:
		rest_label.text = "选择一张要升级的牌（列表可滚动，共 %d 张）" % options

# ---------------- 事件占位 ----------------

func _enter_event() -> void:
	event_panel.visible = true
	event_label.text = "事件占位｜背景故事留空"
	_clear_container(event_options)
	for i in 2:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(400, 60)
		btn.text = "选项 %d（占位）" % (i + 1)
		var choice := i + 1
		btn.pressed.connect(func(): _resolve_event_placeholder(choice))
		event_options.add_child(btn)

func _resolve_event_placeholder(choice: int) -> void:
	_log("事件选项 %d 占位：结果留空" % choice)
	complete_current_node()

# ---------------- 奖励与 UI ----------------

func _show_reward_choices(guarantee_key: String, guarantee_rarity: String) -> String:
	_clear_result_choices()
	var draw_count := _cfg_int("reward_draw_count")
	var pick_count := _cfg_int("reward_pick_count")
	var offered := _roll_reward_cards(guarantee_key, guarantee_rarity, draw_count)
	for c in offered:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(170, 100)
		btn.text = "%s\n费用 %s｜%s" % [str(c.get("name_cn", "")), str(c.get("cost", "")), str(c.get("rarity", ""))]
		var chosen: Dictionary = c
		btn.pressed.connect(func(): _pick_reward(chosen, pick_count))
		reward_choices.add_child(btn)
	reward_choices.visible = offered.size() > 0
	if pick_count > 0 and offered.size() > 0:
		reward_skip_button.visible = true
	if offered.is_empty():
		return ""
	return "\n卡牌奖励：从 %d 张中选 %d 张加入本局牌组，或跳过" % [offered.size(), pick_count]

func _roll_reward_cards(guarantee_key: String, guarantee_rarity: String, count: int) -> Array[Dictionary]:
	var offered: Array[Dictionary] = []
	if count <= 0:
		return offered
	var available := _available_card_pool()
	if available.is_empty():
		_log("奖励可选卡池为空（已达拥有上限），本次不生成卡牌奖励")
		return offered
	var by_rarity: Dictionary = {}
	for c in available:
		var r := str(c.get("rarity", ""))
		if not by_rarity.has(r):
			by_rarity[r] = []
		by_rarity[r].append(c)
	var all_guaranteed := guarantee_key == "boss_guarantee_rarity" and config.has("boss_guarantee_rarity")
	if all_guaranteed:
		var boss_pool: Array = by_rarity.get(guarantee_rarity, [])
		for i in count:
			if boss_pool.is_empty():
				break
			offered.append(_pick_random_card(boss_pool))
		return offered
	var guaranteed_pool: Array = by_rarity.get(guarantee_rarity, [])
	if not guaranteed_pool.is_empty():
		offered.append(_pick_random_card(guaranteed_pool))
	while offered.size() < count:
		var candidates: Array = []
		for c in available:
			if not _offered_has_id(offered, str(c.get("id", ""))):
				candidates.append(c)
		if candidates.is_empty():
			candidates = available
		offered.append(_pick_random_card(candidates))
	return offered

func _offered_has_id(offered: Array[Dictionary], card_id: String) -> bool:
	for c in offered:
		if str(c.get("id", "")) == card_id:
			return true
	return false

func _pick_random_card(pool: Array) -> Dictionary:
	if pool.is_empty():
		return {}
	return pool[randi() % pool.size()]

func _pick_reward(chosen: Dictionary, pick_count: int) -> void:
	for i in maxi(0, pick_count):
		if not _is_at_max_copies(chosen):
			_add_card_to_run(chosen)
		else:
			_log("%s 已达拥有上限，无法加入本局牌组" % str(chosen.get("name_cn", "")))
			break
	_log("已将 %s 加入本局牌组" % str(chosen.get("name_cn", "")))
	_clear_result_choices()
	_complete_after_reward()
	_update_ui()

func _skip_reward() -> void:
	_log("跳过卡牌奖励")
	_clear_result_choices()
	_complete_after_reward()

func _complete_after_reward() -> void:
	if not _pending_node_advance:
		return
	_pending_node_advance = false
	complete_current_node()

func _clear_result_choices() -> void:
	for child in reward_choices.get_children():
		reward_choices.remove_child(child)
		child.queue_free()
	reward_skip_button.visible = false

func _return_to_menu() -> void:
	result_panel.visible = false
	_clear_result_choices()
	if _in_run:
		start_run()
	else:
		start_battle()

func _state_text() -> String:
	match state:
		TurnState.PLAYER_TURN:
			return "PLAYER_TURN（玩家回合）"
		TurnState.ENEMY_TURN:
			return "ENEMY_TURN（敌人回合）"
		TurnState.WIN:
			return "WIN（胜利）"
		TurnState.LOSE:
			return "LOSE（失败）"
	return "--"

func _intent_text(intent: Dictionary) -> String:
	var kind := str(intent.get("type", ""))
	var value := int(intent.get("value", 0))
	match kind:
		"attack":
			return "攻击 %d" % value
		"ward":
			return "护盾 %d" % value
		"channeling":
			return "蓄力 %d" % value
		"control":
			return "控制 %d（占位）" % value
		"summon":
			return "召唤 %d（占位）" % value
		_:
			return "%s %d（占位）" % [kind, value]

func _log(line: String) -> void:
	log_lines.append(line)
	if log_lines.size() > 9:
		log_lines = log_lines.slice(log_lines.size() - 9)
	var text := "战斗日志："
	for item in log_lines:
		text += "\n" + item
	log_label.text = text

func _update_ui() -> void:
	_refresh_enemy_art()
	_refresh_visual_bindings()
	state_label.text = "状态：%s｜回合 %d" % [_state_text(), turn_index]
	end_turn_button.disabled = state != TurnState.PLAYER_TURN
	player_label.text = "%s｜HP %d/%d\n魔力 %d/%d　护盾 %d\n魔力层数 %d　坚韧 %d\n易伤 %d　虚弱 %d　灼烧 %d　蚀值 %d/%d%s" % [
		str(player.get("name_cn", "")),
		int(player["hp"]), int(player["max_hp"]),
		int(player["mana"]), int(player["max_mana"]), int(player["ward"]),
		int(player["mana_power"]), int(player["fortitude"]),
		int(player["vulnerable"]), int(player["attack_down"]), int(player["burn"]),
		int(player["corruption"]), _cfg_int("corruption_max"),
		"\n【禁咒反噬占位提示】" if bool(player["corruption_triggered"]) else ""
	]
	var enemy_text := ""
	var intent_text := "--"
	for e in enemies:
		enemy_text += "%s｜HP %d/%d　护盾 %d　眩晕 %d　蓄力 %d\n易伤 %d　虚弱 %d　灼烧 %d　缴械 %d　打断增伤 %.0f%%\n" % [
			str(e["name_cn"]), int(e["hp"]), int(e["max_hp"]), int(e["ward"]),
			int(e["stun_left"]), int(e["channel_power"]),
			int(e["vulnerable"]), int(e["attack_down"]), int(e["burn"]), int(e["disarm"]),
			float(e["damage_bonus"]) * 100.0
		]
		if e == active_enemy:
			intent_text = "下回合意图：" + _intent_text(_current_intent(e))
			if bool(e["channeling"]):
				intent_text += "\n蓄力中 %d（可用缴械/眩晕打断）" % int(e["channel_power"])
	enemy_label.text = enemy_text
	enemy_intent_label.text = intent_text
	var summon_text := "召唤物：无"
	if not summons.is_empty():
		var parts: Array[String] = []
		for s in summons:
			parts.append("%s HP %d/%d 攻 %d" % [str(s["name_cn"]), int(s["hp"]), int(s["max_hp"]), int(s["attack"])])
		summon_text = "召唤物：" + "；".join(parts)
	summon_label.text = summon_text
	pile_label.text = "牌堆：spell_deck %d｜hand_cards %d｜discard_pile %d｜sealed_pile %d" % [
		spell_deck.size(), hand_cards.size(), discard_pile.size(), sealed_pile.size()
	]
	_update_run_label()
	if deck_panel.visible:
		_render_deck_overview()

func _update_run_label() -> void:
	var cur := "--"
	if run_node_index >= 0 and run_node_index < map_nodes.size():
		cur = str(map_nodes[run_node_index]["type"])
	run_label.text = "%s｜节点 %d/%d：%s｜金币 %d｜牌组 %d｜快捷键 %s 地图" % [
		str(player.get("name_cn", "")), run_node_index + 1, map_nodes.size(), cur,
		int(player.get("gold", 0)), run_deck.size(), _cfg_str("map_shortcut_key", "M")
	]
	if map_panel.visible:
		_render_map_overview()
