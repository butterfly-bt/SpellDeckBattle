# Android 适配与 APK 最小验收（v1.8 / Gen-9）

1. 桌面端鼠标拖拽、点击不出牌、悬停、L日志、抽弃牌堆、地图、商店/事件、敌人ward不清除、0.6s飘字、扣盾显示全部通过。
2. 项目根目录 res://art/ 图片经 Godot --import 导入后，导出 APK 内 res://art/ 可读（本地无图时记录缺失清单，槽位回退占位）。
3. Android 路径跳过 exe 同级：user://art/ → res://art/（已导入/打包）→ 程序化占位；缺图/坏图不报错。
4. 触屏 InputEventScreenTouch/ScreenDrag：按下选中、拖动跟手、松手合法出牌、非法回手、轻点不打出；self/enemy/all_enemies 三类目标区判定正确；动画不阻塞触摸。
5. 横屏 sensor_landscape；canvas_items + expand；移动端按钮/卡牌/商店/事件/地图/暂停菜单可点按；安全区边距回退不报错不溢出。
6. 移动端存档固定 user://saves/save.json 读写正常，重启保持解锁进度。
7. 移动端渲染方法 mobile 生效；quit_on_go_back=false，Android 返回键映射为 ESC 同一行为。
8. ESC 暂停菜单与浮层优先级（地图/日志/节点信息/牌堆/牌组先关；无浮层打开暂停；主菜单不打开暂停）。
9. Android 预设与导出产物存在：build/android/SpellDeckBattle.apk，apksigner 校验通过，assets/data 含 4 个原始 CSV 且逐字节一致。
10. 任务1–12（v1.7）全部回归通过；核心脚本/场景仍5个，数据CSV仍4个。
