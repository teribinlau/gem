# 《像素卡砖铺》（*Pixel Slab Shop*）

> 复古 TCG 鉴宝、老卡修复、盲包赌石、金色大厅拍卖与二楼博物馆模拟经营游戏  
> 灵感拆解自《像素宝石铺》，核心视觉奇观为 **3D 实时像素全息评级砖（Real-Time 3D Pixel Holo Slab）**，采用 **Godot 4.3 + TapTap制造（UrhoX + Lua 5.4）双架构共享 JSON 数据驱动**。

## 全部 4 个阶段（MVP v1.0.0）已全部完成

### Phase 1 · 视觉奇观与双引擎核心
- **3D 实时像素全息评级砖（Godot 4.3）**：`180×220` 低分渲染 + 最近邻整数放大 + 1px 外轮廓描边 + 切空间全息视差衍射 + 8/10/12 阶硬量化色板 + 桌面动态彩虹焦散光斑
- **4 种物理砖型**：`35pt_standard`、`130pt_relic`、`booklet_double`、`autograph_slab`
- **博物馆展示卡原型**：切换 30 张原创卡与 12 款卡砖蓝图、战损→一键复原动画、导出 PNG

### Phase 2 · 核心鉴宝、盲包赌石、双模式修复与盲揭评级
- **主店铺入口（`main_hub.tscn`）**：今日 6 位客牌（含绿/黄/灰**订单库存预检标**）、鉴卡工具/手感设备直购、升档、双模式切换与蓝牙节奏校准
- **多工具鉴宝砍价台（`appraisal_counter.tscn` + `lens_inspect.gdshader`）**：7 工具实时圆镜 Shader + 「识破！」印章砍价 + 拆穿假货赚声望
- **古董盲包称重撕包（`pack_rip_scene.tscn`）**：紫光查重封胶痕 + `0.01g` 电子秤挑重包 + 拖条撕银箔 5 连翻牌出货
- **双模式修复工坊（`craft_workshop.tscn`）**：左侧实时 3D `SlabRig` 随命中消退瑕疵 + 节奏音游（EX 可冲 `BL-10`）/ 舒缓滑条双模式 + 蓝图锁定与 `Altered` 风险预估
- **四维盲揭评级（`grading_reveal.tscn`）**：顺序翻揭 `CTR / CRN / EDG / SRF` + `BL-10 PRISTINE` 黑金满十 + 实时 `POP 1` 追踪
- **多维筛选仓库（`vault_view.tscn`）**：Day 1 内置状态/阵营筛选与估价/评分/最新排序

### Phase 3 · 资本节拍、抽卡、装裱展墙与首章剧情
- **周度卡价行情板（`MarketEngine`）**：每周一自动刷新 2 条热点新闻实时影响全游戏估值
- **金色大厅拍卖会（`auction_hall.tscn`）**：支持 `1x/2x/4x` 倍速、心理上限代理加价、**一键跳至落槌**，以及送拍自家高分砖给 AI 富豪竞拍
- **星尘引航蓝图池（`stardust_gacha.tscn`）**：抽外观不抽数值，120 抽硬保底，完全公示本命孤品卡获取途径
- **图鉴殿堂与主题装裱展墙（`collection_wall.tscn`）**：带「仅看未收集」筛选；挂墙 3 张同阵营卡砖激活共鸣并提升订单小费
- **首章 Day 1–3 反 AI 味 NPC 剧情（`dialogue_overlay.tscn` + `data/dialogues_day1_3.json`）**：6 段剧情事件、7 位核心 NPC 好感与蓝图奖励

### Phase 4 · 音效合成、博物馆四季特展、成就与 TapTap制造完整入口
- **零依赖程序化像素音效（`autoload/audio_synth.gd`）**：点击、「识破！」砸印、节拍命中、落槌与 `BL-10` 三和弦，headless 自动静音
- **二楼博物馆与 6 大季节节日（`museum_hall.tscn`）**：60 天四季轮换特展门票收入、8 项铜银金成就领星尘券与匠心点、3 档起学徒每日自动批处理
- **TapTap制造 UrhoX + Lua 5.4 完整核心入口（`taptap_lua_client/`）**：`scripts/main.lua` + 9 大纯函数模块 + UrhoX GLSL 着色器 + [集成说明](taptap_lua_client/README_TAPTAP.md)

## 快速启动与全量自动化验证

### 在 Godot 4.3+ 中直接游玩
1. 打开 **Godot 4.3+** 并导入 `godot_client/project.godot`
2. 按 `F5` 进入 `res://scenes/main_hub.tscn`（底部导航直达全部 8 大主功能模块）

### 命令行一键校验
```bash
python3 scripts/sync_data.py --check
(cd taptap_lua_client && lua5.4 tests/test_core.lua)
godot4 --headless --path godot_client --script res://tests/test_core.gd
godot4 --headless --path godot_client --script res://tests/test_phase2.gd
godot4 --headless --path godot_client --script res://tests/test_phase3_4.gd
```

## 文档导航

1. [01-像素宝石铺深度分析报告.md](docs/01-像素宝石铺深度分析报告.md)
2. [02-像素卡砖铺_TCG游戏设计企划书.md](docs/02-像素卡砖铺_TCG游戏设计企划书.md)
3. [03-首批30张原创卡牌与破绽配置表.md](docs/03-首批30张原创卡牌与破绽配置表.md)
4. [04-经济数值平衡试算与防崩塌模型.md](docs/04-经济数值平衡试算与防崩塌模型.md)
5. [05-首章3天新手引导与NPC对话剧本.md](docs/05-首章3天新手引导与NPC对话剧本.md)
6. [06-Godot4与TapTap制造双架构技术蓝图.md](docs/06-Godot4与TapTap制造双架构技术蓝图.md)
