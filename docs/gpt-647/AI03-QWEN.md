# Qwen model asset preflight (AI03, developer tool)
Model candidate: mlx-community/Qwen3.5-2B-MLX-4bit. Community conversion and upstream list Apache-2.0. Public revision 93760be4f1f69842a46bc13dbdc0f19e291392a3; weight 1722271785 bytes; SHA256 713fe7e5d3c3965f7106b0d0ee17615f7869c23c8d327996df8c1196fbcf07d5, recorded from public raw pointer on main and corroborated by current model file page. Fixed-revision raw endpoints and API metadata were not accessible in this session. Do not treat these as all-file verification.
Sources:
- https://huggingface.co/mlx-community/Qwen3.5-2B-MLX-4bit/commit/93760be4f1f69842a46bc13dbdc0f19e291392a3
- https://huggingface.co/mlx-community/Qwen3.5-2B-MLX-4bit/blob/main/model.safetensors
- https://huggingface.co/mlx-community/Qwen3.5-2B-MLX-4bit/raw/main/model.safetensors
- https://huggingface.co/Qwen/Qwen3.5-2B
- https://github.com/ml-explore/mlx-swift-lm/tree/3b339ad6e3b3f44c8121ecff5131c7fd55e075e6
Developer-only preflight: python3 docs/gpt-647/verify_qwen_snapshot.py --self-test ran 13/13 synthetic checks, zero failures (script Git blob 14a16b942fde8ab3fbe207f500feb26c742aa484). --verify MODEL_DIRECTORY explicitly fetches bounded public metadata at the pinned revision then checks every required local file with exact size and digest; rejects missing/extra files and symlinks. The real remote metadata route and actual 1.72 GB weights have not been verified by executing this command. No automatic download, no model weights distributed, no private data transmitted. This script is not an app installer or a runtime adapter and must not be treated as one.
Remaining: verify pinned metadata and all auxiliary file hashes, architecture-specific MLX loader/tokenizer, lock compatible transitive dependencies, test iOS device RAM/thermal/latency/offline/selection output, then integrate model manager and user-initiated download/resume/delete. No cloud inference, no new CI, no release.
