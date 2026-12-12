# 八字 Pro 独立证据层（P0）
基线：5a27ff121cb509b9dfa3b649fc4d1c0892133dcb。独立 SPM 包，不改 App 主工程、现有八字算法、当前集成 CI 或发布流程。
  
## 本轮实现
- 四柱形状、干支合法性及阴阳配对检查；藏干与十神数组对应检查。
- 十神显干/藏干分别计数，保留柱序、干字及来源；日主不计数；保留零项。
- 六个无序地支对，调用方注入原引擎关系查表，不重新赋予关系优先级、吉凶分值或概率。
- 原引擎五行占比保持原值，仅检查长度、范围与有限性。
  
## 接入合同（待当前集成 CI 结束后）
```swift
let result = try BaziEvidence.analyze(.init(
    pillars: chart.pillars, stemGods: chart.stemShiShen,
    hiddenStems: chart.hideGan, hiddenGods: chart.hideShiShen,
    elementPercents: chart.wuxingPercents
)) { a, b in BaziTables.relationFull(a, b)?.0 }
```
引擎仍是唯一计算来源。增加 XcodeGen package 依赖、原生适配器、全命例原值对拍和 UI/AI/报告接入，须作为独立后续集成，不直接改稳定线。
  
## 验证
Linux Swift 6.2.1，swift test --package-path Packages/KanyuBaziEvidenceKit：6 个 XCTest，0 失败。本地源码 blob：Package.swift 5c8bf25b95d65b114a5c3f3e3f8f1d727a97ab30；BaziEvidence.swift 4c700da26acc34f285458f1ca92590212388890c；BaziEvidenceTests.swift 3bdf75ba2619c9ef19dbe15d96fed76a691584b9。关系注入使用测试替身，尚未与真实排盘引擎对拍，不代表传统预测有效性。格局、调候、扶抑等未在本轮改变。
