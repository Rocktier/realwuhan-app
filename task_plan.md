# 任务计划：RealWuhan iOS App 上架与体验优化

> 项目路径：`/Users/danglei/Documents/vibe coding/RealWuhan/realwuhan-app/`
> 关联技术路线：`PLAN.md`、`REALWUHAN_MVP_REQUIREMENTS.md`
> 建立日期：2026-12-03

## 目标

将 RealWuhan iOS App 从「全离线可阅读的城市指南」升级为「无网状态下零摩擦的随身现场工具」，在完成 App Store 首个版本上架的同时，按 P0/P1/P2 路线打通查地点、看离线地图、现场出示给本地人/司机与行程规划的核心闭环。

## 下一步

等待 Apple 审核结果（submission `cc502d96-c57e-4b5d-ba0e-df3a4c570133`，build 21，`WAITING_FOR_REVIEW` 自 2026-12-04 02:55Z）。审核期间可做：iPhone SE 真机离线走查、把 6 张标注图换成 6.9" 截图集、推进 P1。若再被 5.6 拒，先读审核备注是否生效，再按 `docs/app-review-notes.md` 回复。

## 当前阶段

阶段 2（上架准备与真机验证）

## 各阶段

### 阶段 1：全离线基线与提审阻塞清理
- [x] 全量内容离线打包（101 篇文章、345 张 WebP 图片、40 处地点、6MB `wuhan-core.pmtiles` + Protomaps 英文底图）
- [x] 修复 `CFBundleVersion`、`PrivacyInfo.xcprivacy`、`pmtiles://file://` 路径与 Pro Max 截图规格
- [x] 建立基于 `DesignSystem.swift` 的明暗双模式编辑部视觉体系与 Dynamic Type 适配
- **状态：** complete

### 阶段 2：App Store 上架与真机验收
- [x] 确认 CI 生成的 6.9"（1320×2868）明暗双模式与地图截图，并合成 6 张带标题/callout 的 App Store 宣传图
- [x] 确认 build 21 已上传 App Store Connect，并写入审核备注（1818 字符）
- [ ] iPhone SE 真机离线走查 5 个 Tab 与 PMTiles 底图渲染，核对 `REALWUHAN_MVP_REQUIREMENTS.md`
- [ ] 审核结束后把 6 张 6.9" 标注图换上（脚本 `scripts/upload_screenshots.py`，素材 `docs/app-store/shots-6.9/`）
- **状态：** complete（build 21 已提交审核，等待结果）

### 阶段 3：P0 核心闭环与现场交互补齐
- [x] `HomeView` 的 `featuredCard` 改为 `NavigationLink` 跳转 `ArticleDetailView`（消除离线跳 Safari 断链）
- [x] `HomeView` 的 `Bookmarks` 列表项与全局搜索 `Tips` 结果支持点击直达详情
- [x] `PlaceDetailView` 补齐：Taxi Card（全屏大字中文名 + 中文地址 + 朗读）、一键复制中文名、`Add to Trip`、`Show on Offline Map`
- [x] `PlacesView` 清洗分类显示名称（如 `Food-Street` → `Food Streets`）；距离数值此前已实现，保留
- **状态：** complete（CI `47157566449` 的 Build & Test 与 Build (Release + IPA) 均通过；UI 截图 job 排队中）

### 阶段 4：P1 高频使用场景重构
- [x] `SurvivalView` 顶部提炼 4 个高频应急场景宫格入口（`Arrival & SIM` / `Pay & Money` / `Metro & Taxi` / `Emergency & SOS`），点击滚动到对应区块
- [x] `WuhanOfflineMapView` 点击图钉弹出底部摘要浮层（`PlacePreviewSheet`），可进详情；当前位置蓝点未做
- [x] `PlanTabView` 增加预置经典路线模板（`Classic Wuhan · 3 Days`、`48-Hour Layover` 一键导入）
- **状态：** in_progress（P1-1 与 P1-3 已完成并通过 CI，P1-2 地图浮层待做）

### 阶段 5：P2 差异化壁垒与海外习惯适配
- [x] 文章与地点双向关联（按 `Place.post` slug 在文末列出相关地点）
- [x] 首次启动「行前 3 分钟检查清单」（`OnboardingChecklistView`，跳过/完成后写 `hasSeenArrivalChecklist`）
- [x] 根据系统 `Locale` 自动切换距离（`km` / `mi`）与温度（`°C` / `°F`）单位（`UnitFormatter`）
- **状态：** complete（地图蓝点定位未做）

## 关键问题

1. 首页 `featuredCard` 目前外链至 `realwuhan.com` 违背全离线第一原则，需在 P0 改为应用内跳转。
2. `SurvivalView` 12 个模块垂直堆叠过长，需在 P1 通过场景宫格降低首屏查找成本。

## 已做决策

| 决策 | 理由 |
|------|------|
| 保持 100% 离线随包架构，不引入运行时下载或账号体系 | 外国游客落地中国常面临无本地 SIM、漫游受限问题，零网络可用是核心竞争力 |
| 先完成 Build 8 提审与真机验证，再分批落地 P0/P1/P2 | 避免已清理的提审基线被大范围交互重构阻塞上线节奏 |
| 对标重心放在 Wanderlog / Organic Maps / Culture Trip 的交互闭环 | 弥补当前「内容质量高但工具联动弱」的短板 |
| 上传全程走 CI，不用 Xcode GUI/Transporter | 用户明确不做 Xcode；`release.yml` 用 ASC API key + xcodebuild archive/export/upload |
| 宣传图必须带标注/注释，不直接提交裸 App 截图 | 用户判断裸截图低端；CI 原始截图作为素材，由 `compose-store-screenshots.py` 合成 6 张说明图 |
| 隐私页先用 GitHub Pages 作为 ASC URL | Vercel token 过期且 API 不可达；`https://rocktier.github.io/realwuhan-app/privacy.html` 已验证 200 |
| release 复用已有 development profile UUID | 避免 `-allowProvisioningUpdates` 自动新建证书/profile 触发限制或扩容错误 |

## 遇到的错误

| 错误 | 尝试次数 | 解决方案 |
|------|---------|---------|
| 官方 Protomaps 样式地图空白：`pmtiles://file://file:///var/...` | 2 | Swift 只替换占位符绝对路径，不重复补 `file://` |
| UI Screenshots runner 容量失败（"job was not acquired by Runner"） | 1 | 非代码问题，CI 重跑；不要当构建失败处理 |
| Vercel token 过期、API 不可达 | 1 | 改用 GitHub Pages 发布 `docs/privacy.html`，Listing URL 同步 |
| ASC export 90713 / 90022 / 90023 / 90474 | 2 | 补齐 5 个 AppIcon 尺寸；`TARGETED_DEVICE_FAMILY: "1"` 限定 iPhone |
| Release archive 自动新建 profile 风险 | 1 | `release.yml` 指定已存在 profile UUID `916648bf-7e7b-4a8f-98ab-650834663bbf` |

## 备注
- 本文档为 `planning-with-files-zh` 规划台账，与 `PLAN.md`（工程变更记录）、`docs/product-benchmark-audit.md`（详细对标审计）配合使用。
- 每完成一个阶段需同步更新状态、`progress.md` 与 `findings.md`。
