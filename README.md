# 《像素卡砖铺》（*Pixel Slab Shop*）

> 复古 TCG 鉴宝、老卡修复与评级装裱模拟经营游戏  
> 灵感拆解自《像素宝石铺》，核心视觉奇观为 **3D 实时像素全息评级砖（Real-Time 3D Pixel Holo Slab）**，采用 **Godot 4 + TapTap制造（UrhoX + Lua 5.4）双架构共享 JSON 数据驱动**。

## 仓库结构

```text
gem/
├── docs/                  # 市场拆解、企划书、卡牌表、数值平衡、首章剧本与双引擎架构文档
├── data/                  # 双引擎共用 JSON 主数据表（单一事实源）
│   ├── cards_mvp30.json       # 首批 30 张原创《秘境纪元》卡牌
│   ├── defects_catalog.json   # 7 工具 × 17 类真实物理瑕疵与假卡破绽
│   ├── slab_blueprints.json   # 12 款卡砖封装蓝图与共鸣配置
│   └── economy_tables.json    # 1-5 档经济、评级指数乘数、盲包称重 EV 与手感家具
├── godot_client/          # Phase 1+: Godot 4.3+ 主工程（3D 像素全息砖 Shader Demo）
└── taptap_lua_client/     # Phase 1+: TapTap制造（UrhoX + Lua 5.4）同步数据与核心逻辑壳
```

## 文档导航

1. [01-像素宝石铺深度分析报告.md](docs/01-像素宝石铺深度分析报告.md)
2. [02-像素卡砖铺_TCG游戏设计企划书.md](docs/02-像素卡砖铺_TCG游戏设计企划书.md)
3. [03-首批30张原创卡牌与破绽配置表.md](docs/03-首批30张原创卡牌与破绽配置表.md)
4. [04-经济数值平衡试算与防崩塌模型.md](docs/04-经济数值平衡试算与防崩塌模型.md)
5. [05-首章3天新手引导与NPC对话剧本.md](docs/05-首章3天新手引导与NPC对话剧本.md)
6. [06-Godot4与TapTap制造双架构技术蓝图.md](docs/06-Godot4与TapTap制造双架构技术蓝图.md)
