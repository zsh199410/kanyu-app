#!/usr/bin/env python3
"""Stage standalone device-only apps from pinned existing implementations.
No XCTest runtime on the phone; never modify the reference files."""
import pathlib, sys, json, subprocess, shutil
ROOT=pathlib.Path(__file__).resolve().parents[3]
OUT=pathlib.Path(sys.argv[1]).resolve()
OUT.mkdir(parents=True,exist_ok=False)
G=ROOT/'XuanliEngineering/Round31/G'
GP=ROOT/'XuanliEngineering/Round31/GPositive'
N=ROOT/'XuanliEngineering/NativeGGUF'
A=N/'AppleHarness'
def git(*args):
    return subprocess.check_output(['git','-C',str(ROOT),*args],text=True).strip()
pins={
 'XuanliEngineering/Round31/GPositive/RealPhotoTests.swift':'ba4aa921a12a8e27c37e6b61270b6f4099a2b29c',
 'XuanliEngineering/Round31/GPositive/fixtures.json':'e44a0acb224097c7df01e580685da8b776ecc8f1',
 'XuanliEngineering/Round31/G/Sources/VisibleObservation.swift':'b1e1fca7f174bb26204c7dd2eb3e52d0f337ec85',
 'XuanliEngineering/NativeGGUF/AppleHarness/Sources/NativeSession.swift':'d8271227af967055804936ef0145900e14cec482',
 'XuanliEngineering/NativeGGUF/dependencies.lock.json':'45c1e4354906b3132b5b39b8f3f23e2169f784d0',
 'XuanliEngineering/NativeGGUF/xl_gguf.cpp':'090a97fd3883573a9afe070f3764fbc868401024',
 'XuanliEngineering/NativeGGUF/AppleHarness/xl_apple_metrics.cpp':'256d48a2c27e1d14b4fb46109f6b697d25a2d8f6',
 'XuanliEngineering/NativeGGUF/AppleHarness/build-xcframework.sh':'affb240e93b2e568330aeddec74ef5c0a2b84236'
}
for path,sha in pins.items():
    assert git('hash-object',path)==sha,path
meta={'schema':1,'source_commit':git('rev-parse','HEAD'),'source_blobs':pins,
      'model':json.loads((N/'dependencies.lock.json').read_text())}
def write(p,s):p.write_text(s,encoding='utf-8')
def setup(name,bundle,framework=False):
    d=OUT/name
    (d/'Sources').mkdir(parents=True)
    (d/'Resources').mkdir()
    write(d/'Resources/build-provenance.json',json.dumps(meta,indent=2,sort_keys=True))
    dep='    dependencies:\n      - framework: XLNativeGGUF.xcframework\n        embed: false\n' if framework else ''
    linker='        OTHER_LDFLAGS: ["$(inherited)", "-lc++", "-framework", "Accelerate"]\n' if framework else ''
    write(d/'project.yml',f'''name: {name}
options:
  deploymentTarget:
    iOS: "17.0"
settings:
  base:
    SWIFT_VERSION: "5.0"
    CODE_SIGNING_ALLOWED: NO
    GENERATE_INFOPLIST_FILE: YES
    MARKETING_VERSION: "1.0"
    CURRENT_PROJECT_VERSION: "1"
targets:
  {name}:
    type: application
    platform: iOS
    sources:
      - Sources
      - path: Resources
        buildPhase: resources
{dep}    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: {bundle}
        INFOPLIST_KEY_CFBundleDisplayName: {name}
        INFOPLIST_KEY_UILaunchScreen_Generation: YES
{linker}schemes:
  {name}:
    build:
      targets:
        {name}: all
''')
    return d
COMMON=r'''
import SwiftUI
import UIKit
import Darwin
#if targetEnvironment(simulator)
#error("This evidence app is for physical iOS devices only")
#endif
enum AuditError: Error { case missing, invalid }
func XCTUnwrap<T>(_ value:T?) throws -> T {
    guard let value else { throw AuditError.missing }
    return value
}
@MainActor func deviceMetadata() throws -> [String:Any] {
    var system=utsname()
    guard uname(&system)==0 else { throw AuditError.invalid }
    let hardware=withUnsafeBytes(of:&system.machine) { raw in
        String(decoding:raw.prefix(while:{$0 != 0}),as:UTF8.self)
    }
    let provenance=try Data(contentsOf: XCTUnwrap(Bundle.main.url(forResource:"build-provenance",withExtension:"json")))
    return ["schema":1,"run_id":UUID().uuidString,"utc":ISO8601DateFormatter().string(from:Date()),
        "hardware_identifier":hardware,"device_family":UIDevice.current.model,
        "os_name":UIDevice.current.systemName,"os_version":UIDevice.current.systemVersion,
        "os_build_description":ProcessInfo.processInfo.operatingSystemVersionString,
        "bundle_id":Bundle.main.bundleIdentifier ?? "", "environment":"physical_ios",
        "provenance":try JSONSerialization.jsonObject(with:provenance)]
}
func saveReceipt(_ report:[String:Any],prefix:String) throws -> URL {
    let id=try XCTUnwrap(report["run_id"] as? String)
    let url=FileManager.default.temporaryDirectory.appendingPathComponent(prefix+"-"+id+".json")
    let bytes=try JSONSerialization.data(withJSONObject:report,options:[.prettyPrinted,.sortedKeys])
    try bytes.write(to:url,options:.atomic)
    return url
}
'''
g=setup('XLDeviceG','com.kanyu.xuanli.device.g')
shutil.copy2(G/'Sources/VisibleObservation.swift',g/'Sources')
src=(GP/'RealPhotoTests.swift').read_text()
def replace(a,b):
    global src
    assert src.count(a)==1,repr(a)
    src=src.replace(a,b)
replace('import XCTest\n','')
replace('@testable import XL31ObservationHarness\n','')
replace('final class RealPhotoTests:XCTestCase {','@MainActor final class DeviceRealPhotoRunner {\n    var evidence:[[String:Any]]=[]\n    var accepted:[String:Bool]=[:]')
replace('let bundle=Bundle(for:Self.self)','let bundle=Bundle.main')
replace('guard digest==f.sha256 else{throw XL31ObservationError.corrupt}', '''let locked=["hand":"ad46437f1c2228b6903961408674b1467342ee024b205ca3fd0941816549b741","face":"0ff055ad2cfbc12911e4d69e1a2a96088442ef42ccca35e7660ff5576cbdf7d3"]
        guard manifest.status=="sha256_pinned",f.committedSHA256Matched,digest==f.sha256,digest==locked[id] else{throw XL31ObservationError.corrupt}''')
replace('print("XL31_G_REAL "+s)','evidence.append(["kind":"XL31_G_REAL","data":fields]); print("XL31_G_REAL "+s)')
replace('details["accepted"]=true;receipt(details)','details["accepted"]=true;accepted[id]=true;receipt(details)')
replace('details["rejection"]=String(describing:error);receipt(details);throw error','details["rejection"]=String(describing:error);accepted[id]=false;receipt(details);throw error')
replace('print("XL31_G_PROBE "+s)','evidence.append(["kind":"XL31_G_PROBE","data":fields]);print("XL31_G_PROBE "+s)')
replace('fields["point_count"]=points.count','fields["point_count"]=points.count\n                        fields["joint_confidence"]=points.map{["joint":String(describing:$0.key),"confidence":Double($0.value.confidence)]}.sorted{String(describing:$0["joint"])<String(describing:$1["joint"])}')
replace('print("XL31_G_POSE "+line)','self.evidence.append(["kind":"XL31_G_POSE","data":poseEvidence]);print("XL31_G_POSE "+line)')
write(g/'Sources/DeviceRealPhotoRunner.swift',src)
write(g/'Sources/App.swift',COMMON+r'''
@main struct DeviceGApp: App {
    var body:some Scene { WindowGroup { DeviceGView() } }
}
struct DeviceGView: View {
    @State private var status="独立真机验证；不代表正式 App 验收"
    @State private var file:URL?
    @State private var busy=false
    var body:some View {
        VStack(spacing:20) {
            Text("G · 真机证据").font(.title)
            Text(status)
            Button("运行锁定手掌与面部夹具") {
                busy=true;file=nil
                Task { @MainActor in
                    defer {busy=false}
                    do {
                        var report=try deviceMetadata()
                        let runner=DeviceRealPhotoRunner()
                        do {try runner.testRealPalm()} catch {}
                        do {try runner.testRealFace76AndPose()} catch {}
                        let hand=runner.evidence.compactMap { row -> [String:Any]? in
                            guard row["kind"] as? String=="XL31_G_REAL",let data=row["data"] as? [String:Any],data["fixture"] as? String=="hand" else{return nil}
                            return data
                        }.first
                        let full=(hand?["point_count"] as? Int)==21 && runner.accepted["hand"]==true
                        report["evidence"]=runner.evidence
                        report["original_gate_results"]=runner.accepted
                        report["hand_all_21_accepted"]=full
                        report["candidate_pass"]=full && runner.accepted["face"]==true
                        report["formal_gate_closed"]=false
                        file=try saveReceipt(report,prefix:"G")
                        status="已生成真实证据，候选结果："+((report["candidate_pass"] as? Bool)==true ? "通过待复核":"未通过")
                    } catch {status="证据导出失败："+String(describing:error)}
                }
            }.buttonStyle(.borderedProminent).disabled(busy)
            if let file {ShareLink(item:file) {Text("导出 G JSON 证据")}}
        }.padding()
    }
}
''')
subprocess.run([sys.executable,str(GP/'acquire_fixtures.py'),str(GP/'fixtures.json'),str(g/'Resources'),str(OUT/'fixture-evidence')],check=True)
gg=setup('XLDeviceGGUF','com.kanyu.xuanli.device.gguf',True)
shutil.copy2(A/'Sources/NativeSession.swift',gg/'Sources')
shutil.copytree(A/'Generated/XLNativeGGUF.xcframework',gg/'XLNativeGGUF.xcframework')
shutil.copy2(A/'Fixture/smollm.gguf',gg/'Resources')
write(gg/'Sources/App.swift',COMMON+r'''
@main struct DeviceGGUFApp: App {
    var body:some Scene { WindowGroup { DeviceGGUFView() } }
}
struct DeviceGGUFView: View {
    @State private var status="真实 CPU 推理；独立进程，非正式 App"
    @State private var file:URL?
    @State private var busy=false
    var body:some View {
        VStack(spacing:20) {
            Text("GGUF · 真机证据").font(.title)
            Text(status)
            Button("运行锁定模型") {
                busy=true;file=nil
                do {
                    let meta=try deviceMetadata()
                    DispatchQueue.global(qos:.userInitiated).async {
                        var report=meta
                        let digest="2e8040ceae7815abe0dcb3540b9995eaa1fa0d2ca9e797d0a635ae4433c68c2d"
                        let prompt="<|im_start|>user\nWrite a short sentence about the moon.<|im_end|>\n<|im_start|>assistant\n"
                        report["candidate_pass"]=false
                        report["formal_gate_closed"]=false
                        report["model_sha256_expected"]=digest
                        report["backend"]="CPU"
                        do {
                            let url=try XCTUnwrap(Bundle.main.url(forResource:"smollm",withExtension:"gguf"))
                            let actual=try XL20NativeSession.sha256(url:url)
                            report["model_sha256_actual"]=actual
                            guard actual==digest else {throw AuditError.invalid}
                            let session=try XL20NativeSession()
                            let start=ProcessInfo.processInfo.systemUptime
                            try session.load(url:url,expectedSHA256:digest)
                            report["load_seconds"]=ProcessInfo.processInfo.systemUptime-start
                            let receipt=try session.generate(prompt:prompt)
                            report["inference"]=try JSONSerialization.jsonObject(with:JSONEncoder().encode(receipt))
                            try session.unload()
                            report["unload_completed"]=true
                            report["candidate_pass"]=receipt.tokens>0 && !receipt.output.isEmpty && receipt.seconds>0 && receipt.processPeakRSSBytes>0 && receipt.budgetSource=="os_proc_available_memory"
                        } catch {
                            report["error"]=String(describing:error)
                            if let native=error as? XL20NativeError {report["native_error_code"]=native.code}
                        }
                        let passed=report["candidate_pass"] as? Bool == true
                        let saved=Result{try saveReceipt(report,prefix:"GGUF")}
                        DispatchQueue.main.async {
                            busy=false
                            switch saved {
                            case .success(let url):file=url;status=passed ? "已生成推理证据，待复核":"运行失败，已保存证据"
                            case .failure(let error):status="证据导出失败："+String(describing:error)
                            }
                        }
                    }
                } catch {busy=false;status=String(describing:error)}
            }.buttonStyle(.borderedProminent).disabled(busy)
            if let file {ShareLink(item:file) {Text("导出 GGUF JSON 证据")}}
        }.padding()
    }
}
''')
