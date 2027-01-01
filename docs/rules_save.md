# 存档规则（任务6适配版）

## 定位
在现有任务1–5流程上增加最小局外存档系统，不改变战斗、地图、商店、休息、事件、牌组、主菜单、动画规则与数值。核心文件保持 9 个，不新增管理器脚本。

## 存档文件
- 路径：user://save.json
- 格式：UTF-8 JSON
- 版本号：version = 1
- 缺失、损坏、字段缺失时：自动初始化为默认存档，不报错、不阻塞启动。

## 存档内容
仅保存局外进度：
1. version：整数，当前 1
2. unlocked_chapter：整数 1–7，默认 1
3. last_character_id：字符串，默认 "victor"
4. completed_chapters：整数数组，默认 []
5. last_played_chapter：整数，默认 1

不保存：
- 当前局 run_deck / battle_deck
- 当前 10 节点地图进度
- 当前战斗状态
- 金币局内值、手牌、弃牌堆、封印堆

## 读写时机
- 主菜单启动时读取存档，恢复 unlocked_chapter、last_character_id、completed_chapters。
- 完成章节 Boss 并结算解锁下一章时，立即写回存档。
- 选择角色、进入章节时更新 last_character_id / last_played_chapter 并写回。
- 重置存档时写回默认值。

## 主菜单联动
- “继续游戏”按钮：存在有效存档（unlocked_chapter > 1 或 completed_chapters 非空或存档文件存在）时可用；点击后读取存档、按 last_character_id 进入章节选择（显示已解锁章节），不恢复局内战斗。
- 无有效存档时“继续游戏”保持禁用或提示无存档。
- 设置占位面板中可增加“重置存档”按钮，点击后写回默认值并刷新主菜单状态（用于自检/开发）。

## 章节解锁持久化
- 第 1 章默认解锁。
- Boss 通关解锁第 N+1 章后写入 unlocked_chapter，并将章节加入 completed_chapters。
- 重启游戏后章节选择仍显示已解锁进度。
- 失败或中途返回不解锁、不写入 completed_chapters。

## 约束
- 存档读写封装在现有脚本内的局部函数中，不新增核心文件。
- 不实现云存档、多存档槽、加密、自动备份。
- 不保存局内进度，不做“战斗中断恢复”。

## 平台路径（v1.8）
- PC：优先 exe 同级 saves/save.json（不可写回退 user://saves/save.json），兼容读取旧版 user://save.json。
- Android：固定 user://saves/save.json，跳过 exe 同级路径，不读取旧版 user://save.json，不申请外部存储权限。
- 存档内容与字段保持不变（仅局外进度，不保存局内牌组/地图/战斗状态）。
