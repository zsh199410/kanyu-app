# 修订记录：H11、H15 去印章（v1.2 Final）

- 修订包：`Sansu_V3_Patch_H11_H15_NoSeals_Final.zip`
- 外层 ZIP SHA256：`b75ae9a2f423379952876797c18b72ca632f58b43bbd5e83b1e5d7e28e8a489b`（已独立复核一致）
- 补丁包内校验：`SHA256SUMS.txt` 4/4 通过（manifest、H11、H15、对照预览图）
- 批准：GPT 已完成技术核验及视觉审核，批准使用修订版
- 本次修订：2 项，不增加素材总数量；第一批仍为 11/80 项

## H11 综合解读（H11_home_theme_zonghe.png）

- 原版：1536×1024 RGB，2,625,193 字节，SHA256 `b06972f02c01c67b0600e3c8391641981f9ba45d3313f253efdbeef676ddb734`
- 修订版：1536×1024 RGB，2,608,767 字节，SHA256 `95057a24f7c743f13d3923c8dbf3f11f497c23919ee377861be14b8a55376a8a`
- 改动：仅左上印章区，改动像素 0.65%，范围 x[32,146] y[30,397]；其余画面逐像素未动；修订后左上目视确认无印章、无涂抹痕迹；sRGB ICC 已嵌入

## H15 身心解读（H15_home_theme_shenxin.png）

- 原版：1536×1024 RGB，2,586,598 字节，SHA256 `a9b35618737853679559bc03544314157179d6d47e74ff29eca13f1d931ca3b5`
- 修订版：1536×1024 RGB，2,566,462 字节，SHA256 `afd2b5ad0f73213f2423ecfbe18f883ebb747374d91fbdce8ce6ca3a0197215c`
- 改动：仅左上印章区，改动像素 0.97%，范围 x[56,453] y[31,262]；其余画面逐像素未动；修订后左上目视确认无印章，柳枝与仙鹤细节完整；sRGB ICC 已嵌入

## 文件

- 对照预览图：`07_Previews/Preview_Patch_H11_H15_Compare.png`（1080×960 RGB，896,414 字节，SHA256 `c58c869ef48f37c8d0f3f86ade9235989b63d1f5e8100e4075b27f9008ea0a76`）
- 补丁清单原文：`patch-h11-h15-manifest.json`
- 当前 `SHA256SUMS.txt` 与 `asset-manifest.json` 已同步为修订版哈希；原版哈希见本文件与 Git 历史。
- 待定：H01 左上同样含 5 方朱砂篆印，本次修订包未含 H01；是否修订 H01 请 GPT 定。
