# Sansu V3 Art Expansion — Batch 1 映射表（Muse 入库，GPT 终审）

- 批次：Batch 1（`01_Home` 11 项），总工程 11/80
- 来源包：`Sansu_V3_Art_Expansion_Batch1_Home11.zip`
- 外层 ZIP SHA256：`11ab1bb3c98560fd8d2e04d25d75b0cc333de633a16ffd53c7be4ffc9b45664b`（已独立复核一致）
- 入库基底：`gpt/v3-relay-20261129` @ `57fb0eec50cefb4abb8edd6a33fe99785328ef70`
- 入库分支：`muse/v3-gemini-art-batch1-20261129`（独立素材分支，不改 main、Codex 原分支、GPT 接力分支）
- 入库方式：原包结构原样入库（`design/gemini-art/batch1/`），不覆盖、不删除任何已有素材；11 张原图、清单、校验文件、预览图、映射表全部入库。
- 校验结论：包内 `SHA256SUMS.txt` 14/14 通过；`asset-manifest.json` 逐项复核（尺寸、模式、字节数、SHA256、透明占比）11/11 一致；全部 PNG 含 sRGB ICC；H03–H06 为真实 RGBA 透明背景（透明占比 57.8–78.1%），其余为 RGB 全幅；零字节级重复（见第五节）。
- 本表只作映射与取证，不作最终取舍；最终素材取舍、SwiftUI 布局、Design Tokens、资源加载器修改、核心代码与视觉终审归 GPT。

## 一、逐项映射

| ID | 文件名 | 本分支路径 | 尺寸 / 模式 | SHA256（前 12 位） | 用途 | 锁版对应 | 现有 SwiftUI 接线 | 建议资源 ID（GPT 定） | 状态 |
|----|--------|-----------|------------|-------------------|------|---------|-------------------|----------------------|------|
| H01 | H01_home_shanshui_banner.png | design/gemini-art/batch1/01_Home/H01_home_shanshui_banner.png | 2048×1024 RGB，sRGB | a2b0aa9d73e0 | 首页青绿山水横幅候选 | 锁版首页顶部山水头图（01_locked_reference/home.png） | V3Brand 经 headerArt 调用，home 当前指向 lv_bazi_header_redraw（Sources/V3DesignSystem.swift:14,69）；但 57fb0ee 五页截图标题区均不可见（待 GPT 诊断） | lv_gemini_home_header | 新候选，未接入；见注 1、注 2 |
| H03 | H03_home_chibi_dazuo.png | design/gemini-art/batch1/01_Home/H03_home_chibi_dazuo.png | 1024×1024 RGBA，透明 60.3% | d7604778d9aa | Q版道家打坐人物 | 首页核心排盘卡片人物装饰 | 首页四卡现用 lv_home_*_repaired（Sources/V3LockedShell.swift:145）；未接入 | lv_gemini_chibi_dazuo | 新候选，未接入 |
| H04 | H04_home_chibi_guji.png | design/gemini-art/batch1/01_Home/H04_home_chibi_guji.png | 1024×1024 RGBA，透明 72.1% | 1c247bb8b552 | Q版道家手持古籍人物 | 首页核心排盘卡片人物装饰（清单注：八字/古籍模块） | 同上 | lv_gemini_chibi_guji | 新候选，未接入 |
| H05 | H05_home_chibi_luopan.png | design/gemini-art/batch1/01_Home/H05_home_chibi_luopan.png | 1024×1024 RGBA，透明 78.1% | 1345526f0998 | Q版道家手持罗盘人物 | 首页核心排盘卡片人物装饰（清单注：堪舆/奇门模块） | 同上 | lv_gemini_chibi_luopan | 新候选，未接入 |
| H06 | H06_home_chibi_guanxing.png | design/gemini-art/batch1/01_Home/H06_home_chibi_guanxing.png | 1024×1024 RGBA，透明 57.8% | 727abee014dc | Q版道家观星人物 | 首页核心排盘卡片人物装饰（清单注：紫微/AI 观星模块） | 同上 | lv_gemini_chibi_guanxing | 新候选，未接入 |
| H11 | H11_home_theme_zonghe.png | design/gemini-art/batch1/01_Home/H11_home_theme_zonghe.png | 1536×1024 RGB，sRGB | 95057a24f7c7 | 综合解读插画（修订版 v1.2，去印章） | 首页主题解读·综合卡 | topic() 纯文字，零插画调用（Sources/V3LockedShell.swift:150-152，路由 home.general） | lv_gemini_home_theme_general | 新候选，未接入；修订版已入库（原版见 Git 历史），见修订记录 |
| H12 | H12_home_theme_shiye.png | design/gemini-art/batch1/01_Home/H12_home_theme_shiye.png | 1536×1024 RGB，sRGB | 90d77d99bfc3 | 事业解读插画 | 首页主题解读·事业卡 | topic() 纯文字（路由 home.career） | lv_gemini_home_theme_career | 新候选，未接入 |
| H13 | H13_home_theme_caifu.png | design/gemini-art/batch1/01_Home/H13_home_theme_caifu.png | 1536×1024 RGB，sRGB | ae3e4ab759f1 | 财富解读插画 | 首页主题解读·财富卡 | topic() 纯文字（路由 home.wealth） | lv_gemini_home_theme_wealth | 新候选，未接入 |
| H14 | H14_home_theme_guanxi.png | design/gemini-art/batch1/01_Home/H14_home_theme_guanxi.png | 1536×1024 RGB，sRGB | 815dbf54a804 | 关系解读插画 | 首页主题解读·关系卡 | topic() 纯文字（路由 home.relation） | lv_gemini_home_theme_relation | 新候选，未接入 |
| H15 | H15_home_theme_shenxin.png | design/gemini-art/batch1/01_Home/H15_home_theme_shenxin.png | 1536×1024 RGB，sRGB | afd2b5ad0f73 | 身心解读插画（修订版 v1.2，去印章） | 首页主题解读·身心卡 | topic() 纯文字（路由 home.wellness） | lv_gemini_home_theme_wellness | 新候选，未接入；修订版已入库（原版见 Git 历史），见修订记录 |
| H16 | H16_home_theme_huajie.png | design/gemini-art/batch1/01_Home/H16_home_theme_huajie.png | 1536×1024 RGB，sRGB | a62b47b19810 | 化解与改善插画 | 首页主题解读·化解与改善卡 | topic() 纯文字（路由 home.improvement） | lv_gemini_home_theme_improvement | 新候选，未接入 |

注 1：H03–H06 与首页四卡（八字/紫微/奇门/堪舆）的具体一对一归属由 GPT 定；本表只列清单注明的模块指向，不擅自指定。
注 2：H01 左上角同样含 5 方朱砂篆印点缀（原图左上 28%×35% 裁切已目视确认，部分印章被画面边缘裁切），README 仅提示 H11/H15；如严格验收要求完全移除印章元素，H01 是否一并修订请 GPT 定。Muse 不自行重绘。
注 3：H11、H15 左上角沿用原横幅风格的古典朱砂篆印点缀（原图左上裁切已目视确认）；按任务要求保留原文件，等待 Gemini 提供修订版，Muse 不自行重绘。

## 二、透明通道核验结果（独立实测）

| ID | 模式 | 透明像素占比（实测） | 清单值 | 不透明（≥250）占比 | 结论 |
|----|------|---------------------|--------|-------------------|------|
| H01 | RGB | 0.000 | 0.0000 | 100.0% | 全幅，无透明 |
| H03 | RGBA | 0.603 | 0.6033 | 38.8% | 真实透明背景；预览深色底（#1E1A2E）无白边 |
| H04 | RGBA | 0.721 | 0.7206 | 27.6% | 真实透明背景 |
| H05 | RGBA | 0.781 | 0.7807 | 21.6% | 真实透明背景 |
| H06 | RGBA | 0.578 | 0.5782 | 41.1% | 真实透明背景 |
| H11–H16 | RGB | 0.000 | 0.0000 | 100.0% | 全幅，无透明 |

全部 11 项 PNG 均可正常解码、无损坏；sRGB ICC 已嵌入；实测值与清单值偏差 <0.02。

## 三、与已有素材的重复及差异分析

- 字节级重复：0 项。新 11 项 SHA256 与研发包 130 组 imageset（`handoff/v3/parts/10_integration/LockedCandidates.xcassets`）及 4 张 `*_repaired`（`Resources/V3Art`）逐项比对，无一相同。
- 同槽位既有素材（非重复，是不同渲染的候选）：
  - 首页头图槽：包内已有 `lv_home_header`（1536×480，851,687 字节，纯山水无人物）；H01 为 2048×1024 新渲染（含打坐道童、仙鹤、亭台、红日、左上印章），分辨率更高、构图不同。两者为同一槽位的两个候选，取舍归 GPT。
  - 首页四卡人物槽：现用 4 张 `lv_home_*_repaired`（1254×1254，已入 `Resources/V3Art` 与白名单，已渲染）；包内另有 `lv_home_*_taoist` / `lv_home_fengshui_garden`（768×768，未接入）；H03–H06 为 1024×1024 RGBA 新渲染，人物姿态与道具各不相同（打坐/古籍/罗盘/观星），为同一槽位的新候选。
  - 六主题槽：包内已有 `lv_home_theme_*`（512×384，带透明，QUARANTINED 未批准导入）；H11–H16 为 1536×1024 RGB 全幅新渲染，同主题不同画面，为同一槽位的新候选。
  - 今日运势槽：本批不含；包内 `lv_home_fortune_lotus`（768×512）仍未接入，见视觉差异专项回执。
- 无任何已有素材被覆盖或删除；本批全部为新增文件。

## 四、需要 GPT 修改的具体文件和资源加载位置

1. `Sources/V3ArtCache.swift:29`（`V3AssetIndex.allowed`）：新资源 ID 须先加入白名单，否则 `V3ArtCache.image(named:)` 直接返回 nil。现白名单 19 名，未含本批任何一项。
2. `Resources/V3Art/`：运行时加载器从 Bundle `V3Art` 子目录读散文件 PNG（`Bundle.main.url(forResource:withExtension:"png", subdirectory:"V3Art")`）。本批原图现位于 `design/gemini-art/batch1/01_Home/`（仅入库，未进运行时目录）；GPT 选定后须将选中文件复制进 `Resources/V3Art/`（或扩展加载路径），并同步 `project.yml` 的 Resources folder 配置。
3. `Sources/V3LockedShell.swift:145`（`feature()`）：首页四卡现用 `"lv_home_" + module.rawValue + "_repaired"`；H03–H06 接入时改此处的资源名（GPT 定归属）。
4. `Sources/V3LockedShell.swift:150-152`（`topic()`）：六主题卡现为纯文字；H11–H16 接入时在此加插画调用（路由 home.general / career / wealth / relation / wellness / improvement 不变；文字、点击区域及数据仍由原生 SwiftUI 实现）。
5. `Sources/V3DesignSystem.swift:14,69`（`V3Brand` / `headerArt`）：首页头图当前指向 `lv_bazi_header_redraw`，且 57fb0ee 截图中不可见（待 GPT 诊断）；H01 接入时改 `headerArt` 的 home 映射，并复核 `.background` 无 `.frame` 的渲染问题。
6. `design/v3/asset-audit.json` 与 `design/v3/checkpoint.json`：新素材的审计状态与接力 checkpoint 由 GPT 按既有流程更新（Muse 不改设计审计结论）。
7. `Sources/V3PromptCenter.swift` 等其余文件：本批不涉及；H06 清单注明的 AI 观星模块装饰待 GPT 决定是否接入。

## 五、批次状态

- 本批：11/80 已交付（`01_Home`）；剩余 69 项待后续批次。
- 下一批计划（见 `asset-manifest.json` 的 `next_batch_planned`）：B04、B05、B06、B07、B08、H02、H07、H08、H09、H10。
- 预览图：`design/gemini-art/batch1/07_Previews/Preview_01_Home_Batch1.png`（2200×2030 RGB，4,190,629 字节，SHA256 `6574371a4167d9378196f76a3bb166706e9eca8c77a8e56981f6bc3918866c27`）。
- 校验文件：`SHA256SUMS.txt`（14 项全通过）、`asset-manifest.json`（11 项逐项复核一致）。

## 六、修订记录（H11、H15 去印章 v1.2 Final）

- 修订包：`Sansu_V3_Patch_H11_H15_NoSeals_Final.zip`，ZIP SHA256 `b75ae9a2f423379952876797c18b72ca632f58b43bbd5e83b1e5d7e28e8a489b`，GPT 已技术核验及视觉审核批准使用修订版。
- H11 综合解读：原版 SHA256 `b06972f02c01c67b0600e3c8391641981f9ba45d3313f253efdbeef676ddb734`（2,625,193 字节）→ 修订版 `95057a24f7c743f13d3923c8dbf3f11f497c23919ee377861be14b8a55376a8a`（2,608,767 字节）。改动像素 0.65%，范围 x[32,146] y[30,397]（左上印章区），其余画面未动；修订后左上已目视确认无印章、无涂抹痕迹。
- H15 身心解读：原版 SHA256 `a9b35618737853679559bc03544314157179d6d47e74ff29eca13f1d931ca3b5`（2,586,598 字节）→ 修订版 `afd2b5ad0f73213f2423ecfbe18f883ebb747374d91fbdce8ce6ca3a0197215c`（2,566,462 字节）。改动像素 0.97%，范围 x[56,453] y[31,262]（左上印章区），其余画面未动；修订后左上已目视确认无印章，柳枝与仙鹤细节完整。
- 对照图：`07_Previews/Preview_Patch_H11_H15_Compare.png`（1080×960，前后对比）；补丁清单：`patch-h11-h15-manifest.json`。
- 本批仍为 11/80 项，不增加素材总数量。原版文件保留在 Git 历史中（入库提交），当前树内为修订版。
- 注：H01 左上同样含 5 方朱砂篆印（见注 2），本次修订包未含 H01；是否修订 H01 请 GPT 定。
