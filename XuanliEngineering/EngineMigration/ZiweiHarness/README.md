# 紫微冻结等价迁移
main 5bed46b51763395637e05036395028a580d72676；原始 Git blob SHA-1 清单见 frozen-manifest.json。Frozen 完整副本不编入 target；实际迁移源码与参考模块从原文边界逐字节复核，旧文件不动。
旧 Tests/ziwei_golden.json 为14例 iztro 参照盘；紫微安星、历法适配、亮度与解读知识表原文。LibraryModule/ClassicsModule/八字紫微交叉分析仅冻结登记，非本次计算目标；展开集 UI 测试仅登记。未重跑八字 golden。
逐字段 Mirror 采用递归叶值与集合结构比较，统计含结构计数/可选状态，不等于顶层字段数。CI 结果未产生前不宣称通过。模拟器≠真机。正式五页、海报、素材审批、八字回归及 IPA 不在本批范围。
