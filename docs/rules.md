# 战斗规则（任务1适配版·最终定死）

## 回合结构
1. 玩家回合开始：魔力重置为玩家配置的最大魔力，固定抽牌至本回合抽牌数（受手牌上限限制）。
2. 玩家出牌：仅支持拖拽出牌。每张牌消耗对应魔力，魔力不足不能出。
3. 结束回合：弃掉所有手牌，ward 清零，mana_power 清零，fortitude 清零。
4. 敌人回合：按 enemy_next_action 依次行动。
5. 回到玩家回合。

## 资源
- 玩家 HP：从 characters.csv 读取。
- 最大魔力：从 characters.csv 读取。
- 每回合抽牌数：从 characters.csv 读取。
- 手牌上限：从 characters.csv 读取。
- ward：护盾，回合结束清零。
- mana_power：魔力，回合结束清零。
- fortitude：坚韧，回合结束清零。
- 蚀值：使用带 corruption 效果的牌时增加，满值阈值从 config.csv 读取。
- 禁咒限次：由 cards.csv 的 limit 字段控制。
- 金币：战斗胜利后按敌人类型累加；商店属于后续模块，本阶段不实现。

## 玩家出牌
- 仅支持拖拽手牌到指定目标打出，不提供点击出牌。
- 目标类型：enemy / self / all_enemies。
- 魔力不足、目标无效、牌被封印时不能打出。
- 每张牌结算后进入 discard_pile，带 sealed 标签的进入 sealed_pile。

## 效果词表与结算
effects 格式：key:value;key:value
允许 key 仅限以下 14 个：
damage / ward / disarm / stun / draw / heal / burn / attack_down / vulnerable / fortitude / mana_power / corruption / self_damage / summon

- damage：造成伤害
- ward：获得护盾
- disarm：缴械，目标下次攻击失效；对 channeling 目标可打断
- stun：眩晕，目标下回合不能行动；对 channeling 目标可打断
- draw：抽牌
- heal：治疗
- burn：灼烧，持续伤害
- attack_down：虚弱，只降低攻击方打出的攻击伤害，不影响其受到的伤害
- vulnerable：易伤，受击方受伤增加
- fortitude：坚韧，每层使本次获得的 ward 增加
- mana_power：魔力，每层使攻击伤害增加
- corruption：增加蚀值（corruption 达到 config 的corruption_max 时，调用on_corruption_full() 占位函数。
任务1阶段 on_corruption_full() 只显示占位提示，不产生实际效果。）
- self_damage：对玩家自己造成伤害
- summon：召唤单位
- mana：回复当前回合费用魔力，可超过魔力上限

sealed 不是 effect key，只作为 tags 字段；带 sealed 标签的牌结算后进入 sealed_pile。

## 状态持续与清零
- mana_power：玩家回合结束清零。
- fortitude：玩家回合结束清零。
- ward：回合结束清零。
- vulnerable：回合结束减 1 层。
- attack_down：回合结束减 1 层。
- burn：每回合开始对持有者造成 层数 × config 的 burn_damage_per_turn 伤害，然后减 1 层。
- fortitude 只影响本次获得的 ward，不影响已有 ward。
- 任务1阶段敌人不主动给玩家上 vulnerable / attack_down；公式预留。

## 状态结算顺序
玩家攻击伤害：
1. 基础伤害 = cards.csv 的 damage 值
2. 攻击方 mana_power 加成：+ 层数 × config 的 mana_power_per_stack
3. 攻击方 attack_down 减伤：- 层数 × config 的 attack_down_per_stack（任务1玩家通常为0，公式预留）
4. 目标易伤：×(1 + 目标 vulnerable 层数 × config 的 vulnerable_damage_bonus)
5. 目标有 ward 时先扣 ward，再扣 HP

敌人攻击意图：
1. 敌人基础攻击
2. 敌人自身 attack_down 减伤：- 层数 × config 的 attack_down_per_stack
3. 玩家易伤：×(1 + 玩家 vulnerable 层数 × config 的 vulnerable_damage_bonus)
4. 玩家有 ward 时先扣 ward，再扣 HP

护盾：
- ward = 基础 ward + 施放者 fortitude 层数 × config 的 fortitude_per_stack

## 打断增伤与易伤
- 打断增伤和易伤是两个独立乘区，依次乘算：
  最终伤害 = 攻击伤害 × (1 + config 的 channel_break_damage_bonus) × (1 + 易伤层数 × config 的 vulnerable_damage_bonus)
- 玩家攻击伤害同样受自身 attack_down 影响；任务1若未触发，则层数为 0。

## 敌人意图
- 敌人头顶显示下回合意图。
- 意图类型：attack / ward / channeling / control / summon。
- 具体动作与数值从 enemies.csv 读取。
- 玩家可据此决定输出或留费打断。

## channeling 打断
- channeling 可被打断。
- 打断条件：对正在 channeling 的目标使用带 disarm 或 stun 效果的牌。
- 打断成功：目标眩晕，回合数读 config 的 stun_turns；本回合受到伤害增加，加成读 config 的 channel_break_damage_bonus。
- 打断失败：蓄力照常结算。

## 卡牌稀有度
- rarity：common / rare / legend。
- common=普通，rare=稀有（银色），legend=传奇（金色）。

## 战斗奖励
- 普通战胜利：获得金币，数值从 config.csv 读取（30–40）。
- 精英战胜利：
  - 获得金币，数值从 config.csv 读取（80–90）。
  - 从全卡池随机抽 3 张，至少保底 1 张 rare；玩家可选 1 张加入本局牌组，或跳过。
- BOSS 战胜利：
  - 获得金币，数值从 config.csv 读取（150–160）。
  - 从全卡池随机抽 3 张，全部保底 legend；玩家可选 1 张加入本局牌组，或跳过。
- 金币与奖励在胜利后统一结算。

## 敌人护盾（ward）持续规则
- 敌人可通过 ward 意图获得护盾（enemies.csv 的 ward 动作，以及低血量 AI 倾向 ward）。
- 敌人 ward 战斗开始为 0；获得后不随玩家回合结束、敌人回合结束或敌人回合开始清零，保留直到被伤害打穿。
- 单次伤害先扣 ward，再扣 HP。
- 玩家 ward 仍按原有规则回合结束清零，不因本规则改变。

## 胜负
- 所有敌人 HP <= 0：胜利，进入奖励流程。
- 玩家 HP <= 0：失败，回主菜单/结算占位。
- 胜负判定在每次伤害结算后立即执行；击杀最后一名敌人后等待约 1s 再弹出地图/结算，确保最后一段伤害飘字完整显示，延迟期间忽略重复结束/胜利。
- 抽牌堆为空时抽牌过程中立即将弃牌堆全部洗回并继续抽牌，sealed_pile 不参与；三个角色 hand_limit 均为 10。

## 数据驱动约束
- 上述数值必须从 characters.csv、enemies.csv、config.csv 读取。
- 新增普通敌人只允许通过 enemies.csv 加行实现，不改代码。
- 新增卡牌只允许通过 cards.csv 加行实现，不改代码。
- 新增角色只允许通过 characters.csv 加行实现，不改代码。

## 占位说明
- 地图、商店、圣器、剧情、动画、图片、存档暂不实现。
- 条件效果（如看敌人意图分支）暂不实现，任务1只做基础 14 个 key。

## 界面与平台规则（v1.8）
- 战斗/商店/事件/休息按 ESC（Android 系统返回键映射为同一行为）：若打开地图/日志/节点信息/牌堆/牌组浮层，先关闭该浮层；否则打开暂停菜单（继续游戏/返回地图/返回主菜单），不丢失 run_deck/金币/地图进度/血量；暂停期间屏蔽出牌/结束回合/拖拽/触屏输入。
- 全屏地图按 ESC 关闭地图视图；主菜单按 ESC 不打开暂停菜单。
- 战斗界面手牌区左侧空位显示放大的“魔力 当前/最大”徽章，随回合重置/出牌扣费/mana回复实时更新，可显示超过上限的真实值；不遮挡手牌/立绘/牌堆入口/出牌区，不改变拖拽判定；卡牌自身费用样式不变。
- Android 保留桌面鼠标拖拽并支持触屏拖拽；图片路径跳过 exe 同级（user://art → res://art → 占位）；存档固定 user://saves/save.json；横屏 sensor_landscape、canvas_items+expand、mobile 渲染、安全区边距回退。
