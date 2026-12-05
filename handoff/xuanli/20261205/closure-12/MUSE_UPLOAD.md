# 第十二包：工程收口与素材预检（不增加图片）

上传目录 `handoff/xuanli/20261205/closure-12/`，分支 `gpt/xuanli-asset-handoff-20261205`。不动 main、旧引擎、冻结合同及正式 IPA。保留之前所有原件，不自动替换锁定五图。

1. 先补齐第九包4张、第十一包38张（以最新 Git tree 为准）。`archive-index.json` 包含前十一包391张新增 PNG 的精确路径、原始 SHA256、Git blob SHA1、像素尺寸；另有144张旧候选须与冻结基线逐件比对。不要重复上传图片。
2. 在该分支检出后安装 Pillow（如尚未安装），在仓库根运行：`python handoff/xuanli/20261205/closure-12/verify_materials.py handoff/xuanli/20261205 --git-ref HEAD`。缺失/哈希错误/旧素材不一致必须报红。当前本地仅有391张新增原件，已全通过，不声称本地144张旧候选已验。
3. `runtime-routes.json` 196项：165个独立PNG候选、25个原生组件候选、6个仅归档固定示意素材。每项候选路径和3x最大绘制尺寸是限制，不是视觉批准。禁止整屏、图集、固定评分、错误罗盘、假户型作为真实运行时数据。实际原生绘制尺寸按内容边界核对；不够用须报告并重绘或走已验证的高清原件。
4. `symbol-routing.json` 保留99个既有引擎键，包含装饰图标映射及 native_text；不得从图像读取术数名称，不按数组顺序替代真实引擎 ID。所有文字与动态数据由真实引擎提供。
5. `native/XuanliDynamicSurfaces.swift` 提供五行环、九宫格、罗盘指针、复选框、评估表盘、全尺寸报告封面六种候选，与第十一包原生组件互补。已通过 Linux Swift 语法解析，未做 iOS SDK 类型检查、实际布局、传感器、PDF、模型或真机验证。罗盘传入经真实传感器及坐标系校准的朝向，九宫顺序由引擎明确提供，报告封面使用原生排版而非拉伸缩略图。不得自动启用归档插画。报告样式还需对版。
6. 每个有效候选必须提供 `approvals.json` 记录：`id, mode, reviewer, commit, evidence, binding`，图片还须提供 `path, sha256, rendered_art_pt`，原生组件须有 `native_test_passed:true`。运行 `verify_materials.py ... --git-ref HEAD --approvals approvals.json --require-runtime`，作为证据完整性门禁，不能替代独立视觉和 Xcode 验收。缺证据则阻塞。无批准样例，以免误判完成。
7. #20 回执：实际完整 HEAD、535张归档PNG验证、196项路由的批准/未批准、99键绑定、Xcode编译、逐页视觉、真机、真实引擎等价测试及剩余缺口。新工程独立整合须经机主授权，不提前正式出包。
