# 《像素卡砖铺》（*Pixel Slab Shop*）

> 复古 TCG 鉴宝、老卡修复与评级装裱模拟经营游戏  
> 灵感拆解自《像素宝石铺》，核心视觉奇观为 **3D 实时像素全息评级砖（Real-Time 3D Pixel Holo Slab）**，采用 **Godot 4.3 + TapTap制造（UrhoX + Lua 5.4）双架构共享 JSON 数据驱动**。

## 当前进度：Phase 1（视觉奇观与双引擎共享核心）已完成

- ✅ **3D 实时像素全息评级砖（Godot 4.3）**：`180×220` 低分渲染 + 最近邻整数放大 + 1px 外轮廓描边 + 切空间全息视差衍射 + 8/10/12 阶硬量化色板 + 桌面动态彩虹焦散光斑
- ✅ **4 种物理砖型**：`35pt_standard`、`130pt_relic`（厚卡金属镶嵌）、`booklet_double`（双开折页）、`autograph_slab`（画师金漆亲签）
- ✅ **博物馆展示卡原型**：一键切换 30 张原创卡牌与 12 款卡砖蓝图、实时拖拉油雾/折痕/白边/抛光复原预览、一键导出展示卡 PNG
- ✅ **双引擎共享 JSON 数据与数值一致性**：Godot 4.3 GDScript 与 TapTap制造 Lua 5.4 纯函数核心 1:1 对齐并已通过自动化测试

## 仓库结构

```text
gem/
├── docs/                           # 01-06 全套拆解报告、企划书、卡牌表、数值平衡、首章剧本与双架构蓝图
├── data/                           # 单一事实源：4 份双引擎共用 JSON 主数据表
├── scripts/
│   ├── sync_data.py                # 同步并校验 data/ -> godot_client/data/ & taptap_lua_client/data/
│   └── generate_pixel_textures.py  # 程序化像素全息 LUT / 衍射图案 / 磨损图 / 4 阵营像素卡面生成器
├── godot_client/                   # Godot 4.3+ 主工程
│   ├── project.godot
│   ├── autoload/data_registry.gd   # 统一 JSON 数据加载器
│   ├── core/                       # Valuation / GradingEngine / PackWeigher 纯函数核心
│   ├── shaders/                    # 4 套像素全息/亚克力/彩虹焦散/1px轮廓 Shader
│   ├── scenes/                     # SlabRig 3D 卡砖 + ShowcaseDemo 博物馆展示卡主场景
│   └── tests/test_core.gd          # Godot 4.3 无头自动化测试
└── taptap_lua_client/              # TapTap制造（UrhoX + Lua 5.4）同步核心壳
    ├── scripts/                    # 无 C 依赖 JSON 解码器 + DataLoader + 纯函数核心
    ├── shaders/                    # UrhoX GLSL 全息像素砖着色器移植
    └── tests/test_core.lua         # Lua 5.4 自动化一致性测试
```

## 快速启动与验证

### 1. 在 Godot 4.3+ 中运行 Phase 1 博物馆全息砖 Demo
1. 使用 **Godot 4.3+** 导入 `godot_client/project.godot`
2. 按 `F5` 运行主场景 `res://scenes/showcase_demo.tscn`
3. 拖动左侧 3D 评级砖赏光，切换 30 张卡与 12 款蓝图，测试「模拟战损老卡 → 一键复原演示 → 导出博物馆展示卡 PNG」

### 2. 命令行自动化验证（数据 + Lua 5.4 + Godot 4.3 无头测试）
```bash
# 校验双引擎 JSON 镜像一致性与外键完整性
python3 scripts/sync_data.py --check

# 运行 TapTap制造 Lua 5.4 核心数值测试
(cd taptap_lua_client && lua5.4 tests/test_core.lua)

# 运行 Godot 4.3 无头自动化测试
godot4 --headless --path godot_client --script res://tests/test_core.gd
```

## 文档导航

1. [01-像素宝石铺深度分析报告.md](docs/01-像素宝石铺深度分析报告.md)
2. [02-像素卡砖铺_TCG游戏设计企划书.md](docs/02-像素卡砖铺_TCG游戏设计企划书.md)
3. [03-首批30张原创卡牌与破绽配置表.md](docs/03-首批30张原创卡牌与破绽配置表.md)
4. [04-经济数值平衡试算与防崩塌模型.md](docs/04-经济数值平衡试算与防崩塌模型.md)
5. [05-首章3天新手引导与NPC对话剧本.md](docs/05-首章3天新手引导与NPC对话剧本.md)
6. [06-Godot4与TapTap制造双架构技术蓝图.md](docs/06-Godot4与TapTap制造双架构技术蓝图.md)
