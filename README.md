# 《像素卡砖铺》（*Pixel Slab Shop*）

> 复古 TCG 鉴宝、老卡修复、盲包赌石、金色大厅拍卖与二楼博物馆模拟经营游戏  
> 灵感拆解自《像素宝石铺》，核心视觉奇观为 **3D 实时像素全息评级砖（Real-Time 3D Pixel Holo Slab）**，采用 **Godot 4.3 + TapTap制造（UrhoX + Lua 5.4）双架构共享 JSON 数据驱动**。

## 当前版本：`v1.1.0-polish`（Phase 1–4 MVP + 深度打磨完成）

### 核心亮点与 `v1.1.0` 新增优化
- **3D 实时像素全息评级砖 + 动态 128×32 像素评级铭牌**：`180×220` 低分渲染 + 最近邻整数放大 + 1px 外轮廓 + 切空间全息视差衍射 + 8/10/12 阶硬量化色板 + 桌面动态彩虹焦散；3D 砖顶实时生成含 `PGS` 徽标、年份编号、2x 像素评分、1px 条形码与 `P1` POP 1 金标的铭牌贴图
- **30 张独立差异化像素卡面（`by_id/<card_id>.png`）**：按 6 大时代边框（1996 羊皮纸 / 1999 古铜星云 / 2003 银边铆钉 / 2008 无框全图 / 2016 24K 金框 / 2024 暗黑幻彩）、130pt 金属镶嵌窗及 4 张孤品专属图腾（幽蓝错色火焰龙、1997 冠军圣盾、1995 CMYK 色标样卡、1/1 原初之戒）生成
- **空间热点鉴宝扫查 + 7 工具圆镜 Shader**：镜片需实际扫过卡片破绽热点（左下蓝笔补边、斜向折痕、四角磕碰、中央黑芯/水印，受「火眼」手艺树增益），附带「辅助全卡快扫」无障碍按钮
- **工坊蓝图门控 + BPM 实时鼓点 + 蓝牙校准 + 大师精修台**：严格校验已解锁蓝图、将 `audio_offset_ms` 接入判定窗口、按蓝图 `rhythm_bpm` 驱动节拍鼓点与命中闪光，并提供「资深修复师精修台」兜底直达 `10.0 / BL-10`
- **手艺树、自动读档 Save v3、周明支线与镇民档案**：启动自动读档 + 重开新档、消耗匠心点升级稳手/韵律/火眼/人脉、首张 `BL-10` 成就自动解锁 `SLAB-012`、未领成就红点提示、周明铅笔字烈焰龙支线与 NPC 好感纪念签绘砖
- **TapTap制造 UrhoX + Lua 5.4 完整闭环 + GitHub Actions CI**：补齐无 C 依赖 `json.encode` 与适配 TDS `clientCloud` 的 `save_manager.lua`（Save v3），并配置 `.github/workflows/ci.yml` 自动校验三端数据、Lua 5.4 与全部 Godot 4.3 无头测试

## 快速启动与全量自动化验证

### 在 Godot 4.3+ 中直接游玩
1. 打开 **Godot 4.3+** 并导入 `godot_client/project.godot`
2. 按 `F5` 进入 `res://scenes/main_hub.tscn`（底部导航直达 8 大主功能模块，启动自动读取本地存档）

### 命令行一键校验
```bash
python3 scripts/sync_data.py --check
(cd taptap_lua_client && lua5.4 tests/test_core.lua)
godot4 --headless --path godot_client --script res://tests/test_core.gd
godot4 --headless --path godot_client --script res://tests/test_phase2.gd
godot4 --headless --path godot_client --script res://tests/test_phase3_4.gd
godot4 --headless --path godot_client --script res://tests/test_polish.gd
```

## 文档导航

1. [01-像素宝石铺深度分析报告.md](docs/01-像素宝石铺深度分析报告.md)
2. [02-像素卡砖铺_TCG游戏设计企划书.md](docs/02-像素卡砖铺_TCG游戏设计企划书.md)
3. [03-首批30张原创卡牌与破绽配置表.md](docs/03-首批30张原创卡牌与破绽配置表.md)
4. [04-经济数值平衡试算与防崩塌模型.md](docs/04-经济数值平衡试算与防崩塌模型.md)
5. [05-首章3天新手引导与NPC对话剧本.md](docs/05-首章3天新手引导与NPC对话剧本.md)
6. [06-Godot4与TapTap制造双架构技术蓝图.md](docs/06-Godot4与TapTap制造双架构技术蓝图.md)
7. [taptap_lua_client/README_TAPTAP.md](taptap_lua_client/README_TAPTAP.md)
