# Android 适配与 APK 导出规则（v1.7适配版）

## 定位
基于当前实现导出 Android APK；不改桌面端战斗/地图/商店/事件/存档/图像回退规则与数值；核心脚本/场景仍5个，数据CSV仍4个。

## 图片打包进APK
- 已导出图像放入项目根目录 res://art/ 对应子目录，文件名与约定一致：bg、frames、cards、characters、enemies、ui、map、fx。
- 导出前执行一次 Godot 4.3 导入（编辑器打开或命令行 --import），确保 res://art/ 资源可被 ResourceLoader 识别并打包。
- Android 跳过“exe同级 art/”，读取优先级：user://art/ → res://art/（已导入/打包资源） → 程序化占位。
- 缺图/坏图自动回退占位，不报错。
- 若读取 user://art/ 外部文件，用 ProjectSettings.globalize_path 或 FileAccess 读字节 + load_png_from_buffer，不要直接 Image.load_from_file 对虚拟 res:// 路径。

## 触屏输入
- 桌面鼠标拖拽保持不变。
- Android 支持 InputEventScreenTouch / InputEventScreenDrag：按下选中、拖动跟手、松手判定 self/enemy/all_enemies；合法出牌、非法回手；轻点不打出。
- 悬停放大仅在鼠标/桌面生效，触屏不依赖悬停。
- 动画期间不阻塞触摸输入。

## 屏幕与UI
- 目标横屏 landscape 或 sensor_landscape。
- 拉伸 canvas_items + expand，适配不同分辨率。
- 按钮、卡牌、地图节点、商店/事件面板在移动端可点按；保留安全区边距回退。
- 渲染方法适配 mobile。

## 存档与导出
- Android 存档固定 user://saves/save.json，不申请外部存储权限。
- export_presets.cfg 增加 Android 预设，输出 build/android/SpellDeckBattle.apk。
- include_filter 包含 data/*.csv；包含已导入 res://art/ 资源；排除 docs/build/临时文件。
- 使用 debug keystore 本地测试；缺少 JDK17、Android SDK、Godot 4.3 Android 导出模板时明确报告缺项，不伪造 APK。
- 不新增核心脚本/场景。

# Android 适配与 APK 导出规则（v1.8适配版）
- 图片读取：Android 跳过 exe 同级，优先级 user://art/ → res://art/（已导入/打包） → 程序化占位；缺图/坏图回退不报错。
- 触摸输入：InputEventScreenTouch / InputEventScreenDrag 拖拽出牌；按下选中、拖动跟手、松手判定 self/enemy/all_enemies；非法回手；轻点不打出；悬停仅桌面鼠标。
- 屏幕：横屏 sensor_landscape；canvas_items+expand；mobile 渲染；安全区边距回退。
- 存档：user://saves/save.json。
- 系统返回键映射 ESC。
- APK：export_presets.cfg 增加 Android 预设，输出 build/android/SpellDeckBattle.apk（arm64-v8a，debug 签名可测试）；包含 data/*.csv 与已导入 res://art/；排除 docs/build/临时文件。
- 不新增核心脚本/场景；核心脚本/场景仍5个，数据CSV仍4个。

## v1.8 补充（触屏 / 路径 / 存档 / 导出）
- 触屏：保留桌面鼠标拖拽；新增 InputEventScreenTouch/InputEventScreenDrag（按下选中、拖动跟手、松手判定 self/enemy/all_enemies、非法回手、轻点不打出、动画不阻塞触摸；悬停仅桌面鼠标生效）。
- 触屏合成/真机：手势触摸卡牌只由 Battle._input 统一处理；GUI 按钮/卡牌/商店/事件/地图/暂停遮罩仍可点按。
- 路径：Android 图片读取跳过 exe 同级，优先级 user://art/ → res://art/（已导入/打包） → 程序化占位；res:// 原始 PNG 未导入时按字节解码，缺图/坏图回退不报错。
- 项目设置：横屏 sensor_landscape（display/window/handheld/orientation=4）；拉伸 canvas_items + expand；移动端渲染 mobile；quit_on_go_back=false 由脚本处理返回键。
- 安全区：读取 DisplayServer 安全区并换算为设计坐标边距，把边角控件向内收；无安全区信息/桌面环境回退为 0。
- 存档：Android 固定 user://saves/save.json（跳过 exe 同级路径与旧版 user://save.json），不申请外部存储权限。
- 导出：导出前执行 --import；APK 输出 build/android/SpellDeckBattle.apk（arm64-v8a，debug 签名）；include_filter 含 data/*.csv 与已导入 res://art/；排除 docs/build/临时/测试文件。
