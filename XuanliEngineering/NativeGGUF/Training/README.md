# 玄理阁 AI Pro · 唯一正式模型迁移

状态：机主裁决先完成 App，初版采用原版 Qwen3.5-2B + 离线 RAG；微调延期至 App 交付后，不再作为首版发布前置条件。训练工程仅保留供后续使用，尚未训练、未发布。当前工程锁定的 512 MiB 文件/768 MiB 总预算与原生 C++ 双倍文件内存门禁不能加载 2B；保留旧基线以供工程对照，不改变它的锁定合同。正式用户界面不展示旧模型选择；工程启动参数 --xl33-model-engineering 才能访问旧归档/测试页。

## 训练（后续版本，不阻塞 App）

使用具备 BF16 CUDA 的已授权主机。建议 12 GiB 以上显存，实际需求以 GPU 测试为准。训练方法从 QLoRA 调整为 BF16 LoRA，依据 Unsloth Qwen3.5 文档。训练后才量化，不对 GGUF 直接训练。运行前确认兼容 Python、CUDA、PyTorch、Unsloth、Transformers 5.x、PEFT、datasets、accelerate。训练脚本记录实际版本，尚未经过 GPU 执行。

```bash
python verify.py seed-draft.jsonl --smoke
python train.py --dataset seed-draft.jsonl --output smoke-output --smoke
python verify.py reviewed.jsonl
python train.py --dataset reviewed.jsonl --output training-output
```

草稿 24 条（18 训练候选、6 独立评测候选），仅演示行为及训练管线，不能作为专业训练成品。正式数据须按领域独立审阅并提供版权/审核收据，每领域至少100条训练及20条独立评测；不同 split 不得共用 case_group。只用获准公版原文及合成案例，不导出用户命主资料。569 条隔离古籍原文不得直接晋升至受信引用或训练集。当前三个受信引用来自 XLClassicsSeed.swift。

## 后续微调版发布前

训练脚本输出 adapter、训练指标、基线/微调后独立评测生成文本与文件哈希。仅有训练 loss 不足以判断合格；由人工审核逐项核实四术真实盘面、引用、缺项、跨人隔离及拒绝虚构。审核通过后在兼容工具链合并 LoRA，使用支持 Qwen3.5 的已固定版本 llama.cpp 转换 HF 权重并量化 Q4_K_M；记录源模型、数据、adapter、合并权重、工具版本和最终 GGUF SHA256/字节数。模型不包含视觉投影器作为用户端依赖。升级原生推理框架必须独立验证 Metal、内存预算、上下文、取消、卸载及错误路径；不得修改冻结门禁以宣称通过。真机离线验收后才将唯一正式模型的实际 SHA256 和下载地址写入发布清单。所有阶段均禁止自动发布和收费 GPU 调度。
