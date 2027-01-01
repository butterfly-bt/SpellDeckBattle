# 外置资源与导出目录规则

## 定位
在现有任务1–6基础上，把卡框/插画改为“外部目录优先读取”，解决导出后 res:// 未导入 PNG 读不到的问题。核心脚本/场景仍保持 9 个，不新增管理器。

## 导出目录结构
Windows 导出使用分离 PCK，不嵌入：
- game.exe
- game.pck
- art/frames/frame_common.png / frame_rare.png / frame_legend.png
- art/cards/{card_id}.png
- saves/save.json（便携模式优先）
- 不要求生成 dll。

Android 导出时外部目录不可用，回退 user://art 与 user://saves。

## 图片读取优先级
1. exe 同级目录：<exe_dir>/art/frames/... 与 <exe_dir>/art/cards/{card_id}.png
2. user://art/frames/... 与 user://art/cards/{card_id}.png
3. res://art/... 的已导入资源（ResourceLoader.exists + load）
4. 程序化占位绘制

## 完整图像绑定表
在任务7四级读取优先级基础上，新增以下路径绑定，缺图或坏图必须自动回退到现有占位绘制/文本，不报错、不阻塞：

- 主菜单背景：art/bg/bg_menu.png
- 章节背景：第 N 章 art/bg/bg_chN.png（N=1..7）
- 卡框：art/frames/frame_common.png、frame_rare.png、frame_legend.png
- 卡牌插画：art/cards/{card_id}.png
- 角色头像/立绘：art/characters/{character_id}.png
- 敌人立绘：art/enemies/{enemy_id}.png
- 第7章 Boss 优先 art/enemies/boss_ch7.png，回退 dummy_boss.png
- 召唤物：art/enemies/summon_statue.png
- UI 图标：art/ui/icon_attack.png、icon_ward.png、icon_channeling.png、icon_control.png、icon_summon.png、icon_mana.png、icon_ward_stat.png、icon_vulnerable.png、icon_attack_down.png、icon_burn.png、icon_corruption.png、icon_gold.png

新增图片绑定不得改变任何战斗/地图/菜单/存档/动画规则与数值；核心脚本/场景仍保持9个。

规则：
- 任一优先级找到 PNG 就使用该纹理。
- 文件不存在、读取失败、损坏时自动跳到下一优先级，不报错。
- 同一帧/卡图在会话内可缓存；文件变化后重新进入场景或提供轻量刷新即可。
- 读取外部绝对路径使用 Image.load_from_file + ImageTexture.create_from_image，避免对未导入 res:// 使用 load()。
- 保留现有占位回退，不允许因缺图阻塞启动或战斗。

## 存档路径优先级
1. PC：<exe_dir>/saves/save.json（目录不存在则创建；不可写则回退）
2. user://saves/save.json
3. 读写失败时保留内存默认值并提示占位，不崩溃。

存档格式与字段沿用任务6的 save.json。

## 导出设置说明
- Windows 导出取消“嵌入 PCK”，输出 exe + pck。
- 不引入 C#/.NET，不生成额外 dll。
- art 与 saves 为运行目录外部资源，不塞进 pck。