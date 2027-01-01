# 外置资源与存档路径最小验收

1. 无外部 PNG、无 res:// PNG 时，卡面走占位绘制，不报错。
2. 在 exe 同级 art/cards/ 放入对应 card_id.png 后，进入战斗能显示该插画。
3. 删除该 PNG 后重新进入，自动回退占位，不崩溃。
4. exe 同级 art/frames/ 放三档卡框 PNG 后，普通/稀有/传奇卡框分别生效；缺图回退占位。
5. 外部 PNG 损坏时自动回退，不阻塞启动。
6. user://art 作为第二优先级可生效；exe 同级存在时优先 exe 同级。
7. 导出目录为 exe + pck，不嵌入 PCK；不要求额外 dll。
8. 存档优先写 exe 同级 saves/save.json；目录不可写时回退 user://saves/save.json；损坏回退默认，不崩溃。
9. 任务1–6全部验收不回归。
10. 核心脚本/场景仍为 9 个，未新增管理器。
11. 项目根目录 art/ 与 build/windows/art/ 子目录结构一致；桌面导出版可读取 exe 同级 art/。
12. 抽牌堆/弃牌堆/封印堆卡面视图的卡框与插画同样走四级回退，缺图时占位且文字保留。
13. 缓存不缓存 null 占位：放入/修复 PNG 后重新进入场景或刷新即可加载；删图/坏图后回退占位。

14. Android 路径跳过 exe 同级：user://art/ → res://art/ → 占位；res:// 原始 PNG 可按字节解码，坏图回退。
15. 导出预设 include_filter 含 data/*.csv，排除 docs/build/测试/临时文件；存在 art/ 时导出前执行 --import 并通过 res:// 读取。
