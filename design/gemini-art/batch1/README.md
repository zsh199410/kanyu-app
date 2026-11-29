# Sansu V3 Art Expansion — Batch 1 (`01_Home` 11 项已交付素材)

本压缩包为《三术合参 iOS 5.0 Pro｜完整原创艺术素材补强工程》第 1 批正式交付包，包含已完成独立高清生成与后处理的 **11 / 80** 项 `01_Home` 正式艺术素材、总览质检图、元数据清单及真实 SHA256 校验文件。

## 目录结构

- `01_Home/`：11 项正式独立 PNG 素材（sRGB）
  - `H01_home_shanshui_banner.png`：`2048×1024` RGB PNG（青绿山水完整横幅）
  - `H03_home_chibi_dazuo.png`：`1024×1024` **真实 RGBA Alpha 透明背景** PNG（Q版道家打坐人物）
  - `H04_home_chibi_guji.png`：`1024×1024` **真实 RGBA Alpha 透明背景** PNG（Q版道家手持古籍人物）
  - `H05_home_chibi_luopan.png`：`1024×1024` **真实 RGBA Alpha 透明背景** PNG（Q版道家手持罗盘人物）
  - `H06_home_chibi_guanxing.png`：`1024×1024` **真实 RGBA Alpha 透明背景** PNG（Q版道家观星人物）
  - `H11_home_theme_zonghe.png`：`1536×1024` RGB PNG（综合解读插画）
  - `H12_home_theme_shiye.png`：`1536×1024` RGB PNG（事业解读插画）
  - `H13_home_theme_caifu.png`：`1536×1024` RGB PNG（财富解读插画）
  - `H14_home_theme_guanxi.png`：`1536×1024` RGB PNG（关系解读插画）
  - `H15_home_theme_shenxin.png`：`1536×1024` RGB PNG（身心解读插画）
  - `H16_home_theme_huajie.png`：`1536×1024` RGB PNG（化解与改善插画）
- `02_Bazi/` ~ `06_Shared/`：预留主题目录（待后续批次补齐剩余 69 项）
- `07_Previews/Preview_01_Home_Batch1.png`：本批 11 项素材总览预览图（含棋盘格与深色背景 `#1E1A2E` 透明边缘去白边质检区）
- `asset-manifest.json`：完整元数据清单（含编号、原生尺寸、输出尺寸、透明通道占比、文件字节数与 SHA256）
- `SHA256SUMS.txt`：所有 PNG 文件真实 SHA256 校验码

## 质检与工程集成说明

1. **真实 Alpha 透明背景（H03–H06）**：全部采用连续距离软边缘抗锯齿 + 白色背景反混色（Color Decontamination）算法处理，且已手动扣除 `H03`/`H06` 云尾及北斗星斗内部封闭白洞；在深色背景 `#1E1A2E` 上无残留白边或锯齿。
2. **尺寸与比例对齐**：`H01`（原生 `1456×720`）与 `H11–H16`（原生 `1264×848`）均经 ≤0.6% 居中微裁锁定精确比例后，以 Lanczos 滤镜输出至规格要求尺寸（`2048×1024` / `1536×1024`），并嵌入标准 sRGB ICC 色彩配置文件。
3. **待复核细节提示**：`H11_home_theme_zonghe.png` 与 `H15_home_theme_shenxin.png` 左上角沿用了原横幅风格的古典朱砂篆印点缀；如严格验收要求完全移除印章元素，可在下一批次一并替换重绘。
