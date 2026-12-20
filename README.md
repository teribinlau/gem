# 《像素卡砖铺》（*Pixel Slab Shop*）

> 复古 TCG 鉴宝、老卡修复与评级装裱模拟经营游戏  
> 灵感拆解自《像素宝石铺》，核心视觉奇观为 **3D 实时像素全息评级砖（Real-Time 3D Pixel Holo Slab）**，采用 **Godot 4.3 + TapTap制造（UrhoX + Lua 5.4）双架构共享 JSON 数据驱动**。

## 当前进度：Phase 1 + Phase 2（完整核心日循环可玩闭环）已完成

### Phase 1：视觉奇观与双引擎核心
- **3D 实时像素全息评级砖（Godot 4.3）**：`180×220` 低分渲染 + 最近邻放大 + 1px 外轮廓描边 + 切空间全息视差衍射 + 8/10/12 阶硬量化色板 + 桌面动态彩虹焦散光斑
- **4 种物理砖型**：`35pt_standard`、`130pt_relic`、`booklet_double`、`autograph_slab`
- **博物馆展示卡原型**：一键切换 30 张原创卡与 12 款卡砖蓝图、战损→一键复原动画、导出博物馆展示卡 PNG

### Phase 2：核心鉴宝、盲包赌石、双模式修复与四维盲揭评级闭环
- **主店铺入口（`main_hub.tscn`）**：今日 6 位客牌翻牌接客（含绿/黄/灰**订单库存预检标**）、鉴卡工具/手感设备直购、店铺升档、双模式切换与蓝牙节奏校准
- **多工具鉴宝砍价工作台（`appraisal_counter.tscn` + `lens_inspect.gdshader`）**：40x 放大镜（玫瑰网点/糊网点）、斜角侧光（折痕/打印线/灰渍）、365nm 紫外灯（荧光暗标/蓝笔补边死黑块）、初版比色卡、居中标尺、黑芯透光台与 0.01g 电子秤；支持「识破！」印章砍价与拆穿假货赚声望
- **古董盲包称重与撕包开盒（`pack_rip_scene.tscn`）**：3 包混排（真重包 / 轻包 / 热风枪重封假包），紫光查封口胶痕 + 电子秤挑重包 + 拖条撕银箔揭晓压轴出货
- **双模式修复工坊（`craft_workshop.tscn`）**：左侧实时 3D 卡砖瑕疵随操作消退，右侧支持 **节奏音游模式（EX 可冲 BL-10）** 与 **舒缓滑条模式（零门槛稳拿高分）** 自由切换，并内置蓝图锁定与 `Altered` 修毁风险预估
- **四维盲揭评级仪式（`grading_reveal.tscn`）**：顺序翻揭 `CTR / CRN / EDG / SRF`，`BL-10 PRISTINE` 黑金满十演出 + 实时 `POP 1` 存世追踪
- **工业级筛选仓库（`vault_view.tscn`）**：Day 1 内置状态/阵营筛选与估价/评分/最新排序，直连修评、展卡与出售
- **TapTap制造（UrhoX + Lua 5.4）同步核心**：新增 `appraisal_engine.lua`、`craft_session.lua` 与全套数值一致性测试

## 仓库结构

```text
gem/
├── docs/                           # 01-06 全套拆解报告、企划书、卡牌表、数值平衡、首章剧本与双架构蓝图
├── data/                           # 单一事实源：4 份双引擎共用 JSON 主数据表
├── scripts/
│   ├── sync_data.py                # 同步并校验 data/ -> godot_client/data/ & taptap_lua_client/data/
│   └── generate_pixel_textures.py  # 程序化像素全息 LUT / 衍射图案 / 磨损图 / 4 阵营卡面 / 密封盲包生成器
├── godot_client/                   # Godot 4.3+ 主工程
│   ├── project.godot               # 主场景：res://scenes/main_hub.tscn
│   ├── autoload/                   # DataRegistry + GameState（全局状态与 JSON 存档）
│   ├── core/                       # Valuation / GradingEngine / PackWeigher / AppraisalEngine / CraftSession
│   ├── shaders/                    # 全息卡面 / 亚克力砖 / 彩虹焦散 / 1px轮廓 / 7模式鉴真镜片 Shader
│   ├── scenes/                     # MainHub / AppraisalCounter / PackRip / CraftWorkshop / GradingReveal / Vault / Showcase
│   └── tests/                      # test_core.gd (Phase 1) + test_phase2.gd (Phase 2)
└── taptap_lua_client/              # TapTap制造（UrhoX + Lua 5.4）同步核心壳
    ├── scripts/                    # 无 C 依赖 JSON 解码器 + DataLoader + 5 大纯函数核心模块
    ├── shaders/                    # UrhoX GLSL 全息像素砖着色器移植
    └── tests/test_core.lua         # Lua 5.4 Phase 1 + Phase 2 自动化一致性测试
```

## 快速启动与验证

### 1. 在 Godot 4.3+ 中游玩
1. 使用 **Godot 4.3+** 导入 `godot_client/project.godot`
2. 按 `F5` 进入 `res://scenes/main_hub.tscn` 体验完整日循环

### 2. 命令行自动化验证
```bash
python3 scripts/sync_data.py --check
(cd taptap_lua_client && lua5.4 tests/test_core.lua)
godot4 --headless --path godot_client --script res://tests/test_core.gd
godot4 --headless --path godot_client --script res://tests/test_phase2.gd
```

## 文档导航

1. [01-像素宝石铺深度分析报告.md](docs/01-像素宝石铺深度分析报告.md)
2. [02-像素卡砖铺_TCG游戏设计企划书.md](docs/02-像素卡砖铺_TCG游戏设计企划书.md)
3. [03-首批30张原创卡牌与破绽配置表.md](docs/03-首批30张原创卡牌与破绽配置表.md)
4. [04-经济数值平衡试算与防崩塌模型.md](docs/04-经济数值平衡试算与防崩塌模型.md)
5. [05-首章3天新手引导与NPC对话剧本.md](docs/05-首章3天新手引导与NPC对话剧本.md)
6. [06-Godot4与TapTap制造双架构技术蓝图.md](docs/06-Godot4与TapTap制造双架构技术蓝图.md)
