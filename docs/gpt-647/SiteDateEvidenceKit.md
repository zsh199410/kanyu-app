# 堪舆 Pro / 择吉 Pro 独立证据层
基线 3989c0aad0a40067b66de5fae9682701cc19de51。独立研发，不修改正在验证的 App 候选。
堪舆：注入原 CompassMath.circularMean 和 mountain；跨零度角差、采样集中度、坐向对照、飞星运山向年四层九宫完整性检查。不重新定义磁偏角和飞星计算。
择吉：接收原 ZejiView 筛选结果，按北京时间 7/30/90 日窗口，支持用户选 2–4 项，保留原宜忌和标记；拒绝事项、命主 UUID、规则不同的上下文，不重排或重新预测。
测试：Linux Swift 6.2.1 swift test 实际 6 XCTest 零失败。使用合成盘面、模拟罗盘回调；未做真机传感器校准、真实历法对拍、原生UI集成。户型、八宅进一步深化及报告联动待开发。
本地 Git blob：5111e93cc8e0973cec2425e405daf3df7d3dbfec；6cb8282a0455065c28b3df60662ab02a217fa25a；0433a8fa7b4b2b605176b12ec0d38eb87c77d875。
