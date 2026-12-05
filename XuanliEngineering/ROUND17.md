# 第十七轮：B1/B2/B5 证据补交及本地资料层
B1: 以素材分支 46f0dc821f3cdfbae724970da483e17e511b0f39 的 GeometryTests.swift 原 blob 5466ef8f5b871786b2e0c54b82f7fc62a5870731 补齐，并登记该提交为额外父提交。两基线之间仅此文件新增。
B2/B5: 18/24 是 Linux 独立可执行检查程序的断言计数，不是 XCTest 数量。Muse 对 XCTest 各16个运行时断言的区别正确。提交独立测试源码及实际复跑 stdout；运行 bash Evidence/run-linux.sh。不能宣称 XCTest 或 iOS 通过。
本轮 XLDataStore actor 实现 UUID 档案、显式保存/读取/删除对话、跨档案隔离、有限容量、原子文件写入、损坏拒绝、知识库 JSON 导入和词法检索。Linux Swift 24项通过。iOS 文件保护与备份排除分支未执行。
仅为数据层，尚未接入实际推理界面、完整命主资料、旧档案迁移或古籍全文。没有自动持久化或网络上传；未完成 GGUF 推理和生命周期管理、真实排盘、五页 UI、正式编译/真机。旧 main 保持不动，不发正式 IPA。
