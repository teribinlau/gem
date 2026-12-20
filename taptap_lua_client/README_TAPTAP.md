# TapTap制造（UrhoX + Lua 5.4）集成说明

本目录是《像素卡砖铺》（*Pixel Slab Shop*）的 **TapTap制造 / UrhoX + Lua 5.4** 同步核心工程壳，与 `godot_client/` 共用同一份 `data/*.json` 主数据表（单一事实源，可通过 `python3 scripts/sync_data.py --check` 校验字节级一致）。

## 目录结构

```text
taptap_lua_client/
├── data/                         # 5 份同步自根目录 data/ 的 JSON 主表
├── shaders/
│   └── pixel_holo_slab_urhox.glsl  # UrhoX GLSL 版 3D 实时像素全息卡牌着色器
├── scripts/
│   ├── main.lua                  # 统一初始化入口（加载 5 份 JSON + 9 大纯函数核心）
│   ├── data_loader.lua           # 共享 JSON 加载器
│   ├── lib/json.lua              # 无 C 依赖纯 Lua 5.4 JSON 解码器
│   └── core/                     # 与 godot_client/core/ 1:1 数值一致的 9 大核心模块
│       ├── valuation.lua
│       ├── grading_engine.lua
│       ├── pack_weigher.lua
│       ├── appraisal_engine.lua
│       ├── craft_session.lua
│       ├── market_engine.lua
│       ├── auction_engine.lua
│       ├── gacha_display.lua
│       └── museum_festival.lua
└── tests/
    └── test_core.lua             # Phase 1-4 全量一致性自动化测试
```

## 本地测试

```bash
cd taptap_lua_client
lua5.4 tests/test_core.lua
```

## 接入 TapTap制造 / TDS 建议
1. 将 `data/`、`scripts/` 与 `shaders/pixel_holo_slab_urhox.glsl` 导入 UrhoX 工程资源目录。
2. 云存档直接序列化 `PixelSlabApp.state`（`save_version = 2`）至 TDS `clientCloud`。
3. 商业化建议：仅接自愿激励广告，首发即上架免广告月卡，严禁接客强制弹窗广告。
