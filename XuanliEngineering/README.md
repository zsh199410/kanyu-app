# 玄理阁工程验证（第十五批）
独立研发分支、独立子目录和验证目标。没有改旧项目文件，也没有改锁定五图与归档素材。
本目标不是正式 App，不假装五页已完成。需要 Xcode 26+ 和 XcodeGen，执行 cd XuanliEngineering && xcodegen generate，再选可用模拟器运行 xcodebuild test。当前未执行 iOS SDK 编译或 CI。
- Apple Foundation Models：仅设备系统模型确实可用时推理；系统可能拒绝请求。不自动切换远程。
- 兼容 OpenAI chat/completions 的 HTTPS SSE：每次确认发送、临时凭证、取消、不跟随重定向。只支持 HTTPS（NAS 需可信证书或可信 TLS 反向代理），不放开 ATS；不宣称任意 NAS 可直接使用。
- GGUF：只做安全范围内的本地导入、哈希、预算、枚举、删除；尚未接 llama.cpp/MLX，尚未绑定 UI，未实现模型下载/续传。
- 知识库：词法检索接口，未导入古籍全文，未绑定真实排盘上下文。不得把无数据输出视为命书。
- 工程验证 UI：推理选择、临时配置、状态、输出、取消；正式五页需接第十四包及真实引擎。
下一步：先通过 iOS 类型检查与测试，补充 HTTPS 流异常/取消/模型导入测试；真实设备测试 Apple 模型、NAS。安全审核后接入独立 App 正式目标。禁止合并旧 main 或打正式 IPA。
参考 Apple Developer Foundation Models / SystemLanguageModel / LanguageModelSession 官方文档。测试源码存在，不声称已运行。
