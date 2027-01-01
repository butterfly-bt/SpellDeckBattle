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
## 地图与特效外置图目录（均走四级优先链）。
const MAP_DIR := "art/map/"
const FX_DIR := "art/fx/"
## 地图节点图标语义 key → 文件名（art/map/ 下）。
const MAP_NODE_FILES := {
	"normal": "node_normal.png",
	"elite": "node_elite.png",
	"shop": "node_shop.png",
	"rest": "node_rest.png",
	"event": "node_event.png",
	"boss": "node_boss.png",
	"current": "node_current.png"
}
## 敌怪行为与受击特效槽位（art/fx/ 下），缺图/坏图自动隐藏特效层。
const FX_FILES := {
	"attack": "fx_attack.png",
	"ward": "fx_ward.png",
	"channeling": "fx_channeling.png",
	"control": "fx_control.png",
	"summon": "fx_summon.png",
	"interrupt": "fx_interrupt.png",
	"hit_player": "fx_hit_player.png",
	"hit_enemy": "fx_hit_enemy.png"
}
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
	"gold": "icon_gold.png",
	"draw_pile": "icon_draw_pile.png",
	"discard_pile": "icon_discard_pile.png",
	"deck": "icon_deck.png",
	"sealed_pile": "icon_sealed_pile.png"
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
const ANIM_FLOAT := 0.6
const ANIM_FLASH := 0.1
const ANIM_SHAKE := 0.1
const ANIM_SHAKE_AMPLITUDE := 5.0
const ANIM_PLAYER_FLASH := 0.18
const ANIM_FX := 0.25
const FLOAT_FONT_SIZE := 30
## 敌怪打出的伤害：屏幕中间偏下方靠近手牌区的加大数字。
const ENEMY_DAMAGE_BANNER_FONT_SIZE := 48
## 击杀最后一名敌人后等待约 1 秒再弹出地图/结算，保证最后一段伤害飘字完整显示。
const WIN_DELAY_SECONDS := 1.0

@onready var title_label: Label = $TitleLabel
@onready var state_label: Label = $StateLabel
@onready var type_bar: HBoxContainer = $TypeBar
@onready var enemy_panel: Panel = $EnemyPanel
@onready var enemy_intent_label: Label = $EnemyPanel/EnemyIntentLabel
@onready var enemy_label: Label = $EnemyLabel
@onready var enemy_vital_bar: Control = $EnemyVitalBar
@onready var drop_zone: Panel = $DropZone
@onready var drop_zone_highlight: ColorRect = $DropZone/DropZoneHighlight
@onready var drop_zone_label: Label = $DropZone/DropZoneLabel
@onready var summon_label: Label = $SummonLabel
@onready var pile_label: Label = $PileLabel
@onready var draw_pile_button: Button = $DrawPileButton
@onready var discard_pile_button: Button = $DiscardPileButton
@onready var sealed_pile_button: Button = $SealedPileButton
@onready var pile_grid_panel: Panel = $PileGridPanel
@onready var pile_grid_title: Label = $PileGridPanel/PileGridTitle
@onready var pile_grid: GridContainer = $PileGridPanel/PileGridScroll/PileGrid
@onready var pile_grid_close_button: Button = $PileGridPanel/PileGridCloseButton
@onready var player_panel: Panel = $PlayerPanel
@onready var player_label: Label = $PlayerLabel
@onready var player_vital_bar: Control = $PlayerVitalBar
@onready var hand_container: Control = $HandContainer
@onready var end_turn_button: Button = $EndTurnButton
@onready var log_label: Label = $LogLabel
@onready var log_overlay: Panel = $LogOverlay
@onready var log_scroll: ScrollContainer = $LogOverlay/LogScroll
@onready var log_text: Label = $LogOverlay/LogScroll/LogText
@onready var result_panel: Panel = $ResultPanel
@onready var result_label: Label = $ResultPanel/ResultLabel
@onready var reward_choices: HBoxContainer = $ResultPanel/RewardChoices
@onready var reward_skip_button: Button = $ResultPanel/RewardSkipButton
@onready var result_button: Button = $ResultPanel/ResultButton
@onready var drag_layer: Control = $DragLayer
@onready var run_label: Label = $NodeInfoOverlay/RunLabel
@onready var node_info_overlay: Panel = $NodeInfoOverlay
@onready var node_info_close_button: Button = $NodeInfoOverlay/NodeInfoCloseButton
@onready var dev_mode_button: Button = $DevModeButton
@onready var dev_battle_panel: Panel = $DevBattlePanel
@onready var map_panel: Panel = $MapPanel
@onready var map_label: Label = $MapPanel/MapLabel
@onready var map_node_list: Control = $MapPanel/MapNodeList
@onready var map_bg_layer: Control = $MapPanel/MapBgLayer
@onready var map_path_layer: Control = $MapPanel/MapPathLayer
@onready var map_title_label: Label = $MapPanel/MapTitleLabel
@onready var map_close_button: Button = $MapPanel/MapCloseButton
@onready var shop_panel: Panel = $ShopPanel
@onready var shop_title_label: Label = $ShopPanel/ShopTitleLabel
@onready var shop_gold_badge: ColorRect = $ShopPanel/ShopGoldBadge
@onready var shop_gold_icon: TextureRect = $ShopPanel/ShopGoldIcon
@onready var shop_gold_label: Label = $ShopPanel/ShopGoldLabel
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
@onready var event_title_label: Label = $EventPanel/EventTitleLabel
@onready var event_label: Label = $EventPanel/EventLabel
@onready var event_options: VBoxContainer = $EventPanel/EventOptions
@onready var event_close_button: Button = $EventPanel/EventCloseButton
@onready var character_bar: HBoxContainer = $CharacterBar
@onready var deck_button: Button = $DeckButton
@onready var deck_panel: Panel = $DeckPanel
@onready var deck_label: Label = $DeckPanel/DeckLabel
@onready var deck_close_button: Button = $DeckPanel/DeckCloseButton
@onready var menu_return_button: Button = $MenuReturnButton
@onready var feedback_layer: Control = $FeedbackLayer
@onready var mana_badge: Panel = $ManaBadge
@onready var mana_label: Label = $ManaBadge/ManaLabel
@onready var pause_overlay: Control = $PauseOverlay
@onready var pause_continue_button: Button = $PauseOverlay/PausePanel/PauseContinueButton
@onready var pause_map_button: Button = $PauseOverlay/PausePanel/PauseMapButton
@onready var pause_menu_button: Button = $PauseOverlay/PausePanel/PauseMenuButton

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
var _map_textures: Dictionary = {}
var _fx_textures: Dictionary = {}
var _fx_nodes: Array[TextureRect] = []
var _player_flash_tween: Tween = null
var _pile_view_kind: String = ""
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

var _battle_ui_hidden: bool = false
var _battle_ui_visibility: Dictionary = {}
var dev_mode: bool = false
var _pause_open: bool = false
var _enemy_vital_view = null
var _player_vital_view = null
var _in_run: bool = false
var _pending_node_advance: bool = false
var _victory_pending: bool = false
var _victory_timer: Timer = null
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

## 地图背景层：绘制 art/map/map_bg_chN.png 或 map_bg.png，缺失时程序化渐变占位。
class MapBackground extends Control:
	var texture: Texture2D = null

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		if texture != null:
			var ts := texture.get_size()
			if ts.x > 0.0 and ts.y > 0.0:
				var scale := maxf(size.x / ts.x, size.y / ts.y)
				var draw_size := ts * scale
				var draw_pos := (size - draw_size) * 0.5
				draw_texture_rect(texture, Rect2(draw_pos, draw_size), false)
				return
		# 程序化垂直渐变占位：上深蓝、下暗紫，附细横线网格。
		var steps := 24
		for i in steps:
			var t := float(i) / float(steps)
			var col := Color(0.05 + 0.08 * t, 0.08 + 0.05 * t, 0.16 + 0.10 * t, 1.0)
			draw_rect(Rect2(0, size.y * t, size.x, size.y / float(steps) + 1.0), col, true)
		for i in range(1, 8):
			var y := size.y * float(i) / 8.0
			draw_line(Vector2(40, y), Vector2(size.x - 40, y), Color(0.35, 0.45, 0.65, 0.12), 1.0)

## 地图路径层：代码绘制自底向上的垂直连线与当前节点发光圈。
class MapPathView extends Control:
	var node_centers: Array[Vector2] = []
	var current_index: int = -1
	var completed_flags: Array[bool] = []

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if node_centers.size() < 2:
			return
		for i in range(node_centers.size() - 1):
			var bottom := node_centers[i]
			var top := node_centers[i + 1]
			var done := i < completed_flags.size() and bool(completed_flags[i])
			var active := i == current_index - 1
			var line_col := Color(0.30, 0.38, 0.54, 0.75)
			var line_w := 3.0
			if done:
				line_col = Color(0.45, 0.85, 0.60, 0.95)
				line_w = 4.0
			elif active:
				line_col = Color(0.95, 0.78, 0.32, 0.95)
				line_w = 4.0
			draw_line(bottom, top, line_col, line_w, true)
			var mid := (bottom + top) * 0.5
			draw_circle(mid, 3.0, line_col)
		if current_index >= 0 and current_index < node_centers.size():
			var c := node_centers[current_index]
			var glow := Color(0.98, 0.82, 0.36, 0.9)
			for r in [34.0, 39.0, 44.0]:
				draw_arc(c, r, 0.0, TAU, 32, Color(glow.r, glow.g, glow.b, 0.35 if r > 39.0 else 0.6), 2.0)
			draw_arc(c, 30.0, 0.0, TAU, 32, glow, 2.5)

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

## 牌堆/弃牌堆/封印堆卡面视图：卡框+插画+名称/费用/稀有度/效果摘要+数量角标。
## 卡框走 art/frames/frame_{rarity}.png，插画走 art/cards/{id}.png，缺图回退占位绘制。
class PileCardView extends Control:
	const CARD_W := 170.0
	const CARD_H := 238.0
	const ART_H := 134.0
	var card_data: Dictionary = {}
	var art_texture: Texture2D = null
	var frame_texture: Texture2D = null
	var count: int = 1
	var effect_text: String = ""
	var art_slot: CardArtSlot = null
	var frame_overlay: CardFrameOverlay = null
	var cost_circle: CardCostCircle = null
	var count_label: Label = null
	var name_label: Label = null
	var rarity_label: Label = null
	var effect_label: Label = null

	func _init() -> void:
		custom_minimum_size = Vector2(CARD_W, CARD_H)
		size = Vector2(CARD_W, CARD_H)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		art_slot = CardArtSlot.new()
		add_child(art_slot)
		frame_overlay = CardFrameOverlay.new()
		add_child(frame_overlay)
		cost_circle = CardCostCircle.new()
		add_child(cost_circle)
		count_label = Label.new()
		count_label.name = "PileCardCount"
		count_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		count_label.add_theme_font_size_override("font_size", 16)
		count_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.55, 1.0))
		count_label.add_theme_color_override("font_outline_color", Color(0.06, 0.06, 0.09, 0.98))
		count_label.add_theme_constant_override("outline_size", 4)
		count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		add_child(count_label)
		name_label = Label.new()
		name_label.name = "PileCardName"
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_label.add_theme_font_size_override("font_size", 12)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.clip_text = true
		add_child(name_label)
		rarity_label = Label.new()
		rarity_label.name = "PileCardRarity"
		rarity_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rarity_label.add_theme_font_size_override("font_size", 10)
		rarity_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rarity_label.clip_text = true
		add_child(rarity_label)
		effect_label = Label.new()
		effect_label.name = "PileCardEffect"
		effect_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		effect_label.add_theme_font_size_override("font_size", 10)
		effect_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		effect_label.clip_text = true
		add_child(effect_label)
		_layout()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			_layout()

	func setup(data: Dictionary, art_tex: Texture2D, frame_tex: Texture2D, cnt: int, eff_text: String) -> void:
		card_data = data
		art_texture = art_tex
		frame_texture = frame_tex
		count = maxi(1, cnt)
		effect_text = eff_text
		var rarity := str(card_data.get("rarity", "common"))
		if art_slot != null:
			art_slot.rarity = rarity
			art_slot.texture = art_texture
			art_slot.queue_redraw()
		if frame_overlay != null:
			frame_overlay.texture = frame_texture
			frame_overlay.queue_redraw()
		if cost_circle != null:
			cost_circle.cost_text = str(card_data.get("cost", "0"))
			cost_circle.queue_redraw()
		if count_label != null:
			count_label.text = "×%d" % count
		if name_label != null:
			name_label.text = str(card_data.get("name_cn", ""))
		if rarity_label != null:
			rarity_label.text = "%s｜%s" % [rarity, str(card_data.get("type", ""))]
			if rarity == "rare":
				rarity_label.add_theme_color_override("font_color", Color(0.72, 0.82, 1.0, 1.0))
			elif rarity == "legend":
				rarity_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.42, 1.0))
			else:
				rarity_label.add_theme_color_override("font_color", Color(0.80, 0.84, 0.92, 1.0))
		if effect_label != null:
			effect_label.text = effect_text
		tooltip_text = "%s｜%s｜费用 %s｜%s\n%s" % [
			str(card_data.get("name_cn", "")), rarity,
			str(card_data.get("cost", "0")), str(card_data.get("type", "")), effect_text
		]
		_layout()
		queue_redraw()

	func _layout() -> void:
		art_slot.position = Vector2.ZERO
		art_slot.size = Vector2(CARD_W, ART_H)
		frame_overlay.position = Vector2.ZERO
		frame_overlay.size = Vector2(CARD_W, CARD_H)
		cost_circle.position = Vector2(5, 5)
		cost_circle.size = Vector2(26, 26)
		count_label.position = Vector2(96, 5)
		count_label.size = Vector2(68, 24)
		name_label.position = Vector2(4, ART_H + 2.0)
		name_label.size = Vector2(CARD_W - 8.0, 20)
		rarity_label.position = Vector2(4, ART_H + 22.0)
		rarity_label.size = Vector2(CARD_W - 8.0, 16)
		effect_label.position = Vector2(6, ART_H + 39.0)
		effect_label.size = Vector2(CARD_W - 12.0, CARD_H - ART_H - 43.0)

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, Vector2(CARD_W, CARD_H))
		draw_rect(rect, Color(0.12, 0.14, 0.20, 1.0), true)
		var rarity := str(card_data.get("rarity", "common"))
		var border := Color(0.55, 0.58, 0.66, 1.0)
		if rarity == "rare":
			border = Color(0.55, 0.72, 1.0, 1.0)
		elif rarity == "legend":
			border = Color(0.98, 0.78, 0.32, 1.0)
		# 底栏底色保证名称/效果文字在缺卡框时仍清晰可读。
		draw_rect(Rect2(0, ART_H, CARD_W, CARD_H - ART_H), Color(0.08, 0.10, 0.15, 0.96), true)
		if frame_texture == null:
			draw_rect(rect, border, false, 2.0)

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

## 商店卡牌按钮：卡图在上，名称/费用/价格在下；卡图走 art/cards 四级回退。
class ShopCardView extends Button:
	var art_slot: CardArtSlot = null
	var name_label: Label = null
	var cost_price_label: Label = null

	func _ready() -> void:
		custom_minimum_size = Vector2(180, 222)
		size = Vector2(180, 222)
		text = ""
		clip_text = true
		art_slot = CardArtSlot.new()
		art_slot.name = "ShopCardArt"
		add_child(art_slot)
		name_label = Label.new()
		name_label.name = "ShopCardName"
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_label.add_theme_font_size_override("font_size", 13)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.clip_text = true
		add_child(name_label)
		cost_price_label = Label.new()
		cost_price_label.name = "ShopCardCostPrice"
		cost_price_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cost_price_label.add_theme_font_size_override("font_size", 13)
		cost_price_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cost_price_label.clip_text = true
		add_child(cost_price_label)
		_layout()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			_layout()

	func _layout() -> void:
		var w := maxf(180.0, size.x)
		var h := maxf(222.0, size.y)
		var art_h := 132.0
		if art_slot != null:
			art_slot.position = Vector2(8, 8)
			art_slot.size = Vector2(w - 16, art_h)
			art_slot.queue_redraw()
		if name_label != null:
			name_label.position = Vector2(8, 8 + art_h + 4)
			name_label.size = Vector2(w - 16, 34)
		if cost_price_label != null:
			cost_price_label.position = Vector2(8, 8 + art_h + 40)
			cost_price_label.size = Vector2(w - 16, 30)

	func refresh(data: Dictionary, art_texture: Texture2D, price: int, at_cap: bool, bought: bool, affordable: bool) -> void:
		_layout()
		if art_slot != null:
			art_slot.rarity = str(data.get("rarity", "common"))
			art_slot.texture = art_texture
			art_slot.queue_redraw()
		if name_label != null:
			name_label.text = "%s｜%s%s" % [
				str(data.get("name_cn", "")), str(data.get("rarity", "")),
				"\n已达拥有上限" if at_cap else ("\n已购买" if bought else "")
			]
		if cost_price_label != null:
			cost_price_label.text = "费用 %s｜价格 %d 金币" % [str(data.get("cost", "0")), price]
		disabled = bought or at_cap or not affordable
		modulate = Color(0.55, 0.55, 0.58, 1.0) if bought or at_cap else Color.WHITE

## 布局 v2：固定长度血条（条内中间黑色显示 当前HP/最大HP）+ 按 max_hp 比例的护盾条（上方蓝色数字）。
class VitalBarView extends Control:
	const HP_BAR_Y := 2.0
	const HP_BAR_H := 24.0
	const WARD_TEXT_Y := 28.0
	const WARD_BAR_Y := 48.0
	const WARD_BAR_H := 10.0
	var unit_name: String = ""
	var hp_now: int = 0
	var hp_max: int = 1
	var ward_value: int = 0

	func _init(unit: String = "") -> void:
		unit_name = unit
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(280, 64)

	func set_values(cur_hp: int, max_hp: int, ward: int) -> void:
		hp_now = maxi(0, cur_hp)
		hp_max = maxi(1, max_hp)
		ward_value = maxi(0, ward)
		queue_redraw()

	func hp_text_value() -> String:
		return "%d/%d" % [hp_now, hp_max]

	func ward_bar_width(bar_width: float = -1.0) -> float:
		var w := size.x if bar_width < 0.0 else bar_width
		return w * clampf(float(ward_value) / float(maxi(1, hp_max)), 0.0, 1.0)

	func _draw() -> void:
		var w := maxf(80.0, size.x)
		var font := ThemeDB.fallback_font
		var hp_rect := Rect2(0, HP_BAR_Y, w, HP_BAR_H)
		draw_rect(hp_rect, Color(0.12, 0.13, 0.18, 1.0), true)
		var hp_ratio := clampf(float(hp_now) / float(hp_max), 0.0, 1.0)
		if hp_ratio > 0.0:
			draw_rect(Rect2(0, HP_BAR_Y, w * hp_ratio, HP_BAR_H), Color(0.86, 0.32, 0.30, 1.0), true)
		draw_rect(hp_rect, Color(0.72, 0.78, 0.88, 1.0), false, 1.0)
		var hp_text := "%d/%d" % [hp_now, hp_max]
		var font_h := 14
		var text_w := font.get_string_size(hp_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_h).x
		draw_string(font, Vector2((w - text_w) * 0.5, HP_BAR_Y + (HP_BAR_H + font_h) * 0.5 - 3.0),
			hp_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_h, Color(0.0, 0.0, 0.0, 1.0))
		var ward_text := "护盾 %d" % ward_value
		draw_string(font, Vector2(2.0, WARD_TEXT_Y + 13.0), ward_text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.42, 0.78, 1.0, 1.0))
		draw_rect(Rect2(0, WARD_BAR_Y, w, WARD_BAR_H), Color(0.10, 0.14, 0.22, 1.0), true)
		var ward_w := ward_bar_width(w)
		if ward_w > 0.0:
			draw_rect(Rect2(0, WARD_BAR_Y, ward_w, WARD_BAR_H), Color(0.30, 0.68, 1.0, 1.0), true)
		draw_rect(Rect2(0, WARD_BAR_Y, w, WARD_BAR_H), Color(0.36, 0.52, 0.72, 1.0), false, 1.0)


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
	event_close_button.pressed.connect(_close_event_panel)
	node_info_close_button.pressed.connect(func(): node_info_overlay.visible = false)
	dev_mode_button.pressed.connect(func(): dev_battle_panel.visible = not dev_battle_panel.visible)
	$DevBattlePanel/DevNormalButton.pressed.connect(func(): _dev_start_battle("normal"))
	$DevBattlePanel/DevEliteButton.pressed.connect(func(): _dev_start_battle("elite"))
	$DevBattlePanel/DevBossButton.pressed.connect(func(): _dev_start_battle("boss"))
	$DevBattlePanel/DevCloseButton.pressed.connect(func(): dev_battle_panel.visible = false)
	sealed_pile_button.pressed.connect(func(): _open_pile_grid("sealed"))
	deck_button.pressed.connect(_toggle_deck_panel)
	deck_close_button.pressed.connect(func(): deck_panel.visible = false)
	draw_pile_button.pressed.connect(func(): _open_pile_grid("draw"))
	discard_pile_button.pressed.connect(func(): _open_pile_grid("discard"))
	pile_grid_close_button.pressed.connect(func(): pile_grid_panel.visible = false)
	map_close_button.pressed.connect(func(): _toggle_map_overview())
	menu_return_button.visible = embedded_in_menu
	menu_return_button.pressed.connect(func(): exit_to_menu.emit())
	pause_continue_button.pressed.connect(_close_pause_menu)
	pause_map_button.pressed.connect(_pause_return_to_map)
	pause_menu_button.pressed.connect(_pause_return_to_menu)
	pause_overlay.visible = false
	_build_mana_badge_style()
	_apply_safe_area_margins()
	log_label.visible = false
	log_overlay.visible = false
	pile_grid_panel.visible = false
	_build_background_layer()
	_build_enemy_art_view()
	_build_extra_art_and_icons()
	_build_vital_bars()
	_build_map_layers()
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
	_enemy_art_view.position = Vector2(100, 40)
	_enemy_art_view.size = Vector2(140, 132)
	enemy_panel.move_child(_enemy_art_view, 0)
	_enemy_art_view.queue_redraw()

## 创建玩家角色立绘、意图图标、召唤物立绘与状态数值图标槽（均在弹层面板之下，不遮挡地图/商店）。
func _build_extra_art_and_icons() -> void:
	_player_art_view = EnemyArtView.new()
	_player_art_view.name = "PlayerArt"
	player_panel.add_child(_player_art_view)
	_player_art_view.position = Vector2(110, 8)
	_player_art_view.size = Vector2(120, 140)
	player_panel.move_child(_player_art_view, 0)

	_intent_icon_rect = TextureRect.new()
	_intent_icon_rect.name = "IntentIcon"
	_intent_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_intent_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_intent_icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intent_icon_rect.visible = false
	enemy_panel.add_child(_intent_icon_rect)
	_intent_icon_rect.position = Vector2(276, 6)
	_intent_icon_rect.size = Vector2(28, 28)

	_summon_art_rect = TextureRect.new()
	_summon_art_rect.name = "SummonArt"
	_summon_art_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_summon_art_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_summon_art_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_summon_art_rect.visible = false
	add_child(_summon_art_rect)
	_summon_art_rect.position = Vector2(1000, 260)
	_summon_art_rect.size = Vector2(44, 40)
	_place_below_popups(_summon_art_rect)

	# 状态数值图标槽：key -> (图标文件名, 相对路径)。缺图时隐藏图标、保留数值文本与原面板文字。
	var status_keys := ["mana", "ward_stat", "gold", "vulnerable", "attack_down", "burn", "corruption"]
	for i in status_keys.size():
		var key: String = status_keys[i]
		var col := i % 2
		var row := i / 2
		var pos := Vector2(990 + col * 135, 420 + row * 26)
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
		lab.size = Vector2(90, 24)
		_place_below_popups(lab)
		var rel := UI_ICON_DIR + str(UI_ICON_FILES.get(key, ""))
		rect.set_meta("icon_key", key)
		rect.set_meta("icon_path", rel)
		_ui_icon_slots[key] = {"rect": rect, "label": lab, "path": rel}

## 布局 v2：用代码绘制的血条/护盾条替换占位 Control，放在左侧详细数据区。
func _build_vital_bars() -> void:
	_enemy_vital_view = VitalBarView.new("enemy")
	_enemy_vital_view.name = "EnemyVitalBar"
	var e_idx := enemy_vital_bar.get_index()
	remove_child(enemy_vital_bar)
	enemy_vital_bar.queue_free()
	add_child(_enemy_vital_view)
	move_child(_enemy_vital_view, e_idx)
	enemy_vital_bar = _enemy_vital_view
	_enemy_vital_view.position = Vector2(16, 228)
	_enemy_vital_view.size = Vector2(304, 64)
	_place_below_popups(_enemy_vital_view)

	_player_vital_view = VitalBarView.new("player")
	_player_vital_view.name = "PlayerVitalBar"
	var p_idx := player_vital_bar.get_index()
	remove_child(player_vital_bar)
	player_vital_bar.queue_free()
	add_child(_player_vital_view)
	move_child(_player_vital_view, p_idx)
	player_vital_bar = _player_vital_view
	_player_vital_view.position = Vector2(16, 410)
	_player_vital_view.size = Vector2(304, 64)
	_place_below_popups(_player_vital_view)

func _update_vital_bars() -> void:
	if _enemy_vital_view != null:
		var cur := 0
		var mx := 1
		var wd := 0
		for e in enemies:
			if int(e["hp"]) > cur or enemies.size() == 1:
				cur = int(e["hp"])
				mx = maxi(1, int(e["max_hp"]))
				wd = int(e["ward"])
		_enemy_vital_view.set_values(cur, mx, wd)
	if _player_vital_view != null:
		_player_vital_view.set_values(int(player.get("hp", 0)), int(player.get("max_hp", 1)), int(player.get("ward", 0)))

## 抽/弃/封印/牌组入口：有图标时 Button.icon 显示图片并保留数量文本；缺图回退文字/色块。
func _update_pile_icons() -> void:
	var entries := [
		[draw_pile_button, "draw_pile", "抽牌堆 %d" % spell_deck.size(), UI_ICON_DIR + "icon_draw_pile.png"],
		[discard_pile_button, "discard_pile", "弃牌堆 %d" % discard_pile.size(), UI_ICON_DIR + "icon_discard_pile.png"],
		[deck_button, "deck", "牌组 %d" % run_deck.size(), UI_ICON_DIR + "icon_deck.png"],
		[sealed_pile_button, "sealed_pile", "封印 %d" % sealed_pile.size(), UI_ICON_DIR + "icon_sealed_pile.png"]
	]
	for entry in entries:
		var btn := entry[0] as Button
		var key := str(entry[1])
		var fallback := str(entry[2])
		var rel := str(entry[3])
		if btn == null:
			continue
		var tex := _ui_icon_texture_for(key)
		btn.icon = tex
		btn.expand_icon = tex != null
		btn.add_theme_constant_override("icon_max_width", 24 if tex != null else 0)
		btn.text = (" %d" % int(fallback.split(" ")[-1])) if tex != null else fallback
		btn.tooltip_text = fallback
		btn.set_meta("icon_key", key)
		btn.set_meta("icon_path", rel)

func _update_dev_visibility() -> void:
	dev_mode_button.visible = dev_mode and not _battle_ui_hidden
	# 旧版顶部“开战：普通/精英/Boss”快捷按钮同属开发者入口，关闭时一并完全隐藏。
	if type_bar != null:
		type_bar.visible = dev_mode and not _battle_ui_hidden
	if not dev_mode and dev_battle_panel.visible:
		dev_battle_panel.visible = false

func _dev_start_battle(kind: String) -> void:
	if not dev_mode:
		return
	dev_battle_panel.visible = false
	if node_info_overlay.visible:
		node_info_overlay.visible = false
	start_battle(kind, false)

## 将地图背景层与路径层替换为可绘制的内部类实例（位于地图标题与节点按钮之下）。
func _build_map_layers() -> void:
	var bg := MapBackground.new()
	bg.name = "MapBgLayer"
	var bg_idx := map_bg_layer.get_index()
	map_panel.remove_child(map_bg_layer)
	map_bg_layer.queue_free()
	map_panel.add_child(bg)
	map_panel.move_child(bg, bg_idx)
	map_bg_layer = bg
	bg.size = map_panel.size
	if bg.size.x <= 0.0 or bg.size.y <= 0.0:
		bg.size = Vector2(1280, 720)

	var path := MapPathView.new()
	path.name = "MapPathLayer"
	var path_idx := map_path_layer.get_index()
	map_panel.remove_child(map_path_layer)
	map_path_layer.queue_free()
	map_panel.add_child(path)
	map_panel.move_child(path, path_idx)
	map_path_layer = path
	path.size = map_panel.size
	if path.size.x <= 0.0 or path.size.y <= 0.0:
		path.size = Vector2(1280, 720)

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
	_update_mana_badge()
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
				_intent_icon_rect.visible = itex != null and not _battle_ui_hidden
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
		rect.visible = tex != null and not _battle_ui_hidden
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
		_summon_art_rect.visible = sum_tex != null and not summons.is_empty() and not _battle_ui_hidden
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

## 平台判断：Android 跳过 exe 同级 art/。
func _is_android() -> bool:
	return OS.has_feature("android") or OS.get_name() == "Android"

## 纹理候选路径：桌面 exe 同级 → user:// → res://；Android user:// → res://（已导入/打包）。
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

func _texture_candidates(rel_path: String) -> Array[String]:
	return texture_candidates_for_platform(rel_path, _is_android())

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
			# 优先使用已导入资源；若为随包原始 PNG 则按字节解码。
			if ResourceLoader.exists(path):
				tex = load(path) as Texture2D
			elif FileAccess.file_exists(path):
				tex = _load_external_png(path)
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

## 地图背景：art/map/map_bg_ch{章}.png → art/map/map_bg.png → 程序化渐变（返回 null）。
func _map_bg_texture_for(chapter: int) -> Texture2D:
	var specific := _optional_texture(MAP_DIR + "map_bg_ch%d.png" % clampi(chapter, 1, 7), _map_textures)
	if specific != null:
		return specific
	return _optional_texture(MAP_DIR + "map_bg.png", _map_textures)

## 地图节点图标：art/map/node_{type}.png / node_current.png，缺图返回 null。
func _map_node_texture_for(key: String) -> Texture2D:
	if not MAP_NODE_FILES.has(key):
		return null
	return _optional_texture(MAP_DIR + str(MAP_NODE_FILES[key]), _map_textures)

## 敌怪行为/受击特效：art/fx/{key}.png，缺图/坏图返回 null（隐藏特效层）。
func _fx_texture_for(key: String) -> Texture2D:
	if not FX_FILES.has(key):
		return null
	return _optional_texture(FX_DIR + str(FX_FILES[key]), _fx_textures)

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
		"phase_count": maxi(1, int(tpl.get("phase_count", 1))),
		"last_intent_type": "",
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

## 打开抽牌堆/弃牌堆/封印堆卡面视图（按卡牌 id 聚合，不按抽牌顺序；只读，不改变牌堆）。
func _open_pile_grid(kind: String) -> void:
	_pile_view_kind = kind
	_render_pile_grid()
	pile_grid_panel.visible = true

func _render_pile_grid() -> void:
	if pile_grid == null:
		return
	var source: Array[Dictionary] = sealed_pile if _pile_view_kind == "sealed" else (spell_deck if _pile_view_kind == "draw" else discard_pile)
	var counts: Dictionary = {}
	var first_data: Dictionary = {}
	for inst in source:
		var data: Dictionary = inst.get("data", {})
		var cid := str(data.get("id", ""))
		if cid == "":
			continue
		counts[cid] = int(counts.get(cid, 0)) + 1
		if not first_data.has(cid):
			first_data[cid] = data
	var ids := counts.keys()
	ids.sort()
	var kind_name := "封印堆" if _pile_view_kind == "sealed" else ("抽牌堆" if _pile_view_kind == "draw" else "弃牌堆")
	pile_grid_title.text = "%s（共 %d 张，按卡牌汇总）" % [kind_name, source.size()]
	pile_grid.columns = 4
	_clear_container(pile_grid)
	if ids.is_empty():
		var empty := Label.new()
		empty.text = "（空）"
		pile_grid.add_child(empty)
		return
	for cid in ids:
		var data: Dictionary = first_data.get(cid, {})
		if data.is_empty():
			data = _find_card_data(str(cid))
		var rarity := str(data.get("rarity", "common"))
		var frame_tex := _frame_texture_for(rarity)
		var art_tex := _art_texture_for(str(cid))
		var eff_text := _effect_description(data)
		var cell := PileCardView.new()
		cell.name = "PileCardView"
		cell.setup(data, art_tex, frame_tex, int(counts[cid]), eff_text)
		cell.set_meta("card_id", str(cid))
		cell.set_meta("id", str(cid))
		cell.set_meta("card_count", int(counts[cid]))
		cell.set_meta("frame_loaded", frame_tex != null)
		cell.set_meta("art_loaded", art_tex != null)
		pile_grid.add_child(cell)


# ---------------- 战斗与状态机 ----------------

func start_battle(enemy_type: String = "", in_run: bool = false) -> void:
	_cancel_pending_victory()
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
	# 玩家护盾在敌人回合中生效抵挡攻击，下个玩家回合开始才清零。
	player["ward"] = 0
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
	if state != TurnState.PLAYER_TURN or _is_pause_open():
		return
	_clear_drag()
	for inst in hand_cards:
		discard_pile.append(inst)
	hand_cards.clear()
	player["mana_power"] = 0
	player["fortitude"] = 0
	_tick_player_turn_end_status()
	_render_hand()
	state = TurnState.ENEMY_TURN
	state_changed.emit(state)
	_log("结束回合：弃掉手牌，魔力 / 坚韧清零，护盾保留用于抵挡敌方攻击；玩家虚弱与敌人易伤各减 1 层")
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
		# 敌人护盾不随回合开始/结束清零，保留直到被伤害打穿。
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
			e["last_intent_type"] = "channeling"
			_deal_damage_to_player(power, "蓄力释放", str(e["name_cn"]), e, true)
			if state != TurnState.ENEMY_TURN:
				break
		var intent := _current_intent(e)
		_execute_intent(e, intent)
		e["intent_index"] = int(e["intent_index"]) + 1
	if state == TurnState.ENEMY_TURN:
		_tick_enemy_turn_end_status()
		_start_player_turn()

## 阶段数：Boss 至少两阶段（可由 enemies.csv 的 phase_count 扩展更多阶段），其余读 CSV。
func _enemy_phase_count(e: Dictionary) -> int:
	var phases := maxi(1, int(e.get("phase_count", 1)))
	if str(e.get("type", "")) == "boss":
		phases = maxi(2, phases)
	return phases

func _enemy_phase(e: Dictionary) -> int:
	var phases := _enemy_phase_count(e)
	if phases <= 1:
		return 0
	var ratio := float(e.get("hp", 1)) / maxf(1.0, float(e.get("max_hp", 1)))
	return clampi(int((1.0 - ratio) * float(phases)), 0, phases - 1)

## 基于 enemies.csv 的 pattern/actions 做意图决策：低血量偏 ward/control，蓄力后接重击，
## 召唤后接配合，精英/Boss 交替意图，Boss 多阶段长循环；所有意图类型与数值均来自 CSV。
func _current_intent(e: Dictionary) -> Dictionary:
	var pattern: Array = e.get("pattern", [])
	if pattern.is_empty():
		return {"type": "none", "value": 0}
	if pattern.size() == 1:
		return pattern[0]
	var idx := int(e.get("intent_index", 0))
	var phase := _enemy_phase(e)
	var phases := _enemy_phase_count(e)
	var ratio := float(e.get("hp", 1)) / maxf(1.0, float(e.get("max_hp", 1)))
	var low_hp := ratio <= 1.0 / float(phases + 2)
	var last := str(e.get("last_intent_type", ""))
	var etype := str(e.get("type", ""))
	var max_attack := 0
	for p in pattern:
		if str(p.get("type", "")) == "attack":
			max_attack = maxi(max_attack, int(p.get("value", 0)))
	var rotate_start := (idx + phase) % pattern.size()
	var best_i := rotate_start
	var best_score := -1e9
	for i in pattern.size():
		var p: Dictionary = pattern[i]
		var kind := str(p.get("type", ""))
		var value := int(p.get("value", 0))
		var score := 0.0
		if low_hp:
			if kind == "ward" or kind == "control":
				score += 4.0
			elif kind == "attack":
				score -= 1.0
		if last == "channeling" and kind == "attack":
			score += 3.0
			if value == max_attack:
				score += 2.0
		if last == "summon" and (kind == "attack" or kind == "control"):
			score += 2.5
		if (etype == "elite" or etype == "boss") and last != "" and kind == last:
			score -= 3.5
		if etype == "boss" and phase > 0:
			if kind == "attack" and value >= max_attack:
				score += 1.0
			elif kind == "ward" or kind == "control":
				score += 0.5
		score -= 0.15 * float((i - rotate_start + pattern.size()) % pattern.size())
		if score > best_score:
			best_score = score
			best_i = i
	return pattern[best_i]

func _execute_intent(e: Dictionary, intent: Dictionary) -> void:
	var kind := str(intent.get("type", ""))
	var value := int(intent.get("value", 0))
	var name := str(e.get("name_cn", ""))
	e["last_intent_type"] = kind
	_play_fx(kind, enemy_panel)
	match kind:
		"attack":
			if int(e["disarm"]) > 0:
				e["disarm"] = int(e["disarm"]) - 1
				_log("%s 攻击被缴械失效" % name)
			else:
				_deal_damage_to_player(value, "攻击", name, e, true)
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

func _cancel_pending_victory() -> void:
	_victory_pending = false
	if _victory_timer != null and is_instance_valid(_victory_timer):
		_victory_timer.stop()
		_victory_timer.queue_free()
	_victory_timer = null

func _schedule_victory_delay() -> void:
	if _victory_timer != null and is_instance_valid(_victory_timer):
		_victory_timer.stop()
		_victory_timer.queue_free()
	var timer := Timer.new()
	timer.name = "VictoryDelayTimer"
	timer.one_shot = true
	timer.wait_time = WIN_DELAY_SECONDS
	add_child(timer)
	_victory_timer = timer
	timer.timeout.connect(_finish_victory_delay)
	timer.start()

func _finish_victory_delay() -> void:
	if not _victory_pending:
		return
	_victory_pending = false
	if _victory_timer != null and is_instance_valid(_victory_timer):
		_victory_timer.queue_free()
	_victory_timer = null
	_on_win()
	_update_ui()

func _check_battle_end() -> void:
	if _victory_pending:
		return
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
		# 先进入 WIN 阻止后续操作，但延迟约 1s 再清场/弹地图/结算，
		# 保证最后一段伤害飘字完整显示；延迟期间重复调用直接忽略。
		_victory_pending = true
		state = TurnState.WIN
		state_changed.emit(state)
		_clear_drag()
		_log("敌人已全部击败，约 %.1f 秒后弹出结算" % WIN_DELAY_SECONDS)
		_schedule_victory_delay()

func _on_win() -> void:
	if state != TurnState.WIN:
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
	var anchor := _panel_float_anchor(enemy_panel)
	if blocked > 0:
		_spawn_float_text("护盾 -%d" % blocked, anchor + Vector2(0, -26.0), Color(0.42, 0.80, 1.0, 1.0))
	if dmg > 0:
		_spawn_float_text("-%d" % dmg, anchor + Vector2(0, 12.0), Color(1.0, 0.42, 0.42, 1.0))
		_flash_panel(enemy_panel)
		_play_fx("hit_enemy", enemy_panel)
		if dmg >= _cfg_int("anim_heavy_damage_threshold", 12):
			_shake_screen()
	elif blocked > 0:
		_play_fx("hit_enemy", enemy_panel)
	_check_battle_end()

func _deal_damage_to_player(base: int, source: String, enemy_name: String, attacker: Dictionary = {}, _show_center_banner: bool = false) -> void:
	var dmg := _attack_damage_value(base, attacker, player, true)
	var blocked := mini(int(player["ward"]), dmg)
	player["ward"] = int(player["ward"]) - blocked
	dmg -= blocked
	player["hp"] = maxi(0, int(player["hp"]) - dmg)
	_log("%s %s：造成 %d 伤害（护盾抵挡 %d），玩家 HP %d" % [enemy_name, source, dmg, blocked, int(player["hp"])])
	var anchor := _panel_float_anchor(player_panel)
	if blocked > 0:
		# 玩家区仅保留蓝色护盾扣除；全额盾吸收时不显示红血扣血。
		_spawn_float_text("护盾 -%d" % blocked, anchor + Vector2(0, -26.0), Color(0.42, 0.80, 1.0, 1.0))
	if dmg > 0:
		# 玩家实际 HP 扣血只在屏幕中下部显示一份放大红字，删除玩家区/立绘旁小红字。
		_spawn_center_damage_banner(dmg)
		_flash_panel(player_panel)
		_play_fx("hit_player", player_panel)
		if dmg >= _cfg_int("anim_heavy_damage_threshold", 12):
			_shake_screen()
	elif blocked > 0:
		_play_fx("hit_player", player_panel)
	_check_battle_end()

func _apply_self_damage(value: int) -> void:
	var dmg := maxi(0, value)
	player["hp"] = maxi(0, int(player["hp"]) - dmg)
	_log("自损 %d，玩家 HP 变为 %d" % [dmg, int(player["hp"])])
	if dmg > 0:
		_spawn_center_damage_banner(dmg)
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
		if entity == player:
			# 玩家 HP 扣血统一只在屏幕中下部显示放大红字。
			_spawn_center_damage_banner(dmg)
		else:
			_spawn_float_text("-%d" % dmg, _panel_float_anchor(enemy_panel), Color(1.0, 0.55, 0.35, 1.0))
		_flash_panel(player_panel if entity == player else enemy_panel)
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
	_play_fx("interrupt", enemy_panel)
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
	# 悬停放大仅在桌面鼠标生效，触屏不依赖悬停。
	if _is_android():
		return
	if drag_card != null or view.dragging or view.returning or state != TurnState.PLAYER_TURN or _is_pause_open():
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
	_begin_drag_at(view, get_global_mouse_position())

## 统一起点拖拽逻辑：桌面鼠标使用全局鼠标坐标，触屏使用 ScreenTouch 坐标。
func _begin_drag_at(view: CardView, start_pos: Vector2) -> void:
	if _is_pause_open() or state != TurnState.PLAYER_TURN or drag_card != null:
		return
	if view == null or view.returning or view.dragging:
		return
	if view.get_parent() != hand_container:
		return
	drag_card = view
	drag_start_mouse = start_pos
	drag_offset = view.get_global_position() - start_pos
	view.dragging = true
	view.hovered = false
	view.reparent(drag_layer)
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.global_position = start_pos + drag_offset
	_update_drag_target_at(start_pos)

## 触屏命中：返回手牌区坐标下的卡牌视图。
func _card_view_at(pos: Vector2) -> CardView:
	for child in hand_container.get_children():
		var view := child as CardView
		if view == null or not view.visible or view.returning or view.dragging:
			continue
		if view.get_global_rect().has_point(pos):
			return view
	return null

## F11 在全屏与最大化窗口间切换。
func _toggle_fullscreen() -> void:
	var win := get_window()
	if win.mode == Window.MODE_FULLSCREEN or win.mode == Window.MODE_EXCLUSIVE_FULLSCREEN:
		win.mode = Window.MODE_MAXIMIZED
	else:
		win.mode = Window.MODE_FULLSCREEN

func _is_key_shortcut(k: InputEventKey, config_key: String, default_key: String) -> bool:
	var key_name := _cfg_str(config_key, default_key).strip_edges().to_upper()
	if key_name == "":
		return false
	var code := OS.find_keycode_from_string(key_name)
	if code == KEY_UNKNOWN:
		return false
	return k.keycode == code or k.physical_keycode == code

func _is_map_shortcut(k: InputEventKey) -> bool:
	return _is_key_shortcut(k, "map_shortcut_key", "M")

func _is_log_shortcut(k: InputEventKey) -> bool:
	return _is_key_shortcut(k, "log_shortcut_key", "L")

func _is_node_info_shortcut(k: InputEventKey) -> bool:
	return _is_key_shortcut(k, "node_info_shortcut_key", "N")

func _toggle_log_overlay() -> void:
	log_overlay.visible = not log_overlay.visible
	if log_overlay.visible and log_text != null:
		log_text.text = log_label.text

func _toggle_node_info_overlay() -> void:
	node_info_overlay.visible = not node_info_overlay.visible
	_update_run_label()

func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and k.keycode == KEY_F11:
			_toggle_fullscreen()
			get_viewport().set_input_as_handled()
			return
		if k.pressed and not k.echo and (k.keycode == KEY_ESCAPE or k.physical_keycode == KEY_ESCAPE):
			_handle_escape()
			get_viewport().set_input_as_handled()
			return
		if _is_pause_open():
			return
		var modal_node := shop_panel.visible or event_panel.visible or rest_panel.visible
		if k.pressed and not k.echo and _is_map_shortcut(k) and not modal_node:
			if deck_panel.visible:
				deck_panel.visible = false
			else:
				_toggle_map_overview()
			get_viewport().set_input_as_handled()
			return
		if k.pressed and not k.echo and _is_log_shortcut(k) and not modal_node:
			_toggle_log_overlay()
			get_viewport().set_input_as_handled()
			return
		if k.pressed and not k.echo and _is_node_info_shortcut(k) and not modal_node and not _is_map_shortcut(k) and not _is_log_shortcut(k):
			_toggle_node_info_overlay()
			get_viewport().set_input_as_handled()
			return
		return
	if _is_pause_open():
		# 暂停遮罩打开期间屏蔽拖拽/出牌输入；遮罩按钮由 GUI 正常接收鼠标与触摸。
		return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if _touch_input_blocked():
			return
		if st.pressed:
			if drag_card != null or st.index != 0:
				return
			var hit := _card_view_at(st.position)
			if hit != null:
				_begin_drag_at(hit, st.position)
				get_viewport().set_input_as_handled()
		else:
			if drag_card != null:
				_finish_drag(st.position)
				get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if drag_card == null or _touch_input_blocked():
			return
		drag_card.global_position = sd.position + drag_offset
		_update_drag_target_at(sd.position)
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

func _touch_input_blocked() -> bool:
	return _is_pause_open() or map_panel.visible or deck_panel.visible or shop_panel.visible or rest_panel.visible or event_panel.visible or pile_grid_panel.visible or result_panel.visible

## ESC / Android 返回键统一处理：优先关闭当前浮层，否则打开暂停菜单，暂停中则继续游戏。
func _handle_escape() -> void:
	if _is_pause_open():
		_close_pause_menu()
		return
	if pile_grid_panel != null and pile_grid_panel.visible:
		pile_grid_panel.visible = false
		return
	if deck_panel != null and deck_panel.visible:
		deck_panel.visible = false
		return
	if log_overlay != null and log_overlay.visible:
		log_overlay.visible = false
		return
	if node_info_overlay != null and node_info_overlay.visible:
		node_info_overlay.visible = false
		return
	if map_panel != null and map_panel.visible:
		map_panel.visible = false
		return
	if result_panel != null and result_panel.visible:
		return
	_open_pause_menu()

func _is_pause_open() -> bool:
	return _pause_open and pause_overlay != null and pause_overlay.visible

func _open_pause_menu() -> void:
	if _is_pause_open() or pause_overlay == null:
		return
	_clear_drag()
	_pause_open = true
	pause_overlay.visible = true
	if pause_map_button != null:
		pause_map_button.disabled = map_nodes.is_empty()
	_log("暂停菜单已打开")

func _close_pause_menu() -> void:
	_pause_open = false
	if pause_overlay != null:
		pause_overlay.visible = false

## 暂停菜单「返回地图」：保留 run_deck/金币/地图进度/血量，关闭商店/事件/休息并回到当前节点选择。
func _pause_return_to_map() -> void:
	_close_pause_menu()
	_clear_drag()
	if result_panel != null and result_panel.visible:
		result_panel.visible = false
		_clear_result_choices()
	_hide_node_panels()
	_awaiting_node_select = run_node_index >= 0 and run_node_index < map_nodes.size()
	if _awaiting_node_select:
		_show_node_select_map()
	elif map_panel != null:
		map_panel.visible = true
		_render_map_overview()
	_log("从暂停菜单返回地图（保留局内牌堆/金币/地图进度/血量）")
	_update_ui()

func _pause_return_to_menu() -> void:
	_close_pause_menu()
	_clear_drag()
	_set_battle_ui_hidden(false)
	if shop_panel != null:
		shop_panel.visible = false
	if rest_panel != null:
		rest_panel.visible = false
	if event_panel != null:
		event_panel.visible = false
	if embedded_in_menu:
		exit_to_menu.emit()
	elif get_tree() != null:
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if not is_node_ready():
			return
		_handle_escape()

## 高对比魔力徽章样式（程序绘制，不依赖任何图片）。
func _build_mana_badge_style() -> void:
	if mana_badge == null:
		return
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.10, 0.22, 0.96)
	sb.border_color = Color(1.0, 0.80, 0.30, 1.0)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(12)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	sb.shadow_size = 6
	mana_badge.add_theme_stylebox_override("panel", sb)
	if mana_label != null:
		mana_label.add_theme_font_size_override("font_size", 34)
		mana_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.62, 1.0))
		mana_label.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.06, 1.0))
		mana_label.add_theme_constant_override("outline_size", 6)

func _update_mana_badge() -> void:
	if mana_label == null or player.is_empty():
		return
	var cur := int(player.get("mana", 0))
	var mx := int(player.get("max_mana", 0))
	mana_label.text = "魔力 %d/%d" % [cur, mx]
	var col := Color(1.0, 0.94, 0.62, 1.0) if cur <= mx else Color(1.0, 0.62, 0.32, 1.0)
	mana_label.add_theme_color_override("font_color", col)
	if mana_badge != null:
		mana_badge.tooltip_text = "玩家当前魔力 %d / 最大 %d" % [cur, mx]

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

## 安全区边距回退应用：仅在存在刘海/圆角安全区时把边角控件向内收。
func _apply_safe_area_margins() -> void:
	var margins := _safe_area_margins()
	if margins == Vector4.ZERO:
		return
	var l := margins.x
	var t := margins.y
	var r := margins.z
	var b := margins.w
	if title_label != null:
		title_label.offset_left += l
		title_label.offset_top += t
	if dev_mode_button != null:
		dev_mode_button.offset_left += l
		dev_mode_button.offset_top += t
	if state_label != null:
		state_label.offset_right -= r
	if end_turn_button != null:
		end_turn_button.offset_right -= r
		end_turn_button.offset_bottom -= b
	if menu_return_button != null:
		menu_return_button.offset_right -= r
		menu_return_button.offset_bottom -= b
	if map_close_button != null:
		map_close_button.offset_right -= r
		map_close_button.offset_top += t
	if event_close_button != null:
		event_close_button.offset_right -= r
		event_close_button.offset_bottom -= b
	if shop_exit_button != null:
		shop_exit_button.offset_right -= r
		shop_exit_button.offset_bottom -= b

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
func _spawn_float_text(text: String, world_pos: Vector2, color: Color, font_size: int = FLOAT_FONT_SIZE) -> void:
	if feedback_layer == null or _battle_ui_hidden:
		return
	var lbl := Label.new()
	lbl.name = "FloatText"
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.08, 0.95))
	lbl.add_theme_constant_override("outline_size", 3 if font_size == FLOAT_FONT_SIZE else 5)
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

## 敌怪打出的伤害：在屏幕中间偏下方靠近手牌区额外显示一份加大伤害数字。
func _spawn_center_damage_banner(dmg: int) -> void:
	var anchor := Vector2(640.0, 424.0)
	if hand_container != null:
		anchor = Vector2(
			hand_container.get_global_position().x + hand_container.size.x * 0.5,
			hand_container.get_global_position().y - 52.0
		)
	var lbl := Label.new()
	lbl.name = "EnemyDamageBanner"
	lbl.set_meta("damage_banner", true)
	lbl.text = "-%d" % dmg
	lbl.add_theme_font_size_override("font_size", ENEMY_DAMAGE_BANNER_FONT_SIZE)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.28, 0.24, 1.0))
	lbl.add_theme_color_override("font_outline_color", Color(0.08, 0.02, 0.02, 0.98))
	lbl.add_theme_constant_override("outline_size", 5)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.size = Vector2(260, 70)
	lbl.position = anchor - Vector2(lbl.size.x * 0.5, lbl.size.y * 0.5)
	feedback_layer.add_child(lbl)
	_float_texts.append(lbl)
	var tw := lbl.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position", lbl.position + Vector2(0, -40), ANIM_FLOAT)
	tw.tween_property(lbl, "modulate:a", 0.0, ANIM_FLOAT)
	tw.chain().tween_callback(func():
		_float_texts.erase(lbl)
		if is_instance_valid(lbl):
			lbl.queue_free()
	)

## 商店/事件打开时隐藏一切战斗UI，关闭后按原可见性恢复。
func _battle_ui_nodes() -> Array[Node]:
	var nodes: Array[Node] = []
	var candidates: Array = [
		title_label, state_label, type_bar, enemy_panel, _enemy_art_view,
		enemy_label, enemy_intent_label, _intent_icon_rect, drop_zone,
		summon_label, _summon_art_rect, draw_pile_button, discard_pile_button,
		sealed_pile_button, pile_label, player_panel, _player_art_view, player_label,
		enemy_vital_bar, player_vital_bar, hand_container, mana_badge,
		end_turn_button, menu_return_button, log_label, log_overlay, deck_button,
		deck_panel, pile_grid_panel, run_label, node_info_overlay,
		dev_mode_button, dev_battle_panel, character_bar, feedback_layer,
		map_panel, result_panel
	]
	for n in candidates:
		if n != null and not nodes.has(n):
			nodes.append(n)
	for slot in _ui_icon_slots.values():
		for n in [slot.get("rect"), slot.get("label")]:
			if n != null and not nodes.has(n):
				nodes.append(n)
	return nodes

func _set_battle_ui_hidden(hidden: bool) -> void:
	if hidden == _battle_ui_hidden:
		return
	_battle_ui_hidden = hidden
	var nodes := _battle_ui_nodes()
	if hidden:
		_battle_ui_visibility.clear()
		for n in nodes:
			_battle_ui_visibility[n.get_instance_id()] = n.visible
			n.visible = false
	else:
		for n in nodes:
			var id := n.get_instance_id()
			if is_instance_valid(n) and _battle_ui_visibility.has(id):
				n.visible = bool(_battle_ui_visibility[id])
		_battle_ui_visibility.clear()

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
	if panel == player_panel:
		flash_color = Color(1.25, 0.72, 0.72, 1.0)
		_flash_player_art()
	var tw := panel.create_tween()
	_flash_tweens[key] = tw
	tw.tween_property(panel, "modulate", flash_color, ANIM_FLASH * 0.5)
	tw.tween_property(panel, "modulate", Color.WHITE, ANIM_FLASH * 0.5)

## 玩家受击：立绘/占位色块亮红光 0.18s，与面板闪烁、飘字、震屏可叠加。
func _flash_player_art() -> void:
	if _player_art_view == null:
		return
	if _player_flash_tween != null and _player_flash_tween.is_valid():
		_player_flash_tween.kill()
	_player_art_view.modulate = Color.WHITE
	_player_flash_tween = _player_art_view.create_tween()
	_player_flash_tween.tween_property(_player_art_view, "modulate", Color(1.7, 0.25, 0.22, 1.0), ANIM_PLAYER_FLASH * 0.45)
	_player_flash_tween.tween_property(_player_art_view, "modulate", Color.WHITE, ANIM_PLAYER_FLASH * 0.55)

## 播放 art/fx/ 特效槽位（≤0.3s 淡出），缺图/坏图静默跳过，不阻塞输入。
func _play_fx(key: String, target: Control = null) -> void:
	var tex := _fx_texture_for(key)
	if tex == null or feedback_layer == null or _battle_ui_hidden:
		return
	var rect := TextureRect.new()
	rect.name = "Fx_" + key
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.texture = tex
	var anchor := _panel_float_anchor(target) if target != null else Vector2(640, 200)
	var fx_size := 128.0
	if target == player_panel and _player_art_view != null:
		anchor = _player_art_view.get_global_rect().get_center()
		fx_size = 96.0
	elif target == enemy_panel and _enemy_art_view != null:
		anchor = _enemy_art_view.get_global_rect().get_center()
		fx_size = 96.0
	rect.position = anchor - Vector2(fx_size * 0.5, fx_size * 0.5)
	rect.size = Vector2(fx_size, fx_size)
	rect.set_meta("fx_key", key)
	feedback_layer.add_child(rect)
	feedback_layer.move_child(rect, 0)
	_fx_nodes.append(rect)
	var tw := rect.create_tween()
	tw.set_parallel(true)
	tw.tween_property(rect, "modulate:a", 0.0, ANIM_FX)
	tw.chain().tween_callback(func():
		_fx_nodes.erase(rect)
		if is_instance_valid(rect):
			rect.queue_free()
	)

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
	if drag_card == null or _is_pause_open():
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
	_set_battle_ui_hidden(false)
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
	var expected := maxi(1, _cfg_int("map_node_count", 10))
	var fixed_text := _cfg_str("map_fixed_nodes", "").strip_edges()
	var pool_text := _cfg_str("map_random_pool", "").strip_edges()
	# 兼容旧配置：若未提供随机化两键，则退回固定 map_node_types。
	if fixed_text == "" or pool_text == "":
		var legacy := _split_list(_cfg_str("map_node_types", ""), ",")
		if legacy.size() != expected:
			push_error("map_node_types 数量 %d 与 map_node_count %d 不一致" % [legacy.size(), expected])
			return
		for i in legacy.size():
			map_nodes.append({"index": i, "type": legacy[i], "completed": false})
		if not map_nodes.is_empty() and str(map_nodes.back()["type"]) != "boss":
			push_warning("最后一个节点不是 boss")
		return
	var types: Array[String] = []
	types.resize(expected)
	for i in expected:
		types[i] = ""
	# 固定位置：格式 "位置:类型;位置:类型"（位置从 1 开始）。
	for pair in fixed_text.split(";", false):
		var parts := str(pair).strip_edges().split(":", false)
		if parts.size() < 2:
			continue
		var pos := int(str(parts[0]).strip_edges()) - 1
		var node_type := str(parts[1]).strip_edges()
		if pos >= 0 and pos < expected and node_type != "":
			types[pos] = node_type
	# 随机池：格式 "类型:数量;类型:数量"，生成后打乱再依次填入空余位置。
	var pool: Array[String] = []
	for pair in pool_text.split(";", false):
		var parts := str(pair).strip_edges().split(":", false)
		if parts.size() < 2:
			continue
		var pool_type := str(parts[0]).strip_edges()
		var pool_count := maxi(0, int(str(parts[1]).strip_edges()))
		for _i in pool_count:
			pool.append(pool_type)
	# 使用独立随机源打乱随机池，避免影响战斗抽牌/洗牌的全局随机序列。
	var map_rng := RandomNumberGenerator.new()
	map_rng.randomize()
	for i in range(pool.size() - 1, 0, -1):
		var j := map_rng.randi_range(0, i)
		var tmp := pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	var empty_positions: Array[int] = []
	for i in expected:
		if types[i] == "":
			empty_positions.append(i)
	if pool.size() != empty_positions.size():
		push_warning("map_random_pool 数量 %d 与空余位置 %d 不一致" % [pool.size(), empty_positions.size()])
	var fill_count := mini(pool.size(), empty_positions.size())
	for i in fill_count:
		types[empty_positions[i]] = pool[i]
	for i in empty_positions.size():
		var fill_pos := empty_positions[i]
		if types[fill_pos] == "":
			types[fill_pos] = "normal"
	for i in expected:
		map_nodes.append({"index": i, "type": types[i], "completed": false})
	if not map_nodes.is_empty() and str(map_nodes.back()["type"]) != "boss":
		push_warning("最后一个节点不是 boss")

func start_run() -> void:
	_cancel_pending_victory()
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
	var chapter_label := str(configure_run_chapter_name).strip_edges()
	if chapter_label == "":
		chapter_label = "第 %d 章" % clampi(configure_run_chapter, 1, 7)
	map_title_label.text = "%s｜章节地图（共 %d 节点，Boss 在顶部）" % [chapter_label, total]
	map_label.text = "下一个节点：%d/%d（%s）｜Boss 在第 %d 节点｜%s" % [
		run_node_index + 1, total, cur_type, boss_pos,
		"点击高亮节点进入" if awaiting else "按 %s 关闭地图" % _cfg_str("map_shortcut_key", "M")
	]
	if map_bg_layer != null:
		var mtex := _map_bg_texture_for(configure_run_chapter)
		var typed := map_bg_layer as MapBackground
		if typed != null:
			typed.texture = mtex
			typed.queue_redraw()
	if map_path_layer != null:
		var path := map_path_layer as MapPathView
		if path != null:
			path.node_centers.clear()
			path.completed_flags.clear()
			for n in map_nodes:
				var idx := int(n["index"])
				path.node_centers.append(Vector2(640.0, 628.0 - float(idx) * 54.0 + 21.0))
				path.completed_flags.append(bool(n["completed"]))
			path.current_index = run_node_index
			path.queue_redraw()
	## 节点按钮按 index 0..9 添加，视觉自底向上排布；仅当前未完成节点可点击。
	_clear_container(map_node_list)
	var current_tex := _map_node_texture_for("current")
	for n in map_nodes:
		var idx := int(n["index"])
		var t := str(n["type"])
		var completed := bool(n["completed"])
		var selectable := awaiting and not completed and idx == run_node_index
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(280, 42)
		btn.add_theme_font_size_override("font_size", 16)
		btn.position = Vector2(500.0, 628.0 - float(idx) * 54.0)
		btn.size = Vector2(280, 42)
		var status := "已完成" if completed else ("可进入（点击）" if idx == run_node_index else "待解锁")
		btn.text = "%2d. %-6s [%s]%s" % [idx + 1, t, status, " ← BOSS" if t == "boss" else ""]
		btn.disabled = not selectable
		var node_tex := _map_node_texture_for(t)
		if node_tex != null:
			btn.icon = node_tex
			btn.expand_icon = true
			btn.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		if completed:
			btn.modulate = Color(0.72, 0.90, 0.75, 1.0)
		elif idx == run_node_index:
			btn.modulate = Color(1.12, 1.02, 0.72, 1.0)
		else:
			btn.modulate = Color(0.66, 0.70, 0.82, 1.0)
		if selectable and current_tex != null:
			var cur_icon := TextureRect.new()
			cur_icon.name = "CurrentIcon"
			cur_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			cur_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			cur_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cur_icon.texture = current_tex
			cur_icon.position = Vector2(240, 5)
			cur_icon.size = Vector2(32, 32)
			cur_icon.set_meta("icon_path", MAP_DIR + str(MAP_NODE_FILES["current"]))
			btn.add_child(cur_icon)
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
	_set_battle_ui_hidden(true)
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
		var btn := ShopCardView.new()
		var at_cap := _is_at_max_copies(data)
		var idx := i
		btn.pressed.connect(func(): _buy_shop_card(idx))
		shop_cards.add_child(btn)
		btn.refresh(
			data, _art_texture_for(str(data.get("id", ""))), int(offer["price"]),
			at_cap, bool(offer["bought"]), int(player["gold"]) >= int(offer["price"])
		)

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
	var gold_tex := _ui_icon_texture_for("gold")
	shop_gold_icon.texture = gold_tex
	shop_gold_icon.visible = gold_tex != null
	shop_gold_badge.visible = gold_tex == null
	shop_gold_label.text = "金币 %d" % int(player["gold"])
	shop_label.text = "刷新 %d 金币（保底每 %d 次，累计 %d）｜删牌 %d/%d（下次 %s）｜魔药 %d 金币（已购 %d，效果留空）" % [
		refresh_cost, maxi(1, _cfg_int("shop_refresh_guarantee", 3)),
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
	_set_battle_ui_hidden(false)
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
	_set_battle_ui_hidden(true)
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

## 关闭事件面板：恢复战斗/地图状态，不改动 run_deck、金币与牌堆数据。
func _close_event_panel() -> void:
	_log("关闭事件面板")
	_set_battle_ui_hidden(false)
	event_panel.visible = false
	_show_node_select_map()

func _resolve_event_placeholder(choice: int) -> void:
	_log("事件选项 %d 占位：结果留空" % choice)
	_set_battle_ui_hidden(false)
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
	if log_text != null:
		log_text.text = text

func _update_ui() -> void:
	_refresh_enemy_art()
	_refresh_visual_bindings()
	_update_vital_bars()
	_update_pile_icons()
	_update_dev_visibility()
	_update_mana_badge()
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
	pile_label.text = "封印堆 sealed_pile %d｜手牌 %d｜抽牌堆 %d｜弃牌堆 %d" % [
		sealed_pile.size(), hand_cards.size(), spell_deck.size(), discard_pile.size()
	]
	_update_run_label()
	if deck_panel.visible:
		_render_deck_overview()
	if pile_grid_panel.visible:
		_render_pile_grid()

func _update_run_label() -> void:
	var cur := "--"
	if run_node_index >= 0 and run_node_index < map_nodes.size():
		cur = str(map_nodes[run_node_index]["type"])
	run_label.text = "%s｜第%d章：%s\n当前节点 %d/%d：%s\n金币 %d｜本局牌组 %d\n快捷键 %s 地图｜%s 日志｜%s 节点信息" % [
		str(player.get("name_cn", "")), maxi(1, configure_run_chapter), configure_run_chapter_name,
		run_node_index + 1, map_nodes.size(), cur,
		int(player.get("gold", 0)), run_deck.size(),
		_cfg_str("map_shortcut_key", "M"), _cfg_str("log_shortcut_key", "L"),
		_cfg_str("node_info_shortcut_key", "N")
	]
	if map_panel.visible:
		_render_map_overview()
