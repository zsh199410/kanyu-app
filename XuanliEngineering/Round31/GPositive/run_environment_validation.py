#!/usr/bin/env python3
"""G test bench only: official runtime audit/repair and exact on-device XCTest.
Never download, transplant or fabricate individual Apple model weights.
No raw photos or compiled test bundle enter the evidence directory.
"""
import argparse, hashlib, json, math, os, pathlib, re, shutil, subprocess, sys, tempfile

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parents[2]
WEIGHTS = ("cnn_hand_detector_v2.espresso.weights",
           "hand_keypoint_detector_acc_v2.espresso.weights",
           "hand_keypoint_detector_acc.espresso.weights")
p = argparse.ArgumentParser(description=__doc__)
p.add_argument("--mode", choices=["simulator", "device", "native"], required=True)
p.add_argument("--evidence", required=True, type=pathlib.Path)
p.add_argument("--runtime", default="26.2")
p.add_argument("--official-repair", action="store_true")
p.add_argument("--device", help="paired physical device UDID, never a simulator")
p.add_argument("--team", help="development team ID; local signing only")
p.add_argument("--bundle-prefix", help="registered unique reverse DNS prefix, optional")
p.add_argument("--allow-provisioning-updates", action="store_true")
p.add_argument("--allow-device-registration", action="store_true")
a = p.parse_args()
E = a.evidence.resolve()
if E.exists() and any(E.iterdir()):
    p.error("use a fresh evidence directory")
E.mkdir(parents=True, exist_ok=True)
def save(name, data):
    (E/name).write_text(json.dumps(data, ensure_ascii=False, indent=2)+"\n")
def run(args, log, cwd=ROOT, timeout=600, check=True, echo=True):
    try:
        r = subprocess.run(args, cwd=cwd, stdout=subprocess.PIPE,
                           stderr=subprocess.STDOUT, text=True, timeout=timeout)
        output, code = r.stdout, r.returncode
    except subprocess.TimeoutExpired as e:
        output = (e.stdout or b"")
        if isinstance(output, bytes): output = output.decode("utf-8", "replace")
        output += "\nCOMMAND_TIMEOUT\n"; code = 124
    (E/log).write_text(output)
    if echo:
        print(log, "exit", code, flush=True)
        print(output[-4000:], flush=True)
    if check and code: raise RuntimeError(f"{log}: exit {code}")
    return code, output
def checked_json(args, log):
    _, text = run(args, log, echo=False)
    return json.loads(text)
def inventory(runtime_list, name):
    roots = [pathlib.Path("/System/Library/Frameworks/Vision.framework"),
             pathlib.Path("/System/Library/PrivateFrameworks")]
    runtime = []
    for r in runtime_list.get("runtimes", []):
        if r.get("version") != a.runtime: continue
        runtime.append({k:r.get(k) for k in ("identifier","version","buildversion","isAvailable","runtimeRoot","bundlePath")})
        candidates = []
        if r.get("runtimeRoot"): candidates.append(pathlib.Path(r["runtimeRoot"]))
        if r.get("bundlePath"): candidates.append(pathlib.Path(r["bundlePath"])/"Contents/Resources/RuntimeRoot")
        for base in candidates:
            roots += [base/"System/Library/Frameworks/Vision.framework",
                      base/"System/Library/PrivateFrameworks",
                      base/"System/Library/AssetsV2",
                      base/"System/Library/Assets"]
    rows=[]
    for base in sorted(set(roots)):
        row={"root":str(base),"exists":base.exists(),"matches":[],"scan_errors":0}
        if base.is_dir():
            def onerror(_): row["scan_errors"]+=1
            for directory, _, names in os.walk(base, onerror=onerror, followlinks=False):
                for n in names:
                    if n in WEIGHTS:
                        file=pathlib.Path(directory)/n
                        try: row["matches"].append({"name":n,"path":str(file),"bytes":file.stat().st_size})
                        except OSError: row["scan_errors"]+=1
        rows.append(row)
    save(name,{"runtime":runtime,"paths":rows,"note":"Read-only filename inventory; not exhaustive of protected/dynamic assets. Presence does not prove Vision can load the model."})
def official_repair():
    # Supported public Xcode commands only, on a disposable simulator runner.
    # Do not delete any installed runtime, bypass platform signing, or copy weights.
    repair={"attempted":False,"download_exit":None,"import_exit":None,
            "runtime":a.runtime,"free_bytes":shutil.disk_usage(tempfile.gettempdir()).free}
    if repair["free_bytes"] < 24*1024**3:
        repair["status"]="insufficient_free_space_for_full_official_runtime"
        save("runtime-repair.json",repair); return
    with tempfile.TemporaryDirectory(prefix="xl31g-official-") as directory:
        repair["attempted"]=True
        code,_=run(["xcodebuild","-downloadPlatform","iOS","-buildVersion",a.runtime,
                    "-architectureVariant","arm64","-exportPath",directory],
                   "official-download.log",timeout=900,check=False)
        repair["download_exit"]=code
        dmgs=list(pathlib.Path(directory).rglob("*.dmg"))
        repair["downloaded_dmg_count"]=len(dmgs)
        if code or len(dmgs)!=1:
            repair["status"]="official_download_failed_or_no_unique_runtime"
        else:
            code,_=run(["xcodebuild","-importPlatform",str(dmgs[0])],
                       "official-import.log",timeout=600,check=False)
            repair["import_exit"]=code
            repair["status"]="official_import_completed" if code==0 else "official_import_failed_or_already_installed"
    save("runtime-repair.json",repair)
NATIVE = r'''
import Foundation
import Vision
import ImageIO
let url=URL(fileURLWithPath:CommandLine.arguments[1])
guard let src=CGImageSourceCreateWithURL(url as CFURL,nil),
      let image=CGImageSourceCreateImageAtIndex(src,0,nil) else { fatalError("invalid image") }
let props=CGImageSourceCopyPropertiesAtIndex(src,0,nil) as? [CFString:Any]
let raw=(props?[kCGImagePropertyOrientation] as? NSNumber)?.uint32Value ?? 1
let orientation=CGImagePropertyOrientation(rawValue:raw) ?? .up
let req=VNDetectHumanHandPoseRequest();req.maximumHandCount=1
var row:[String:Any]=["host":"macOS native public Vision","revision":req.revision,"width":image.width,"height":image.height,"observation_count":0,"points_at_0_6":0,"accepted_as_ios":false]
do {
    try VNImageRequestHandler(cgImage:image,orientation:orientation,options:[:]).perform([req])
    let obs=req.results ?? []
    row["observation_count"]=obs.count
    if let first=obs.first {
        let points=try first.recognizedPoints(.all)
        let accepted=points.values.filter{$0.confidence>=0.6 && $0.location.x.isFinite && $0.location.y.isFinite}
        row["points_at_0_6"]=accepted.count
        row["point_count"]=points.count
        row["minimum_accepted_confidence"]=accepted.map{Double($0.confidence)}.min() as Any? ?? NSNull()
    }
} catch {row["error"]=String(describing:error)}
let out=try JSONSerialization.data(withJSONObject:row,options:[.sortedKeys])
print("XL31_G_NATIVE "+String(data:out,encoding:.utf8)!)
'''
def receipts(code):
    rows=[]
    log=E/"test.log"
    if log.exists():
        for line in log.read_text().splitlines():
            if line.startswith("XL31_G_REAL "):
                rows.append(json.loads(line.split(" ",1)[1]))
    save("receipts.json",rows)
    locked={f["id"]:f["sha256"] for f in json.loads((HERE/"fixtures.json").read_text())["fixtures"]}
    accepted=[]
    for r in rows:
        if not r.get("accepted") or r.get("sha256")!=locked.get(r.get("fixture")) or not r.get("committed_sha256_matched"): continue
        if r["fixture"]=="hand":
            ok=r["point_count"]>=5 and r["confidence"]>=0.6 and r["manual_trace_count"]==0
        elif r["fixture"]=="face":
            ok=(r["point_count"]==76 and r["capture_quality"]>=0.5 and r["pose_same_face_iou"]>=0.7
                and all(math.isfinite(r[k]) for k in ("roll_rad","yaw_rad","pitch_rad")))
        else: ok=False
        if ok: accepted.append(r["fixture"])
    good=code==0 and len(rows)==2 and sorted(accepted)==["face","hand"]
    save("summary.json",{"mode":a.mode,"runtime":a.runtime if a.mode=="simulator" else None,
                        "xcodebuild_exit":code,"accepted_fixtures":accepted,"positive_count":len(accepted),
                        "both_original_gates_passed":good,"release_closed":False})
    return good
def main():
    if sys.platform!="darwin": raise RuntimeError("macOS + full Xcode required")
    run(["git","rev-parse","HEAD"],"source-sha.txt")
    run(["xcodebuild","-version"],"xcode.txt")
    run(["sw_vers"],"macos.txt")
    run(["uname","-m"],"architecture.txt")
    if a.mode=="simulator":
        before=checked_json(["xcrun","simctl","list","runtimes","-j"],"runtimes-before.json")
        inventory(before,"weights-before.json")
        if a.official_repair: official_repair()
        after=checked_json(["xcrun","simctl","list","runtimes","-j"],"runtimes-after.json")
        inventory(after,"weights-after.json")
        dev=checked_json(["xcrun","simctl","list","devices","available","-j"],"devices.json")
        key="com.apple.CoreSimulator.SimRuntime.iOS-"+a.runtime.replace(".","-")
        candidates=[x for x in dev["devices"].get(key,[]) if x.get("isAvailable") and x["name"].startswith("iPhone")]
        if not candidates: raise RuntimeError("no available iPhone simulator for exact requested runtime")
        selected=candidates[0]; save("destination.json",{"platform":"iOS Simulator","runtime":a.runtime,"device":selected["name"]})
        destination="platform=iOS Simulator,id="+selected["udid"]
        signing=["CODE_SIGNING_ALLOWED=NO"]
    elif a.mode=="device":
        if not a.device or not a.team: raise RuntimeError("--device and --team required")
        # Keep device identifiers and signing material out of shared environment metadata.
        d=subprocess.run(["xcrun","xcdevice","list","--timeout","15"],capture_output=True,text=True,check=True)
        selected=next((x for x in json.loads(d.stdout) if x.get("identifier")==a.device
                       and x.get("simulator") is False and x.get("available") is True
                       and x.get("platform")=="com.apple.platform.iphoneos"),None)
        if selected is None: raise RuntimeError("physical iOS device not paired/available; unlock and enable Developer Mode")
        save("destination.json",{"platform":"physical iOS","model":selected.get("modelCode"),"system":selected.get("operatingSystemVersion")})
        destination="platform=iOS,id="+a.device
        signing=["CODE_SIGNING_ALLOWED=YES","CODE_SIGNING_REQUIRED=YES","CODE_SIGN_STYLE=Automatic","DEVELOPMENT_TEAM="+a.team]
        if a.allow_provisioning_updates: signing+=["-allowProvisioningUpdates"]
        if a.allow_device_registration:
            if not a.allow_provisioning_updates: raise RuntimeError("registration requires explicit provisioning permission")
            signing+=["-allowProvisioningDeviceRegistration"]
    with tempfile.TemporaryDirectory(prefix="xl31g-test-") as temp:
        work=pathlib.Path(temp)/"harness"
        shutil.copytree(HERE.parent/"G",work)
        run([sys.executable,str(HERE.parent/"G/prepare_reference.py"),str(ROOT),str(work),str(E)],"source.log")
        run([sys.executable,str(HERE/"acquire_fixtures.py"),str(HERE/"fixtures.json"),str(work/"FixtureInputs"),str(E)],"acquisition.log")
        probe=pathlib.Path(temp)/"NativeHandProbe.swift";probe.write_text(NATIVE)
        run(["xcrun","swift",str(probe),str(work/"FixtureInputs/hand.jpg")],"native-probe.log",check=False)
        if a.mode=="native":
            save("summary.json",{"mode":"macOS native diagnostic","both_original_gates_passed":False,"release_closed":False})
            # A native hand observation is diagnostic only, not the iOS acceptance suite.
            return 2
        shutil.copy2(HERE/"RealPhotoTests.swift",work/"Tests/RealPhotoTests.swift")
        project=work/"project.yml";s=project.read_text()
        marker="    sources: [Tests]"
        if s.count(marker)!=1: raise RuntimeError("test bundle source contract changed")
        s=s.replace(marker,"    sources:\n      - Tests\n      - path: FixtureInputs\n        buildPhase: resources")
        if a.mode=="device":
            s=s.replace("CODE_SIGNING_ALLOWED: NO","CODE_SIGNING_ALLOWED: YES")
            if a.bundle_prefix:
                if not re.fullmatch(r"[A-Za-z0-9.-]+",a.bundle_prefix): raise RuntimeError("invalid bundle prefix")
                s=s.replace("com.kanyu.xuanli.observationreview",a.bundle_prefix+".observationreview")
        project.write_text(s)
        run(["xcodegen","generate"],"project-generation.log",cwd=work)
        code,_=run(["xcodebuild","-project","XL31ObservationHarness.xcodeproj","-scheme","XL31ObservationHarness",
                    "-destination",destination,"-derivedDataPath",str(pathlib.Path(temp)/"derived"),
                    "-resultBundlePath",str(pathlib.Path(temp)/"tests.xcresult"),"-parallel-testing-enabled","NO",
                    "-only-testing:XL31ObservationHarnessTests/RealPhotoTests",*signing,"test"],
                   "test.log",cwd=work,timeout=1800,check=False)
        return 0 if receipts(code) else 1
try:
    rc=main()
except Exception as error:
    save("blocked.json",{"error":str(error),"both_original_gates_passed":False,"release_closed":False})
    print("XL31_G_ENV_BLOCKED",str(error),flush=True);rc=1
finally:
    # Logs may contain device signing metadata. Review locally before sharing
    # device evidence; never upload private keys, raw photos or provision profiles.
    files=sorted(x for x in E.iterdir() if x.is_file() and x.name!="SHA256SUMS")
    (E/"SHA256SUMS").write_text("".join(hashlib.sha256(x.read_bytes()).hexdigest()+"  "+x.name+"\n" for x in files))
sys.exit(rc)
