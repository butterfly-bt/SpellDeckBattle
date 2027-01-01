# 存档最小验收

## A. 初始化与默认值
1. 首次启动无 save.json 时，不报错，默认第1章解锁、角色默认维克托。
2. save.json 损坏或字段缺失时，自动回退默认值，不崩溃。

## B. 写入
3. 完成第1章 Boss 并结算后，unlocked_chapter 变为 2，completed_chapters 包含 1，并写入 user://save.json。
4. 选择角色/进入章节后，last_character_id 与 last_played_chapter 写回存档。
5. 失败或中途返回主菜单不解锁下一章，不把未完成章节写入 completed_chapters。

## C. 读取与继续游戏
6. 重启后章节选择仍显示上次解锁进度。
7. 有有效存档时主菜单“继续游戏”可用；点击后按最后角色进入章节选择，已解锁章节正确显示。
8. 无有效存档时“继续游戏”禁用或提示无存档，不报错。
9. “继续游戏”不恢复局内战斗与牌组。

## D. 重置与回归
10. 设置占位面板的“重置存档”可把 unlocked_chapter 重置为 1、completed_chapters 清空，并刷新主菜单/章节状态。
11. 任务1–5全部验收不回归。
12. 核心文件仍为9个，未新增管理器或空模块。

## E. Android 存档路径（v1.8）
13. Android 读写固定使用 user://saves/save.json；路径优先级函数在 Android 分支仅返回该路径。
14. 桌面仍保持 exe 同级 → user://saves → 旧版 user://save.json 读取优先级与写档回退。
