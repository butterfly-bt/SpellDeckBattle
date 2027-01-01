# 版本变更记录（CHANGELOG）

命名规则：`SpellDeckBattle_v<主.次>_<中文代号名>_<平台>.<扩展名>`；目录 `build/releases/`。
原始清单与规则请见 [docs/RELEASES.txt](docs/RELEASES.txt)。

二进制获取：各版本安装包见 [GitHub Releases](https://github.com/butterfly-bt/SpellDeckBattle/releases)。

### 附件文件名对照

GitHub Release 附件名不支持非 ASCII 字符，上传时统一改为等义 ASCII 名，文件内容与 MD5 不变：

| 版本 | 迭代原名（`build/releases/`） | Release 实际附件名 |
| --- | --- | --- |
| v1.1 | `SpellDeckBattle_v1.1_反馈修复版_Windows.zip` | `SpellDeckBattle_v1.1_FeedbackFix_Windows.zip` |
| v1.2 | `SpellDeckBattle_v1.2_背景立绘版_Android.apk` | `SpellDeckBattle_v1.2_BackgroundPortrait_Android.apk` |
| v1.3 | `SpellDeckBattle_v1.3_全量图像绑定_Windows.zip` | `SpellDeckBattle_v1.3_FullArtBinding_Windows.zip` |
| v1.3 源码 | `SpellDeckBattle_source_v1.3.zip` | `SpellDeckBattle_source_v1.3.zip` |
| v1.4 | `SpellDeckBattle_v1.4_UI打磨与敌怪AI_Windows.zip` | `SpellDeckBattle_v1.4_UIPolish_EnemyAI_Windows.zip` |
| v1.5 | `SpellDeckBattle_v1.5_商店事件全屏与伤害强化_Windows.zip` | `SpellDeckBattle_v1.5_ShopEvent_Damage_Windows.zip` |
| v1.5 源码 | `SpellDeckBattle_source_v1.5.zip` | `SpellDeckBattle_source_v1.5.zip` |
| v1.6 | `SpellDeckBattle_v1.6_布局v2与护盾显示_Windows.zip` | `SpellDeckBattle_v1.6_LayoutV2_Shield_Windows.zip` |
| v1.7 | `spelldeckbattle.zip`（完整包，含 exe + pck + art/ + saves/ + README.txt） | `SpellDeckBattle_v1.7_Full_Windows.zip` |
| v1.8 | `SpellDeckBattle_v1.8_ESC暂停与触屏适配_Windows.zip` | `SpellDeckBattle_v1.8_ESC_Touch_Windows.zip` |
| v1.8 Android（轻量） | `com.spelldeck.battle.apk` | `SpellDeckBattle_v1.8_ESC_Touch_Android.apk` |
| v1.8 Android（完整包，含图像） | `SpellDeckBattle_v1.8_ArtEmbedded_Android.apk` | `SpellDeckBattle_v1.8_ArtEmbedded_Android.apk` |
| v1.8 源码 | `SpellDeckBattle_source_v1.8.zip` | `SpellDeckBattle_source_v1.8.zip` |
| 美术资源包（v1.5 Release，供 v1.3–v1.6、v1.8 使用） | `art.zip` | `SpellDeckBattle_art.zip` |
源码开放：**v1.3、v1.5、v1.8**（v1.8 在 `main` 与 tag `v1.8`，v1.5 / v1.3 在对应 tag）；其余版本仅有 Release，不提供源码。

### 美术资源包（art 包）说明

- v1.1–v1.6 与 v1.8 的 Windows 安装包均**不含图片**（v1.7 完整包已内嵌本 art 包的同款 `art/` 目录，无需再下；v1.6 为 exe + pck 轻量包，单独发布了 `SpellDeckBattle_v1.6_LayoutV2_Shield_Windows.zip`）；Android 分「完整包（含图像）」与「轻量版」两款，完整包已内置 `art/`，轻量版图片需放入 `user://art/`；`art.zip`（Release 附件名 `SpellDeckBattle_art.zip`，289,441,468 字节 / 约 277 MB，198 个文件，MD5 `d036ed4ea74c43ca52df0270cd0e90bb`）是独立的美术资源包，挂载在 [v1.5 Release](https://github.com/butterfly-bt/SpellDeckBattle/releases/tag/v1.5)。
- 用法：**解压到游戏根目录，得到 `<游戏根目录>/art/`**（与 `SpellDeckBattle.exe`、`SpellDeckBattle.pck` 同级）。不装也能启动游玩，但是「无图画版」（全部程序化占位）；装上才是完整美术版。
- 内容：`art/bg`（含 1280 / 1920 / 1280_webp / 1920_webp 备选）、`art/cards`（含 1024 备选）、`art/characters`（含 256 / 512）、`art/enemies`（含 256 / 512）、`art/frames`、`art/fx`、`art/map`、`art/ui`（含 256 / 512）。全部为明文 PNG / WebP，同名覆盖即可自定义画风，坏图 / 删图自动回退占位。
- 兼容：v1.4–v1.6、v1.8 支持全部八类（v1.6 起另绑定 `icon_deck` / `icon_draw_pile` / `icon_discard_pile` / `icon_sealed_pile` 四个图标槽，art 包内已包含）；v1.3 仅读取 `bg` `cards` `characters` `enemies` `frames` `ui` 六类（`map` / `fx` 为 v1.4 新增，v1.3 忽略）。v1.1、v1.2 未完整支持该包。

---

## v1.8（Gen-9 · ESC暂停、魔力徽章与Android触屏）— 当前最新发布版

- **Windows**：`SpellDeckBattle_v1.8_ESC_Touch_Windows.zip`（原文件 `SpellDeckBattle_v1.8_ESC暂停与触屏适配_Windows.zip`，30,371,768 字节 / 约 29 MB，MD5 `8502cc2dfcefb402a5cc279af5a7a3e1`）；含 `SpellDeckBattle.exe`（84,214,784 字节，MD5 `8e342c1668a1fd2f77623cd3e37decc3`）、`SpellDeckBattle.pck`（164,656 字节，MD5 `d6dd9c216d422a7a495c296754305b76`）、`README.txt` 及空 `art/*`、`saves/` 目录；**不含图片**，需另下 `SpellDeckBattle_art.zip` 解压至根目录，否则为无图画版。
- **Android 轻量版（不含图片）**：`SpellDeckBattle_v1.8_ESC_Touch_Android.apk`（原文件 `com.spelldeck.battle.apk`，24,293,401 字节 / 约 23 MB，MD5 `31a51ceb4af1763f3885a11f67b63aa8`）；包名 `com.spelldeck.battle`，arm64-v8a，debug 签名（CN=Android Debug），versionCode=8 / versionName=1.8.0，minSdk 21 / targetSdk 34；`assets/data/` 下 4 个原始 CSV 与源码逐字节一致，APK 内无 `art/` 图片、无 docs/build/测试残留。适合自己换画风：把自定义 PNG 放进 `user://art/`。
- **Android 完整包（含图像）**：`SpellDeckBattle_v1.8_ArtEmbedded_Android.apk`（316,778,446 字节 / 约 302 MB，MD5 `29524e0fda77f8887ca7b0d3302efccb`）；与轻量版同版本，额外内嵌 `assets/art/` 177 个美术文件（bg / cards / characters / enemies / frames / fx / map / ui 八类），安装即完整美术版；其余程序、签名、4 张 CSV 与轻量版一致（仅签名文件与 `assets/art/` 不同）。
- **源码**：✅ 已开放（tag `v1.8` / `main` 与附件 `SpellDeckBattle_source_v1.8.zip`，96,165 字节，MD5 `3b716ef29208862404ae455c341ece6c`）。

### 相对 v1.7 的变化（任务13）
1. **ESC 暂停 / 退出菜单与返回键**：战斗 / 商店 / 事件 / 休息按 ESC 优先关闭浮层，无浮层时打开半透明全屏暂停菜单（继续游戏 / 返回地图 / 返回主菜单），不丢牌组、金币、地图进度与血量；暂停期间屏蔽出牌、结束回合、拖拽与触屏输入；全屏地图按 ESC 关闭地图，主菜单按 ESC 不打开暂停；Android 系统返回键映射为 ESC 同一行为，`quit_on_go_back=false`。
2. **玩家当前魔力值放大显示**：手牌区左侧新增高对比圆角徽章“魔力 当前/最大”（34px），回合重置、出牌扣费、mana 回复实时更新，可显示超过上限（如 5/3）并暖色高亮；不遮挡手牌与出牌区。
3. **Android 触屏适配与路径规则**：新增 `InputEventScreenTouch` / `ScreenDrag` 触屏拖拽出牌，保留桌面鼠标拖拽，悬停放大仅桌面生效；Android 图片读取跳过 exe 同级（`user://art/ → res://art/ → 程序化占位`）；横屏 `sensor_landscape`、`canvas_items+expand`、mobile 渲染、安全区边距回退；存档固定 `user://saves/save.json`。
4. **导出与校验**：APK 通过 apksigner v1/v2/v3 校验；Windows 重新导出 exe+pck 分离，PCK 15 项校验通过；config.csv 43 键既有数值零改动，核心脚本/场景仍 5 个、CSV 仍 4 个。
5. **回归自检**：任务1–7 197/197 + 任务8 65/65 + 任务9 82/82 + 任务10 106/106 + 任务11 82/82 + v1.7 106/106 + v1.8 110/110（合计 748 项）全部通过。

---

## v1.7（Gen-8 · 图片排查与节点随机化）

- 迭代清单记录：`SpellDeckBattle_v1.7_图片排查与节点随机化_Windows.zip`（MD5 `778d7dbe3b0defec454561026a026c97`）、`SpellDeckBattle_source_v1.7.zip`（MD5 `5d8f127e182969f4a14cd68157e3cfac`）；本次归档未收到这两份文件，GitHub v1.7 Release 提供的是带完整 `art/` 的 v1.7 打包 `SpellDeckBattle_v1.7_Full_Windows.zip`（319,651,681 字节，MD5 `50d5e719a77671650455b2301bf4dc25`，exe `8e342c16…`、pck `c506880c…`、177 个 art 文件与 `SpellDeckBattle_art.zip` 逐文件一致）。
- **源码**：❌ 仅 Release，不开放源码（tag `v1.7` 仅含 `RELEASE_ONLY.md`）。

- **Windows（完整包）**：`SpellDeckBattle_v1.7_Full_Windows.zip`（原文件 `spelldeckbattle.zip`，319,651,681 字节 / 约 305 MB，MD5 `50d5e719a77671650455b2301bf4dc25`）；包内含 `SpellDeckBattle.exe`（84,214,784 字节，MD5 `8e342c1668a1fd2f77623cd3e37decc3`）、`SpellDeckBattle.pck`（153,952 字节，MD5 `c506880cce19c54c231d21f0840aa005`）、完整 `art/`（177 个文件，与 `SpellDeckBattle_art.zip` 逐文件 MD5 一致）、`saves/` 与 `README.txt`。解压即完整美术版，无需另下 art 包。
- **源码**：❌ 仅 Release，不开放源码（tag `v1.7` 仅含 `RELEASE_ONLY.md`）。

### 相对 v1.6 的变化（对包内数据与脚本的核对）
1. **地图节点生成**：`config.csv` 新增 `map_fixed_nodes`（`5:elite;8:shop;9:rest;10:boss`）与 `map_random_pool`（`normal:3;event:3`），固定节点 + 随机池组合生成 10 节点路线（原 `map_node_types` 全固定序列保留在配置中）。
2. **手牌上限**：三名角色 `hand_limit` 由 7 提升到 10。
3. **CSV 精简**：`characters.csv` / `enemies.csv` 移除 `art` 列（立绘按 id 绑定）；`cards.csv` 中 `corruption_legend_01` 去掉 `sealed` 标签；含特殊字符的字段统一加引号。
4. `SpellDeckBattle.exe` 与 v1.6 相同；`SpellDeckBattle.pck` 由 147,232 字节（`73642c6d…`）更新为 153,952 字节（`c506880c…`），脚本逻辑同步更新。

---

## v1.6（Gen-7 · 布局v2与护盾显示）

- **Windows**：`SpellDeckBattle_v1.6_LayoutV2_Shield_Windows.zip`（原文件 `SpellDeckBattle_v1.6_布局v2与护盾显示_Windows.zip`，30,354,425 字节 / 约 29 MB，MD5 `b1e1bfe9af5d73cb4ca88aec28f8955b`）；包内含 `SpellDeckBattle.exe`（84,214,784 字节，MD5 `8e342c1668a1fd2f77623cd3e37decc3`）、`SpellDeckBattle.pck`（147,232 字节，MD5 `73642c6dd1d6b0e93853dc42b742dedb`）、`README.txt` 与空目录 `art/*`、`saves/`；**不含图片**，需另下 `SpellDeckBattle_art.zip`（见 v1.5 Release）解压至根目录，否则为无图画版。
- **源码**：❌ 仅 Release，不开放源码（tag `v1.6` 仅含 `RELEASE_ONLY.md`）。

### A. 显示与护盾补丁
- 飘字与中下部大数字统一约 0.6s 且不阻塞输入。
- 扣护盾显示蓝色盾扣：全额盾吸收只显示蓝盾扣，盾击穿显示蓝盾扣 + 红血扣；玩家中下部大数字仅显示实际 HP 扣除。
- 敌人护盾不再随回合开始清零，获得后保留至被伤害打穿，单次伤害先扣 ward 再扣 HP；玩家 ward 规则不变。

### B. 战斗布局 v2
- 敌怪立绘居中偏上、玩家立绘居中偏下、详细数据面板移至左侧，拖拽出牌区扩大至 620×294。
- 玩家与敌人均有固定长度血条（条内黑色“当前HP/最大HP”）与按 `ward/max_hp` 比例的护盾条（上方蓝色数字）。
- 抽牌堆 / 弃牌堆 / 封印堆 / 本局牌组改为图片图标 + 数量（缺图回退文字按钮）。
- 原左上角节点信息改为 `N` 键（`config.csv` 新增 `node_info_shortcut_key=N`）不透明小窗口。
- 主菜单设置新增开发者模式开关（存档键 `dev_mode`，缺省 `false`），开启后战斗左上角出现「开战 / 选敌」入口，可快速进入普通 / 精英 / Boss 战。

### C. 图像 / 特效槽位核对与补齐
- 新增 `icon_draw_pile` / `icon_discard_pile` / `icon_sealed_pile` / `icon_deck.png` 四个 UI 图标槽并实际绑定。
- 全部 `bg / frames / cards / characters / enemies / ui / map / fx` 槽位走四级回退，8 个 fx 槽在对应意图 / 打断 / 受击行为触发，缺图 / 坏图不报错。

### 同步文档与自检
- 同步 `docs/rules.md`、`docs/acceptance_ui_polish.md`（H 区 20–25）、`docs/rules_layout_v2.md`、`docs/acceptance_layout_v2.md`。
- 回归：任务1–7 189/189 + 任务8 65/65 + 任务9 82/82 + 任务10 106/106 + 任务11 82/82（合计 524 项）。
- 核心脚本 / 场景 5 个、数据 CSV 4 个（加 `project.godot` 仍 9 个核心文件）；`config.csv` 仅新增 `node_info_shortcut_key=N`，既有数值零改动；PCK 仅含 2 编译脚本 + 2 场景 + 4 CSV 与元数据，四项 CSV 逐字节一致；wine 实测导出版菜单 / 地图 / 战斗 / 外置 PNG / N 键节点窗口生效。

---

## v1.5（Gen-6 · 商店事件全屏与伤害强化）

- **Windows**：`SpellDeckBattle_v1.5_ShopEvent_Damage_Windows.zip`（迭代原名 `SpellDeckBattle_v1.5_商店事件全屏与伤害强化_Windows.zip`，约 29 MB，MD5 `50a77f34815499e6e856cedaf1065ed9`）
- **源码**：✅ 已开放 — `main` 分支 / tag `v1.5` / Release 附件 `SpellDeckBattle_source_v1.5.zip`（MD5 `fff8ba1508391fbfecd6dd48b2b6d4ef`）

### 相对 v1.4 的变化（任务10 / v1.5）
1. **商店与事件改为 1280×720 全屏面板**：打开时隐藏敌怪立绘 / 面板 / 意图 / 血条、玩家立绘 / 战斗 HUD、手牌、结束回合、抽 / 弃 / 封印堆与计数、日志按钮、战斗反馈层等一切战斗 UI；退出 / 关闭后按原可见性恢复，战斗与牌组数据不丢失；事件面板新增「关闭事件」按钮。
2. **商店卡牌改版（ShopCardView）**：卡图在上、费用 / 价格在下；卡图走 `art/cards/{id}.png` 四级回退，缺图显示卡框 / 色块占位；魔药保持占位可买；商店金币显示新增 `icon_gold.png` 绑定，缺图回退金色色块 +「金币 N」文字，金币实时更新。
3. **敌怪伤害强化显示**：敌怪打出的伤害除玩家区飘字外，在屏幕中间偏下方靠近手牌区额外显示一份加大数字（48px vs 普通飘字 30px，0.4s 上移淡出）。
4. **保留 v1.4 全部打磨**：全屏垂直地图与 `art/map` 四级回退、玩家立绘换位与 0.18s 受击红光、L 键日志浮层、抽 / 弃牌堆网格与实时计数、敌怪 AI 意图策略、`art/fx` 8 特效槽位（四级回退，≤0.25s）。

### 自检与回归
- 任务1–7 189/189 + 任务8 65/65 + 任务9 82/82 + 任务10 106/106 全部通过（合计 442 项）。
- 核心运行时文件仍为 9 个，未新增 CSV / 管理器，`config.csv` 既有数值零改动；PCK 仅含 2 编译脚本 + 2 场景 + 4 原始 CSV 与元数据，四项 CSV 逐字节一致。
- wine 实测菜单 / 地图 / 战斗背景与外置 PNG、日志、牌堆正常；商店 / 事件 / 伤害强化经带外置 PNG 的窗口渲染与 106 项自动验收确认。

---

## v1.4（Gen-5 · UI打磨与敌怪AI）

- **Windows**：`SpellDeckBattle_v1.4_UIPolish_EnemyAI_Windows.zip`（迭代原名 `SpellDeckBattle_v1.4_UI打磨与敌怪AI_Windows.zip`，约 29 MB，MD5 `a80f09313a4898c3f03dd5cb39276ce5`）
- **源码**：❌ 仅 Release，不开放源码

### 相对 v1.3 的变化（任务9）
1. **护盾修复**：修复护盾无法阻挡敌怪攻击——玩家 `ward` 在敌方回合中生效，下一玩家回合开始才清零（原为结束回合即清零）。
2. **地图改为全屏垂直路径**：10 节点自底向上成线、Boss 在顶部，章节名与关闭按钮可见，当前 / 已完成 / 未完成状态区分，`M` 键开关保持；新增 `art/map/` 绑定：`map_bg_chN → map_bg → 程序化渐变`，`node_normal/elite/shop/rest/event/boss.png` 与 `node_current.png`，连线与当前发光由代码绘制，缺图 / 坏图自动回退。
3. **战斗界面调整**：玩家立绘移入玩家面板左侧与信息并排不遮挡；受击时立绘 / 占位色块亮红光 0.18s；伤害飘字字号 16→30；意图图标与数值分离不遮挡。
4. **战斗日志与牌堆视图**：日志默认不常驻，`config` 新增 `log_shortcut_key=L` 开关可滚动浮层，不阻塞出牌；新增抽牌堆 / 弃牌堆数量按钮与按卡汇总的网格视图，关闭不改状态、数量实时更新、封印堆计数保留。
5. **敌怪 AI**：基于 `enemies.csv` / `config.csv` 决策——低血量倾向 ward / control、蓄力后接最大重击、召唤后接攻击 / 控制、精英与 Boss 意图交替、Boss 至少两阶段长循环（`phase_count` 可扩展）；不改效果结算与打断规则。
6. **特效槽位**：新增 `art/fx/` 8 种特效槽位（attack / ward / channeling / control / summon / interrupt / hit_player / hit_enemy），四级回退，≤0.25s 淡出，可叠加飘字 / 震屏。

### 自检与回归
- 任务1–8 全量回归 189/189 + 65/65 通过；任务9 专项自检 82/82 通过；核心运行时文件仍为 9 个、未新增 CSV。
- `config.csv` 仅新增 `log_shortcut_key=L`，既有数值零改动；Windows 导出版在 wine 下实测全屏地图、外置地图背景 / 节点图标、L 键日志与便携存档均生效，无脚本报错；PCK 四项 CSV 逐字节一致。

---

## v1.3（Gen-4 · 全量图像绑定）

- **Windows**：`SpellDeckBattle_v1.3_FullArtBinding_Windows.zip`（迭代原名 `SpellDeckBattle_v1.3_全量图像绑定_Windows.zip`，约 29 MB，MD5 `908b046a9885d77cf1404e05981d4e4d`）
- **源码**：✅ 已开放 — tag `v1.3` / Release 附件 `SpellDeckBattle_source_v1.3.zip`（MD5 `7a3cc89656e71eeb597e978272ded7c9`）

### 相对 v1.2 的变化（按新版 rules_assets.md 全量图像绑定，未改任何数值与规则）
1. 章节背景 `bg_ch1~bg_ch7` 绑定并通过章节选择传递章节编号（1..7）；主菜单 `bg_menu.png` 加显式尺寸兜底；背景层置 index 0 并隐藏纯色底。
2. 角色立绘改以 `character_id` 优先（`victor/ophelia/sebastian.png`），兼容 `art` 列；战斗内新增玩家角色立绘 PlayerArt，角色切换即时刷新。
3. 敌怪立绘按 `enemy_id`（`dummy/dummy_elite/dummy_boss.png`），兼容 `art` 列；第 7 章 Boss 优先 `boss_ch7.png`，缺失 / 损坏自动回退 `dummy_boss.png`。
4. 召唤物立绘 `summon_statue.png`（绑定到召唤物并显示图标位，保留文字）。
5. 新增 `art/ui/` 12 个 UI 图标：`icon_attack/ward/channeling/control/summon`、`icon_mana/ward_stat/vulnerable/attack_down/burn/corruption/gold`。图标存在时显示图标 + 数值，缺图 / 损坏隐藏图标并保留原文字与数值。
6. 纹理缓存增加修改时间 + 大小签名与高优先级候选检查：删图、覆盖损坏、后放更高优先级 PNG 均可即时回退 / 切换；卡框与卡图再次进入战斗时重载。

### 自检与回归
- 任务1–7 全量回归 189/189 通过；任务8 图像专项自检 65/65 通过。
- 核心运行时文件仍为 9 个（2 gd + 2 tscn + project.godot + 4 csv）；未改 config 数值。

---

## v1.2（Gen-3 · 背景立绘版 · 首个 Android 包）

- **Android**：`SpellDeckBattle_v1.2_BackgroundPortrait_Android.apk`（迭代原名 `SpellDeckBattle_v1.2_背景立绘版_Android.apk`，约 24 MB，arm64-v8a，debug 签名，MD5 `f349280d813045977f410638c4829cc3`）
- **Windows**：迭代清单记录的 `SpellDeckBattle_v1.2_背景立绘版_Windows.zip`（MD5 `259c90dc3c4744270fbf6f8a3b2eb4ad`）未在本次归档中留存，故 v1.2 Release 仅提供 Android 安装包。
- **源码**：❌ 仅 Release，不开放源码

### 相对 v1.1 的变化（本次图像反馈，未改动战斗 / 敌人数值与 AI）
1. **新增背景外置目录 `art/bg/`**：`bg_menu.png`（主菜单背景，全屏 cover 铺满）、`bg_ch1.png`（第 1 章战斗背景）、`bg_ch2.png … bg_ch7.png`（第 n 章为 `bg_chn.png`）；读取链与边框一致：`exe 同级 art/ → user://art/ → 包内 res://art/`（→ 默认深色占位）。
2. **开放角色与敌怪 `art` 标签**：`characters.csv`、`enemies.csv` 新增 `art` 列（默认等于 id，可改成任意自定义英文名）——`art/characters/{art}.png` 角色立绘（显示在角色选择按钮图标），`art/enemies/{art}.png` 敌怪立绘（显示在敌怪面板左侧，等比 contain）；缺图 / 损坏 / 删除后自动回退默认占位，不报错，不读缓存脏数据。
3. **Android 首个安装包**：包名 `com.spelldeck.battle`，minSdk 21 / targetSdk 34，arm64-v8a，debug 签名（apksigner v1/v2/v3 校验通过），4 个原始 CSV 在 APK `assets/data/` 下且与源文件逐字节一致；手机端图片若需外置，放入应用私有目录 `user://art/`（Android/data 受限）。

### 自检与回归
- 任务1–7 + 历次反馈修复全量自动回归 191 项全部通过；Windows 导出版在 wine 下实测背景、菜单背景、敌怪立绘、角色图标均优先读取外置 PNG 且删图回退正常。
- 沙箱内无 Android 真机 / 模拟器，APK 仅通过 apksigner 签名校验与包内容自动校验，未做真机安装运行验证。

---

## v1.1（Gen-2 · 反馈修复版）

- **Windows**：`SpellDeckBattle_v1.1_FeedbackFix_Windows.zip`（迭代原名 `SpellDeckBattle_v1.1_反馈修复版_Windows.zip`，约 29 MB，MD5 `2d21e8289acc4a6b72c662f745b1a724`）
- **源码**：❌ 仅 Release，不开放源码

### 相对 v1.0 的变化（5 条反馈修复）
1. 胜利后不再自动推进，打开地图点击高亮节点进入下一节点。
2. 进入新节点清空手牌 / 弃牌堆 / 封印堆并从 `run_deck` 重建牌堆。
3. 修复卡牌边框 PNG 不渲染的 bug（`frame_*.png` 现可正常覆盖显示）。
4. 启动全屏、`F11` 切换全屏 / 窗口、`canvas_items` 拉伸放大字体、休息升级列表改为可滚动、卡牌字号增大。
5. Boss 按章节成长（血量 +35%/章、攻击 +12%/章，`config` 可调）。

---

## v1.0（Gen-1 · 基石，首版）

- **状态**：未单独留存二进制（已被 v1.1 覆盖），无源码归档。
- **内容**：任务1–7 功能 + 任务8 Windows 导出打包（exe + pck 分离、CSV 进包、外置边框 / 插画、便携存档）。
