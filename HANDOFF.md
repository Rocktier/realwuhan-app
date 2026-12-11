# HANDOFF · RealWuhan

> **角色与用法**：规划 Agent 与执行 Agent 之间的现役接口。只保留当前基线、下一棒指令、硬约束与资源；历史细节在 `PLAN.md`、git 历史与 ASC Resolution Center。
> **更新于**：2026-12-11（build 24 已上传、ASC 处理中；1.0 仍 `REJECTED`；**当前处于 HOLD，禁止重提**）

---

## 1. Live Baseline（现役基线）

| 维度 | 当前事实 |
|---|---|
| 产品 | `RealWuhan`：武汉全离线旅行指南（文章 / 地点 / 生存技巧 / 行程 / 离线地图），无账号、无 IAP、无网络请求 |
| 仓库 | `/Users/danglei/Documents/vibe coding/iOS/realwuhan-app`（2026-12-11 由 `RealWuhan/` 移入）；`origin` = `Rocktier/realwuhan-app`，`main` |
| Bundle / ASC | `app.realwuhan.offline`；ASC App ID `6835152760`；Team `7384875SK5` |
| 1.0 状态 | **`REJECTED`**（Guideline 5.6）；提交单 `cc502d96-c57e-4b5d-ba0e-df3a4c570133` `UNRESOLVED_ISSUES` |
| Builds | build 23 `18e1dd06` `VALID`；**build 24 已上传**（release run `48813448761`，`Uploaded RealWuhan`，ASC 处理中，尚未在 API 列表出现） |
| 审核沟通 | Resolution Center 已回复（2026-12-11，消息 9）；App Review Notes 已更新（3938/4000 字符） |
| 代码修复 | `b2c444d`：MapLibre logo 不再隐藏 + 5.6 专项审核说明 + 文档路径修正 |
| CI | `main` push CI 正常；release 内置断言：release 二进制不得包含 `-UITest` 字符串 |

### 当前指令：HOLD

**不要挂包、不要重新提交、不要新增 ASC 沟通。** 用户将把三款应用（Deeplog / Longown / RealWuhan）交给 Gemini 做整体复盘，待结论回来后再决定改什么、何时重提。build 24 只作为已就绪候选，可先核验 `VALID`。

---

## 2. 拒审历史与根因（Guideline 5.6）

Apple 在 2025-11-17、11-23、12-01、12-07、12-11 多次给出同一模板：

> "We've identified a pattern of unusual behavior with the app that is commonly associated with fraudulent activity. Specifically, the app contains features that appear to have been intentionally hidden during the review process."

- 从未指明具体页面或操作；开发者多次回复请求细节/电话，Apple 未给具体项。
- 全代码审计结论：唯一被隐藏的 UI 元素是 `WuhanOfflineMapView` 的 **MapLibre logo**（`logoView.isHidden = true`），已在 `b2c444d` 改为可见，ODbL 要求的 OSM attribution 保留。
- 无 reviewer/environment 检测、无 receipt 判断、无远程开关、无解锁码；`-UITest*` 全部在 `#if DEBUG` 内，release 流水线断言二进制无该字符串。
- 当前残余风险：修复点只是「唯一可指认的隐藏元素」，Apple 的具体触发点仍未知；重提后仍可能重复 5.6，届时需考虑申诉（App Review Board）或电话沟通。

---

## 3. 下一棒待办（按优先级）

1. **等 Gemini 三应用复盘**：拿到结论后再动代码/商店素材，避免边改边被打回。
2. **核验 build 24**：`VALID` 后只记录，不挂包。
3. **真机验收（iPhone SE / 最新 iOS）**：离线走完 5 个 Tab；确认 PMTiles 底图从扁平 bundle 路径渲染；地图 logo 与 OSM attribution 可见；位置权限拒绝后 Places 仍可用。
4. **MVP 对照**：逐条核对 `REALWUHAN_MVP_REQUIREMENTS.md`。
5. **截图**：当前 6.9" 带注释套图可保留；若 Gemini 建议调整卖点，再用 `scripts/upload_screenshots.py` 替换。
6. **重提（等用户明确指令）**：确认 Notes 已是最新 → 版本挂 build 24（或新 build）→ `重新提交至 App 审核`。若代码再改，build 号递增。

---

## 4. 工程不变量（勿破）

- **完全离线**：App 不做 HTTP 请求；内容全部打包在 bundle，`ContentClient` 只读本地文件；`canonicalURL` 仅用于 Safari 外链。
- **无账号 / 无 IAP / 无订阅 / 无广告 SDK**。
- **调试钩子只能存在于 `#if DEBUG`**；release workflow 必须保留「二进制无 `-UITest`」断言。
- **地图归属可见**：MapLibre logo 与 OSM attribution 必须同时可见（ODbL）。
- **内容契约**：正文按 typed blocks（heading/paragraph/list/quote/table/image/code/divider）渲染，禁止回退成单个 `text` 大块。
- **审核说明真值源**：`docs/app-review-notes.md`；每次提交前把「Notes for the reviewer」+ 5.6 回应同步到 ASC Notes（≤4000 字符）。
- **路径**：项目已迁至 `iOS/realwuhan-app`；内容生成器仍从 `/Users/danglei/Documents/vibe coding/RealWuhan/武汉对外/src/content/posts/` 读取。

---

## 5. 常用命令

```bash
# 打包上传（build 号必须递增；当前最高 24）
gh workflow run release.yml --repo Rocktier/realwuhan-app -f build_number=25

# 只读查询 ASC（脚本在仓库内）
python3 scripts/asc_api.py GET "/v1/apps/6835152760/appStoreVersions?limit=5"
python3 scripts/asc_api.py GET "/v1/builds?filter[app]=6835152760&limit=5"

# 6.9" 截图上传
python3 scripts/upload_screenshots.py --help

# 重新生成离线内容包
cd "/Users/danglei/Documents/vibe coding/iOS/realwuhan-app"
npx tsx scripts/generate-content-package.ts
```

---

## 6. 固定资源

| 资源 | 值 |
|---|---|
| ASC App | `6835152760`（`app.realwuhan.offline`） |
| 当前版本 | `1.0`（版本 id `b100f4b6-14a0-4b63-86b0-804452451e5c`） |
| 当前提交单 | `cc502d96-c57e-4b5d-ba0e-df3a4c570133` |
| Build 23 | `18e1dd06-127c-4ef1-9667-a7a60f080db2`（VALID） |
| Secrets | `ASC_KEY_ID` / `ASC_ISSUER_ID` / `ASC_PRIVATE_KEY` / `ASC_TEAM_ID`（已配置） |
| Review notes | `docs/app-review-notes.md` |
| 内容包 | `content/v2026.08.08/`（内部 `contentVersion 20261202`） |

---

## 7. Execution Receipt

### 2026-12-11 · 5.6 拒审处置（HOLD 前）

- Last Task: 读 Resolution Center 原文；审计隐藏 UI；修 MapLibre logo；更新 Notes；回复 Apple；上传 build 24
- Verified: 版本 `1.0 | REJECTED`；提交单 `cc502d96 | UNRESOLVED_ISSUES`；build 24 release `48813448761` ✅（`Uploaded RealWuhan`）
- Commits: `b2c444d`（logo 可见 + 5.6 回复 + 文档路径）
- ASC: Notes 3938 字符；Resolution Center 消息 9 已发送；**未挂包、未重提**
- Hold: 等 Gemini 三应用复盘；之后再决定 build 24 是否直接重提
