#!/usr/bin/env python3
import pathlib,subprocess,re,json,sys
root=pathlib.Path(sys.argv[1]); dest=pathlib.Path(sys.argv[2]); evidence=pathlib.Path(sys.argv[3])
expected={'Sources/PalmModule.swift':'1808f084e0e1e135b66b4adc3e3e061f25b6d971','Tests/PalmAnchorTests.swift':'002348f59042521cefe4aaa7fcf53907b328ea28','Tests/FaceFiveEyesTests.swift':'7070a29516e69f350abe02ccdb58a10238699aec','Resources/face_landmarker.task':'c50c845d113e02ac6e3627b8121db7fb9a35bb4b'}
for p,sha in expected.items():
    assert subprocess.check_output(['git','hash-object',str(root/p)],text=True).strip()==sha,p
old=(root/'Sources/PalmModule.swift').read_text()
a=old.index('extension UIImage {')
b=old.index('// MARK: - 手相测量',a)
c=old.index('/// 从 MediaPipe 变换矩阵取左上 3x3 旋转行',a)
d=old.index('/// 眼线 roll',c)
assert a<c<d<b
reference='import UIKit\nimport CoreImage\n\n'+old[a:c]+old[d:b]
candidate=(root/'XuanliEngineering/Round31/G/Sources/LegacyGeometry.swift').read_text()
assert candidate==reference,'migrated source differs'
names=["normalizedOrientation","palmFrame","anchoredPalmLines","smoothLinePoints","EdgeMap","edgeMap","snapLineToEdges","snapPalmLines","palmEdgeReferenceImage","FiveEyesResult","fiveEyesRatios","HeadPose","headPoseAngles","eyeLineRoll","derotatePoints","VisionFaceRegions","poseCorrectedFaceMarks","poseSummaryText"]
pattern=re.compile(r'\b('+'|'.join(names)+r')\b')
(dest/'Sources'/'FrozenReference.swift').write_text(pattern.sub(lambda m:'Ref_'+m.group(),reference))
for p in ['Tests/PalmAnchorTests.swift','Tests/FaceFiveEyesTests.swift']:
    text=(root/p).read_text()
    assert text.count('@testable import Kanyu')==1
    (dest/'Tests'/pathlib.Path(p).name).write_text(text.replace('@testable import Kanyu','@testable import XL31ObservationHarness'))
(evidence/'source-parity.json').write_text(json.dumps({'sourceBlobs':expected,'candidateSourceExact':True,'symbols':names,'excludedModel':True,'runtimeParityPending':True},indent=2))
print('XL31_G_SOURCE_PARITY exact=1 declarations=18 old_tests_unchanged_assertions=1 model_quarantined=1')
