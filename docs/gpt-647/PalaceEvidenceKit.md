# 紫微 Pro / 奇门 Pro 独立证据层
基线 eed66e7eb27e793624f2d8fc91cfbad73357249c，同一独立研发分支延续八字 SPM，不改当前集成候选和正式发布流程。

- 紫微：按照原 ZiweiModule 地支序及 +4/+6/+8 三方四正映射，保留大限原值；宫干四化由调用方注入 ZiweiCore.flyFrom 原结果。识别自化、未定位飞化，拒绝错误宫序与重复四化。
- 奇门：以原 QimenEngine.Chart / Palace 字段适配，保留中宫无天盘干、星、门、神口径；寄星寄干保留。明确指定宫位，同口径时局逐宫比较字段变化，不给吉凶概率或自动择优。口径收据只描述规则，事件时刻由调用方另传，不把两个时局的时间字符串当作规则比较。局数、阴阳遁和值符值使作为快照元数据保留，比较结果目前仅逐宫字段。
- 下一步：真实命例适配、原值对拍、UI/AI/报告联动。没有修改安星、起局、流派规则或预测算法。
- 本地 Swift 6.2.1 实际 swift test 执行 6 XCTest、0 失败；测试使用构造数据及注入飞化查表，不代表原 App/真机验收。
- 本地测试源码 blob: Package.swift c5095fbaa9ff979930c9dc9fde531d18b60a4dd2；ZiweiEvidence.swift 3e759d0faea3341c0a7b451eb374b4e116a85ada；QimenEvidence.swift 1d30da3e0a40b43ea535bbc57274908245b8f083；PalaceEvidenceTests.swift 27b516521331f61ebc35dfedb7215d0690393b5e。
