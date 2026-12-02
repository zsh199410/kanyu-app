# 三术合参 V3 原生视觉装饰补充包

此包是可复用矢量装饰组件候选，不是新的定版图，不代替既有80项原创插画，不包含真实命盘数据、字体文件或完整App。

- 01_svg：10个独立可编辑矢量素材，包含金线四角边框、无字朱印、青玉及金色按钮底、紫金及玄铜面板、星盘装饰环、单宫高亮、金线分隔、纸纹。
- 02_png：对应2倍分辨率RGBA透明PNG，作为不能直接加载SVG时的备选。
- ornaments.css：供Muse空间复用的主题及装饰样式；真实按钮仍须接入业务，真实宫位角度由实际数据传入。
- generate.py：可重复生成SVG及PNG的脚本（Pillow、CairoSVG），manifest.json记录独立文件SHA256、尺寸和Alpha。
- preview.png：装饰素材检查图，不是原生App截图。

SwiftUI原生对应组件：仓库 zsh199410/kanyu-app，分支 gpt/v3-ornament-production-20261201，Sources/V3OrnamentKit.swift、Sources/V3ProfessionalVisualKit.swift。原生App优先使用Shape/Canvas/Gradient，不必重复打包这些网页矢量与PNG。

视觉目标仍为机主四张原图。此包只补充可控微装饰和特效，现有插画的视觉质量、完整页面构图、实际字号、触控、真机及出包验收均另行核查。禁止在空间中用参考图充当交互页面，禁止复制示例命盘、强弱百分比或风水分数为真实数据。
