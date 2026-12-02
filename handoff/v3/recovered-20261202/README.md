# 三术合参 V3 资源入库交接（2026-12-02）

此目录为实际资源文件，不是 IPA，也不是视觉通过结论。四个原始 ZIP 保留原字节；30 项独立 PNG、20 项 SVG 已提取，供审查。原始 206 个成员均可在 ZIP 中找回（含复用项）。

目标仓库：zsh199410/kanyu-app；建议在当前材料分支的最新 HEAD 上进行，不覆盖 main。先确认最新 HEAD 与上次 b99a65c 的关系，确认没有重复或冲突再提交。将本包中的 handoff/v3/recovered-20261202 整目录复制到工作树同路径，执行 `python3 handoff/v3/recovered-20261202/verify.py`，再以 `git add -- handoff/v3/recovered-20261202` 精确暂存。核对 git diff --cached 后提交并 push。远端入库后重新下载校验 SHA256，向 Issue #20 报告实际提交 SHA。若已有相同资源，优先复用，禁止覆盖现有不同字节的文件。

不将候选自动标为视觉合格；R01–R20 逐项核对版面后才接入 Resources/V3Art 与 V3AssetIndex，O01–O10 优先复用原生 Shape/Canvas，网页素材归档不必重复塞入 IPA。源图与参考图不得用作整页背景。实际 Xcode 编译、手动八字入口修复、同 SHA RC 和真机签名仍必须完成。
