# 三术合参 5.0 Pro — 锁版生产总索引

## 唯一视觉基准
机主重复确认的四张 709×1536 原图：home 东方道韵、bazi 宋韵古籍、ziwei 玄夜星河、fengshui 青绿山水。奇门使用原 V3 supporting reference。禁止以旧 PR79、简化空间、当前实物反推目标。原图只用于对比，不作为交互页面背景。

## 三套精确来源
- 工程候选 `ee9d01c317820599ee58821f8d557f363911e7fa`：保留全部原生工程及历史功能。
- 参考/基础素材 `1296459bc9dd53319488ff4f302c236abdd50976`：`handoff/v3/parts/` 14 个 ZIP，按其清单恢复；包含原始参考、独立素材、设计 token、路由表和 SwiftUI 候选。
- 后补原创素材 `5771db5494c234fbacadfbb4f14ecea3a74e33a9`：`design/gemini-art/asset-manifest.json`，80 个正式候选 ID。H01 含字横幅不直接使用；H11/H15 采用清理版。

`complete-production-inventory.json` 是精确 Git tree 索引，含所有工程源码、94 个运行时 V3 素材、60 个既有海报素材、测试、构建及其他资源；`locked-visual-rebuild-kit.json` 是五页当前 58 个引用资源的路径和 blob 索引，以及 80 原创素材的来源 SHA256。字体仅登记授权/来源，不另行分发字体二进制。不得混用不同 HEAD。

## 五页实施清单
| 页 | 现有素材 | 现有代码 | 缺口 / 待完成 |
|---|---|---|---|
| 首页 | H02/H03–06/H07–18/H20–24、S 系列 | V3LockedShell.swift / V3DesignSystem.swift | 完整品牌锁定构图、装饰边角/朱印、紧凑工具图标与最近使用；逐项对照实际图，确认没有遮挡 |
| 八字 | B01–12、共享纹理/竹松 | V3ChartPages.swift | 命主与真实命局概要组合、强弱与用神（引擎已支持的可靠数据才展示）、专业/白话、岁运控件、底部操作与改善卡，字体与间距精修 |
| 紫微 | Z01–12、S 系列 | V3ZiweiPage.swift | 原生扇区可点击性、金色选中光效、紫金表面、真实宫位数据、三方四正关系图、时段与白话/专业切换、月夜装饰，检查 12 宫点击不重叠 |
| 奇门 | Q01–12 | V3QimenPage.swift | 对照支持图校准玄铜/朱砂、九宫、真实时辰与选宫，不虚构格局 |
| 堪舆 | F01–12、S 系列 | V3FengshuiPage.swift | 户型与概览同区、真实朝向/坐向、环境页签、传统依据、改善清单、报告与保存；未知输入明确空态，不照搬示例分数与面积 |
| 公共 | S01–08、项目品牌、现有有授权字体 | V3DesignSystem / V3ArtCache / V3RouteRegistry / V3DataContracts / V3PromptCenter | 统一原生装饰组件、色板和可访问性；不牺牲实际文字、44pt触控、字号适配、命主UUID与保留旧功能 |

页面级完成只能在同一版本的完整实测截图逐项对照后确认。资源存在并不代表图像质量、尺寸、alpha、实际使用或还原度合格；必须看实测。不生成重复素材；先查原清单、实际图片，再记录确实缺失的独立资源。

## 验收与出包
1. `python3 design/verify_v6.py`、`python3 design/v3/verify_integration.py`、`python3 design/verify_web_source.py`；原有引擎/测试/golden 不改。
2. Xcode 26 / XcodeGen，真实模拟器，固定合成命主与相册权限。保留全部原始 xcresult、日志和截图，按精确工程 HEAD。
3. 每主页面完整滚动图、标准及无障碍字号、四主题。对照锁版原图检查构图、字形、插画位置、边角、背景、导航、卡片及所有真实入口。
4. 已知旧基线 256/256、RC8/8、专项5/5，不替代当前重构回归。首页重构 Run 46665869843 4/5 通过，手动排盘测试控件不可达；五页候选 Run 46667162334 cancelled，精修 HEAD 未编译。不要把历史成绩冒充当前。
5. 最终原始 PNG/PDF、真实归属、视觉审批、正式门禁、IPA CRC、SHA256 与 Info.plist；签名由机主处理。

当前为生产整理及精修候选，不是视觉定稿，不是正式 IPA，不改 main 或旧门禁。
