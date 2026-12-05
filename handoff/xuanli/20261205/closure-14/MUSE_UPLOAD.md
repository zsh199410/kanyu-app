# 第十四包：玄理阁原生组件与素材合同增补

仓库 zsh199410/kanyu-app，素材暂存分支 gpt/xuanli-asset-handoff-20261205；上传整个 closure-14/ 至 handoff/xuanli/20261205/。校验 SHA256SUMS.txt。不要覆盖五图、旧算法或 main。此包是一次性合成的候选增量，并非正式 App。

## 工程接入
- 11/12包现有按钮、五行环、强弱条、综合评估、方形复选框继续复用。本包新增统一玻璃、五态按钮、五页导航、十二宫交互轮盘、九宫真实字段、罗盘最短角度更新、校准状态、背景三层、品牌、输入及空态、粒子和流光、缓存、模型状态面板、高清封面和单页PDF导出候选。
- 先建独立 iOS 17+ target 与独立 bundle ID，不修改旧 target。把批准的素材纳入独立资源目录；禁止整屏参考图、图集、示意数据、候选全集直接进入运行时。原生组件使用 caller 提供的真实状态和动作。根据锁定参考审核颜色、比例、字体；当前 token 是候选值，不声称像素一致。
- 紫微 slots 由冻结引擎明确提供顺时针显示顺序；不得按图集顺序或索引猜测命宫。奇门宫位、九星八神由旧引擎适配，不伪造。罗盘 dial 必须是已验证原图、needle 确认初始北向，适配传感器朝向及真北/磁北语义；本代码只显示传入的朝向，并不执行物理校准。
- 背景三层必须实际确认独立图层的前、中、远语义、清晰度和视差效果；本包只提供容器，不声称已有全部分层素材。品牌、启动页和 AppIcon 必须接入 Asset Catalog，实机核验。
- 模型状态面板不是本地模型推理。需接入实际设备端运行时、NAS服务、可取消下载、SHA256、知识库检索、离线/权限等。旧 PromptCenter 不能当作 AI 推理。PDF 仅封面单页候选；报告正文继续复用成熟分页引擎并通过 PDFKit 方向、字体、元数据、页数及分享测试。
- 资源缓存仅用于 XL14CachedArt，其他组件 Image 调用仍须按需改接/验收；检查内存告警、解码并发、大图释放、前后台。粒子需传入当前可见状态。玻璃使用原生材质及模拟边缘光，不等同真实光学折射。统一弹窗/分享调用方仍须接入原生 sheet/alert/share。触觉反馈及无障碍必须真机验收。

## 验收
在素材分支检出后运行：`python3 handoff/xuanli/20261205/closure-14/contracts/verify_materials.py handoff/xuanli/20261205 --git-ref HEAD`。新版索引396新增+144旧=540，最后5个封面已纳入；恢复随包 cover metadata 至原 covers-13 目录时注意不改原图。通过归档预检不等于运行时通过。190项非归档路由须提供实际审批和绑定证据，使用 `--approvals <json> --require-runtime`。
Linux 验证：`swiftc -frontend -parse native/*.swift`；`swiftc native/XL14Geometry.swift tests/GeometryTests.swift -o /tmp/xl14_geometry && /tmp/xl14_geometry`。tests/GeometryTests.swift 为独立命令行测试，不加入 App target。必须另跑 Xcode typecheck/build/test，检查动态字体、VoiceOver、减少动态/透明度、触觉、五页真机截图、报告导出、引擎golden等价回归。所有实际缺口闭环后才合成，正式 IPA 继续锁定。

请在 #20 回执 HEAD、实际文件清单、540图校验、真实编译/绑定/测试证据。未通过项目明确列出。
