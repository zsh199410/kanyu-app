# 堪舆冻结迁移
main 文件树未见独立堪舆 golden JSON 或玄空/八宅专用 XCTest，未自编 golden。保留原 CompassBearingResolverTests、CompassSourceLabelTests 全部断言，混合 ExportCompassRegressionTests 原文抽取两条罗盘测试，排除两条报告/PDF测试。迁移玄空飞星、八宅、命卦、流年、二十四山、WMM、真北来源与锁定算法；无传感器实例、UI、真机采样。Library/Classics仅作知识来源冻结登记，不作为已完成全文知识库。
Frozen 原始 Git blob SHA-1 逐一核验 main，迁移原文及独立参考 module 逐字节核对。新对拍输入仅为等价回归，不称外部 golden。模拟器不等于物理罗盘测试。