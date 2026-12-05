"""Reproduce the 79 local candidate crops after original PNGs have been transferred.
Requires Pillow. Does not approve visual quality or alter source alpha."""
import json, hashlib, math
from pathlib import Path
from PIL import Image

root = Path(__file__).resolve().parent
data = json.loads((root / "supplemental-manifest.json").read_text())
spec = json.loads((root / "crop-spec.json").read_text())
for item in data["new_sources"]:
    path = root / item["path"]
    if not path.is_file() or hashlib.sha256(path.read_bytes()).hexdigest() != item["sha256"]:
        raise SystemExit("Missing or mismatched source: " + str(path))
out = root / "cropped-candidates"
out.mkdir(exist_ok=True)
results = []
for source, rects in spec["sources"].items():
    with Image.open(root / source) as original:
        im = original.convert("RGBA")
    scale = im.width / spec["preview_width"]
    for name, (x0,y0,x1,y1) in rects.items():
        box = (math.floor(x0*scale),math.floor(y0*scale),min(im.width,math.ceil(x1*scale)),min(im.height,math.ceil(y1*scale)))
        path = out / (name + ".png")
        im.crop(box).save(path,optimize=True)
        with Image.open(path) as image:
            image.load()
            results.append({"path": str(path.relative_to(root)), "source": source, "crop_px":box, "size":image.size, "sha256":hashlib.sha256(path.read_bytes()).hexdigest(),"alpha_zero":image.getchannel("A").histogram()[0],"status":"candidate_only"})
assert len(results)==79
(root / "crop-results.json").write_text(json.dumps(results,ensure_ascii=False,indent=2))
print("79 candidate crops; visual/edge/scale QA still required")

