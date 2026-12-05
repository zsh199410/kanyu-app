# Muse 交接：玄理阁素材完整入库

目标仓库：zsh199410/kanyu-app
分支：gpt/xuanli-asset-handoff-20261205
目录：handoff/xuanli/20261205/

1. 解压本包，按 transfer-manifest.json 核验全部 PNG 的 SHA256、字节数、尺寸和透明像素；不得压缩改写原件。
2. 原样上传 reference/、atlas_a/、atlas_b/、supplemental/、latest-atlases/、cropped-candidates/ 及全部清单和说明。保留仓库现有144张旧候选素材与原有交接文件。不要覆盖不一致文件；先报告冲突。
3. reference/ 的5张定版为唯一母版，候选图集只做拆分来源。禁止以整屏或带固定数据的图替代原生 UI。
4. 按 requirements.md 逐项复核剩余缺口，新增6张图集需继续拆分；生肖、节气、十神、星曜、八门九星八神等准确映射必须人工与引擎核对。重新制作不合格素材；游戏化图集仅归档。
5. 最终使用素材逐个登记来源、SHA256、尺寸、透明边缘、用途、绑定；真实数据、罗盘刻度、动态命盘、状态按钮由原生实现。
6. 上传后重新读取 Git tree 核验实际文件及 HEAD，向 Issue #20 回传已上传数、失败项、剩余缺口及证据。暂不合成、打包或改 main、旧算法、冻结合同。

注意：本包是候选交接，不代表素材已全部合格。
