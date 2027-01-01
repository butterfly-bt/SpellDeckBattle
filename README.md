# SpellDeckBattle · 秘纹牌阵

一款基于 **Godot 4.3** 的回合制卡牌构筑战斗游戏：三选一角色、可成长牌组、章节地图、商店/事件/休息节点、按意图行动的敌怪 AI，以及全量可外置替换的立绘 / 背景 / 图标 / 特效美术槽位。

> 本仓库为项目归档仓库：**Release 二进制齐全（v1.1 – v1.8，含 Windows 与 Android），源码按版本选择性开放（v1.3、v1.5、v1.8）**。源码未开放的版本只提供 Release 安装包，不提供源码压缩包，详见下方「版本与源码开放策略」。

---

## 一、下载与游玩

前往 [Releases](https://github.com/butterfly-bt/SpellDeckBattle/releases) 下载对应版本：

| 版本 | 代号 | 平台 | 源码 | Release 附件（实际文件名） |
| --- | --- | --- | --- | --- |
| v1.8 | ESC暂停、魔力徽章与Android触屏 | Windows x64 + Android（arm64-v8a） | ✅ 已开放（tag `v1.8` / `main`） | `SpellDeckBattle_v1.8_ESC_Touch_Windows.zip`（轻量）、`SpellDeckBattle_v1.8_ESC_Touch_Android.apk`（轻量）、**`SpellDeckBattle_v1.8_ArtEmbedded_Android.apk`（完整包，含图像）**、`SpellDeckBattle_source_v1.8.zip` |
| v1.7 | 图片排查与节点随机化 | Windows x64（**完整包**） | ❌ 仅 Release | `SpellDeckBattle_v1.7_Full_Windows.zip`（v1.7 完整打包，已内嵌 `art/` 美术资源与 `saves/`，解压即完整美术版，无需另下 art 包） |
| v1.6 | 布局v2与护盾显示 | Windows x64 | ❌ 仅 Release | `SpellDeckBattle_v1.6_LayoutV2_Shield_Windows.zip`（exe + pck + README，不含图片，需另下 art 包） |
| v1.5 | 商店事件全屏与伤害强化 | Windows x64 | ✅ 已开放（tag `v1.5` / `main`） | `SpellDeckBattle_v1.5_ShopEvent_Damage_Windows.zip`、`SpellDeckBattle_source_v1.5.zip`、**`SpellDeckBattle_art.zip`（美术资源包，见下）** |
| v1.4 | UI打磨与敌怪AI | Windows x64 | ❌ 仅 Release | `SpellDeckBattle_v1.4_UIPolish_EnemyAI_Windows.zip` |
| v1.3 | 全量图像绑定 | Windows x64 | ✅ 已开放（tag `v1.3`） | `SpellDeckBattle_v1.3_FullArtBinding_Windows.zip`、`SpellDeckBattle_source_v1.3.zip` |
| v1.2 | 背景立绘版 | Android（arm64-v8a） | ❌ 仅 Release | `SpellDeckBattle_v1.2_BackgroundPortrait_Android.apk` |
| v1.1 | 反馈修复版 | Windows x64 | ❌ 仅 Release | `SpellDeckBattle_v1.1_FeedbackFix_Windows.zip` |

> 迭代原命名规则为 `SpellDeckBattle_v<主.次>_<中文代号>_<平台>.<扩展名>`（如 `SpellDeckBattle_v1.5_商店事件全屏与伤害强化_Windows.zip`）。因 GitHub Release 附件名不支持非 ASCII 字符，上传时统一改为等义 ASCII 附件名，对应关系见 [CHANGELOG.md](CHANGELOG.md#附件文件名对照)；文件内容与 MD5 均未改动。

**Windows 运行方式**：完整解压 zip 后双击 `SpellDeckBattle.exe`（须与 `SpellDeckBattle.pck` 同目录，`art/`、`saves/` 为外置资源与便携存档目录）。
- **v1.7** 为「完整包」：压缩包内已含 `SpellDeckBattle.exe` + `SpellDeckBattle.pck` + `art/`（完整美术资源）+ `saves/` + `README.txt`，解压即玩，已带图无需再下 art 包。
- **v1.8** Windows 包为 exe + pck + `README.txt` 与空 `art/`、`saves/` 目录，**不含图片**，需按下方说明额外下载 art 包并解压到根目录。
- **v1.1–v1.6** 的安装包只有 exe + pck（v1.6 另含 `README.txt` 与空目录，均不含图片），需按下方说明额外下载 art 包并解压到根目录。

**Android**：[v1.8 Release](https://github.com/butterfly-bt/SpellDeckBattle/releases/tag/v1.8) 提供两款安装包（包名 `com.spelldeck.battle`，arm64-v8a，debug 签名，versionCode=8 / versionName=1.8.0，minSdk 21 / targetSdk 34）：
- **`SpellDeckBattle_v1.8_ArtEmbedded_Android.apk`（完整包，含图像，约 302 MB）**：内嵌 `assets/art/` 177 个美术文件（八类齐全），安装即完整美术版，开箱即玩；MD5 `29524e0fda77f8887ca7b0d3302efccb`。
- **`SpellDeckBattle_v1.8_ESC_Touch_Android.apk`（轻量版，约 23 MB，原 `com.spelldeck.battle.apk`）**：不含图片，适合**需要自己换画风**的玩家——把自定义 PNG 放进应用私有目录 `user://art/` 即可覆盖，缺图 / 坏图自动回退程序化占位；MD5 `31a51ceb4af1763f3885a11f67b63aa8`。
v1.8 加入触屏拖拽出牌、横屏 `sensor_landscape`、系统返回键映射 ESC；图片读取跳过 exe 同级，存档固定 `user://saves/save.json`。v1.2 为首个 Android 安装包；各 APK 均未在真机/模拟器上做运行验证，建议安装后先测主菜单与第一章。

### ⚠️ 美术资源包（art 包）· 必读

> **完整包（含图像）开箱即玩；轻量版不含图片，适合自己换画风。**
> - Windows：v1.1–v1.6 与 v1.8 的安装包不含图片，请额外下载 `SpellDeckBattle_art.zip`（原始文件名 `art.zip`，约 277 MB / 198 个文件），解压出 `art/` 放到游戏根目录（与 `SpellDeckBattle.exe`、`.pck` 同级，即 `<游戏根目录>/art/bg/…`）；要自己换画风就用轻量版，把同名 PNG 覆盖进 `art/`。v1.7 完整包已自带 `art/`，无需此步。
> - Android：v1.8 的 `SpellDeckBattle_v1.8_ArtEmbedded_Android.apk` 是**完整包（含图像）**，不用再放图；轻量版 `SpellDeckBattle_v1.8_ESC_Touch_Android.apk` 与 v1.2 APK 不含图片，自定义图片请放入应用私有目录 `user://art/`。
>
> - **不装 art 包游戏依然能启动、正常游玩与通关，但会是「无图画版」**：主菜单背景、章节背景、卡框、卡面插画、角色立绘、敌怪立绘、UI 图标、地图背景、战斗特效全部退回程序化色块 + 文字占位。
> - **装上 art 包才是完整美术版；也意味着玩家可以自己改画风**：`art/` 全部是外置明文 PNG，用同名文件覆盖即可换图，换坏图 / 删图会自动回退占位，不报错不崩溃；只替换其中几张也可以。
> - 下载位置：[v1.5 Release](https://github.com/butterfly-bt/SpellDeckBattle/releases/tag/v1.5) 附件 `SpellDeckBattle_art.zip`（MD5 `d036ed4ea74c43ca52df0270cd0e90bb`）。v1.4 / v1.5 均已支持全部八类槽位；v1.3 仅读取前六类（忽略 `map`、`fx`，其余照常生效）。
- **v1.7 完整包已内嵌同款 `art/` 资源**（177 个文件逐文件一致），无需另行下载 art 包；本 art 包适用于 v1.3 / v1.4 / v1.5 / v1.6 / v1.8。

art 包解压后的目录与槽位：

| 目录 | 文件命名 | 用途 |
| --- | --- | --- |
| `art/bg/` | `bg_menu.png`、`bg_ch1.png … bg_ch7.png` | 主菜单背景、第 1–7 章战斗背景（另附 `1280/`、`1920/`、`1280_webp/`、`1920_webp/` 多分辨率备选） |
| `art/cards/` | `{card_id}.png`（如 `dmg_common_01.png`） | 卡牌插画（另附 `1024/` 高分备选） |
| `art/characters/` | `victor.png`、`ophelia.png`、`sebastian.png` | 角色头像 / 立绘（另附 `256/`、`512/`） |
| `art/enemies/` | `dummy.png`、`dummy_elite.png`、`dummy_boss.png`、`boss_ch7.png`、`summon_statue.png` | 敌怪 / Boss / 召唤物立绘（另附 `256/`、`512/`） |
| `art/frames/` | `frame_common.png`、`frame_rare.png`、`frame_legend.png` | 普通 / 稀有 / 传奇三档卡框 |
| `art/fx/` | `fx_attack.png`、`fx_ward.png`、`fx_channeling.png`、`fx_control.png`、`fx_summon.png`、`fx_interrupt.png`、`fx_hit_player.png`、`fx_hit_enemy.png` | 战斗特效槽位 |
| `art/map/` | `map_bg.png`、`map_bg_ch1.png … map_bg_ch7.png` | 全屏地图背景 |
| `art/ui/` | `icon_attack.png`、`icon_ward.png`、`icon_channeling.png`、`icon_control.png`、`icon_summon.png`、`icon_mana.png`、`icon_ward_stat.png`、`icon_vulnerable.png`、`icon_attack_down.png`、`icon_burn.png`、`icon_corruption.png`、`icon_gold.png` | UI 图标（另附 `256/`、`512/`） |

- 游戏默认只读各类别根目录下的默认文件；想换高清版或省体积，把备选子目录里的同名图复制覆盖到类别根目录即可。
- `art/ui/icon_deck.png`、`icon_draw_pile.png`、`icon_discard_pile.png`、`icon_sealed_pile.png` 在 v1.6 中已正式绑定为牌组 / 抽牌堆 / 弃牌堆 / 封印堆图标；`art/map/node_*.png` 仍为预留槽位（地图节点图标由代码绘制）。
- 也可自行创建 `art/` 只放少量图片；读取顺序为 `exe 同级 art/ → user://art/ → 包内 res://art/ → 程序化占位`。

### 快捷键

| 按键 | 功能 |
| --- | --- |
| `F11` | 全屏 / 窗口化切换（v1.1 起启动即全屏） |
| `M` | 打开 / 关闭全屏垂直地图（v1.4 起） |
| `L` | 打开 / 关闭可滚动战斗日志浮层（v1.4 起） |
| `N` | 打开 / 关闭不透明节点信息小窗口（v1.6 起，`config.csv` 的 `node_info_shortcut_key=N`） |
| `ESC` / Android 返回键 | 优先关闭地图 / 日志 / 节点信息 / 牌堆 / 牌组浮层；无浮层时在战斗 / 商店 / 事件 / 休息中打开暂停菜单（继续游戏 / 返回地图 / 返回主菜单），暂停期间屏蔽出牌与输入（v1.8 起） |

### 核心玩法速览

- **角色**：维克托 / 奥菲莉亚 / 塞巴斯蒂安，各自拥有独立初始牌组、初始金币与被动。
- **牌组**：攻击（火花打击等）、防御（屏障护体）、控制（缴械令、迟滞阻路）、辅助（召物近手、轻伤弥合）、火系等；分普通 / 稀有 / 传奇三档稀有度，胜利后可获得金币与选牌奖励（精英保底稀有，Boss 保底传奇）。
- **战斗**：拖拽出牌；`ward` 护盾抵挡敌怪攻击（玩家护盾在敌方回合生效，下一玩家回合开始清零）；`channeling` 蓄力可被 `disarm` / `stun` 打断并触发打断增伤；状态含易伤、虚弱、灼烧、蚀值、召唤物等。
- **节点**：普通战、事件、精英、休息（可滚动升级列表）、商店（卡牌 / 魔药 / 删牌，金币实时刷新）、Boss；地图为 10 节点自底向上的全屏垂直路径。
- **数值全数据驱动**：角色、卡牌、敌人、全局参数分别位于 `data/characters.csv`、`data/cards.csv`、`data/enemies.csv`、`data/config.csv`，新增内容只需加行，不改代码。
- **美术全量外置**：`art/bg` `art/frames` `art/cards` `art/characters` `art/enemies` `art/ui` `art/map` `art/fx` 共八类槽位，Windows 读取顺序 `exe 同级 art/ → user://art/ → 包内 res://art/ → 程序化占位`，Android 跳过 exe 同级直接 `user://art/ → res://art/ → 程序化占位`，缺图 / 坏图自动回退不报错；官方美术图集中在 `SpellDeckBattle_art.zip` 美术资源包中，解压到根目录即完整美术版，不装则是无图画版，玩家也可自行替换 PNG 改画风。

完整规则文档见 [`docs/rules.md`](docs/rules.md)、[`docs/rules_assets.md`](docs/rules_assets.md)、[`docs/rules_map.md`](docs/rules_map.md) 等。

---

## 二、版本与源码开放策略

1. **Release 二进制**：v1.1 – v1.8 均提供 Release 附件（v1.2、v1.8 含 Android APK）；v1.0 未单独留存二进制（已被 v1.1 覆盖）。其中 v1.7 为**完整包**（内嵌 `art/` 美术资源），v1.1–v1.6 与 v1.8 需另配 art 包。
2. **源码开放版本**：`v1.3`、`v1.5`、`v1.8`。
   - `main` 分支 = **v1.8 源码**（当前最新开放源码版本）。
   - tag `v1.8` = 与 `main` 相同的 v1.8 源码。
   - tag `v1.5` = v1.5 源码快照；tag `v1.3` = v1.3 源码快照（均便于单独检出）。
3. **源码未开放版本（v1.1 / v1.2 / v1.4 / v1.6 / v1.7）**：只发布 Release 二进制，不提供源码分支或源码压缩包。对应 tag（`v1.1`、`v1.2`、`v1.4`、`v1.6`、`v1.7`）仅包含一份说明文件 `RELEASE_ONLY.md`，因此 GitHub Release 页面自动生成的 “Source code (zip/tar.gz)” 也不含任何游戏源码。
   - v1.7 迭代清单另记有官方轻量包 `SpellDeckBattle_v1.7_图片排查与节点随机化_Windows.zip`（MD5 `778d7dbe3b0defec454561026a026c97`）与源码包 `SpellDeckBattle_source_v1.7.zip`（MD5 `5d8f127e182969f4a14cd68157e3cfac`）；本次归档未提供这两份文件，故 v1.7 Release 以带完整 `art/` 的 v1.7 打包发布。
4. **v1.2 说明**：v1.2 的 Windows 安装包在归档时未单独留存，当前 v1.2 Release 提供的是官方 Android 安装包（APK，MD5 `f349280d813045977f410638c4829cc3`，与迭代清单一致）。同名文件 `SpellDeckBattle_windows v1.2 .zip` 经 MD5 校验实际为 v1.3 构建（`908b046a…`），未按 v1.2 发布。
5. **附件命名**：GitHub Release 附件名仅支持 ASCII，原中文命名（`build/releases/` 规则）与 Release 实际附件名一一对应，文件字节完全一致；对照表见 [CHANGELOG.md](CHANGELOG.md#附件文件名对照)。

---

## 三、从源码运行 / 构建（以 v1.8 为例）

环境要求：**Godot 4.3**（GL Compatibility 渲染，Windows 导出模板 / Android 导出模板按需安装）。

1. 用 Godot 4.3 导入仓库根目录的 `project.godot`（主场景 `res://scenes/MainMenu.tscn`）。
2. 直接运行即可试玩；项目分辨率 1280×720、`canvas_items` 拉伸、启动全屏。
3. 导出：`export_presets.cfg` 已内置两个预设
   - `Windows Desktop` → `build/windows/SpellDeckBattle.exe`（pck 独立、不加密；`data/*.csv` 打进包，`docs/*`、`*.md` 排除）
   - `Android` → `build/android/SpellDeckBattle.apk`（`com.spelldeck.battle`，仅 arm64-v8a，debug keystore，versionCode=8 / versionName=1.8.0，横屏 `orientation=4`）
4. 根据 `README.txt`（发布包内）准备 `art/` 外置资源目录；不放任何图片也能正常游玩（全部走程序化占位）。

### 目录结构（v1.8）

```
project.godot            Godot 工程配置（BattleSkeleton，GL Compatibility）
export_presets.cfg       Windows / Android 导出预设
scripts/MainMenu.gd      主菜单、角色选择、章节选择、设置、开发者模式
scripts/Battle.gd        战斗 / 地图 / 商店 / 事件 / 休息等核心逻辑（单脚本）
scenes/MainMenu.tscn     主菜单场景
scenes/Battle.tscn       战斗与全部覆盖层场景
data/characters.csv      角色：HP、魔力、抽牌数、手牌上限、初始金币、被动、初始牌组、art
data/cards.csv           卡牌：类型、费用、目标、稀有度、效果、标签、限次、升级
data/enemies.csv         敌人：HP、类型、意图循环、动作、召唤、阶段、弱点、art
data/config.csv          全局数值：金币区间、商店、地图节点序列 / 随机池、快捷键、Boss 章节成长等（43 键）
docs/                    规则与验收文档（rules*.md / acceptance*.md，含 rules_android.md）
docs/RELEASES.txt        迭代包命名与版本变更原始清单
```

核心运行时仅 9 个文件：`project.godot` + 2 个 `.gd` + 2 个 `.tscn` + 4 个 `.csv`。

---

## 四、迭代历程

完整版本变更见 [CHANGELOG.md](CHANGELOG.md)，原始清单见 [docs/RELEASES.txt](docs/RELEASES.txt)。

| 代际 | 版本 | 主题 | 二进制 | 源码 |
| --- | --- | --- | --- | --- |
| Gen-1 | v1.0 | 基石（首版） | 未留存 | — |
| Gen-2 | v1.1 | 反馈修复版 | Windows | 未开放 |
| Gen-3 | v1.2 | 背景立绘版（首个 Android 包） | Android | 未开放 |
| Gen-4 | v1.3 | 全量图像绑定 | Windows | ✅ 开放 |
| Gen-5 | v1.4 | UI 打磨与敌怪 AI | Windows | 未开放 |
| Gen-6 | v1.5 | 商店事件全屏与伤害强化 | Windows | ✅ 开放 |
| Gen-7 | v1.6 | 布局 v2 与护盾显示 | Windows | 未开放 |
| Gen-8 | v1.7 | 图片排查与节点随机化 | Windows（完整包，含 `art/`） | 未开放 |
| Gen-9 | v1.8 | ESC暂停、魔力徽章与Android触屏 | Windows + Android（APK） | ✅ 开放 |

---

## 五、许可与致谢

本仓库用于项目版本归档与发布分发。仓库未附带开源许可证文件，默认保留所有权利（All rights reserved）；如需复用代码请先联系作者。游戏内卡牌中文名与拉丁文风格命名、美术外置规范均由项目自身设定。
