# 地图与局内流程规则（任务2适配版）

## 定位
在现有战斗之上加类尖塔式地图流程。战斗逻辑、CSV 读取、拖拽出牌保持不变。

## 地图结构
- 10 节点地图，类尖塔式节点图，Boss 默认最后一个节点。
- 节点类型：normal / elite / boss / shop / rest / event。
- 节点数量：normal×3、elite×1、boss×1、shop×1、rest×1、event×3。
- 玩家完成当前节点后自动进入下一节点。
- 节点进度、当前节点、已完成节点只在本局内保存，不写存档。
- 按快捷键 M 打开/关闭地图概览，可查看当前节点、后续节点类型和 Boss 位置。

## 节点类型
- normal：普通战斗，胜利后给金币，自动进下一节点。
- elite：精英战斗，胜利后给金币 + 抽3选1保底 rare，选1或跳过，自动进下一节点。
- boss：BOSS 战斗，胜利后给金币 + 抽3选1全 legend，选1或跳过；胜利后本章结束，回结算/主菜单占位。
- shop：商店，5 张牌、可刷新、可删牌、魔药购买占位；退出后自动进下一节点。
- rest：休息，二选一：回复最大生命值 25%，或升级一张牌；完成后自动进下一节点。
- event：事件，二选一占位；完成后自动进下一节点。

## 地图快捷键
- 默认快捷键 M（从 config.csv 读取 map_shortcut_key）。
- 打开地图概览时显示：当前节点、后续节点类型、Boss 节点。
- 地图面板不阻塞战斗输入时可关闭。

## 休息
- 回复：回复最大生命值 × config 的 rest_heal_percent（当前 0.25），向上取整，不超过最大生命。
- 升级牌：选择本局牌组一张牌：
  - 普通牌：若未升级且 upgrade 列非空，用 upgrade 替换 effects，name_cn 追加 "+1"；之后再选该牌不可升级。
  - 特殊牌：tags 含 repeat_upgrade，可重复升级；name_cn 的 +n 递增为 +1、+2、+3...；首次用 upgrade 替换 effects，后续每次按 upgrade_step 增加对应 key 数值。
  - 升级直接修改当前牌实例，不新增卡牌进牌堆/牌组。
  - 每个休息点只能二选一，完成后自动进下一节点。

## 商店
- 展示 5 张卡牌（数量读 config 的 shop_card_count）。
- 初始和刷新时按稀有度概率抽取：common 75%、rare 20%、legend 5%（读 config）。
- 每次刷新花金币，费用读 config 的 shop_refresh_cost。
- 同一商店内累计刷新次数达到 config 的 shop_refresh_guarantee（当前 3）时，本次刷新至少保底 1 张 legend，然后保底计数清零。
- 删牌：每个商店最多删 2 张（读 shop_delete_limit）；第 1 张费用读 shop_delete_cost_1（50），第 2 张费用读 shop_delete_cost_2（100）。
- 魔药：商店是唯一获取途径；当前只做购买占位，魔药效果、背包、使用逻辑留空不实现；价格读 config 的 potion_price。
- 金币不足不能买牌/刷新/删牌/买魔药。
- 商店完成后自动进下一节点。

## 事件
- 3 个事件节点，每个事件二选一，背景故事和文案先留空（等待世界观设计），只保留占位选项和简单结果占位。
- 不编写正式背景故事。
- 事件完成后自动进下一节点。

## 卡牌升级字段
- cards.csv 保留 upgrade 列，新增 upgrade_step 列。
- 普通牌：upgrade 为升级后 effects；upgrade_step 留空。
- 特殊牌：tags 含 repeat_upgrade；upgrade 为首次升级后 effects；upgrade_step 为后续每次升级的增量，格式同 effects，如 damage:6。
- 普通牌升级后 name_cn 变为 "原名+1"，不能再次升级。
- 特殊牌每次升级 name_cn 递增 +1、+2、+3...，不新增副本。

## 金币与平衡权限
- 金币获得与消耗数值必须从 config.csv 读取，不硬编码。
- 自检时允许 WorkBuddy 在合理范围内微调 config.csv 的金币区间、价格、刷新费用等，以保证基础平衡，但必须在输出中列明调整项。

## 数据驱动约束
- 节点数量/类型、地图快捷键、休息回复比例、商店卡数/刷新费用/保底次数/稀有度概率/删牌费用/魔药价格、奖励数量、保底稀有度从 config.csv 或地图配置读取，不硬编码。
- 新增普通敌人/卡牌/角色只通过 CSV 加行实现，不改代码。

## 卡牌拥有上限与商店过滤
- cards.csv 新增 max_copies 列，表示本局牌组该 id 最多拥有数量。
- 玩家本局牌组中某 id 数量 >= max_copies 时，视为“已拿满”。
- 商店生成与刷新卡牌时，先过滤掉已拿满的卡，再按 75/20/5 概率抽取。
- 过滤后可选卡池为空时，商店该次不生成卡牌，不报错。
- 精英/BOSS 奖励抽牌同样过滤已拿满的卡。
- 删牌后数量低于上限，该卡可重新出现在商店/奖励池。
- 初始金币：所有角色从 characters.csv 的 start_gold 读取，当前为 100。

## 角色被动
被动从 characters.csv 的 passive 字段读取，格式 key:value;key:value。所有角色初始金币统一 100。

### victor（维克托 / Victor）
- passive：turn_start_random_upgrade:1
- 战斗开始时从 run_deck 深拷贝生成 battle_deck，本场战斗只操作 battle_deck。
- 玩家回合开始、抽牌完成后，从当前手牌随机选1张可强化牌 +1（只改 battle_deck 实例）。
- 可强化条件：upgrade 非空，且当前 battle_deck 实例的 upgrade_level == 0 或 tags 含 repeat_upgrade。
- 本场战斗内已强化且无 repeat_upgrade 的牌不会被随机选中；repeat_upgrade 可继续 +2/+3。
- 战斗结束（胜/负）丢弃 battle_deck，不写回 run_deck；下一场战斗恢复 run_deck 原样。
- 休息/商店升级、奖励选牌仍改 run_deck，永久有效。

### ophelia（奥菲莉亚 / Ophelia）
- passive：first_attack_bonus:2
- 触发时机：每回合玩家打出的第一张含 damage 效果的牌结算时。
- 效果：该牌第一个 damage 数值 +2（加法，在计算伤害前加入基础伤害）。
- 限制：每回合只触发一次；同回合后续含 damage 的牌不再加成；回合结束重置。
- 不影响 ward / heal / draw / 状态等其他效果。
- 该牌若被重复解析出多个 damage（如 damage:8;damage:8），只给第一个 damage +2。

### sebastian（塞巴斯蒂安 / Sebastian）
- passive：break_heal:3
- 触发时机：玩家成功打断敌人 channeling 时。
- 效果：玩家回复 3 HP，不超过最大 HP。
- 限制：每次成功打断只触发一次；打断失败不触发；多个敌人时只对本次被打断目标触发一次。
- 回复量读 passive 的 value，不硬编码。

## 不实现
- 存档、圣器、正式魔药效果、正式事件背景故事、多章、动画、图片、正式剧情。
- 条件效果、卡牌升级 UI 精修。