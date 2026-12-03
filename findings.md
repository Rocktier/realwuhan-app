# 发现与决策：RealWuhan iOS App

## 需求与约束
- **产品定位**：面向海外游客的武汉全离线 iOS 旅行伴侣，所有文章、地点、贴士与地图随包内置，不依赖运行时网络下载。
- **技术栈与基线**：SwiftUI + MapLibre（PMTiles 本地矢量底图），支持 iOS 17.0+，明暗双模式与 Dynamic Type。
- **海外用户核心场景**：无本地网络/无 Google 服务环境下的离线查路、现场打车/问路出示中文、移动支付与预约指南、多日行程编排。

## 研究发现（2026-12-03 源码与产品对标审计）

### 现有亮点
1. **真·零网络架构**：101 篇文章、345 张 WebP 压缩图片、40 个结构化地点、6MB `wuhan-core.pmtiles` 与 Protomaps 71 层英文样式（`scripts/map/wuhan-light.json` / `wuhan-dark.json`）全量内置。
2. **编辑部视觉体系**：`DesignSystem.swift` 定义暖纸色底（`#F7F4EE`）、楚汉砖红（`#A83A28`）与长江青（`#0C6B63`），明暗对比度符合 WCAG 标准。
3. **本地化字段精准**：`PlaceDetailView.swift` 提供 `English OK` 徽章、支付标签、地铁出口、建议耗时、`lastChecked` 核验日期与中文原名 `nameZh`。
4. **实用工具基础**：`PhrasebookViewModel.swift` 已集成 `AVSpeechSynthesizer` 离线语音播报；`TripDetailView.swift` 支持多日行程管理与 Markdown/纯文本分享。

### 核心差距（对标 Wanderlog / Tripsy / Organic Maps / Culture Trip）
1. **交互链路断裂**：
   - `HomeView.swift` 的 `featuredCard` 中 `Read the guide` 使用外部 `Link` 跳 Safari，无网时失效；
   - `Bookmarks` 列表项与搜索结果中的 `Tips` 无法点击进入详情；
   - `PlaceDetailView.swift` 只有外部 Apple Maps 跳转，无法定位到内置 `WuhanOfflineMapView`，也无法在详情页一键加入行程。
2. **现场最后一米交互缺失**：
   - 缺少打车/问路全屏大字卡（Taxi Card）及一键复制中文地址功能。
   - 缺少行前/落地高焦虑场景前置引导（Alipay/WeChat 绑外卡、eSIM/VPN、博物馆预约）。
3. **信息架构与展示粗糙**：
   - `SurvivalView.swift` 垂直平铺 12 个 section，过长难找；
   - `PlacesView.swift` 卡片缺少缩略图与距离数值，且分类名直接 `capitalized` 出现 `Food-Street` 原始连字符；
   - `PlanTabView.swift` 缺少预置经典行程模板，冷启动空白页成本高。
4. **地图交互偏薄**：
   - `WuhanOfflineMapView.swift` 缺少点击图钉后的底部预览浮层（Bottom Sheet）、定位蓝点与分类筛选联动。

## 技术决策
| 决策 | 理由 |
|------|------|
| 将对标分析细分为 P0/P1/P2 三档写入 `docs/product-benchmark-audit.md` | 既保留完整审计依据，又方便在 `task_plan.md` 中按阶段推进 |
| P0 优先修补站内跳转与 `PlaceDetailView` 现场能力 | 改动局部可控、零网络依赖，直接解决离线断链与打车问路刚需 |

## 遇到的问题
| 问题 | 解决方案 |
|------|---------|
| `realwuhan-app` 根目录此前仅有 `PLAN.md`，缺少 `planning-with-files` 三本台账 | 按 `planning-with-files-zh` 规范在根目录建立 `task_plan.md`、`findings.md`、`progress.md` |

## 资源
- 审计报告：[docs/product-benchmark-audit.md](file:///Users/danglei/Documents/vibe%20coding/RealWuhan/realwuhan-app/docs/product-benchmark-audit.md)
- 主工程路线：[PLAN.md](file:///Users/danglei/Documents/vibe%20coding/RealWuhan/realwuhan-app/PLAN.md)
- 上架文案与清单：[docs/app-store/listing.md](file:///Users/danglei/Documents/vibe%20coding/RealWuhan/realwuhan-app/docs/app-store/listing.md)

## 视觉/浏览器发现
- `docs/screenshots/home.png`：早期截图保留了顶部大图 Hero（现代码中 `HomeView.swift` 已改为精简 `brandLine` + `featuredCard` 内嵌封面图，避免了首屏连续两张大图挤占内容）。
- `docs/screenshots/places.png`：验证了暖纸底卡片与 `English OK` 徽章视觉清晰，但横向分类胶囊出现 `Food-Street` 原始命名，且开启定位排序后卡片缺少距离数值提示。
