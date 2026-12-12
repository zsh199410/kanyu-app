# Build647 数据安全候选交付（非最终验收）

基座 d41748d；冻结5bed46b不变。独立审计PR #147（bae3d744aa7ec18563e82d44fe0194ff4044a98c）与本数据修复候选分开交付，不合并正式分支。

实际修复：人物整批导入UUID冲突拒绝、合法重复幂等、写盘失败恢复内存、删除失败保持人物/选择/历史；ZIP/iCloud加入独立人物及通用MRU与不归属的旧v1；恢复冲突明确报错并回滚；iCloud新增历史校验前置到一切云写入之前。原有iCloud多文件非整体事务缺口仍存在，不把本修复称为完整迁移完成。

新增15项XCTest（9人物+6MRU），原测试字节作为完整前缀保持。Linux无Swift/Xcode，新增原生测试执行0，通过0，失败0，待最终统一macOSCI。测试包含可注入真实文件路径的写盘失败情形，但尚未执行。

实际执行：python3 design/verify_v6.py、python3 design/verify_web_source.py、python3 docs/codex-647/verify_candidate.py、git diff --check 全部PASS。Python旧源码合成观察12项12成功0失败，仅复现原风险，绝非候选Swift回归通过。

合同179=原164逐项原样+15新精确合同；无整文件豁免，verify_v6.py本身未改。BackupExportArchive在历史门禁基线不存在，不能给原门禁添加无法重放的条目，因此另以supplemental-source-contract.json+verify_candidate.py验证精确前后SHA256；不是删除保护。project.yml、算法、主题、最低iOS和旧发布工作流未改。

独立审查发现并修正：iCloud最近历史校验不能在云文件覆盖后执行。仍待统一CI确认Swift编译、15新测试、原113单测及UI/Golden/报告海报、真实ZIP集成。当前没有触发CI，没有生成IPA，没有真机覆盖安装/视觉/性能验收。

遗留不得忽略：姓名关联手面相/前瞻/报告仍有同名风险；旧记录无可靠UUID，不能自动猜测迁移。Ask历史全局且未纳入备份（AI00）；iCloud全库一致快照/manifest、崩溃安全journal、归档文件完整备份、历史格式真实样本与设备覆盖安装未闭环。D01完整验收有条件、D02完整验收FAIL，候选不可发布。

AI01–AI05、M01/M02集中解冻申请已在本会话提出，明确授权尚待回复，不因沉默执行。最终统一CI/候选IPA需已获准功能集成后执行，不能用当前历史绿灯替代新提交测试。

回滚：候选代码提交可revert；没有重写UUID或改变people.json形状；MRU v1仍保留，旧程序不会读取新增备份MRU文件；v2不自动反灌v1。保留原备份以处理冲突。未调用付费API、下载权重、新增订阅；Codex额度/实际账单无法从环境获取。
