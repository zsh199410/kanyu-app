# 全量素材交接 · 2026-12-02

状态：仅清单入库，二进制待传输。使用机主对话中的 `Sansu_All_Artwork_Transfer_20261202.zip`（SHA256 bd5dd0d0c96710842a5a2e8b0437431e1264edd756e2daddf88f02e3ea308b5e）。外层超过 GitHub 单文件限制，禁止直接提交外层ZIP。

1. 校验外层 SHA256，解压；逐项与 transfer-manifest.json 校对。主候选四主题使用 V5_Theme_Artwork_Candidate_60.zip，另一个60项裁切包仅保留作为备选，不重复接入。四张最新整版图也是备选原图，不能替代独立高清资源或计作新增60项正式资源。
2. Muse 按 design/v5/stage-theme-candidate.py 的预检、--apply 流程实际入库60项。其余29项 R/O 从原始 patch ZIP 逐个核对并提交；已存在 O09 必须保持字节一致。原始档案、备选裁切及新原图保存在独立 handoff 目录，不进入 App bundle。
3. 回传实际远端 HEAD、每个PNG的SHA256/Git blob、原生bundle校验、CI链接。保留冻结60张旧素材及核心算法。不能将本次清单提交当作素材入库，不提前生成正式IPA。
