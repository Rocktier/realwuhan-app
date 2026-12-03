# 任务计划：RealWuhan iOS App 上架与体验优化

> 项目路径：`/Users/danglei/Documents/vibe coding/RealWuhan/realwuhan-app/`
> 关联技术路线：`PLAN.md`、`REALWUHAN_MVP_REQUIREMENTS.md`
> 建立日期：2026-12-03

## 目标

将 RealWuhan iOS App 从「全离线可阅读的城市指南」升级为「无网状态下零摩擦的随身现场工具」，在完成 App Store 首个版本上架的同时，按 P0/P1/P2 路线打通查地点、看离线地图、现场出示给本地人/司机与行程规划的核心闭环。

## 下一步

完成 Build 8 上传 App Store Connect 并在 iPhone SE 真机离线走查 5 个 Tab，随后启动阶段 3（P0 核心闭环与现场交互改造）。

## 当前阶段

阶段 2（上架准备与真机验证）

## 各阶段

### 阶段 1：全离线基线与提审阻塞清理
- [x] 全量内容离线打包（101 篇文章、345 张 WebP 图片、40 处地点、6MB `wuhan-core.pmtiles` + Protomaps 英文底图）
- [x] 修复 `CFBundleVersion`、`PrivacyInfo.xcprivacy`、`pmtiles://file://` 路径与 Pro Max 截图规格
- [x] 建立基于 `DesignSystem.swift` 的明暗双模式编辑部视觉体系与 Dynamic Type 适配
- **状态：** complete

### 阶段 2：App Store 上架与真机验收
- [ ] 上传 Build 8 至 App Store Connect 并填入 `docs/app-review-notes.md`
- [ ] 确认 CI 生成的 6.9"（1320×2868）明暗双模式截图
- [ ] iPhone SE 真机离线走查 5 个 Tab 与 PMTiles 底图渲染，核对 `REALWUHAN_MVP_REQUIREMENTS.md`
- **状态：** in_progress

### 阶段 3：P0 核心闭环与现场交互补齐
- [ ] `HomeView` 的 `featuredCard` 改为 `NavigationLink` 跳转 `ArticleDetailView`（消除离线跳 Safari 断链）
- [ ] `HomeView` 的 `Bookmarks` 列表项与全局搜索 `Tips` 结果支持点击直达详情
- [ ] `PlaceDetailView` 补齐：Taxi Card（全屏大字中文名 + 中文地址 + 朗读）、一键复制中文地址、`Add to Trip`、`Show on Offline Map`
- [ ] `PlacesView` 清洗分类显示名称（如 `Food-Street` → `Food Streets`），定位授权后在卡片展示距当前位置距离
- **状态：** pending

### 阶段 4：P1 高频使用场景重构
- [ ] `SurvivalView` 顶部提炼 4 个高频应急场景宫格入口（`Arrival & SIM` / `Pay & Money` / `Metro & Taxi` / `Emergency & SOS`），其余工具分级收纳
- [ ] `WuhanOfflineMapView` 增加点击图钉弹出底部摘要浮层（Bottom Sheet Preview）及当前位置蓝点
- [ ] `PlanTabView` 增加预置经典路线模板（如 `3 Days in Wuhan` 一键导入）
- **状态：** pending

### 阶段 5：P2 差异化壁垒与海外习惯适配
- [ ] 文章与地点双向关联（街区/美食文章内嵌相关 `Place` 卡片）
- [ ] 首次启动「行前 3 分钟检查清单」（绑外卡、网络、离线确认）
- [ ] 根据系统 `Locale` 自动切换距离（`km` / `mi`）与温度（`°C` / `°F`）单位
- **状态：** pending

## 关键问题

1. 首页 `featuredCard` 目前外链至 `realwuhan.com` 违背全离线第一原则，需在 P0 改为应用内跳转。
2. `SurvivalView` 12 个模块垂直堆叠过长，需在 P1 通过场景宫格降低首屏查找成本。

## 已做决策

| 决策 | 理由 |
|------|------|
| 保持 100% 离线随包架构，不引入运行时下载或账号体系 | 外国游客落地中国常面临无本地 SIM、漫游受限问题，零网络可用是核心竞争力 |
| 先完成 Build 8 提审与真机验证，再分批落地 P0/P1/P2 | 避免已清理的提审基线被大范围交互重构阻塞上线节奏 |
| 对标重心放在 Wanderlog / Organic Maps / Culture Trip 的交互闭环 | 弥补当前「内容质量高但工具联动弱」的短板 |

## 遇到的错误

| 错误 | 尝试次数 | 解决方案 |
|------|---------|---------|
| 暂无 | - | - |

## 备注
- 本文档为 `planning-with-files-zh` 规划台账，与 `PLAN.md`（工程变更记录）、`docs/product-benchmark-audit.md`（详细对标审计）配合使用。
- 每完成一个阶段需同步更新状态、`progress.md` 与 `findings.md`。
