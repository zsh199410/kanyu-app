# -*- coding: utf-8 -*-
"""C10 专旺格定量判定（口径 v1.0，2026-11-09）— 隔离新模块。

口径见 ~/workspace/bazi/research/C10-专旺定量口径-2026-11-09.md：
条件 1 一行独旺成势（三会／三合全 或 占比 ≥55%）；
条件 2 旺气得令通根（月令本气＝旺行 或 月令本气生旺行 且 本气根 ≥1）；
条件 3 无强逆之星（逆星只取克星官杀；强逆＝透干且本气根／有效库根；
弱逆＝透干无根／藏而有根／仅余气弱根；无逆＝全无；局支化掉）。
财星、食伤不入判定（财星只作喜忌备注；食伤泄秀为喜）。
升格断语（真成／假成／不成写入断语）2026-11-09 经主代理批准接线（§七）：
`zhuanwang_verdict_line` 供解盘调用，bazi_rules.py 在喜忌 item 后追加；
verdict 为非专旺候选／从势候选时返回 ""（不写行）。
"""

from bazi_rules import CANG_GAN, SANHE_GROUPS, SHENG, STEM_WX, WX_NAMES, wuxing_percents

# 三会方局：旺行 -> 各支（土为四季土方局辰戌丑未四支；土无三合局）
SANHUI = {"木": ["寅", "卯", "辰"], "火": ["巳", "午", "未"],
          "土": ["辰", "戌", "丑", "未"],
          "金": ["申", "酉", "戌"], "水": ["亥", "子", "丑"]}
# 墓库：逆星之行 -> 库支（土逆星四库皆为库）
KU = {"木": ["未"], "火": ["戌"], "金": ["丑"], "水": ["辰"],
      "土": ["辰", "戌", "丑", "未"]}
# 克行：克旺行之行（官杀行）
KE_WANG = {"木": "金", "火": "水", "土": "木", "金": "火", "水": "土"}
# 印行：生旺行之行（SHENG 的逆映射）；柱位名；三会方位
YIN = {"木": "水", "火": "木", "土": "火", "金": "土", "水": "金"}
PILLAR_POS = ["年干", "月干", "日干", "时干"]
JU_DIR = {"木": "东方", "火": "南方", "金": "西方", "水": "北方"}


def _stems_of_wx(wx):
    return [s for s in STEM_WX if STEM_WX[s][0] == wx]


def _ju_branches(branches, wang_wx):
    """参与旺行三会／三合局之地支集合（局支化掉用）。"""
    out = set()
    if all(b in branches for b in SANHUI[wang_wx]):
        out.update(SANHUI[wang_wx])
    for g in SANHE_GROUPS:
        if g["wuxing"] == wang_wx and all(b in branches for b in g["members"]):
            out.update(g["members"])
    return out


def _wang_roots(branches, wang_wx):
    """旺行本气根处数（局支计入）。"""
    return sum(1 for b in branches if STEM_WX[CANG_GAN[b][0]][0] == wang_wx)


def _ni_grade(pillars, ni_wx, ju_set):
    """克星分级（局支化掉后核算）。返回 (grade, detail)。
    detail 另含透干逆星（tou_stem／tou_pos，年干起首见者）与库支（ku_branch），供升格断语填词。"""
    ni_stems = _stems_of_wx(ni_wx)
    stems = [p[0] for p in pillars]
    branches = [p[1] for p in pillars]
    tou = any(s in ni_stems for s in stems)
    tou_stem = None
    tou_pos = None
    for i, s in enumerate(stems):
        if s in ni_stems:
            tou_stem = s
            tou_pos = PILLAR_POS[i]
            break
    ben_root = False
    weak_root = False
    ku_root = False
    ku_branch = None
    for b in branches:
        if b in ju_set:
            continue  # 局支化掉：藏干气已化为旺行，不计逆星根
        cg = CANG_GAN[b]
        if cg[0] in ni_stems:
            ben_root = True
        elif any(h in ni_stems for h in cg[1:]):
            weak_root = True
            if b in KU[ni_wx]:
                ku_root = True  # 库根：墓库支藏干见逆星之干（非本气位）
                if ku_branch is None:
                    ku_branch = b
    if tou and (ben_root or ku_root):
        grade = "强逆"
    elif tou or ben_root or weak_root:
        grade = "弱逆"
    else:
        grade = "无逆"
    return grade, {"tou": tou, "ben_root": ben_root,
                   "weak_root": weak_root, "ku_root": ku_root,
                   "tou_stem": tou_stem, "tou_pos": tou_pos,
                   "ku_branch": ku_branch}


def _ju_name(branches, wang_wx):
    """成局名：三会取「支串＋方位」（巳午未南方），三合取「支串＋行局」（寅午戌火局）；无局返回 ""。"""
    if all(b in branches for b in SANHUI[wang_wx]):
        if wang_wx == "土":
            return "辰戌丑未"
        return "".join(SANHUI[wang_wx]) + JU_DIR[wang_wx]
    for g in SANHE_GROUPS:
        if g["wuxing"] == wang_wx and all(b in branches for b in g["members"]):
            return g["display"] + wang_wx + "局"
    return ""


def zhuan_wang_check(pillars, day_stem):
    """专旺格三条件判定。pillars 为 [年, 月, 日, 时] 四柱干支串；返回 dict。"""
    pct = wuxing_percents(pillars)
    wang_idx = max(range(5), key=lambda i: pct[i])
    wang_wx = WX_NAMES[wang_idx]
    wang_pct = pct[wang_idx]
    day_wx = STEM_WX[day_stem][0]
    branches = [p[1] for p in pillars]
    ju_set = _ju_branches(branches, wang_wx)
    ju_name = _ju_name(branches, wang_wx)

    cond1a = len(ju_set) > 0
    cond1b = wang_pct >= 55.0
    cond1 = cond1a or cond1b
    cond1_via = "三会/三合" if cond1a else ("占比≥55%" if cond1b else "无")

    month_ben_wx = STEM_WX[CANG_GAN[branches[1]][0]][0]
    # 得令：月令本气＝旺行（当令）或月令本气生旺行（长生，印生；
    # 朱祖夏构成 (b)「生扶专旺五行」，失败例月令寅木生火为证）。
    cond2a = month_ben_wx == wang_wx or SHENG.get(month_ben_wx) == wang_wx
    roots = _wang_roots(branches, wang_wx)
    cond2b = roots >= 1
    cond2 = cond2a and cond2b

    reasons = []
    if wang_wx != day_wx:
        return {"wang_wx": wang_wx, "wang_pct": round(wang_pct, 1),
                "day_wx": day_wx, "cond1": cond1, "cond1_via": cond1_via,
                "cond2": cond2, "cond2_de_ling": cond2a, "cond2_roots": roots,
                "cond3": None, "verdict": "非专旺（从势候选）",
                "ju_name": ju_name,
                "reasons": ["旺行%s≠日主行%s，从势分型另立项" % (wang_wx, day_wx)]}

    ni_wx = KE_WANG[wang_wx]
    grade, ni = _ni_grade(pillars, ni_wx, ju_set)
    cond3 = grade != "强逆"
    if not cond1:
        verdict = "非专旺候选"
        reasons.append("条件1不成立：一行独旺成势未达成（无三会/三合局，占比%.1f%%<55%%）" % wang_pct)
    elif not cond2:
        verdict = "非专旺候选"
        if not cond2a:
            reasons.append("条件2不成立：月令本气%s≠旺行%s，不得令" % (month_ben_wx, wang_wx))
        if not cond2b:
            reasons.append("条件2不成立：旺行无本气根")
    elif grade == "无逆":
        verdict = "真成"
    elif grade == "弱逆":
        verdict = "假成"
        reasons.append("条件3弱逆：克星%s%s，不真" % (
            ni_wx, "透干无根" if ni["tou"] else "藏而有根/仅余气弱根"))
    else:
        verdict = "不成"
        reasons.append("条件3强逆：克星%s透干且有%s，破格" % (
            ni_wx, "本气根" if ni["ben_root"] else "有效库根"))

    # 喜忌备注（不入 verdict）：财星、食伤
    cai_wx = {"木": "土", "火": "金", "土": "水", "金": "木", "水": "火"}[day_wx]
    cai_stems = _stems_of_wx(cai_wx)
    cai_tou = any(s in cai_stems for s in [p[0] for p in pillars])
    cai_hidden = any(h in cai_stems for p in pillars for h in CANG_GAN[p[1]])
    shi_wx = SHENG[day_wx]
    shi_stems = _stems_of_wx(shi_wx)
    shi_present = (any(s in shi_stems for s in [p[0] for p in pillars])
                   or any(h in shi_stems for p in pillars for h in CANG_GAN[p[1]]))
    notes = []
    if cai_tou or cai_hidden:
        notes.append("逢财%s须有食伤通关" % ("透干" if cai_tou else "藏干"))
    if shi_present:
        notes.append("食伤泄秀为喜，非破格")
    return {"wang_wx": wang_wx, "wang_pct": round(wang_pct, 1),
            "day_wx": day_wx, "cond1": cond1, "cond1_via": cond1_via,
            "cond2": cond2, "cond2_de_ling": cond2a, "cond2_roots": roots,
            "cond3": grade, "cond3_detail": ni, "verdict": verdict,
            "ju_name": ju_name,
            "reasons": reasons, "notes": notes}


def zhuanwang_verdict_line(pillars, day_stem):
    """升格断语行（C10 §七，2026-11-09 主代理批准接线）。
    verdict 为真成／假成／不成时返回断语句；其余返回 ""（不写行）。
    真成行后附引擎的逢财备注（若有）；食伤泄秀已在模板内，不重复。"""
    r = zhuan_wang_check(pillars, day_stem)
    verdict = r["verdict"]
    if verdict not in ("真成", "假成", "不成"):
        return ""
    wang = r["wang_wx"]
    ke = KE_WANG[wang]
    yin = YIN[wang]
    ju = r["ju_name"] or "占比%d%%" % int(r["wang_pct"] + 0.5)
    if verdict == "真成":
        s = ("专旺格真成：%s独旺成势（%s），不见克星。用神取%s，喜%s相助、"
             "食伤泄秀，忌%s克伐。" % (wang, ju, wang, yin, ke))
        cai = next((n for n in r["notes"] if n.startswith("逢财")), None)
        if cai is not None:
            s += cai + "。"
        return s
    d = r["cond3_detail"]
    if verdict == "假成":
        if d["tou"]:
            ni = "%s%s%s虚浮无根" % (d["tou_pos"], d["tou_stem"], ke)
        elif d["ben_root"]:
            ni = "克星藏而有根"
        else:
            ni = "克星仅余气弱根"
        return ("专旺格假成：%s虽独旺成势，但%s，格不纯粹。用神仍取%s，"
                "须防%s介入。" % (wang, ni, wang, ke))
    if d["tou"]:
        if d["ku_root"]:
            ni = "%s%s%s通根坐%s库" % (d["tou_pos"], d["tou_stem"], ke, d["ku_branch"])
        else:
            ni = "%s%s%s透干有本气根" % (d["tou_pos"], d["tou_stem"], ke)
    elif d["ben_root"]:
        ni = "克星藏干有本气根"
    else:
        ni = "克星有根"
    return ("专旺格不成：%s虽成势，%s，克伐旺神，专旺破格。改按身旺论，"
            "不取专旺用神。" % (wang, ni))
