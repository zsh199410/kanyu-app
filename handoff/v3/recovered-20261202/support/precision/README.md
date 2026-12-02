# 三术合参 V3 精修生产材料补充包

**状态：素材与组件候选，非最终 UI 验收、非 IPA。** 以机主四张709×1536定版 JPEG 为最高视觉依据，奇门另用旧交接包的支持参考图。

## 内容
- `art/`: R01–R06 六件真实 Alpha 的生成插画（每件原生512×512，未放大；低透明残留清理，后三件边缘渐隐）；R07–R16 十件矢量几何的透明PNG导出。R00为生成原始整张素材表，不是运行时页面。
- `svg/`: R07–R16 可缩放独立矢量源。
- `web/`: CSS 材质、状态、动效及可打开的双背景真实素材预览，按钮仅示范组件交互，不是假 App。
- `swift/`: Foundation 精确坐标几何及 SwiftUI 数据绑定组件候选。依赖现有工程的 V3Module、V5Typography、V3OrnamentKit 等。未在 Xcode 中类型检查。
- `spec/`: 42个主布局区域的人工比例估测、资源映射、精修资源及复用图标的SHA256清单。人工边界不是截图级像素测量。
- `qa/`: 17项几何检查的源码和输出、真实透明图浅深背景对照、已检查的70项本地原创候选与原始交接图预览。
- `reused/`: 56 SVG + 56 PNG原有模板、原有AppIcon；此前装饰包与四张原图ZIP原封复用，不计为新增，不提供字体二进制。

原始80项候选仍以 GitHub 素材分支 `5771db5494c234fbacadfbb4f14ecea3a74e33a9` 的 `design/gemini-art/asset-manifest.json` 为准。本次本地实际查看70项；另10项Batch4在仓库存在，未取得本地图片字节，因此不能判定它们最终视觉合格。新增16项不计入原始80项。先比较旧素材与精修候选再选择，不自动覆盖原图。

## 生产接入
1. 原图ZIP确认SHA。按照`spec/reference_layout.json`校对布局，实际安全区和动态字体优先。
2. 将通过逐项视觉检查的独立PNG加入 `Resources/V3Art`，以唯一ID登记文件和哈希，更新 V3AssetIndex 白名单；不能把候选自动全部纳入 App。
3. 原生组件依赖现有SwiftUI工程，基线 `e8979d952160b5a4eb925f5fc16e63187de6a77b`，不得改排盘算法、冻结测试、golden 和用户数据。
4. 户型叠层的 northBearing 是已确认的图面北向旋转，不等于原来记录的住宅朝向。未经转换不得直接传入旧 orientation。缺少校准时不画方位扇区；演示用户型不能当真实数据。
5. 使用真实App截图和原图同尺寸对比，逐页通过字号、插画、布局、光效和触控检查后再批准。新的512px插画足以用于部分小图位，但大图可能仍需独立高分辨率源；不能宣称像素级100%一致。

## 复现
`python generate.py` 需要 Pillow、numpy、cairosvg，使用已保存 R00 原图生成6裁切、10 SVG及10 PNG；`swiftc swift/V3PrecisionGeometry.swift qa/main.swift -o /tmp/sansu-geometry && /tmp/sansu-geometry` 执行纯几何检查。`swiftc -frontend -parse swift/*.swift` 仅为语法解析，不代表iOS编译。
