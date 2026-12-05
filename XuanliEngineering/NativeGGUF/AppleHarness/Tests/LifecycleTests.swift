import XCTest
import UIKit
import XLNativeGGUF
@testable import XLNativeHarness

final class LifecycleTests:XCTestCase {
    private let digest="2e8040ceae7815abe0dcb3540b9995eaa1fa0d2ca9e797d0a635ae4433c68c2d"
    private let prompt="<|im_start|>user\nWrite a short sentence about the moon.<|im_end|>\n<|im_start|>assistant\n"
    private var fixtureMode:Bool{
        #if targetEnvironment(simulator)
        return true
        #else
        return false
        #endif
    }
    func testStressPinnedModelLifecycle() async throws{
        let url=try XCTUnwrap(Bundle(for:Self.self).url(forResource:"smollm",withExtension:"gguf"))
        XCTAssertEqual(try XL20NativeSession.sha256(url:url),digest)
        let id=XL31ModelIdentity(url:url,sha256:digest),manager=XL31ModelLifecycle()
        let base=await manager.snapshot()
        XCTAssertGreaterThan(base.rss,0);XCTAssertEqual(base.phase,.unloaded)
        do{try await manager.load(id,maximumBudget:1);XCTFail("budget must refuse")}
        catch let e as XL20NativeError{XCTAssertEqual(e.code,Int32(XL_BUDGET))}
        let refused=await manager.snapshot()
        XCTAssertEqual(refused.phase,.failed);XCTAssertNil(refused.model);XCTAssertEqual(refused.activeJobs,0)
        try await manager.unload()
        var unloaded=[UInt64](),recovered=0
        for i in 0..<10{
            try await manager.load(id,simulatorFixture:fixtureMode)
            let loaded=await manager.snapshot()
            XCTAssertEqual(loaded.phase,.ready);XCTAssertEqual(loaded.model,id)
            try await manager.load(id,simulatorFixture:fixtureMode)
            let repeated=await manager.snapshot()
            XCTAssertEqual(repeated.loads,loaded.loads)
            let result=try await manager.generate(prompt:prompt,limit:8)
            XCTAssertGreaterThan(result.tokens,0);XCTAssertFalse(result.output.isEmpty)
            let before=await manager.snapshot()
            try await manager.unload()
            try await Task.sleep(nanoseconds:150_000_000)
            let after=await manager.snapshot()
            XCTAssertGreaterThan(before.rss,0);XCTAssertGreaterThan(after.rss,0)
            XCTAssertEqual(after.phase,.unloaded);XCTAssertNil(after.model);XCTAssertEqual(after.activeJobs,0);XCTAssertEqual(after.loads,after.unloads)
            do{_ = try await manager.generate(prompt:prompt);XCTFail("unloaded inference")}
            catch let e as XL20NativeError{XCTAssertEqual(e.code,Int32(XL_LOAD))}
            if after.rss<before.rss{recovered+=1}
            unloaded.append(after.rss)
            print("XL31_D_CYCLE index=\(i+1) before_rss=\(before.rss) after_rss=\(after.rss) recovered=\(before.rss>after.rss ? before.rss-after.rss:0)")
        }
        let warm=unloaded[1],tail=Array(unloaded.dropFirst(2)),cap:UInt64=64*1024*1024
        XCTAssertGreaterThan(recovered,0,"unload never reduced RSS")
        XCTAssertLessThanOrEqual(tail.max()!,warm+cap,"post-warmup RSS growth")
        print("XL31_D_MEMORY_GATE baseline=\(base.rss) warm=\(warm) max_tail=\(tail.max()!) cap=\(cap) recovered_cycles=\(recovered)")
        let dir=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString,isDirectory:true)
        try FileManager.default.createDirectory(at:dir,withIntermediateDirectories:true)
        defer{try? FileManager.default.removeItem(at:dir)}
        try await manager.load(id,simulatorFixture:fixtureMode)
        for i in 0..<5{
            let copy=dir.appendingPathComponent("slot-\(i).gguf")
            try FileManager.default.copyItem(at:url,to:copy)
            XCTAssertEqual(try XL20NativeSession.sha256(url:copy),digest)
            let next=XL31ModelIdentity(url:copy,sha256:digest),prior=await manager.snapshot()
            try await manager.load(next,simulatorFixture:fixtureMode)
            let now=await manager.snapshot()
            XCTAssertEqual(now.model,next);XCTAssertEqual(now.phase,.ready)
            XCTAssertEqual(now.loads,prior.loads+1);XCTAssertEqual(now.unloads,prior.unloads+1)
            let result=try await manager.generate(prompt:prompt,limit:8)
            XCTAssertGreaterThan(result.tokens,0)
            print("XL31_D_SWITCH index=\(i+1) digest=\(digest) loads=\(now.loads) unloads=\(now.unloads)")
        }
        for i in 0..<20{
            let first=expectation(description:"native token \(i+1)"),release=DispatchSemaphore(value:0)
            let generation=Task{
                try await manager.generate(prompt:prompt,limit:32,firstToken:{
                    first.fulfill();_ = release.wait(timeout:.now()+15)
                })
            }
            await fulfillment(of:[first],timeout:30)
            let running=await manager.snapshot()
            XCTAssertEqual(running.phase,.generating);XCTAssertEqual(running.activeJobs,1)
            do{try await manager.load(id,simulatorFixture:fixtureMode);XCTFail("load during generation")}
            catch let e as XL20NativeError{XCTAssertEqual(e.code,Int32(XL_BUSY))}
            do{try await manager.unload();XCTFail("unload during generation")}
            catch let e as XL20NativeError{XCTAssertEqual(e.code,Int32(XL_BUSY))}
            let cancelled=await manager.cancelGeneration()
            XCTAssertTrue(cancelled);release.signal()
            do{_ = try await generation.value;XCTFail("cancel returned success")}
            catch let e as XL20NativeError{XCTAssertEqual(e.code,Int32(XL_CANCELLED))}
            let done=await manager.snapshot()
            XCTAssertEqual(done.phase,.ready);XCTAssertEqual(done.activeJobs,0)
            let stale=await manager.cancelGeneration();XCTAssertFalse(stale)
            print("XL31_D_CANCEL index=\(i+1) native_first_token=true active=\(done.activeJobs)")
        }
        let recoveredResult=try await manager.generate(prompt:prompt,limit:8)
        XCTAssertGreaterThan(recoveredResult.tokens,0)
        let beforeWarning=await manager.snapshot()
        await manager.startMemoryWarnings()
        NotificationCenter.default.post(name:UIApplication.didReceiveMemoryWarningNotification,object:nil)
        for _ in 0..<100{
            let s=await manager.snapshot()
            if s.phase == .unloaded{break}
            try await Task.sleep(nanoseconds:50_000_000)
        }
        let afterWarning=await manager.snapshot()
        XCTAssertEqual(afterWarning.phase,.unloaded);XCTAssertNil(afterWarning.model)
        XCTAssertEqual(afterWarning.loads,afterWarning.unloads);XCTAssertEqual(afterWarning.activeJobs,0)
        print("XL31_D_LOW_MEMORY before_rss=\(beforeWarning.rss) after_rss=\(afterWarning.rss)")
        #if targetEnvironment(simulator)
        print("XL31_D_ENV simulator; no physical device evidence")
        #else
        XCTAssertEqual(recoveredResult.budgetSource,"os_proc_available_memory")
        XCTAssertLessThanOrEqual(recoveredResult.budgetBytes,recoveredResult.availableBeforeBytes)
        print("XL31_D_ENV physical_ios budget=\(recoveredResult.budgetBytes) available=\(recoveredResult.availableBeforeBytes)")
        #endif
        print("XL31_D_STRESS cycles=10 switches=5 cancellations=20")
    }
}
