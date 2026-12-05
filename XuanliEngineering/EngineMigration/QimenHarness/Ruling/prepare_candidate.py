"""Build an isolated candidate without editing the frozen harness or reference."""
from pathlib import Path
import hashlib, subprocess, shutil, sys
here=Path(__file__).resolve().parent
h=here.parent
repo=h.parents[2]
out=Path(sys.argv[1])
base="a955397bda982ea6d9bbb5a74d8e63fba73500d3"
def git(path):
    return subprocess.check_output(["git","-C",str(repo),"show",base+":"+path])
original=git("Sources/QimenModule.swift")
candidate=(repo/"Sources/QimenModule.swift").read_bytes()
old="        // 时干宫（甲时遁戊）\n        let hs = hourStem == \"甲\" ? \"戊\" : hourStem".encode()
new="        // 时干宫（2026-12-05 机主裁决：甲时取本旬遁仪；暗干规则不变）\n        let hs = hourStem == \"甲\" ? xun.dun : hourStem".encode()
old_note="教程“时干壬”实为旬首遁干壬（地盘宫 3 宫）；时干甲遁戊落 7 宫，引擎值符星落时干宫 7 宫。甲时教程以遁干代时干记宫，引擎按时干宫为准。".encode()
new_note="教程“时干壬”为甲辰本旬遁仪壬（地盘宫 3 宫）。旧冻结基线甲时统一遁戊落 7 宫；2026-12-05 机主裁决后候选按本旬遁仪取时干宫 3 宫。旧案例结构化 engine=7 保留历史记录，非候选实算值。".encode()
assert original.count(old)==1 and original.count(old_note)==1
assert candidate==original.replace(old,new).replace(old_note,new_note), "candidate outside exact approved patch"
# Root test only adds the A batch note; no old assertion removed.
original_test=git("Tests/QimenTests.swift")
test=(repo/"Tests/QimenTests.swift").read_bytes()
a_note="    // 2026-12-05 机主裁决②：明《遁甲演义》卷二〈三奇得使〉有“在杜门下”；\n    // 宋《遁甲应符经》上卷〈奇得使第二十一〉对应阴三壬辰例只记乙奇下临九宫甲午，未记杜门。\n    // 保留乙奇得使及环序门盘（坎一杜、离九开），不为迁就文本移动杜门；不判古书讹误。\n".encode()
assert test.count(a_note)==1 and test.replace(a_note,b"")==original_test
# Frozen reference generated earlier by unmodified prepare_reference.py.
assert (h/"GeneratedReference/QimenCore.swift").read_bytes()==original.split(b"struct QimenCasesView: View")[0]
out.mkdir(parents=True,exist_ok=False)
shutil.copytree(h/"Sources",out/"Sources")
shutil.copytree(h/"GeneratedReference",out/"GeneratedReference")
(out/"Sources/QimenCore.swift").write_bytes(candidate.split(b"struct QimenCasesView: View")[0])
(out/"Tests").mkdir()
(out/"Tests/QimenTests.swift").write_bytes(test.replace(b"@testable import Kanyu",b"@testable import XLQimenHarness"))
shutil.copy(here/"RulingTests.swift",out/"Tests/RulingTests.swift")
shutil.copy(h/"project.yml",out/"project.yml")
print("XL26_EXACT_PATCH_OK old="+hashlib.sha256(original).hexdigest()+" new="+hashlib.sha256(candidate).hexdigest())
