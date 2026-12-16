# 《像素卡砖铺》Godot 4 & TapTap制造（UrhoX + Lua 5.4）双架构技术蓝图

> **定位**：工程落地前技术架构总纲（Pre-Code Architecture Spec）。  
> **核心策略**：**「数据与规则 100% 引擎无关（Data-Driven JSON）+ 核心视觉 Shader 精准双端映射」**，既保证在 **Godot 4** 中自由雕琢跨平台精品（Steam / iOS / Android），也能在需要抢跑 TapTap 流量时平滑落地 **TapTap制造（UrhoX + Lua 5.4 + TDS）**。

---

## 一、双引擎选型决策矩阵与推荐推进策略

| 技术维度 | **路线 A：Godot 4（GDScript + GLSL）** | **路线 B：TapTap制造（UrhoX + Lua 5.4 + TDS）** |
| :--- | :--- | :--- |
| **3D 像素全息 Shader 自由度** | **★★★★★（绝对优势）**：`SubViewport` 低分渲染 + 多通道自定义 `Spatial/CanvasItem Shader` + 后处理轮廓零限制，且正是爆款「像素宝石」画风的发源引擎 | **★★★☆☆（受限需验证）**：底层 Urho3D 支持 `RenderPath` 与自定义 GLSL，但平台打包流程对自定义着色器与积分消耗的边界文档未明，需先做最小着色器探针验证 |
| **多平台发行能力** | **★★★★★**：原生导出 Steam（Win/Mac/Linux）、iOS、Android、Web（WASM 试玩） | **★★★☆☆**：强绑定 TapTap 生态（移动端 + WASM 预览为主），转 Steam 需重写 |
| **平台服务与上线速度** | 需自行对接云存档 / TapSDK / 聚合广告 / 支付（多约 5–7 天工程量） | **★★★★★**：开箱即用 TDS 云存档（`clientCloud`）、成就、排行、激励广告与社区导流，已验证 16 天上线 |
| **本地开发与 Git 协同** | **★★★★★**：纯文本 `.tscn/.tres/.gd` 文件，与当前 GitHub 仓库 `teribinlau/gem` 完美契合 | **★★★☆☆**：偏平台内 AI IDE 协作，需按开源规范导出 Lua 工程同步 Git |

### 推荐的双轨工程策略
1. **数据层彻底解耦**：所有卡牌（`cards_mvp30.json`）、破绽（`defects_catalog.json`）、蓝图（`slab_blueprints.json`）、经济（`economy_tables.json`）与对话脚本均以标准 **UTF-8 JSON** 存放在仓库 `data/` 目录——**Godot 4 与 Lua 5.4 直接共用同一份数据源，零手工同步成本**。
2. **核心玩法与数值公式做成「纯函数规格」**：估价公式、称重正态抽样、四维评级结算、砍价耐心扣减均严格遵循无状态输入输出契约，确保两套引擎跑出 100% 一致的平衡手感。
3. **Phase 1 建议先在 Godot 4 做出「3D 像素全息评级砖」标杆 Shader**（3–4 天即可出可录屏发 B站/TapTap 预热的爆款素材），再依据目标渠道决定：**精品买断/双端全发 → 坚持 Godot 4**；**主打 TapTap 免费激励广告极速抢跑 → 将 JSON + Shader 思路迁移至 TapTap制造**。

---

## 二、核心视觉奇观：3D 像素全息评级砖双引擎渲染架构

这是整款游戏的灵魂护城河。下面给出两套引擎都能严格复现的 **6 步实时渲染管线**：

```mermaid
flowchart LR
    P1["Pass 1：3D 卡砖低分渲染 180x240"] --> P2["Pass 2：多层视差全息衍射 Shader"]
    P2 --> P3["Pass 3：8-12 阶硬量化像素色板"]
    P3 --> P4["Pass 4：物理瑕疵融合与顶点星芒"]
    P4 --> P5["Pass 5：1px 深色轮廓与彩虹焦散"]
    P5 --> P6["Pass 6：最近邻整数放大输出"]
```

*(注：实现时严禁开启 MSAA、FXAA、TAA 或 Texture Bilinear Filtering，确保每一像素都如手工点绘般锐利。)*

### 核心全息衍射与硬量化 Shader 数学公式（Godot 4 `gdshader` / UrhoX `GLSL` 通用核心）

1. **视差紫外偏移（表现亚克力砖壳与内卡纸之间的物理深度）**：
   设切空间视线方向为 $\vec{V}_{ts} = (V_x, V_y, V_z)$，内卡深度偏移常量 $d = 0.035$（`130pt` 厚砖取 $d = 0.070$）：
   $$\vec{uv}_{\text{card}} = \vec{uv} - \frac{\vec{V}_{ts}.xy}{\max(V_z, 0.25)} \cdot d$$
2. **全息光谱相位计算（支持 8 种闪膜图案切换）**：
   采样衍射噪波/图案图 $P(\vec{uv}_{\text{card}})$（如星云涡旋、碎钻冰裂、斜纹光栅），结合视角点积 $\theta = \vec{N} \cdot \vec{V}$ 与倾斜方位角 $\phi = \text{atan2}(V_y, V_x)$：
   $$h = \text{fract}\Big( P(\vec{uv}_{\text{card}}) \cdot k_{\text{freq}} + \theta \cdot 1.65 + \frac{\phi}{2\pi} \Big)$$
3. **硬量化彩虹调色板（像素画质感核心秘密！）**：
   不直接使用连续 `HSV → RGB`，而是将相位 $h$ 与亮度 $L$ 离散化为 $S = 10$ 级阶梯，直接用 `NEAREST` 采样 1D 策划定制像素色板贴图（`palette_holo_10step.png`）：
   $$h_q = \frac{\lfloor h \cdot S \rfloor + 0.5}{S}, \quad C_{\text{holo}} = \text{tex1D}(\text{Palette}, h_q)$$
4. **物理瑕疵实时融合（修前有伤，修后逐层消退）**：
   卡面传入 4 个实时 Uniform：`u_grime`（油雾暗度）、`u_crease_depth`（折痕法线扰动强度）、`u_whitening`（边缘破损白边遮罩阈值）、`u_polish`（表面光泽度）。玩家在工坊每打出一个 Perfect 连击，代码实时插值降低 `u_crease_depth` 与 `u_grime` 并抬升 `u_polish`，**肉眼实时见证老卡起死回生**！
5. **1px 像素外轮廓 + 桌面动态彩虹焦散**：
   - 在 `180 × 240` 低分缓冲上做 4 邻域 Alpha 差分检测：只要当前像素 $\alpha = 0$ 且上下左右任一像素 $\alpha > 0.5$，直接涂为 `1px` 深蓝黑描边色（`#141824`）；
   - 桌面地面平面使用简化投影矩阵，按倾斜向量偏移投射一块椭圆形灰影，内部叠加按 $h_q$ 硬量化的 4 阶色块焦散光斑（中心最亮白点）。

### 双引擎实现节点对照

| 渲染模块 | Godot 4 具体实现 | TapTap制造（UrhoX + Lua 5.4）具体实现 |
| :--- | :--- | :--- |
| **低分渲染画布** | `SubViewportContainer` (`stretch = true`, `texture_filter = NEAREST`) 内嵌 `180×240` `SubViewport` | 创建 `Texture2D` RenderTarget (`180×240`, `FILTER_NEAREST`)，挂载独立 `Viewport` 并在 UI `Sprite` 上放大显示 |
| **卡砖 3D 模型** | 轻量 `.glb`（亚克力壳 + 顶标槽 + 内卡平面 + 130pt/Booklet 变体，总面数 < 400 面） | 同套 `.glb`（UrhoX 原生支持 GLB/FBX，通过 `StaticModel` 加载） |
| **倾斜交互** | PC 鼠标位置映射到 `rotation_degrees` (`±22°`)，移动端叠加 `Input.get_gyroscope()` 阻尼滤波 | Lua 监听 `E_TOUCHMOVE` / `E_MOUSEMOVE` + `input:GetJoystick` / 传感器接口驱动 `Node:SetRotation` |
| **紫外灯/放大镜检视** | `CanvasItem` 遮罩圆镜 Shader：紫外模式下仅在圆镜半径 $r$ 内渲染 `uv_layer_tex` 荧光暗标与 `inked_mask` 死黑补边 | 2D UI 镜片 `RenderTarget` 或单张合批 Shader 传入 `u_lens_pos`、`u_lens_radius` 与 `u_tool_mode` |

---

## 三、双端共享数据驱动架构与目录规范

建议在 `teribinlau/gem` 仓库中采用 **核心资产与引擎壳分离** 的目录结构，确保未来无论主攻 Godot 4 还是同步出 TapTap制造版本，数据、美术、音频全部单源维护：

```text
gem/
├── docs/                           # 已就绪：01-06 全套企划、数值与剧本
├── data/                           # 已就绪：双引擎共用 JSON 主数据表（单一事实源）
│   ├── cards_mvp30.json            # 30张卡牌主数据
│   ├── defects_catalog.json        # 7工具 × 17破绽
│   ├── slab_blueprints.json        # 12款卡砖蓝图
│   ├── economy_tables.json         # 经济曲线 / 盲包 EV / 家具增益 / 行情板
│   └── dialogues/                  # 后续拆分的对话 JSON（Day1-3 等）
├── assets_raw/                     # 原始像素美术（Aseprite）、3D 低模（.glb）、OGG 音轨
├── godot_client/                   # 路线 A：Godot 4.3+ 主工程
│   ├── autoload/                   # GameState.gd / DataRegistry.gd / SaveManager.gd / AudioSync.gd
│   ├── shaders/                    # pixel_holo_slab.gdshader / lens_inspect.gdshader / outline_caustic.gdshader
│   ├── scenes/                     # ShopMain / AppraisalCounter / CraftWorkshop / SlabShowcase / AuctionHall
│   └── core/                       # 纯函数算法：Valuation.gd / PackWeigher.gd / GradingEngine.gd
└── taptap_lua_client/              # 路线 B（可选）：TapTap制造 UrhoX + Lua 5.4 工程壳
    ├── Scripts/data_loader.lua     # 读取同一份 data/*.json
    ├── Scripts/core/               # 与 godot_client/core/ 1:1 对应的 Lua 纯函数模块
    └── Shaders/                    # UrhoX GLSL 全息像素砖着色器
```

### 存档数据结构（同时兼容本地 JSON 与 TDS `clientCloud`）
- 采用扁平化、带版本号（`save_version: 1`）的单 JSON 存档树，单份体积控制在 `< 128 KB`（适配云存档限制与秒级同步）：
  - `meta`：`day`、`weekday (1-7)`、`shop_tier (1-5)`、`gold`（用 64 位整数或 `double` 支撑至百亿/万亿增量）、`stardust_tickets`、`craft_points`、`reputation`、`control_mode ("rhythm" | "slider")`、`audio_offset_ms`。
  - `inventory_cards[]`：每张卡实例存 `uid`、`card_id`、`defects[]`、`subgrades {CTR, CRN, EDG, SRF}`、`grade_final`、`is_slabbed`、`blueprint_id`、`is_pop1`、`restored_history[]`。
  - `pop_registry{}`：记录每个 `(card_id, grade)` 的全服/本地存世计数。
  - `collection_unlocked`：图鉴位图、假卡档案、已解锁蓝图、唱片与 NPC 好感/剧情标记位。
  - `display_wall[]`：二次创作装裱框编组数据。

---

## 四、关键难点专项工程方案

### 1. 音游节奏同步 + 舒缓滑条双模式架构
- **音频时钟零漂移**：严禁直接累加帧间隔 `delta` 判定音符！
  - Godot 4 使用 `AudioServer.get_time_since_last_mix() + player.get_playback_position() - AudioServer.get_output_latency() + user_calibration_offset_ms`；
  - 并在设置页提供**「蓝牙耳机节奏校准」**（复刻《像素宝石铺》极获好评的贴心细节）。
- **双模式统一结算接口**：无论玩家选「节奏音游模式」还是「舒缓滑条模式」，最终都输出标准化的 `CraftResult { quality_score: 0.0~1.0, perfect_ratio: 0.0~1.0, overpressure_faults: int }`，下游 `GradingEngine` 完全无感知，维护成本减半。
  - 唯一差异化激励：节奏模式 `quality_score` 上限可达 `1.05`（允许将 `9.5` 潜力项推上 `10.0` 冲黑金满十），滑条模式上限 `0.92`（稳稳拿高分不挫败，想冲黑标可随时切换节奏模式或花金币请大师精修）。

### 2. PixelForge 像素 UI 与 Day 1 工业级检索
- **像素锐利准则**：基准逻辑分辨率建议锁定为 **竖屏 `360 × 640`**（手机单/双拇指操作极佳，PC 侧可居中展示或自适应横屏 `640 × 360` 工作台布局），所有边框 `0px` 圆角、`2px` 内描边、无模糊硬阴影，使用开源中文像素字体（如 *Zpix / Fusion Pixel Font 12px*）。
- **Day 1 仓库检索组件**：在仓库、选卡装裱、订单匹配、图鉴四大页面复用同一个 `CardFilterBar` 预制体，支持 1 键组合过滤：`[未收集 / 仅缺黑标] × [阵营] × [时代] × [砖型] × [评分/估价排序]`，彻底根绝原作被狂喷的 UI 杂乱问题。

### 3. 拍卖会倍速状态机
- 拍卖会采用纯时间缩放驱动的有限状态机（`IDLE → BID_ROUND → GOING_ONCE → GOING_TWICE → SOLD`）；
- 倍速按钮直接缩放状态机推进速率（`1x / 2x / 4x`），点击**「跳至心理价位 / 直达落槌」**时后端直接循环快算至超过玩家设定上限或 AI 全部退场，0.2 秒出结果，告别冗长动画。

---

## 五、Phase 1 编码启动清单（就绪待命）

当你决定正式进入写代码阶段，推荐在当前仓库 `teribinlau/gem` 按以下 **3 个 PR 里程碑** 推进（先跑 Godot 4 标杆原型，同步保持 `data/` 与 Lua 兼容）：

1. **PR #1 · 视觉奇观验证（Day 1 – 4）**：
   - 搭建 `godot_client/` 基础工程 + `DataRegistry.gd` 加载全部 4 份 `data/*.json`；
   - 完成 **3D 像素全息评级砖 Shader Demo**（支持切换 30 张卡任意材质、4 种砖型、倾斜赏光、动态彩虹焦散、以及「博物馆展示卡 PNG 一键导出」）。
2. **PR #2 · Day 1 核心鉴宝与修复闭环（Day 5 – 10）**：
   - 实现柜台 5 工具检视镜（40x 放大镜网点、365nm 紫外荧光暗标/补边、0.01g 电子秤重包称重）+ 「识破！」印章砍价；
   - 实现双模式修复护理小游戏 + 四维子项盲揭评级 + 黑金满十演出。
3. **PR #3 · 经营循环与首章 3 天剧情（Day 11 – 16）**：
   - 接入 Day 1–3 对话剧本、订单库存绿标预检、1–3 档店铺与手感家具、周四公盘与可倍速周六拍卖会，输出首个可分发试玩版！
