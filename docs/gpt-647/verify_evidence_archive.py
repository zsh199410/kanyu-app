"""Exact archive integration; PDF rendering and UI still need native validation."""
from pathlib import Path
import json, subprocess
root=Path(__file__).resolve().parents[2]
base="5b2a2719d47f1786709c69dd81e44628553b3dd5"
def old(path):
    return subprocess.check_output(["git","show",base+":"+path],cwd=root)
patches=json.loads((root/"docs/gpt-647/evidence-archive-contract.json").read_text())
assert {p["path"] for p in patches}=={"Sources/LocalEvidenceReportView.swift","Sources/ThreeScopeWorkbench.swift","Sources/LocalAIControlCenter.swift"}
for path in {p["path"] for p in patches}:
    expected=old(path).decode("utf-8")
    for p in patches:
        if p["path"]==path:
            assert expected.count(p["before"])==1
            expected=expected.replace(p["before"],p["after"])
    assert (root/path).read_text()==expected,path
for path in ["Sources/ReportExportArchive.swift","Sources/ClassicsModule.swift",".github/workflows/build.yml"]:
    assert (root/path).read_bytes()==old(path),path
for path,sha in {"Sources/EvidenceReportArchive.swift":"2d3f927233ad8e6e1776e41037891afa2d433e8b","docs/gpt-647/EvidenceArchiveSmoke.swift":"e24e4005e1c2dab29528bb680cd3ccc493566173"}.items():
    assert subprocess.check_output(["git","hash-object",path],cwd=root,text=True).strip()==sha,path
print("PASS explicit archive integration and independently tested archive source")

previous=json.loads(old("design/ui-patches-v6.json"))
current=json.loads((root/"design/ui-patches-v6.json").read_text())
assert len(previous)==259 and len(current)==260 and current[:259]==previous
p=current[-1]
assert p["path"]=="Sources/ReportCenterView.swift" and p["count"]==1
assert p["before"]=="                KyHomeSection(title: \"年度报告\", trailing: \"\") {"
assert p["after"]=="                KyHomeSection(title: \"AI 辅助资料报告\", trailing: \"\") {\n                    NavigationLink {\n                        EvidenceReportArchiveView(ownerID: scope == 1 ? nil : person?.id)\n                    } label: {\n                        annualEntryRow(icon: \"doc.text.fill\", title: \"资料报告归档\",\n                                       subtitle: \"三术原生与 AI 辅助报告 · UUID 隔离 · 主动保存\")\n                    }.buttonStyle(.plain)\n                }\n                KyHomeSection(title: \"年度报告\", trailing: \"\") {"
prior=old(p["path"]).decode("utf-8")
assert prior.count(p["before"])==1 and (root/p["path"]).read_text()==prior.replace(p["before"],p["after"])
print("PASS exact original report-center navigation patch")
