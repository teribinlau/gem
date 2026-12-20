# 《像素卡砖铺》（*Pixel Slab Shop*）

> 复古 TCG 鉴宝、老卡修复、盲包赌石、金色大厅拍卖与二楼博物馆模拟经营游戏  
> 灵感拆解自《像素宝石铺》，核心视觉奇观为 **3D 实时像素全息评级砖（Real-Time 3D Pixel Holo Slab）**，采用 **Godot 4.3 + TapTap制造（UrhoX + Lua 5.4）+ 零依赖 HTML5 网页试玩版三端共享 JSON 数据驱动**。

## 当前版本：`v1.2.0-playable`（三端可玩 + 像素中文字体 + 全 7 日剧情与立绘）

### `v1.2.0` 新增亮点
- **零豆腐块 16px 像素中文字体**：内嵌 GNU Unifont 15.1.01（`godot_client/assets/fonts/unifont_pixel.otf`，SIL OFL 1.1 / GPLv2+ 字体嵌入例外）并配置全局 `gui/theme/custom_font`，跨 Windows/macOS/Linux/Web 像素中文清晰显示
- **7 位镇民专属 `48×48` 像素立绘 + 扩充 Day 1–7 完整 10 段剧情**：为小栗、林薇、周明、老吴、陈老爷子、阿凯、苏白绘制专属像素立绘，扩充 Day 4–7 中后期主线（阿凯 130pt 厚卡委托、林薇网点打假、周六苍焰龙夜拍、陈老爷子二楼展厅剪彩解锁 `SLAB-010`），对话界面接入立绘框、打字机逐字展开、快捷键跳过与选项奖励标签
- **拍卖厅、博物馆、星尘池与仓库交互升级**：拍卖台新增实卡展台图、落槌进度条、仓库一键「送拍」预选与成交播报防覆盖；博物馆新增展品缩略图、`★契合特展` 标识与掌柜月卡预览开关；星尘蓝图池新增蓝图色块预览与一键设为工坊默认蓝图
- **TapTap制造 UrhoX + Lua 5.4 全量控制器与可玩终端版**：新增与 Godot 1:1 逻辑对拍的 `game_controller.lua`、驱动 `pixel_holo_slab_urhox.glsl` 实时着色器与触控/陀螺仪倾角的 `urhox_slab_controller.lua`，以及可离线运行 7 日实况演练/交互游玩的 `play_cli.lua`
- **零依赖离线 HTML5 网页试玩版（`web_demo/index.html`）**：由 `scripts/build_web_demo.py` 单文件打包 5 份规范 JSON、30 张专属像素卡面、7 张 NPC 立绘与 2 款复古盲包（总计 ~192 KB），支持 3D 倾角全息砖展示与 PNG 导出、UV 热点鉴卡、称重撕包、节奏/滑条修卡、一键跳落槌拍卖、星尘抽蓝图、博物馆布展与 WebAudio 复古音效
- **永久 13 场景 Autoload 冒烟测试纳入 CI**：新增 `godot_client/tests/test_autoload_smoke.tscn` 并在 `.github/workflows/ci.yml` 中端到端校验数据镜像、Lua 5.4、Web Demo 与全部 Godot 4.3 测试套件

### 核心亮点（`v1.0`–`v1.1`）
- **3D 实时像素全息评级砖 + 动态 128×32 像素评级铭牌**：`180×220` 低分渲染 + 最近邻整数放大 + 1px 外轮廓 + 切空间全息视差衍射 + 8/10/12 阶硬量化色板 + 桌面动态彩虹焦散；砖顶动态生成含 `PGS` 徽标、编号、2x 像素评分、1px 条码与 `P1` POP 1 金标的铭牌贴图
- **30 张独立差异化像素卡面（`by_id/<card_id>.png`）**：按 6 大时代边框、130pt 金属镶嵌窗及 4 张圣杯孤品专属图腾生成
- **空间热点鉴宝扫查 + 7 工具圆镜 Shader**：镜片需扫过破绽热点（受「鹰眼」技能增益），内置「辅助全卡快扫」无障碍选项
- **工坊蓝图门控 + BPM 实时鼓点 + 蓝牙校准 + 大师精修台 + 手艺树 + Save v3 自动读档 + 周明铅笔字支线**

## 快速启动与全量自动化验证

### 1. 直接在浏览器中零依赖试玩
双击打开仓库中的 [`web_demo/index.html`](web_demo/index.html) 即可离线游玩完整循环（支持 `localStorage` Save v3 存档与海报 PNG 导出）。

### 2. 在 Godot 4.3+ 中运行完整 3D Shader 版本
1. 打开 **Godot 4.3+** 并导入 `godot_client/project.godot`
2. 按 `F5` 进入 `res://scenes/main_hub.tscn`

### 3. 在终端中体验 TapTap制造 Lua 5.4 版本
```bash
(cd taptap_lua_client && lua5.4 play_cli.lua --demo)   # 七日全自动演练
(cd taptap_lua_client && lua5.4 play_cli.lua)          # 交互式终端游玩
```

### 4. 命令行一键全量验证（与 GitHub CI 完全一致）
```bash
python3 scripts/sync_data.py --check
(cd taptap_lua_client && lua5.4 tests/test_core.lua && lua5.4 play_cli.lua --demo)
python3 scripts/build_web_demo.py
godot4 --headless --path godot_client --import --quit
godot4 --headless --path godot_client --script res://tests/test_core.gd
godot4 --headless --path godot_client --script res://tests/test_phase2.gd
godot4 --headless --path godot_client --script res://tests/test_phase3_4.gd
godot4 --headless --path godot_client --script res://tests/test_polish.gd
godot4 --headless --path godot_client res://tests/test_autoload_smoke.tscn --quit-after 25
```

## 文档导航

1. [01-像素宝石铺深度分析报告.md](docs/01-像素宝石铺深度分析报告.md)
2. [02-像素卡砖铺_TCG游戏设计企划书.md](docs/02-像素卡砖铺_TCG游戏设计企划书.md)
3. [03-首批30张原创卡牌与破绽配置表.md](docs/03-首批30张原创卡牌与破绽配置表.md)
4. [04-经济数值平衡试算与防崩塌模型.md](docs/04-经济数值平衡试算与防崩塌模型.md)
5. [05-首章3天新手引导与NPC对话剧本.md](docs/05-首章3天新手引导与NPC对话剧本.md)
6. [06-Godot4与TapTap制造双架构技术蓝图.md](docs/06-Godot4与TapTap制造双架构技术蓝图.md)
7. [taptap_lua_client/README_TAPTAP.md](taptap_lua_client/README_TAPTAP.md)
