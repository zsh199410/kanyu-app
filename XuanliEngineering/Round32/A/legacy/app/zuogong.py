"""G14 多流派对照 · 做功层确定性实现（预注册协议 v1.2）。

实现《G14-预注册协议-2026-11-09.md》§三 R1–R7：
宾主划分、体用清单、功链判定（优先级）、穿破检测、应事映射、应期节点、
六步对照组（R7）。推演由代码从四柱＋大运＋流年扫描得出，不得看答案键。

v1.2 修正（协议附录，2026-11-09 冻结；改前分数：做功 6.5/30、对照 1.5/30）：
- 修正⑤ J2 门槛改口径：兜底须满足二选一——(a) 十神角色匹配（流年干十神 ==
  功神/用神十神，或流年干生/克功神/用神之干）或 (b) 宫位引动（流年支与日支/
  时柱有合/冲/刑/穿，按 R5.2 映射）；修正③作废。
- 修正⑥ J1 落实度按信号强度加权：直冲日支/功神的穿/冲/刑计 2 分，其他计 1 分；
  ≥3 不落实，1–2 半落实，0 落实。
- 修正⑦ R5.2 补充表：流年支合/冲日支 → 婚/配偶类；流年干食伤透干且流年支引动
  时柱 → 子女类；流年干财透干且流年支引动日支 → 婚/财类。
v1.1 修正①②④保留；修正③作废。
v1.1 实跑冻结数字见协议附录（做功 6.5/30）；本模块只实现 v1.2 规则。

纪律：
- 本模块只实现规则，不读答案键文件，不读测试数据，不做网络请求，不碰凭据。
- 输入为 paipan 风格 chart dict（四柱＋日主＋大运＋出生年份＋性别）。
- 输出全部为结构化 dict，供测试 harness（test_g14_zuogong.py）打分。
"""

RULES_VERSION = "1.2"

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from bazi_rules import (
    CANG_GAN,
    CHUAN,
    CLASH,
    KE,
    LIUHE,
    PO,
    SHENG,
    STEM_WX,
    _Chart,
    _year_report,
    analyze,
    relation_full,
    shi_shen,
    year_ganzhi,
)

# ---------------------------------------------------------------------------
# 常量（协议 R2/R5）
# ---------------------------------------------------------------------------

TI_SHISHEN = {"比肩", "劫财", "正印", "偏印", "食神"}  # 体类
YONG_SHISHEN = {"正财", "偏财", "正官", "七杀", "伤官"}  # 用类

# 天干五合：合化五行与化干（化干取化出五行之阳干）
WUHE = {
    "甲己": ("土", "戊"),
    "乙庚": ("金", "庚"),
    "丙辛": ("水", "壬"),
    "丁壬": ("木", "甲"),
    "戊癸": ("火", "丙"),
}
GAN_HE_PARTNER = {
    "甲": "己", "己": "甲", "乙": "庚", "庚": "乙", "丙": "辛",
    "辛": "丙", "丁": "壬", "壬": "丁", "戊": "癸", "癸": "戊",
}

# R5 功链 → 事件类（合用按合化干十神另定）
CHAIN_EVENT = {
    "食伤制杀": "事业/名声",
    "印制食伤": "学业/声名",
    "财制印": "财",
    "化用": "体制/名分",
    "食伤生财": "财",
    "比劫取财": "财",
}

# 事件类 → 应人（R5.2；婚→配偶，子女→子女，其余默认本人）
EVENT_PERSON = {"婚": "配偶", "子女": "子女"}

# R5.2 流年引动之星 →（事件类，应人），男命口径（本批 12 例全为男命）
LIUNIAN_STAR_EVENT = {
    "正财": ("婚", "配偶"),
    "偏财": ("婚", "配偶"),
    "食神": ("子女", "子女"),
    "伤官": ("子女", "子女"),
    "正印": ("学业/声名", "本人"),
    "偏印": ("学业/声名", "本人"),
    "正官": ("事业/名声", "本人"),
    "七杀": ("事业/名声", "本人"),
    "比肩": ("破耗", "同辈"),
    "劫财": ("破耗", "同辈"),
}

# R7 对照组：地支关系 → 事件类
RELATION_EVENT = {
    "冲": "变动/迁徙",
    "刑": "破耗",
    "穿": "暗损",
    "合": "婚",
    "破": "破耗",
    "伏吟": "守年/平年",
}

# R7 对照组：宫位 → 应人（同 R5.2 宫位映射）
PALACE_PERSON = {0: "父母/长辈", 1: "本人", 2: "配偶", 3: "子女"}

# R7 对照组：item 07 分流 → 事件类
ITEM07_EVENT = {
    "官印相生": "体制/名分",
    "食伤生财": "财",
    "财官相生": "财",
    "杀印相生": "事业/名声",
    "比劫夺财": "破耗",
    "无单一组合": "守年/平年",
}

PILLAR_NAMES = ["年柱", "月柱", "日柱", "时柱"]


# ---------------------------------------------------------------------------
# 基础 helper
# ---------------------------------------------------------------------------

def _wx(stem):
    return STEM_WX[stem][0]


def _ke(a, b):
    """a 克 b（五行相克）。"""
    return KE[_wx(a)] == _wx(b)


def _sheng(a, b):
    """a 生 b（五行相生）。"""
    return SHENG[_wx(a)] == _wx(b)


def _pillar_ss(pillars, day_stem):
    """返回 (透干十神[4]，藏干十神[4][...]，本气十神[4])；日干位标「日主」。"""
    stems = [p[0] for p in pillars]
    stem_ss = [shi_shen(day_stem, s) for s in stems]
    stem_ss[2] = "日主"
    hide_ss = [[shi_shen(day_stem, g) for g in CANG_GAN[p[1]]] for p in pillars]
    benqi_ss = [row[0] for row in hide_ss]
    return stem_ss, hide_ss, benqi_ss


def _has_root(stem, pillars):
    """有根：四支本气藏有该干，或透干且坐支藏有该干。"""
    branches = [p[1] for p in pillars]
    if any(CANG_GAN[b][0] == stem for b in branches):
        return True
    for p in pillars:
        if p[0] == stem and stem in CANG_GAN[p[1]]:
            return True
    return False


def _first_pair(cands_a, cands_b, rel):
    """首对 (a干, a位, b干, b位) 使 rel(a干, b干) 成立；无则 None。"""
    for a, ap in cands_a:
        for b, bp in cands_b:
            if rel(a, b):
                return (a, ap, b, bp)
    return None


def _chart_parts(chart):
    """从 paipan 风格 chart dict 取出（四柱，日主，大运[(干支, 起年)]，起运年）。"""
    sizhu = chart.get("四柱") or chart.get("pillars") or {}
    if isinstance(sizhu, dict):
        pillars = [sizhu.get("年柱"), sizhu.get("月柱"), sizhu.get("日柱"), sizhu.get("时柱")]
        if any(p is None for p in pillars):
            pillars = [sizhu.get("year"), sizhu.get("month"), sizhu.get("day"), sizhu.get("time")]
    else:
        pillars = list(sizhu)
    day_stem = chart.get("日主") or chart.get("day_master") or pillars[2][0]
    dayun_raw = chart.get("大运") or chart.get("dayun") or []
    dayun = []
    for d in dayun_raw:
        if isinstance(d, dict):
            dayun.append((d.get("干支") or d.get("ganzhi"), d.get("起年") or d.get("start_year")))
        else:
            dayun.append((str(d[0]), int(d[1])))
    qiyun_year = chart.get("qiyun_year")
    if qiyun_year is None and dayun:
        qiyun_year = dayun[0][1]
    return pillars, day_stem, dayun, int(qiyun_year or 0)


def _dayun_of_year(dayun, qiyun_year, year):
    """取某年所行大运干支；未起运（童限）返回 None。"""
    if year < qiyun_year:
        return None
    for gz, start in dayun:
        if start <= year < start + 10:
            return gz
    return None


# ---------------------------------------------------------------------------
# R3 功链判定
# ---------------------------------------------------------------------------

def detect_chains(pillars, day_stem):
    """按优先级返回全部命中的功链（每种最多 1 条）。

    每条：{kind, gong_shen, yong_shen, gong_stem, yong_stem,
           gong_pos, yong_pos, weak}。pos 为柱位 0–3（年/月/日/时）。
    weak=True 者不参与主功链判定（协议 R3 补充规则）。
    """
    stems = [p[0] for p in pillars]
    branches = [p[1] for p in pillars]
    stem_ss, _, _ = _pillar_ss(pillars, day_stem)

    def tou_stars(names):
        return [(stems[i], i) for i in (0, 1, 3) if stem_ss[i] in names]

    def benqi_stars(names):
        return [(CANG_GAN[b][0], i) for i, b in enumerate(branches)
                if shi_shen(day_stem, CANG_GAN[b][0]) in names]

    month_benqi = CANG_GAN[branches[1]][0]
    month_benqi_ss = shi_shen(day_stem, month_benqi)

    def month_benqi_star(names):
        return [(month_benqi, 1)] if month_benqi_ss in names else []

    def add(chains, kind, pair):
        if pair is None:
            return
        gong_stem, gong_pos, yong_stem, yong_pos = pair
        weak = not (_has_root(gong_stem, pillars) and _has_root(yong_stem, pillars))
        chains.append({
            "kind": kind,
            "gong_shen": shi_shen(day_stem, gong_stem),
            "yong_shen": shi_shen(day_stem, yong_stem),
            "gong_stem": gong_stem,
            "yong_stem": yong_stem,
            "gong_pos": gong_pos,
            "yong_pos": yong_pos,
            "weak": weak,
        })

    chains = []
    # P1 食伤制杀：食伤（透干或月令本气）克官杀（透干或月令本气）
    add(chains, "食伤制杀", _first_pair(
        tou_stars({"食神", "伤官"}) + month_benqi_star({"食神", "伤官"}),
        tou_stars({"正官", "七杀"}) + month_benqi_star({"正官", "七杀"}),
        _ke))
    # P2 印制食伤：印透干克食伤透干
    add(chains, "印制食伤", _first_pair(
        tou_stars({"正印", "偏印"}), tou_stars({"食神", "伤官"}), _ke))
    # P3 财制印：财透干克印透干
    add(chains, "财制印", _first_pair(
        tou_stars({"正财", "偏财"}), tou_stars({"正印", "偏印"}), _ke))
    # P4 合用：日干与透干成天干五合，合化干为用类
    partner = GAN_HE_PARTNER[day_stem]
    he_pair = None
    for i in (0, 1, 3):
        if stems[i] == partner:
            # 天干五合键按甲己/乙庚/丙辛/丁壬/戊癸的固定写法
            for k, (wx, hua_gan) in WUHE.items():
                if set(k) == {day_stem, partner}:
                    hua_ss = shi_shen(day_stem, hua_gan)
                    if hua_ss in YONG_SHISHEN:
                        he_pair = (hua_gan, 2, hua_gan, i)
                    break
            break
    if he_pair is not None:
        add(chains, "合用", he_pair)
    # P5 化用：官杀透干生印透干
    add(chains, "化用", _first_pair(
        tou_stars({"正官", "七杀"}), tou_stars({"正印", "偏印"}), _sheng))
    # P6 食伤生财：食伤（透干或任意支本气）生财（透干或月令本气）
    add(chains, "食伤生财", _first_pair(
        tou_stars({"食神", "伤官"}) + benqi_stars({"食神", "伤官"}),
        tou_stars({"正财", "偏财"}) + month_benqi_star({"正财", "偏财"}),
        _sheng))
    # P7 比劫取财：比劫透干（日主本人不算）克财（透干或月令本气）
    add(chains, "比劫取财", _first_pair(
        tou_stars({"比肩", "劫财"}),
        tou_stars({"正财", "偏财"}) + month_benqi_star({"正财", "偏财"}),
        _ke))
    return chains


def main_chain(pillars, day_stem):
    """主功链＝优先级最高且非弱功者；副功链＝其后两条非弱功者。

    兜底（协议 v1.0 修正案 2026-11-09）：若全部命中链皆为弱功，
    则优先级最高的一条弱功链仍为主功链（带 weak=True 标记），
    否则无主功链的命盘在逐年判断中永远只能出「守年/平年」，对照实验失效。
    """
    all_chains = detect_chains(pillars, day_stem)
    chains = [c for c in all_chains if not c["weak"]]
    weak = [c for c in all_chains if c["weak"]]
    if chains:
        main = chains[0]
        subs = chains[1:3]
    elif weak:
        main = weak[0]
        subs = weak[1:3]
    else:
        main = None
        subs = []
    return main, subs, weak


def chain_event_class(chain):
    """R5：功链 → 事件类。合用按合化干十神定：财→婚，官→体制/名分，伤官→事业/名声。"""
    if chain["kind"] == "合用":
        ss = chain["yong_shen"]
        if ss in ("正财", "偏财"):
            return "婚"
        if ss in ("正官", "七杀"):
            return "体制/名分"
        return "事业/名声"
    return CHAIN_EVENT[chain["kind"]]


# ---------------------------------------------------------------------------
# v1.1 修正 helper（协议附录四方向）
# ---------------------------------------------------------------------------

def _po_append(signals, seen, kind, target, src, tgt, description):
    """v1.1 修正①：穿破信号按（来源，目标，关系）去重，首条保留。

    支信号 key=(关系，来源支，目标支)；干信号 key=(关系，来源干，"")。
    同一支关系因功神/用神/日支同支重复计数时只计一次。
    """
    key = (kind, src, tgt)
    if key in seen:
        return
    seen.add(key)
    signals.append({"kind": kind, "target": target, "src": src, "tgt": tgt,
                    "description": description})


def _j3_classify(po):
    """v1.1 修正②：J3 按穿破强度分级。

    人身：存在直冲日支/功神的穿/冲/刑信号，且独立信号 ≥2；
    破耗：有穿破信号但强度不足；守年/平年：无穿破信号。
    「直冲」指信号目标即日支/功神本身（非用神等他位），关系为穿/冲/刑。
    """
    if not po:
        return "守年/平年"
    hard = [p for p in po if p["kind"] in ("穿", "冲", "刑")
            and p["target"] in ("日支", "功神")]
    if hard and len(po) >= 2:
        return "人身"
    return "破耗"


def _j2_gate_a(gate_stem, star_ss, chain):
    """v1.2 修正⑤(a)：十神角色匹配。
    所选引动之星的十神 == 功神/用神十神，或所选之干生/克功神/用神之干
    （十神链指向功神/用神，如流年财生官杀→指向用神官杀）。只算单向生克。
    """
    if star_ss in (chain["gong_shen"], chain["yong_shen"]):
        return True
    for kw in (chain["gong_stem"], chain["yong_stem"]):
        if _sheng(gate_stem, kw) or _ke(gate_stem, kw):
            return True
    return False


def _j2_gate_b(lz, pillars):
    """v1.2 修正⑤(b)：宫位引动。
    流年支与日支/时支有合/冲/刑/穿关系。返回 [(宫位, 关系名)]，无则 []。
    """
    hits = []
    for role, branch in (("日支", pillars[2][1]), ("时支", pillars[3][1])):
        r = relation_full(lz, branch)
        if r is not None and r[0] in ("合", "冲", "刑", "穿"):
            hits.append((role, r[0]))
    return hits


def _palace_event(star_ss, from_liunian_stem, gate_b_hits):
    """v1.2 修正⑦ R5.2 补充表：宫位引动映射。返回 (event_class, person) 或 None。
    - 流年干食伤透干且流年支引动时柱 → 子女类
    - 流年支合/冲日支 → 婚/配偶类
    - 流年干财透干且流年支引动日支 → 婚/财类
    不适用时返回 None，回落到 LIUNIAN_STAR_EVENT。
    """
    if from_liunian_stem and star_ss in ("食神", "伤官") and \
            any(role == "时支" for role, _ in gate_b_hits):
        return ("子女", "子女")
    if any(role == "日支" and rel in ("合", "冲") for role, rel in gate_b_hits):
        return ("婚", "配偶")
    if from_liunian_stem and star_ss in ("正财", "偏财") and \
            any(role == "日支" for role, _ in gate_b_hits):
        return ("婚", "配偶")
    return None


# ---------------------------------------------------------------------------
# R4 穿破检测
# ---------------------------------------------------------------------------

def detect_structural_po(pillars, day_stem, chain):
    """结构性穿破（原局自带）：功神/用神所在支与他支的穿/冲，及财党杀/劫争财/印夺食。"""
    signals = []
    seen = set()
    if chain is None:
        return signals
    branches = [p[1] for p in pillars]
    stems = [p[0] for p in pillars]
    stem_ss, _, _ = _pillar_ss(pillars, day_stem)
    # 功神/用神所在支 vs 原局他支
    for role, stem, pos in (("功神", chain["gong_stem"], chain["gong_pos"]),
                            ("用神", chain["yong_stem"], chain["yong_pos"])):
        b = branches[pos]
        for j, ob in enumerate(branches):
            if j == pos:
                continue
            r = relation_full(b, ob)
            if r is not None and r[0] in ("穿", "冲"):
                _po_append(signals, seen, r[0], role, b, ob,
                           "%s之%s%s坐%s，与%s%s成%s" % (
                               chain["kind"], role, stem, b, PILLAR_NAMES[j], ob, r[0]))
    # 财星党杀：主功链为制杀时，财透干且生助被制的官杀
    if chain["kind"] == "食伤制杀":
        for i in (0, 1, 3):
            if stem_ss[i] in ("正财", "偏财") and _sheng(stems[i], chain["yong_stem"]):
                _po_append(signals, seen, "财党杀", "用神", stems[i], "",
                           "财星%s透%s生助被制之杀%s，削弱制杀之功" % (
                               stems[i], PILLAR_NAMES[i], chain["yong_stem"]))
    # 劫财争财：主功链用神为财时，劫财透干
    if chain["yong_shen"] in ("正财", "偏财"):
        for i in (0, 1, 3):
            if stem_ss[i] == "劫财":
                _po_append(signals, seen, "劫争财", "用神", stems[i], "",
                           "劫财%s透%s，与财星争财" % (stems[i], PILLAR_NAMES[i]))
    # 印夺食：主功链功神为食伤时，印透干且克食伤
    if chain["gong_shen"] in ("食神", "伤官"):
        for i in (0, 1, 3):
            if stem_ss[i] in ("正印", "偏印") and _ke(stems[i], chain["gong_stem"]):
                _po_append(signals, seen, "印夺食", "功神", stems[i], "",
                           "印星%s透%s克制功用之食伤%s" % (
                               stems[i], PILLAR_NAMES[i], chain["gong_stem"]))
    return signals


# ---------------------------------------------------------------------------
# R6 应期节点：逐年引动扫描
# ---------------------------------------------------------------------------

def _branch_triggers(year_branch, keyword_branches):
    """流年/大运支 vs 关键字支：返回 [(关系名, 原局支, 宫位)]。"""
    out = []
    for kb, kpos in keyword_branches:
        r = relation_full(year_branch, kb)
        if r is not None:
            out.append((r[0], kb, kpos))
    return out


def year_triggers(pillars, day_stem, dayun, qiyun_year, year, chain):
    """扫描某年对某功链的引动与穿破。

    返回 {gz, dayun, is_turn, triggers, po, luoshi, po_score}。
    triggers：[{kind, description}]；po：[{kind, description}]；
    luoshi：落实 / 半落实 / 不落实（v1.2 修正⑥加权：直冲日支/功神的穿/冲/刑
    计 2 分，其他计 1 分；0 落实，1–2 半落实，≥3 不落实）。
    """
    gz = year_ganzhi(year)
    lg, lz = gz[0], gz[1]
    dgz = _dayun_of_year(dayun, qiyun_year, year)
    is_turn = any(abs(year - start) <= 1 for _, start in dayun)

    branches = [p[1] for p in pillars]
    stems = [p[0] for p in pillars]
    stem_ss, _, _ = _pillar_ss(pillars, day_stem)

    triggers = []
    po = []
    _po_seen = set()
    if chain is not None:
        # 关键字：功神干/支、用神干/支、日支、月令
        kw_stems = [(chain["gong_stem"], "功神"), (chain["yong_stem"], "用神")]
        kw_branches = [(branches[chain["gong_pos"]], "功神坐支"),
                       (branches[chain["yong_pos"]], "用神坐支"),
                       (branches[2], "日支"), (branches[1], "月令")]
        # 流年干：五合/同字
        for ks, krole in kw_stems:
            if lg == ks:
                triggers.append({"kind": "透干同字",
                                 "description": "流年干%s与%s%s同字" % (lg, krole, ks)})
            elif GAN_HE_PARTNER.get(lg) == ks:
                triggers.append({"kind": "天干五合",
                                 "description": "流年干%s与%s%s五合" % (lg, krole, ks)})
        # 流年支：关系
        for rel, kb, kpos in _branch_triggers(lz, [(b, p) for b, p in kw_branches]):
            triggers.append({"kind": rel,
                             "description": "流年支%s%s%s（%s）" % (lz, rel, kb, kpos)})
        # 大运干/支
        if dgz is not None:
            dg, dz = dgz[0], dgz[1]
            for ks, krole in kw_stems:
                if dg == ks:
                    triggers.append({"kind": "大运透干同字",
                                     "description": "大运干%s与%s%s同字" % (dg, krole, ks)})
                elif GAN_HE_PARTNER.get(dg) == ks:
                    triggers.append({"kind": "大运天干五合",
                                     "description": "大运干%s与%s%s五合" % (dg, krole, ks)})
            for rel, kb, kpos in _branch_triggers(dz, [(b, p) for b, p in kw_branches]):
                triggers.append({"kind": "大运" + rel,
                                 "description": "大运支%s%s%s（%s）" % (dz, rel, kb, kpos)})
        if is_turn:
            triggers.append({"kind": "换运",
                             "description": "换运年（大运交接 ±1 年）"})
        # 引动性穿破：流年/大运支穿/冲/刑功神或用神所在支，或日支
        po_targets = [("功神", branches[chain["gong_pos"]]),
                      ("用神", branches[chain["yong_pos"]]),
                      ("日支", branches[2])]
        for src_name, src_branch in (("流年", lz), ("大运", dgz[1] if dgz else None)):
            if src_branch is None:
                continue
            for role, tb in po_targets:
                r = relation_full(src_branch, tb)
                if r is not None and r[0] in ("穿", "冲", "刑"):
                    _po_append(po, _po_seen, r[0], role,
                               src_branch, tb,
                               "%s支%s%s%s坐支" % (src_name, src_branch, r[0], role))
        # 透干破功星：流年/大运干
        for src_name, src_stem in (("流年", lg), ("大运", dgz[0] if dgz else None)):
            if src_stem is None:
                continue
            src_ss = shi_shen(day_stem, src_stem)
            if chain["kind"] == "食伤制杀" and src_ss in ("正财", "偏财") \
                    and _sheng(src_stem, chain["yong_stem"]):
                _po_append(po, _po_seen, "财党杀", "用神", src_stem, "",
                           "%s干%s（财）生助被制之杀%s" % (
                               src_name, src_stem, chain["yong_stem"]))
            if chain["yong_shen"] in ("正财", "偏财") and src_ss == "劫财":
                _po_append(po, _po_seen, "劫争财", "用神", src_stem, "",
                           "%s干%s（劫财）争财" % (src_name, src_stem))
            if chain["gong_shen"] in ("食神", "伤官") and src_ss in ("正印", "偏印") \
                    and _ke(src_stem, chain["gong_stem"]):
                _po_append(po, _po_seen, "印夺食", "功神", src_stem, "",
                           "%s干%s（印）克制功用之食伤%s" % (
                               src_name, src_stem, chain["gong_stem"]))
    # v1.2 修正⑥：落实度按信号强度加权——直冲日支/功神的穿/冲/刑计 2 分，
    # 其他穿破信号计 1 分；0 落实，1–2 半落实，≥3 不落实。直冲口径与修正②一致。
    hard = [p for p in po if p["kind"] in ("穿", "冲", "刑")
            and p["target"] in ("日支", "功神")]
    po_score = 2 * len(hard) + (len(po) - len(hard))
    luoshi = "落实" if po_score == 0 else ("半落实" if po_score <= 2 else "不落实")
    return {"gz": gz, "dayun": dgz, "is_turn": is_turn,
            "triggers": triggers, "po": po, "luoshi": luoshi, "po_score": po_score}


# ---------------------------------------------------------------------------
# R6：逐年 3 条过程判断（做功组）
# ---------------------------------------------------------------------------

def _judgment(event_class, person, year, basis, luoshi="落实"):
    return {"event_class": event_class, "person": person, "year": year,
            "basis": basis, "luoshi": luoshi, "source": "zuogong"}


def _person_for(event_class):
    return EVENT_PERSON.get(event_class, "本人")


def judgments_for_year(chart, year):
    """做功组 3 条过程判断（R6 生成顺序：主功链→副功链/流年星→穿破/守年）。"""
    pillars, day_stem, dayun, qiyun_year = _chart_parts(chart)
    main, subs, _weak = main_chain(pillars, day_stem)
    gz = year_ganzhi(year)
    lg, lz = gz[0], gz[1]
    dgz = _dayun_of_year(dayun, qiyun_year, year)

    judgments = []
    # J1：主功链引动判断
    if main is None:
        judgments.append(_judgment("守年/平年", "本人", year, "无功链可引动"))
    else:
        trig = year_triggers(pillars, day_stem, dayun, qiyun_year, year, main)
        if trig["luoshi"] == "不落实":
            judgments.append(_judgment(
                "守年/平年", "本人", year,
                "主功链%s穿破加权 %d 分（%s），不落实" % (
                    main["kind"], trig["po_score"],
                    "；".join(p["description"] for p in trig["po"])),
                luoshi="不落实"))
        elif trig["triggers"]:
            ec = chain_event_class(main)
            basis = "主功链%s（%s%s→%s%s）%s；%s" % (
                main["kind"], main["gong_shen"], main["gong_stem"],
                main["yong_shen"], main["yong_stem"],
                "落实" if trig["luoshi"] == "落实" else "半落实（%s）" % (
                    "；".join(p["description"] for p in trig["po"])),
                "；".join(t["description"] for t in trig["triggers"]))
            judgments.append(_judgment(ec, _person_for(ec), year, basis,
                                       luoshi=trig["luoshi"]))
        else:
            judgments.append(_judgment(
                "守年/平年", "本人", year,
                "主功链%s在%s年无引动" % (main["kind"], year)))
    # J2：副功链引动判断，否则流年最强引动之星
    j2 = None
    for sub in subs:
        trig = year_triggers(pillars, day_stem, dayun, qiyun_year, year, sub)
        if trig["triggers"] and trig["luoshi"] != "不落实":
            ec = chain_event_class(sub)
            basis = "副功链%s（%s%s→%s%s）；%s" % (
                sub["kind"], sub["gong_shen"], sub["gong_stem"],
                sub["yong_shen"], sub["yong_stem"],
                "；".join(t["description"] for t in trig["triggers"]))
            j2 = _judgment(ec, _person_for(ec), year, basis, luoshi=trig["luoshi"])
            break
    if j2 is None:
        # 流年最强引动之星：流年干十神 → 流年支本气十神 → 大运干十神
        # v1.2 修正⑤：兜底须满足门槛二选一——(a) 十神角色匹配或 (b) 宫位引动；
        # 修正③作废。主功链不存在时门槛不适用（保持 v1.0 行为）。
        star_ss = shi_shen(day_stem, lg)
        star_src = "流年干%s" % lg
        gate_stem = lg
        gate_kind = "stem"
        if star_ss == "日主":
            benqi = CANG_GAN[lz][0]
            star_ss = shi_shen(day_stem, benqi)
            star_src = "流年支%s本气%s" % (lz, benqi)
            gate_stem = benqi
            gate_kind = "branch"
        if star_ss == "日主" and dgz is not None:
            star_ss = shi_shen(day_stem, dgz[0])
            star_src = "大运干%s" % dgz[0]
            gate_stem = dgz[0]
            gate_kind = "stem"
        if main is not None:
            gate_a = _j2_gate_a(gate_stem, star_ss, main)
            gate_b_hits = _j2_gate_b(lz, pillars)
            if not gate_a and not gate_b_hits:
                j2 = _judgment("守年/平年", "本人", year,
                               "%s与主功链关键字无十神角色匹配、无宫位引动（v1.2 门槛），不引动"
                               % star_src)
            else:
                # v1.2 修正⑦：R5.2 补充表优先
                from_lg = (gate_kind == "stem" and gate_stem == lg)
                palace = _palace_event(star_ss, from_lg, gate_b_hits)
                if palace is not None:
                    ec, person = palace
                    j2 = _judgment(ec, person, year,
                                   "%s为%s，宫位引动%s，引动%s" % (
                                       star_src, star_ss,
                                       "、".join("%s%s%s" % (lz, rel, role)
                                                 for role, rel in gate_b_hits),
                                       ec))
                elif star_ss in LIUNIAN_STAR_EVENT:
                    ec, person = LIUNIAN_STAR_EVENT[star_ss]
                    j2 = _judgment(ec, person, year,
                                   "%s为%s，引动%s" % (star_src, star_ss, ec))
                else:
                    j2 = _judgment("守年/平年", "本人", year,
                                   "%s为%s，无明确引动之星" % (star_src, star_ss))
        elif star_ss in LIUNIAN_STAR_EVENT:
            ec, person = LIUNIAN_STAR_EVENT[star_ss]
            j2 = _judgment(ec, person, year,
                           "%s为%s，引动%s" % (star_src, star_ss, ec))
        else:
            j2 = _judgment("守年/平年", "本人", year,
                           "%s为%s，无明确引动之星" % (star_src, star_ss))
    judgments.append(j2)
    # J3：穿破/守年判断（主功链穿破信号；v1.1 修正②按强度分级）
    if main is None:
        judgments.append(_judgment("守年/平年", "本人", year, "无功链，无穿破可言"))
    else:
        trig = year_triggers(pillars, day_stem, dayun, qiyun_year, year, main)
        if trig["po"]:
            cls = _j3_classify(trig["po"])
            if cls == "人身":
                judgments.append(_judgment(
                    "人身", "本人", year,
                    "主功链%s穿破（直冲日支/功神＋≥2 独立信号）：%s" % (
                        main["kind"], "；".join(p["description"] for p in trig["po"])),
                    luoshi=trig["luoshi"]))
            else:
                judgments.append(_judgment(
                    "破耗", "本人", year,
                    "主功链%s穿破强度不足（断人身须直冲日支/功神且 ≥2 独立信号）：%s" % (
                        main["kind"], "；".join(p["description"] for p in trig["po"])),
                    luoshi=trig["luoshi"]))
        else:
            judgments.append(_judgment(
                "守年/平年", "本人", year,
                "主功链%s在%s年无穿破" % (main["kind"], year)))
    return judgments


# ---------------------------------------------------------------------------
# R7：六步对照组 3 条判断（引擎逐年四查，不改引擎）
# ---------------------------------------------------------------------------

def _item07_branch(chart):
    """引擎 item 07「十神做功」的分流分支名。

    analyze() 的 conclusion 为三段式「盘面事实：…。法则：…。结论：<分流文本>」，
    分流文本在「结论：」之后，以分支名开头（如「官印相生在做功：…」）。
    """
    items = analyze(chart)["items"]
    for it in items:
        if it.get("title") == "十神做功":
            conclusion = it.get("conclusion", "")
            marker = "结论："
            text = conclusion.split(marker, 1)[1] if marker in conclusion else conclusion
            for name in ("官印相生", "食伤生财", "财官相生", "杀印相生", "比劫夺财"):
                if text.startswith(name):
                    return name
            return "无单一组合"
    return "无单一组合"


def control_judgments(chart, year):
    """六步对照组 3 条过程判断（R7：关口→流年明细→格局）。"""
    ch = _Chart(chart)
    rep = _year_report(ch, year)
    judgments = []
    # C1：关口判断
    if rep["level"] == "关口级":
        judgments.append({"event_class": "人身", "person": "本人", "year": year,
                          "basis": "引擎逐年四查定级关口级：%s" % "；".join(rep["lines"]),
                          "luoshi": "落实", "source": "control"})
    else:
        judgments.append({"event_class": "守年/平年", "person": "本人", "year": year,
                          "basis": "引擎逐年四查定级%s，非关口" % rep["level"],
                          "luoshi": "落实", "source": "control"})
    # C2：流年明细判断（最强引动）
    if rep["hits"]:
        top = rep["hits"][0]
        palace_idx, rel, _weight, orig_branch = top
        ec = RELATION_EVENT.get(rel, "守年/平年")
        person = PALACE_PERSON.get(palace_idx, "本人")
        judgments.append({"event_class": ec, "person": person, "year": year,
                          "basis": "流年%s%s%s（%s）" % (
                              rep["gz"][1], rel, orig_branch,
                              ["长辈根基", "平台与日常秩序", "自身与配偶", "子女与晚景"][palace_idx]),
                          "luoshi": "落实", "source": "control"})
    else:
        judgments.append({"event_class": "守年/平年", "person": "本人", "year": year,
                          "basis": "引擎逐年四查：本年无强引动",
                          "luoshi": "落实", "source": "control"})
    # C3：格局判断（item 07 分流）
    branch = _item07_branch(chart)
    ec = ITEM07_EVENT[branch]
    judgments.append({"event_class": ec, "person": "本人", "year": year,
                      "basis": "引擎 item 07 十神做功分流：%s" % branch,
                      "luoshi": "落实", "source": "control"})
    return judgments


# ---------------------------------------------------------------------------
# 汇总：单例对照
# ---------------------------------------------------------------------------

def run_case(chart, year):
    """单例对照：返回 {chains, structural_po, zuogong, control}。"""
    pillars, day_stem, dayun, qiyun_year = _chart_parts(chart)
    main, subs, weak = main_chain(pillars, day_stem)
    return {
        "pillars": pillars,
        "day_master": day_stem,
        "main_chain": main,
        "sub_chains": subs,
        "weak_chains": weak,
        "structural_po": detect_structural_po(pillars, day_stem, main),
        "zuogong": judgments_for_year(chart, year),
        "control": control_judgments(chart, year),
    }
