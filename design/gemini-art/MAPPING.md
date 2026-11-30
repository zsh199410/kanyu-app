# Sansu V3 Art Expansion — 合并资源映射（49 项，Batch 1 + 修订包 + Batch 2 + Batch 3 + Batch 5 + Batch 6 修正版）

- 合并范围：Batch 1（11 项，H11/H15 已为修订版 v1.2）＋ Batch 2（10 项）＋ Batch 3（10 项）＋ Batch 5（11 项：Z06、Q01–Q10）＋ **Batch 6 修正版（7 项：Z07、F01、F02、F04–F07）**，**累计 49 项独立素材，修订项不重复统计**。
- **第四批缺失（2026-11-30 05:50 再核实）**：Batch 4（B03、B09–B12、Z01–Z05，共 10 项）从未作为文件交付、分支内无 `design/gemini-art/batch4/`（raw 404），**不在库内**。Batch 6 自身 manifest 称累计 59/80，系在生成侧把第 4 批计入；**库内实际累计 49/80**，59 须等第 4 批交付入库后才成立。本表及合并清单均按库内实数 49 计，不虚报 59。
- **F03 仍缺失**：F03 旧版因含数字乱码被驳回；Batch 6 manifest 注称本轮已同步重绘无字纯净版，但本批包内**没有 F03 文件**（包内恰 7 张 PNG，无 F03），含乱码的旧版本不得计入合格素材；F03 在干净文件交付前仍记缺失。
- **堪舆正式主题已定（2026-11-30 任务书）**：青绿山水为堪舆正式主题，**不使用铜制瑞兽替代正式功能素材**。本批 F01/F02/F04–F07 均为青绿山水风格，无铜制瑞兽，符合该口径。
- 主题进度（库内实数）：**首页 24/24 已齐全**，八字 7/12（B01、B02、B04–B08；待第 4 批 B03、B09–B12），紫微 2/12（Z06、Z07；待第 4 批 Z01–Z05、其余 Z08–Z12），奇门 10/12（Q01–Q10；待 Q11、Q12），堪舆 6/12（F01、F02、F04–F07；F03 缺失，其余 F08–F12 待交付）。
- 入库分支：`muse/v3-gemini-art-batch1-20261129`（原 Gemini 独立素材分支）；Batch 6 文件在 `design/gemini-art/batch6/`（03_Ziwei/、05_Fengshui/、07_Previews/），本合并清单在 `design/gemini-art/asset-manifest.json`，合并校验在 `design/gemini-art/SHA256SUMS.txt`。
- 校验结论：六批外层 ZIP SHA256 均与预期一致；包内校验 Batch 1 14/14、修订包 4/4、Batch 2 13/13、Batch 3 13/13、Batch 5 14/14、**Batch 6 9/9**；各批 PNG 与清单逐项一致；六批与 130 组研发包素材逐项比对，字节级重复 0 项。
- 本表只作映射与取证，不作最终取舍；最终素材取舍、SwiftUI 布局、Design Tokens、资源加载器修改、核心代码与视觉终审归 GPT。Muse 不改核心代码、不改变锁版设计、不覆盖已有合格素材。
- **首页素材已齐全（24/24），GPT 应立即实施完整首页视觉还原，不等待剩余素材。**

## 一、首页标题（Header）

| 候选 | 文件 | 尺寸 / 模式 | 现状 | 建议资源 ID（GPT 定） | 优先级 |
|------|------|------------|------|----------------------|--------|
| H02 | design/gemini-art/batch2/01_Home/H02_home_shanshui_header_bg.png | 2048×1024 RGB | 无人物、无印章，中上部暖宣纸留白，标题可读性优先 | lv_gemini_home_header_bg | **优先作为首页标题背景候选** |
| H01 | design/gemini-art/batch1/01_Home/H01_home_shanshui_banner.png | 2048×1024 RGB | 完整艺术横幅（含打坐道童、仙鹤、亭台、红日；左上 5 方印章，本次未修订） | lv_gemini_home_header | **保留作为完整艺术横幅**（非标题背景；标题区留白不足时不用作标题底） |
| 现行 | Resources/V3Art/lv_bazi_header_redraw.png | 1536×480 | 经 V3Brand headerArt 调用，但 57fb0ee 五页截图标题区均不可见（待 GPT 诊断） | — | 待 GPT 诊断后决定是否替换 |

## 二、四大排盘卡片（首页核心排盘 2×2）

| 卡片 | 候选 | 文件 | 尺寸 / 模式 | 现状 | 建议资源 ID（GPT 定） |
|------|------|------|------------|------|----------------------|
| 八字 | H07 | design/gemini-art/batch2/01_Home/H07_home_card_bazi.png | 1024×1024 RGBA，透明 58.0% | 执笔道童＋竹＋书案，独立透明底 | lv_gemini_home_card_bazi |
| 紫微 | H08 | design/gemini-art/batch2/01_Home/H08_home_card_ziwei.png | 1024×1024 RGBA，透明 44.3% | 浑天仪＋观星道童＋深紫星穹 | lv_gemini_home_card_ziwei |
| 奇门 | H09 | design/gemini-art/batch2/01_Home/H09_home_card_qimen.png | 1024×1024 RGBA，透明 58.7% | 奇门几案＋香炉灵焰，无字 | lv_gemini_home_card_qimen |
| 堪舆 | H10 | design/gemini-art/batch2/01_Home/H10_home_card_fengshui.png | 1024×1024 RGBA，透明 47.4% | 古亭＋池塘＋古松翠竹 | lv_gemini_home_card_fengshui |
| 备选 | H03–H06 | design/gemini-art/batch1/01_Home/H03–H06_home_chibi_*.png | 1024×1024 RGBA，透明 57.8–78.1% | 四款 Q 版道家人物（打坐/古籍/罗盘/观星），与 H07–H10 同槽位候选，具体归属 GPT 定 | lv_gemini_chibi_* |
| 现行 | lv_home_*_repaired | Resources/V3Art/ | 1254×1254 | 已渲染在 57fb0ee 首页四卡 | — |

接线位置：`Sources/V3LockedShell.swift:145`（`feature()`），现用 `"lv_home_" + module.rawValue + "_repaired"`。

## 三、六大主题解读卡片

| 主题 | 候选 | 文件 | 尺寸 / 模式 | 现状 | 建议资源 ID（GPT 定） |
|------|------|------|------------|------|----------------------|
| 综合 | H11（修订版 v1.2） | design/gemini-art/batch1/01_Home/H11_home_theme_zonghe.png | 1536×1024 RGB | 去印章后入库；原版 SHA `b06972f0…` 见 REVISION.md | lv_gemini_home_theme_general |
| 事业 | H12 | design/gemini-art/batch1/01_Home/H12_home_theme_shiye.png | 1536×1024 RGB | 亭台＋红日＋青山 | lv_gemini_home_theme_career |
| 财富 | H13 | design/gemini-art/batch1/01_Home/H13_home_theme_caifu.png | 1536×1024 RGB | 红布袋＋金元宝 | lv_gemini_home_theme_wealth |
| 关系 | H14 | design/gemini-art/batch1/01_Home/H14_home_theme_guanxi.png | 1536×1024 RGB | 仙鹤＋桃花＋同心结 | lv_gemini_home_theme_relation |
| 身心 | H15（修订版 v1.2） | design/gemini-art/batch1/01_Home/H15_home_theme_shenxin.png | 1536×1024 RGB | 去印章后入库；原版 SHA `a9b35618…` 见 REVISION.md | lv_gemini_home_theme_wellness |
| 化解 | H16 | design/gemini-art/batch1/01_Home/H16_home_theme_huajie.png | 1536×1024 RGB | 红葫芦＋太极＋海浪 | lv_gemini_home_theme_improvement |

接线位置：`Sources/V3LockedShell.swift:150-152`（`topic()`），现为纯文字零插画调用；路由 home.general / career / wealth / relation / wellness / improvement 不变，文字、点击区域及数据仍由原生 SwiftUI 实现。

## 四、AI 智能解读

| 候选 | 文件 | 尺寸 / 模式 | 现状 | 建议资源 ID（GPT 定） |
|------|------|------------|------|----------------------|
| H17 | design/gemini-art/batch2/01_Home/H17_home_ai_sage.png | 1024×1024 RGBA，透明 53.4% | 执笔智者＋远景仙塔云雾，独立透明底 | lv_gemini_home_ai_sage |
| 备选 | H06 | design/gemini-art/batch1/01_Home/H06_home_chibi_guanxing.png | 1024×1024 RGBA，透明 57.8% | 观星道童（清单注：紫微/AI 观星模块） | lv_gemini_chibi_guanxing |

接线位置：`Sources/V3LockedShell.swift:108-115`（AI 区），现零插画调用。

## 五、今日运势

| 候选 | 文件 | 尺寸 / 模式 | 现状 | 建议资源 ID（GPT 定） |
|------|------|------------|------|----------------------|
| H18 | design/gemini-art/batch2/01_Home/H18_home_fortune_sunrise.png | 1024×1024 RGBA，透明 58.0% | 红日祥云青山红莲，无边框独立素材 | lv_gemini_home_fortune_sunrise |
| 备选 | lv_home_fortune_lotus | 研发包 130 组内 | 768×512 | 未接入（见视觉差异专项回执） | — |

接线位置：今日运势行（`Sources/V3LockedShell.swift` 今日运势区），现只有行标题＋「查看详情 ›」，无实际运势文案与插画；运势文案只能用已有真实传统历法/解读来源，缺数据时显示诚实状态。

## 六、徽标（Pro Badge）

| 候选 | 文件 | 尺寸 / 模式 | 现状 | 建议资源 ID（GPT 定） |
|------|------|------------|------|----------------------|
| H20 | design/gemini-art/batch2/01_Home/H20_home_gold_pro_badge_bg.png | 1024×1024 RGBA，透明 72.8% | 空白鎏金祥云纹铭牌底板，无字，适配原生文字叠加（"5.0 Pro" 由 SwiftUI 原生绘制） | lv_gemini_home_gold_pro_badge_bg |

说明：此前 130 组研发包与 04_asset_specs 六清单中均无 badge/logo/徽标条目，Pro 徽标曾是唯一确实缺失项；H20 以无字底板＋原生文字的方式补齐该槽位，徽标文字不由图片写死。

## 七、印章

| 候选 | 文件 | 尺寸 / 模式 | 现状 | 建议资源 ID（GPT 定） |
|------|------|------------|------|----------------------|
| H19 | design/gemini-art/batch2/01_Home/H19_home_cinnabar_seal_bg.png | 1024×1024 RGBA，透明 62.2% | 空白朱砂手刻印章底板，无字，适配 SwiftUI 原生文字叠加 | lv_gemini_home_cinnabar_seal_bg |
| 现行 | lv_shared_seal | Resources/V3Art/（白名单有） | 256×256 | 朱红圆角方块、无可见印文，首页零调用；是否合用请 GPT 视觉裁决 |

说明：H19 以无字底板＋原生文字的方式提供可复用的印章元素；四卡印章与 chevron 的接入位置由 GPT 定。

## 八、头像

| 候选 | 文件 | 尺寸 / 模式 | 现状 | 建议资源 ID（GPT 定） |
|------|------|------------|------|----------------------|
| H23 | design/gemini-art/batch2/01_Home/H23_home_avatar_frame.png | 1024×1024 RGBA，透明 71.0% | 描金云纹双环＋翠竹饰边；外围与中央圆形视窗双重真实透明（头像照片从中央圆孔露出） | lv_gemini_home_avatar_frame |

接线位置：首页右上角圆形头像按钮（锁版无此按钮，现行为真实切换入口，保留入口、只换装饰框）。

## 九、首页宣纸卡片（新增）

| 候选 | 文件 | 尺寸 / 模式 | 现状 | 建议资源 ID（GPT 定） |
|------|------|------------|------|----------------------|
| H21 | design/gemini-art/batch3/01_Home/H21_home_xuan_paper_card_bg.png | 1024×1024 RGB | 宣纸卡片通用纹理，无缝平铺边缘融合（对边平均色差 2.0/2.1，实测无缝），支持 SwiftUI `.tile`；均匀低噪点，深色文字可读 | lv_gemini_home_xuan_paper_card_bg |

接线位置：首页各卡片通用宣纸纹理底图（`Sources/V3DesignSystem.swift` V3Panel / `Sources/V3LockedShell.swift` 卡片区）；与现行 V3Panel 纯色纸面为同一槽位的纹理候选，由 GPT 定是否替换。

## 十、首页底部山水装饰（新增）

| 候选 | 文件 | 尺寸 / 模式 | 现状 | 建议资源 ID（GPT 定） |
|------|------|------------|------|----------------------|
| H22 | design/gemini-art/batch3/01_Home/H22_home_shanshui_bottom_decor.png | 1024×1024 RGBA，透明 60.6% | 青绿山峦＋描金祥云，上部透明留白自然衔接页面内容 | lv_gemini_home_shanshui_bottom_decor |

接线位置：首页底部导航栏/页尾装饰区（`Sources/V3LockedShell.swift` 底部区）；锁版首页底部有山水波纹装饰，57fb0ee 截图中缺失，H22 为该槽位候选。

## 十一、常用工具区域装饰（新增）

| 候选 | 文件 | 尺寸 / 模式 | 现状 | 建议资源 ID（GPT 定） |
|------|------|------------|------|----------------------|
| H24 | design/gemini-art/batch3/01_Home/H24_home_tools_decor.png | 1024×1024 RGBA，透明 66.7% | 文房罗盘静物（卷轴、书、笔、香炉、罗盘），无文字无印章，竹叶与器物间封闭镂空已扣除 | lv_gemini_home_tools_decor |

接线位置：首页「常用工具」横滚区装饰（`Sources/V3LockedShell.swift` 常用工具区）。

## 十二、八字页首（新增）

| 候选 | 文件 | 尺寸 / 模式 | 现状 | 建议资源 ID（GPT 定） |
|------|------|------------|------|----------------------|
| B01 | design/gemini-art/batch3/02_Bazi/B01_bazi_song_shanshui_banner.png | 2048×1024 RGB | 宋韵青绿山水横幅，无人物无印章，中上部暖宣纸留白 | lv_gemini_bazi_song_shanshui_banner |

接线位置：八字排盘页顶部横幅（`Sources/V3ChartPages.swift` 八字页头图区；现 headerArt bazi→lv_bazi_header_redraw）。

## 十三、八字古籍页面背景（新增）

| 候选 | 文件 | 尺寸 / 模式 | 现状 | 建议资源 ID（GPT 定） |
|------|------|------------|------|----------------------|
| B02 | design/gemini-art/batch3/02_Bazi/B02_bazi_ancient_book_bg.png | 1536×3072 RGB | 竖版古籍宣纸全屏页底，中央 85% 以上高可读宣纸留白，四角淡墨竹山点缀 | lv_gemini_bazi_ancient_book_bg |

接线位置：八字模块竖版全屏古籍页面背景（`Sources/V3ChartPages.swift` 八字页背景层）。

## 十四、五行分析图标（新增）

| 五行 | 候选 | 文件 | 尺寸 / 模式 | 现状 | 建议资源 ID（GPT 定） |
|------|------|------|------------|------|----------------------|
| 金 | B04 | design/gemini-art/batch3/02_Bazi/B04_bazi_wuxing_jin.png | 1024×1024 RGBA，透明 40.5% | 金钟＋水晶＋药钵，圆形徽章，双金环 | lv_gemini_bazi_wuxing_jin |
| 木 | B05 | design/gemini-art/batch3/02_Bazi/B05_bazi_wuxing_mu.png | 1024×1024 RGBA，透明 31.6% | 古松＋翠竹＋笋，圆形徽章 | lv_gemini_bazi_wuxing_mu |
| 水 | B06 | design/gemini-art/batch3/02_Bazi/B06_bazi_wuxing_shui.png | 1024×1024 RGBA，透明 26.0% | 海浪，圆形徽章 | lv_gemini_bazi_wuxing_shui |
| 火 | B07 | design/gemini-art/batch3/02_Bazi/B07_bazi_wuxing_huo.png | 1024×1024 RGBA，透明 36.7% | 烈焰，圆形徽章 | lv_gemini_bazi_wuxing_huo |
| 土 | B08 | design/gemini-art/batch3/02_Bazi/B08_bazi_wuxing_tu.png | 1024×1024 RGBA，透明 37.2% | 群山，圆形徽章 | lv_gemini_bazi_wuxing_tu |

**硬规则：五行数值及命盘数据必须由真实算法提供，不能写入静态图片。** B04–B08 仅为五行元素图标，不含任何数字、百分比或评分；五行分布数值、强弱、用神喜忌等一律由八字引擎实时计算后由 SwiftUI 原生文字呈现，绝不把数值烧进图片。接线位置：八字页「五行详解」页签的五行分布区（`Sources/V3ChartPages.swift`）。

## 十七、紫微星纹卡片背景（新增，Batch 5）

| 素材 | 文件 | 尺寸 / 模式 | 现状 | 建议资源 ID（GPT 定） |
|------|------|------------|------|----------------------|
| Z06 | design/gemini-art/batch5/03_Ziwei/Z06_ziwei_star_card_bg.png | 1024×1024 RGB | 深紫星纹无缝平铺卡片底图；对边平均色差 左-右 4.11、上-下 2.14，纹理底无接缝感；低对比、深色，浅金/象牙白文字可读性好 | lv_gemini_ziwei_star_card_bg |

用途：紫微卡片通用深紫星纹背景。接线位置待 GPT 定（紫微页卡片背景，`Sources/V3ZiweiPage.swift` 相关卡片）。

## 十八、奇门页首与背景（新增，Batch 5）

| 素材 | 文件 | 尺寸 / 模式 | 现状 | 建议资源 ID（GPT 定） |
|------|------|------------|------|----------------------|
| Q01 | design/gemini-art/batch5/04_Qimen/Q01_qimen_bronze_cinnabar_banner.png | 2048×1024 RGB | 玄铜朱砂页首横幅：太极八卦＋山水亭台＋红云；目视确认无文字、无印章；中上部留白可叠标题 | lv_gemini_qimen_header_banner |
| Q02 | design/gemini-art/batch5/04_Qimen/Q02_qimen_dark_bronze_bg.png | 1024×1024 RGB | 深色古铜 patina 无缝平铺底纹；对边平均色差 左-右 4.51、上-下 5.97 | lv_gemini_qimen_dark_bronze_bg |

用途：Q01 用于奇门页首横幅，Q02 用于奇门模块深色古铜底纹。接线位置待 GPT 定（`Sources/V3QimenPage.swift` 页首与模块背景；headerArt 映射在 `Sources/V3DesignSystem.swift:14`，现行 qimen→`lv_qimen_header_redraw`）。

## 十九、九宫装饰框（新增，Batch 5）

| 素材 | 文件 | 尺寸 / 模式 | 现状 | 建议资源 ID（GPT 定） |
|------|------|------------|------|----------------------|
| Q03 | design/gemini-art/batch5/04_Qimen/Q03_qimen_nine_grid_frame.png | 1024×1024 RGBA，透明 78.7% | 九宫装饰框：内外及九宫格视窗全透明，叠在原生九宫之上只露框线；内窗三等分实测：竖线 x≈406/615、横线 y≈401/634，内窗三格宽 204/213/214、221/228/226，基本等分；水平居中（左右边距各 114）；**整体框体较垂直中心下移约 15px（上边距 116、下边距 86），GPT 集成时按原生九宫锚定，勿直接按图居中** | lv_gemini_qimen_nine_grid_frame |

**硬规则**：Q03 仅为装饰框线，九宫内容（宫位、八门、九星、八神、天干、值符值使）一律由真实排盘算法渲染，不得把任何排盘结果画进静态图；叠加时须与原生九宫布局逐格对齐，对不齐由 GPT 调整定位，Muse 不改代码。

## 二十、罗盘 / 八卦 / 符纹装饰（新增，Batch 5，仅作装饰）

| 素材 | 文件 | 尺寸 / 模式 | 现状 | 建议资源 ID（GPT 定） |
|------|------|------------|------|----------------------|
| Q04 | design/gemini-art/batch5/04_Qimen/Q04_qimen_compass_decor.png | 1024×1024 RGBA，透明 33.6% | 古铜罗盘装饰：全分辨率裁切核实，盘面仅八卦卦爻与刻度纹样，**无可读文字** | lv_gemini_qimen_compass_decor |
| Q05 | design/gemini-art/batch5/04_Qimen/Q05_qimen_gold_bagua_decor.png | 1024×1024 RGBA，透明 46.0% | 鎏金八卦装饰：八卦＋太极，全分辨率裁切核实，**无文字** | lv_gemini_qimen_gold_bagua_decor |
| Q06 | design/gemini-art/batch5/04_Qimen/Q06_qimen_cinnabar_talisman_decor.png | 1024×1024 RGBA，透明 74.2% | 朱砂云钩符纹装饰：目视确认零文字、纯纹样 | lv_gemini_qimen_talisman_decor |

**硬规则**：Q04–Q06 仅作为艺术装饰，**不得替代真实罗盘、八卦及排盘结果**；罗盘读数、八卦方位、排盘结论一律以真实算法与原生 UI 为准。

## 二十一、奇门功能插画与古铜卡片背景（新增，Batch 5）

| 素材 | 文件 | 尺寸 / 模式 | 现状 | 建议资源 ID（GPT 定） |
|------|------|------------|------|----------------------|
| Q07 | design/gemini-art/batch5/04_Qimen/Q07_qimen_strategy_book.png | 1024×1024 RGBA，透明 66.2% | 兵书＋卷轴＋古铜钱，书签空白无字 | lv_gemini_qimen_strategy_book |
| Q08 | design/gemini-art/batch5/04_Qimen/Q08_qimen_strategist_daoist.png | 1024×1024 RGBA，透明 58.9% | Q 版军师道童＋几案罗盘 | lv_gemini_qimen_strategist_daoist |
| Q09 | design/gemini-art/batch5/04_Qimen/Q09_qimen_hour_fortune.png | 1024×1024 RGBA，透明 47.9% | 时辰运势：古铜罗盘＋青山云海 | lv_gemini_qimen_hour_fortune |
| Q10 | design/gemini-art/batch5/04_Qimen/Q10_qimen_bronze_card_bg.png | 1024×1024 RGB | 暖古铜无缝平铺卡片底纹；对边平均色差 左-右 5.48、上-下 5.88 | lv_gemini_qimen_bronze_card_bg |

用途：Q07–Q09 用于对应功能插画（兵书/军师/时辰运势，具体归属 GPT 定），Q10 用于古铜卡片背景。Q07–Q09 的插画内容不承载任何排盘数据。

## 二十二、需要 GPT 修改的具体文件和资源加载位置

新增（Batch 6）：`Sources/V3ArtCache.swift:29` 白名单须加 7 个新名（`lv_gemini_*` 体系，GPT 定）；堪舆页首/背景/功能卡片接线 `Sources/V3FengshuiPage.swift`、headerArt 映射 `Sources/V3DesignSystem.swift:14`（现行 fengshui→`lv_fengshui_header_redraw`）；紫微描金边角 `Sources/V3ZiweiPage.swift`。

新增（Batch 5）：`Sources/V3ArtCache.swift:29` 白名单须加 11 个新名（`lv_gemini_*` 体系，GPT 定）；`Resources/V3Art/` 为运行时散文件目录；奇门页首/背景接线 `Sources/V3QimenPage.swift`、headerArt 映射 `Sources/V3DesignSystem.swift:14`；紫微卡片背景 `Sources/V3ZiweiPage.swift`；Q03 九宫框叠加定位、Q04–Q06 装饰位均由 GPT 在 SwiftUI 侧定。

1. `Sources/V3ArtCache.swift:29`（`V3AssetIndex.allowed`）：31 项新资源 ID 须先加入白名单，否则 `V3ArtCache.image(named:)` 直接返回 nil。现白名单 19 名，未含本批任何一项。
2. `Resources/V3Art/`：运行时加载器从 Bundle `V3Art` 子目录读散文件 PNG。本批原图现位于 `design/gemini-art/batch1/`、`batch2/`、`batch3/`（仅入库，未进运行时目录）；GPT 选定后须将选中文件复制进 `Resources/V3Art/`（或扩展加载路径），并同步 `project.yml` 的 Resources folder 配置。
3. `Sources/V3LockedShell.swift:145`（`feature()`）：首页四卡资源名，H07–H10 为主候选，H03–H06 为备选。
4. `Sources/V3LockedShell.swift:150-152`（`topic()`）：六主题卡加插画调用（H11–H16）。
5. `Sources/V3LockedShell.swift:108-115`（AI 区）：加 H17 插画调用。
6. `Sources/V3LockedShell.swift` 今日运势区：加 H18 插画调用；文案只用已有真实来源。
7. `Sources/V3DesignSystem.swift:14,69`（`V3Brand` / `headerArt`）：home 映射改 H02（优先）或 H01；复核 `.background` 无 `.frame` 的渲染问题（57fb0ee 截图标题区不可见，待 GPT 诊断）。
8. `Sources/V3LockedShell.swift` 头像按钮：加 H23 装饰框（保留真实切换入口）。
9. `Sources/V3DesignSystem.swift` V3Panel / 卡片区：H21 宣纸纹理（`.tile` 平铺）由 GPT 定是否替换现行纯色纸面。
10. `Sources/V3LockedShell.swift` 底部区：加 H22 底部山水装饰；常用工具区：加 H24 装饰。
11. 徽标与印章：H20、H19 为无字底板，文字由 SwiftUI 原生叠加；接入位置与样式由 GPT 定。
12. `Sources/V3ChartPages.swift` 八字页：头图区接 B01、背景层接 B02、五行分布区接 B04–B08（图标 only，数值由引擎提供）。
13. `design/v3/asset-audit.json` 与 `design/v3/checkpoint.json`：新素材的审计状态与接力 checkpoint 由 GPT 按既有流程更新（Muse 不改设计审计结论）。

## 二十三、批次状态

- Batch 1：11/80（H01、H03–H06、H11–H16；H11/H15 已修订为 v1.2 去印章版，原版保留在 Git 历史）。
- Batch 2：10/80（H02、H07–H10、H17–H20、H23）。
- Batch 3：10/80（H21、H22、H24、B01、B02、B04–B08）。
- 累计：**31/80**；首页 **24/24 已齐全**，八字 7/12，剩余 49 项待后续批次。
- 下一批计划（见 Batch 3 `asset-manifest.json` 的 `batch4_generated_pending_pack`）：B03、B09、B10、B11、B12、Z01、Z02、Z03、Z04、Z05。
- 预览图：`design/gemini-art/batch1/07_Previews/Preview_01_Home_Batch1.png`、`design/gemini-art/batch2/07_Previews/Preview_01_Home_Batch2.png`、`design/gemini-art/batch3/07_Previews/Preview_Batch3_Home3_Bazi7.png`。

## 二十四、紫微描金边角（新增，Batch 6）

| 素材 | 文件 | 尺寸 / 模式 | 现状 | 建议资源 ID（GPT 定） |
|------|------|------------|------|----------------------|
| Z07 | design/gemini-art/batch6/03_Ziwei/Z07_ziwei_star_corner.png | 1024×1024 RGBA，透明 88.5% | 描金边角：金线星芒云纹；实测不透明区 x[187,837] y[184,839]，为沿对角线展开的大幅边角纹样，非小角标；GPT 按卡片角落锚定 | lv_gemini_ziwei_star_corner |

用途：紫微卡片/面板描金星芒边角（修正版，修复此前错位文件）。接线位置待 GPT 定（`Sources/V3ZiweiPage.swift` 相关卡片）。

## 二十五、堪舆青绿山水（新增，Batch 6）

| 素材 | 文件 | 尺寸 / 模式 | 现状 | 建议资源 ID（GPT 定） |
|------|------|------------|------|----------------------|
| F01 | design/gemini-art/batch6/05_Fengshui/F01_fengshui_shanshui_banner.png | 2048×1024 RGB | 青绿山水主横幅：竹＋青山＋亭台＋溪流；中上部暖宣纸留白；强红像素占比 0.00000，目视无文字无印章 | lv_gemini_fengshui_header_banner |
| F02 | design/gemini-art/batch6/05_Fengshui/F02_fengshui_light_shanshui_bg.png | 1536×3072 RGB | 淡青页面背景：中央 80% 区域 100% 浅色平坦像素（最小通道 >210、饱和度 <25，均值亮度约 236–240），留白可叠户型图与文字 | lv_gemini_fengshui_page_bg |
| F04 | design/gemini-art/batch6/05_Fengshui/F04_fengshui_dragon_vein.png | 1024×1024 RGBA，透明 68.5% | 山水龙脉插画：青绿山脉环抱玉水与亭台 | lv_gemini_fengshui_dragon_vein |
| F05 | design/gemini-art/batch6/05_Fengshui/F05_fengshui_classical_residence.png | 1024×1024 RGBA，透明 67.7% | 古典住宅插画：青瓦木构四合院落＋古松翠竹 | lv_gemini_fengshui_residence |
| F06 | design/gemini-art/batch6/05_Fengshui/F06_fengshui_home_env.png | 1024×1024 RGBA，透明 64.2% | 家居环境插画：木格窗棂＋翠竹＋青瓷茶席＋中式客厅 | lv_gemini_fengshui_home_env |
| F07 | design/gemini-art/batch6/05_Fengshui/F07_fengshui_office_env.png | 1024×1024 RGBA，透明 64.3% | 办公环境插画：中式文房书案＋松柏盆景＋青瓷富贵竹 | lv_gemini_fengshui_office_env |

用途：F01 用于堪舆页首，F02 用于页面背景，F04–F07 用于对应功能卡片（龙脉/住宅/家居/办公，具体归属 GPT 定）。**硬规则**：堪舆正式主题为青绿山水，不使用铜制瑞兽替代正式功能素材；F04–F07 为功能示意插画，不承载任何户型、朝向或吉凶结论，真实数据一律由算法与原生 UI 提供。

## 二十六、紫微 Z08–Z12（新增，Batch 7）

| 素材 | 文件 | 尺寸 / 模式 | 现状 | 建议资源 ID（GPT 定） |
|------|------|------------|------|----------------------|
| Z08 | design/gemini-art/batch7/03_Ziwei/Z08_ziwei_three_harmony.png | 1024×1024 RGBA，透明 46.4%（原图 1254×1254 等比缩小） | 三方四正主题插画：星盘圆盘＋星座连线＋祥云；无文字。**与候选分支 G04 同源**（见二十九节） | lv_gemini_ziwei_three_harmony |
| Z09 | design/gemini-art/batch7/03_Ziwei/Z09_ziwei_star_interpretation.png | 1024×1024 RGBA，透明 50.6%（原图 1254×1254 等比缩小） | 星曜解读古籍：星空古籍＋流苏；无文字 | lv_gemini_ziwei_star_interpretation |
| Z10 | design/gemini-art/batch7/03_Ziwei/Z10_ziwei_luck_cycle.png | 1024×1024 RGBA，透明 74.1%（原图 1536×1024 横版 letterbox，不透明区 y[186,795]，无拉伸） | 大限运势星轨装饰：横向带状星轨流带；无文字 | lv_gemini_ziwei_luck_cycle |
| Z11 | design/gemini-art/batch7/03_Ziwei/Z11_ziwei_ai_advisor.png | 1024×1024 RGBA，透明 43.5%（原图 1254×1254 等比缩小） | AI 解盘人物：汉服女子持星盘书卷，通用古风女子、非用户本人；全幅式构图，不透明区贴近画布上下缘（bbox y[0,1024]、x[4,1014]），GPT 集成时留意缩放留边；无文字 | lv_gemini_ziwei_ai_advisor |
| Z12 | design/gemini-art/batch7/03_Ziwei/Z12_ziwei_footer.png | 1024×1024 RGBA，透明 84.5%（原图 1774×887 横版 letterbox，不透明区 y[322,747]，无拉伸） | 星河底部装饰：云纹流带＋流苏；无文字 | lv_gemini_ziwei_footer |

用途：Z08 三方四正主题插画、Z09 星曜解读古籍、Z10 大限运势星轨、Z11 AI 解盘人物、Z12 星河底部装饰；接线位置待 GPT 定（`Sources/V3ZiweiPage.swift` 相关卡片/页签）。Z10、Z12 为横向带状装饰，letterbox 进方图，无变形。

## 二十七、奇门 Q11（新增，Batch 7）

| 素材 | 文件 | 尺寸 / 模式 | 现状 | 建议资源 ID（GPT 定） |
|------|------|------------|------|----------------------|
| Q11 | design/gemini-art/batch7/04_Qimen/Q11_qimen_bronze_corner.png | 1024×1024 RGBA，透明 84.1%（原图 1254×1254 等比缩小） | 玄铜朱砂边角：玄铜朱砂直角边饰＋红流苏，占据左上区域的角部装饰件；无文字 | lv_gemini_qimen_bronze_corner |

用途：奇门页角部装饰（左上锚定）。**硬规则**：Q11 仅作艺术装饰，不得替代真实罗盘、八卦及排盘结果；九宫内容一律由真实算法渲染（见 Batch 5 Q03 锚定说明）。

## 二十八、堪舆 F03 干净版与 F08、F09（新增，Batch 7）

| 素材 | 文件 | 尺寸 / 模式 | 现状 | 建议资源 ID（GPT 定） |
|------|------|------------|------|----------------------|
| F03 | design/gemini-art/batch7/05_Fengshui/F03_fengshui_luopan_decor.png | 1024×1024 RGBA，透明 35.5%（原图 1254×1254 等比缩小） | 无字装饰罗盘（干净重绘版）：绿底金纹罗盘＋太极＋八卦；两处全分辨率裁切核查（中心、左上）无任何可读文字、无数字、无乱码，含乱码旧版问题已解决；F03 缺失状态由本批解决 | lv_gemini_fengshui_luopan_decor |
| F08 | design/gemini-art/batch7/05_Fengshui/F08_fengshui_floorplan_empty.png | 1024×1024 RGBA，透明 43.8%（原图 1254×1254 等比缩小） | 户型图空状态插画：空户型图＋古松＋亭台＋莲花；户型为通用空白布局，无房间标注；无文字 | lv_gemini_fengshui_floorplan_empty |
| F09 | design/gemini-art/batch7/05_Fengshui/F09_fengshui_direction_guide.png | 1024×1024 RGBA，透明 49.4%（原图 1254×1254 等比缩小） | 方位引导装饰：青绿山水＋罗盘＋古松亭台；无文字。**与候选分支 G05 同源**（见二十九节） | lv_gemini_fengshui_direction_guide |

用途：F03 用于堪舆装饰罗盘（仅装饰，不替代真实罗盘）、F08 用于户型图空状态、F09 用于方位引导装饰；接线位置待 GPT 定（`Sources/V3FengshuiPage.swift`）。**硬规则**：堪舆正式主题为青绿山水，不使用铜制瑞兽替代正式功能素材；F08 的户型为通用空白布局，不承载任何真实户型数据。

## 二十九、同源事项：Z08＝G04、F09＝G05（请 GPT 裁决）

- Z08 的 manifest `source_sha256` `617145a6…` 与候选分支 `design/gpt-candidates/` 内 G04（`a_detailed_ornate_celestial_astrological_illustrat.png`，深蓝紫星图＋八芒星）的文件 SHA 逐字相同；像素级独立验证（G04 用 LANCZOS 缩至 1024 后逐像素比对）：平均绝对差 0.000，最大差 8.0（重采样舍入噪声），对照组 G01 vs Z08 为 41.349。**Z08 是 G04 的 1024×1024 等比缩小版。**
- F09 的 manifest `source_sha256` `b578baa5…` 与候选分支内 G05（`a_detailed_transparent_background_png_style_illust.png`，青绿山水＋罗盘＋古松亭台）的文件 SHA 逐字相同；像素级验证：平均绝对差 0.000，最大差 5.0。**F09 是 G05 的 1024×1024 等比缩小版。**
- 口径：两文件按 ID 入库后累计按文件口径报 **58/80**；按净新增画作口径为 **56/80**（49＋7）。请 GPT 裁决是否接受该口径，或要求重绘替代；Muse 不替其决定。

## 三十、累计更正与剩余清单（Batch 7 后，文件口径）

- **真实累计：58/80**（49＋9）。任务书“预期 68/80”为虚数：68＝58＋10（第 4 批），第 4 批（B03、B09–B12、Z01–Z05）从未交付，不得计入。与批 5（52）、批 6（59）同款盲点，第三次出现。本批 manifest 自身未宣称累计总数，但其 `remaining_unfilled` 只列 12 项（Q12、F10–F12、S01–S08），58＋12＝70≠80，同样漏了第 4 批。
- 分主题：首页 24/24、八字 7/12、紫微 7/12（Z06–Z12）、奇门 11/12（Q01–Q11）、堪舆 9/12（F01–F09）、S 0/8。正式 80 项构成：首页 24＋八字 12＋紫微 12＋奇门 12＋堪舆 12＋S01–S08 8 项＝80（S 类为本批 manifest 剩余清单中新出现的类别）。
- **真正剩余 22 项**：第 4 批 10 项（B03、B09、B10、B11、B12、Z01、Z02、Z03、Z04、Z05，从未交付）＋Q12、F10、F11、F12（4 项）＋S01、S02、S03、S04、S05、S06、S07、S08（8 项）；58＋22＝80。
- 接线位置（新增）：Z08–Z12 接 `Sources/V3ZiweiPage.swift`；Q11 接 `Sources/V3QimenPage.swift`（左上锚定）；F03、F08、F09 接 `Sources/V3FengshuiPage.swift`；白名单 `Sources/V3ArtCache.swift:29` 须加 9 个新名（`lv_gemini_*` 体系，GPT 定）；`Resources/V3Art/` 为运行时散文件目录。最终取舍、SwiftUI 集成与视觉终审归 GPT。
- 预览图：`design/gemini-art/batch7/07_Previews/preview.png`（960×960，9 项拼图）。

## 三十一、奇门 Q12（新增，Batch 9）

| 素材 | 文件 | 尺寸 / 模式 | 现状 | 建议资源 ID（GPT 定） |
|------|------|------------|------|----------------------|
| Q12 | design/gemini-art/batch9/png/Q12_qimen_footer.png | 1024×1024 RGBA，透明 87.3% | 奇门页脚：朱砂铜纹横饰带＋中央如意结，两端祥云对称；不含排盘信息；原创矢量渲染（SVG 光栅化），无文字 | lv_gemini_qimen_footer |

用途：奇门页脚装饰。奇门主题由本批补齐 **12/12**。**硬规则**：Q12 仅作装饰，不得替代真实罗盘、八卦及排盘结果。

## 三十二、堪舆 F10–F12（新增，Batch 9）

| 素材 | 文件 | 尺寸 / 模式 | 现状 | 建议资源 ID（GPT 定） |
|------|------|------------|------|----------------------|
| F10 | design/gemini-art/batch9/png/F10_fengshui_improvement.png | 1024×1024 RGBA，透明 76.7% | 改善插画：青瓷花器＋绿植＋书案＋书卷，静物矢量插画；无文字 | lv_gemini_fengshui_improvement |
| F11 | design/gemini-art/batch9/png/F11_fengshui_celadon_card.png | 1536×1024 RGBA，全幅不透明（完整背景） | 完整青瓷卡片背景：圆角描金边框、四角祥云、底部淡山水；中心大面积留白可叠原生文字；无文字、无印章 | lv_gemini_fengshui_celadon_card |
| F12 | design/gemini-art/batch9/png/F12_fengshui_landscape_footer.png | 1024×1024 RGBA，透明 67.0% | 青绿山水页脚：山峦＋瀑布＋底部祥云，透明上半区；无文字 | lv_gemini_fengshui_landscape_footer |

用途：F10 用于堪舆改善插画、F11 用于完整青瓷卡片背景、F12 用于青绿山水页脚；接线位置待 GPT 定（`Sources/V3FengshuiPage.swift`）。堪舆主题由本批补齐 **12/12**。**硬规则**：堪舆正式主题为青绿山水，不使用铜制瑞兽替代正式功能素材；F11、S08 为完整背景，不要求透明。

## 三十三、共享装饰 S01、S05–S08（新增，Batch 9）

| 素材 | 文件 | 尺寸 / 模式 | 现状 | 建议资源 ID（GPT 定） |
|------|------|------------|------|----------------------|
| S01 | design/gemini-art/batch9/png/S01_shared_cloud.png | 1024×1024 RGBA，透明 79.2% | 共享祥云装饰：三层祥云（米白＋青玉＋金线）；无文字 | lv_gemini_shared_cloud |
| S05 | design/gemini-art/batch9/png/S05_shared_corner.png | 1024×1024 RGBA，透明 84.8% | 共享古典回纹角饰：竖＋横描金边框＋祥云，可镜像复用；无文字 | lv_gemini_shared_corner |
| S06 | design/gemini-art/batch9/png/S06_shared_divider.png | 1024×1024 RGBA，透明 98.1% | 共享金线分隔线：金线＋中央如意结，两端金点；分隔线类正常形态；无文字 | lv_gemini_shared_divider |
| S07 | design/gemini-art/batch9/png/S07_shared_wave.png | 1024×1024 RGBA，透明 61.0% | 共享青海波纹：传统青海波纹，圆角裁切框内；无文字 | lv_gemini_shared_wave |
| S08 | design/gemini-art/batch9/png/S08_shared_paper.png | 1536×1024 RGB，全幅不透明（完整背景） | 共享宣纸底纹：均匀米色纸纹、无印章、无文字；程序化纹理，源头为 `source/render_assets.py`（numpy 种子纹理），无 SVG 源文件，属设计而非缺失 | lv_gemini_shared_paper |

用途：S 类为全页共享装饰（云、角饰、分隔线、波纹、纸纹），归属页面由 GPT 定。源文件保留在 `design/gemini-art/batch9/source/`（8 个 SVG＋`render_assets.py`，65 行；SVG 均无 `<text>` 元素，从源头上无文字可渲染）。

## 三十四、累计更正、第八批调查与剩余清单（Batch 9 后，文件口径）

- **真实累计：67/80**（58＋9）。任务书“预期 77/80”为虚数：77＝67＋10（第 4 批），第 4 批（B03、B09–B12、Z01–Z05）从未交付，不得计入。与批 5（52）、批 6（59）、批 7（68）同款盲点，第四次出现。本批 manifest 自身未宣称累计总数，77 来自任务书文本，非 manifest。
- **第八批不存在**：所谓“第八批低分辨率候选”在任何可核查记录中都不存在——`~/workspace/user/files/` 下无 Batch 8 文件；当日日志、第七批 INTAKE、合并 58 清单均无提及；GitHub Gemini 分支完整文件树（573 条）中 batch8 路径为 0 条；两分支 raw 取 batch8 清单均 404；全工作区唯一命中“第八批”是一条 2026-11-14 关于 PR #76 的学习心得，与素材无关。任务书第 5 条“不与第八批低分辨率候选重复统计”因此无法执行比对；本批 9 项按现有全部 198 个 PNG 文件＋58 个 ID 计无重复。**请用户确认第八批的实际下落；第八批文件一旦交付，须按同流程复核并重新去重。**
- 分主题：首页 24/24、八字 7/12、紫微 7/12、奇门 **12/12（Q01–Q12 齐全）**、堪舆 **12/12（F01–F12 齐全）**、S 5/8（S01、S05–S08；S02–S04 待交付）。正式 80 项构成：首页 24＋八字 12＋紫微 12＋奇门 12＋堪舆 12＋S01–S08 8 项＝80。
- **真正剩余 13 项**：第 4 批 10 项（B03、B09、B10、B11、B12、Z01、Z02、Z03、Z04、Z05，从未交付）＋S02、S03、S04（3 项，Batch 10 最终 3 项，核验中）；67＋13＝80。Batch 10 入库后将只剩第 4 批 10 项。
- 接线位置（新增）：Q12 接 `Sources/V3QimenPage.swift`；F10–F12 接 `Sources/V3FengshuiPage.swift`；S01、S05–S08 共享装饰归属由 GPT 定；白名单 `Sources/V3ArtCache.swift:29` 须加 9 个新名（`lv_gemini_*` 体系，GPT 定）；`Resources/V3Art/` 为运行时散文件目录。最终取舍、SwiftUI 集成与视觉终审归 GPT。
- 预览图：`design/gemini-art/batch9/07_Previews/preview.png`（1200×960，9 项浅/深双底拼图）。

## 三十五、共享装饰 S02–S04（新增，Batch 10）

| 素材 | 文件 | 尺寸 / 模式 | 现状 | 建议资源 ID（GPT 定） |
|------|------|------------|------|----------------------|
| S02 | design/gemini-art/batch10/png/S02_shared_crane.png（原图：originals/S02_shared_crane.png） | 工程版 1024×1024 RGBA，透明 70.98%；原图 1254×1254 RGBA | 共享仙鹤装饰：白鹤展翅、红顶、金线描翅、青黛翼羽；工程版为原图等比缩小至 984px、四周各留 20px 透明边距，无放大无拉伸无裁切（像素差 0.000）；原图无 ICC 按 sRGB 解读，工程版嵌 sRGB ICC；两版须同时入库；无文字 | lv_gemini_shared_crane |
| S03 | design/gemini-art/batch10/png/S03_shared_pine.png（原图：originals/S03_shared_pine.png） | 工程版 1024×1024 RGBA，透明 62.50%；原图 1254×1254 RGBA | 共享松树装饰：虬曲古松、青黛松针、盘根；两版对应关系同 S02（像素差 0.000）；无文字 | lv_gemini_shared_pine |
| S04 | design/gemini-art/batch10/png/S04_shared_bamboo.png（原图：originals/S04_shared_bamboo.png） | 工程版 1024×1024 RGBA，透明 68.05%；原图 1254×1254 RGBA | 共享竹子装饰：两竿翠竹、金边竹叶；两版对应关系同 S02（像素差 0.000）；竹竿底部止于 y≈988，距下缘 36px 透明留白；无文字 | lv_gemini_shared_bamboo |

用途：S02–S04 为 G03 公共装饰组合图 7 元素中仙鹤、古松、翠竹三项的独立高清版，S 类为全 App 通用装饰元素，使用页面由 GPT 定（首页 `Sources/V3LockedShell.swift`、各主题页装饰位为候选位置，不得替代任何真实排盘数据）。本批包内无 SVG 源文件与纹理渲染源码（只有 PNG 原图＋工程版＋清单＋预览图）。预览图：`design/gemini-art/batch10/07_Previews/preview.png`（960×690，3 项浅/深双底拼图）。

## 三十六、累计收口（Batch 10 后，文件口径）

- **真实累计：70/80**（67＋3）。分主题：首页 24/24、八字 7/12、紫微 7/12、奇门 **12/12**、堪舆 **12/12**、S **8/8（S01–S08 齐全）**。正式 80 项构成：首页 24＋八字 12＋紫微 12＋奇门 12＋堪舆 12＋S01–S08 8 项＝80。
- **真正剩余仅第 4 批 10 项**：B03、B09、B10、B11、B12、Z01、Z02、Z03、Z04、Z05（从未交付，逐项实测 404；batch4 目录不存在）；70＋10＝80。第 4 批一日不交付，累计一日停在 70/80，不得把未交付项计入。
- 第八批调查结论（Batch 9/10 两路独立调查一致）：所谓“第八批低分辨率候选”在任何可核查记录中都不存在；任务书“替换第八批低分辨率候选”在库内是空操作——无文件可替换；S02–S04 是这些 ID 的首次交付，不构成重复统计。第八批文件一旦交付，须按同流程复核并重新去重。
- 接线位置（新增）：S02–S04 白名单 `Sources/V3ArtCache.swift:29` 须加 3 个新名（`lv_gemini_*` 体系，GPT 定）；`Resources/V3Art/` 为运行时散文件目录。最终取舍、SwiftUI 集成与视觉终审归 GPT。
## 三十七、Batch 4 入库（2026-11-30，GPT 补制 10 项，第 4 批闭合）

- 来源：用户 2026-11-30 10:54 直发 `Sansu_V3_Batch4_Muse.zip`（9,242,697 字节，外层 SHA256 `b0d357e11381aab60fbdfee47ded73db18b3707fdbffa090e8e2f731e96e22dc`，用户未给预期值、此为实测登记值）；包内 CRC 13/13 OK、包内 SHA256SUMS 10/10 OK、manifest 10/10 逐项一致。
- 本批 9 项 1024×1024 RGBA＋Z01 1536×3072 RGB（整页不透明底）；10 项均无 sRGB ICC（与批 7/9/10 全带 sRGB 不同，iOS 无 ICC 按 sRGB 渲染，非阻塞，已记备注）；与 70 项已入库及 5 张候选原图比对，字节级重复 0 项。
- 逐项视觉核验（深浅双底合成＋Alpha 图＋1:1 放大）：
  - B03 中央透明区：初查框内 15,243 个非透明像素，定位后确认为右上／左下角竹叶设计本身（3×3 网格仅两角有值、中央行列为 0），中央 400×400 全透明，无残留；金框深色底无白边。PASS。
  - B09 书页：空白无字；Alpha 图证顶部 128 行为全透明、无矩形残留白底；18,251 个纯白不透明像素均为书页／卷轴纸面／云纹本身。PASS。
  - B10 雾气：山间雾气柔和过渡、无带状断层；深色底无白边。PASS。
  - B11 衣袍：通用古风道人（非用户本人），袍纹边缘干净、无文字。PASS。
  - B12 卷轴底饰：深浅底均干净。PASS。
  - Z01 星空页背景：整页不透明底，星空＋远山＋云，无文字；1536×3072 为竖版整页尺寸，合用。PASS。
  - Z02 浑仪头图：环带刻度有微小拟数字刻痕（1:1 可见，显示尺寸下不可读），判定为仪器刻度装饰、非可读乱码；已在 #20 回执向 GPT 反馈复审，如 GPT 要求重绘则替换。PASS（附注）。
  - Z03 宫位中心：69.43% 半透明为圆形径向柔和衰减（中位 Alpha 252），非洗白；无文字。PASS。
  - Z04/Z05 矢量转 PNG：金色星座连线与双环刻度，深色底清晰、浅色底淡雅，线条无锯齿断裂。PASS。
- **真实累计：80/80**（70＋10）。第 4 批 10 项全部入库，80 项账闭合：70＋10＝80；八字 12/12、紫微 12/12、奇门 12/12、堪舆 12/12、首页 24/24、S 8/8。无重复、无遗漏。

| ID | 目标文件 | 字节 | SHA256（前 12 位） | 建议运行时名 |
|---|---|---|---|---|
| B03 | `design/gemini-art/batch4/02_Bazi/B03_bazi_sizhu_frame.png` | 467,462 | 8a3ed5b08dfa | `lv_gemini_bazi_sizhu_frame` |
| B09 | `design/gemini-art/batch4/02_Bazi/B09_bazi_shishen_decor.png` | 782,003 | 08f5001f46df | `lv_gemini_bazi_shishen_decor` |
| B10 | `design/gemini-art/batch4/02_Bazi/B10_bazi_dayun_shanshui.png` | 1,042,619 | cabae363edf4 | `lv_gemini_bazi_dayun_shanshui` |
| B11 | `design/gemini-art/batch4/02_Bazi/B11_bazi_mingju_daoist.png` | 735,196 | 8cbed7be97f7 | `lv_gemini_bazi_mingju_daoist` |
| B12 | `design/gemini-art/batch4/02_Bazi/B12_bazi_scroll_bottom_decor.png` | 717,224 | 41b6851f01d2 | `lv_gemini_bazi_scroll_bottom_decor` |
| Z01 | `design/gemini-art/batch4/03_Ziwei/Z01_ziwei_starry_page_bg.png` | 2,679,409 | e0d6c77afa7c | `lv_gemini_ziwei_starry_page_bg` |
| Z02 | `design/gemini-art/batch4/03_Ziwei/Z02_ziwei_armillary_header.png` | 1,028,950 | 3d99d8f82418 | `lv_gemini_ziwei_armillary_header` |
| Z03 | `design/gemini-art/batch4/03_Ziwei/Z03_ziwei_palace_center.png` | 1,637,113 | 8438cf9d5e1b | `lv_gemini_ziwei_palace_center` |
| Z04 | `design/gemini-art/batch4/03_Ziwei/Z04_ziwei_stars_decor.png` | 26,799 | 03fe432424d2 | `lv_gemini_ziwei_stars_decor` |
| Z05 | `design/gemini-art/batch4/03_Ziwei/Z05_ziwei_orbit_ring_decor.png` | 150,918 | bec740342ab3 | `lv_gemini_ziwei_orbit_ring_decor` |
