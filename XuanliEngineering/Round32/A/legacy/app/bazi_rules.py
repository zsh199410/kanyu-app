# -*- coding: utf-8 -*-
"""三术合参 Web 版 · 八字规则引擎（纯 Python 3.12 标准库，不联网）。

排盘输入：~/workspace/bazi/tools/paipan.py 的 JSON 输出（中文键）。
测试用虚构日期：1990-05-12 08:30（虚构测试值，非真实人物）。

Swift 依据（只读参考，绝不修改 ~/workspace/kanyu-app）：
- analyze() 五行力量：BaziModule.swift BaziTables.wuxingPercents
  （天干各计 1，藏干本气 1／中气 0.5／余气 0.3，归一化 ×100；藏干表取
  BaziTables.cangGan 本气在前，与 paipan.py 藏干同口径）。
- analyze() 喜用忌：InterpretModule.swift InterpretEngine.fuYi /
  tiaoHouWx / posterXiJi（扶抑初判＋调候优先；中和盘无固定喜忌）。
- analyze() 神煞：BaziModule.swift BaziTables.shenSha（通行表）。
- analyze() 30 维：InterpretModule.swift InterpretEngine.interpret()
  （5 总纲）＋ InterpretEngine.dimensions()（25 维）；三段式结论格式
  （盘面事实→法则→结论）取自 InterpretModule.swift 解盘三段式与
  EvidenceChain（links: 盘面／根据）。
- analyze() 财库：BaziModule.swift BaziTables.caiKuBranch /
  caiKuReport（木未、火戌、土辰、水辰、金丑；土财库为辰）与
  caiQiMenHu（财气通门户，《滴天髓》何知章）。
- yearly_detail()：YearlyModule.swift YearEngine.report（逐年四查：
  干支定性／引动分级 冲＞刑＞穿＞合＞破·伏吟／岁运叠加／喜忌称重；
  关口级门槛：强引动 ≥2 项，或冲／自刑落在日柱）＋
  InterpretEngine.dayunMark / posterXiJi（大运喜忌称重）。
- zeji_filter()：AlmanacModule.swift AlmanacView（日支冲／六合判式）＋
  BaziModule.swift BaziTables.sanHeGroups（三合组与中神）／relationFull。
- clash_maps()：BaziModule.swift BaziTables.relation / relationFull /
  sanHeGroups；AlmanacModule.swift AlmanacView clash／liuHe 表。

source 字段说明：只写真实典籍卷目名，不编造原文句子；凡 Swift 原文
只称“类象通说／工作室纪律／回测纪律”而无典籍直引者，source 取该
概念最接近的典籍卷目，并在法则段如实注明“类象通说／工作室口径”，
不冒充典籍原文。找不到 Swift 依据的规则一律不写（见文件末尾
UNPORTED 说明；analyze() 中个别无据可依的分支返回“无据未列”）。
"""
from __future__ import annotations

import datetime

__all__ = ["analyze", "yearly_detail", "zeji_filter", "clash_maps"]

# ---------------------------------------------------------------------------
# 基础表（BaziModule.swift BaziTables）
# ---------------------------------------------------------------------------
TG = "甲乙丙丁戊己庚辛壬癸"
DZ = "子丑寅卯辰巳午未申酉戌亥"
WX_NAMES = ["木", "火", "土", "金", "水"]
PILLAR_NAMES = ["年柱", "月柱", "日柱", "时柱"]
PILLAR_SHORT = ["年", "月", "日", "时"]

# 天干 → (五行, 阳=1/阴=0)；BaziTables.wx
STEM_WX = {
    "甲": ("木", 1), "乙": ("木", 0), "丙": ("火", 1), "丁": ("火", 0),
    "戊": ("土", 1), "己": ("土", 0), "庚": ("金", 1), "辛": ("金", 0),
    "壬": ("水", 1), "癸": ("水", 0),
}
SHENG = {"木": "火", "火": "土", "土": "金", "金": "水", "水": "木"}  # 生
KE = {"木": "土", "土": "水", "水": "火", "火": "金", "金": "木"}  # 克

# 藏干（本气在前）；BaziTables.cangGan
CANG_GAN = {
    "子": ["癸"], "丑": ["己", "癸", "辛"], "寅": ["甲", "丙", "戊"], "卯": ["乙"],
    "辰": ["戊", "乙", "癸"], "巳": ["丙", "庚", "戊"], "午": ["丁", "己"],
    "未": ["己", "丁", "乙"], "申": ["庚", "壬", "戊"], "酉": ["辛"],
    "戌": ["戊", "辛", "丁"], "亥": ["壬", "甲"],
}

# 长生十二宫；BaziTables.changShengStart / states / diShi
CHANG_SHENG_START = {
    "甲": "亥", "乙": "午", "丙": "寅", "丁": "酉", "戊": "寅",
    "己": "酉", "庚": "巳", "辛": "子", "壬": "申", "癸": "卯",
}
DI_SHI_STATES = ["长生", "沐浴", "冠带", "临官", "帝旺", "衰", "病", "死", "墓", "绝", "胎", "养"]

# 六冲；BaziTables.relation / AlmanacModule.swift AlmanacView clash
CLASH = {
    "子": "午", "午": "子", "丑": "未", "未": "丑", "寅": "申", "申": "寅",
    "卯": "酉", "酉": "卯", "辰": "戌", "戌": "辰", "巳": "亥", "亥": "巳",
}
# 六合；BaziTables.relation / AlmanacModule.swift AlmanacView liuHe
LIUHE = {
    "子": "丑", "丑": "子", "寅": "亥", "亥": "寅", "卯": "戌", "戌": "卯",
    "辰": "酉", "酉": "辰", "巳": "申", "申": "巳", "午": "未", "未": "午",
}
# 三合（生—旺—墓顺序，中神为旺支）；BaziTables.sanHeGroups
SANHE_GROUPS = [
    {"display": "申子辰", "members": ["申", "子", "辰"], "center": "子", "wuxing": "水"},
    {"display": "亥卯未", "members": ["亥", "卯", "未"], "center": "卯", "wuxing": "木"},
    {"display": "寅午戌", "members": ["寅", "午", "戌"], "center": "午", "wuxing": "火"},
    {"display": "巳酉丑", "members": ["巳", "酉", "丑"], "center": "酉", "wuxing": "金"},
]
# 穿害；BaziTables.relationFull chuan
CHUAN = {
    "子": "未", "未": "子", "丑": "午", "午": "丑", "寅": "巳", "巳": "寅",
    "卯": "辰", "辰": "卯", "申": "亥", "亥": "申", "酉": "戌", "戌": "酉",
}
# 六破；BaziTables.relationFull po
PO = {
    "子": "酉", "酉": "子", "卯": "午", "午": "卯", "辰": "丑", "丑": "辰",
    "戌": "未", "未": "戌", "寅": "亥", "亥": "寅", "巳": "申", "申": "巳",
}

# 财库支（日主五行定）；BaziTables.caiKuBranch：木未、火戌、土辰、水辰、金丑
CAI_KU_BRANCH = ["未", "戌", "辰", "丑", "辰"]  # 按日主五行 木火土金水


def wx_index_of_stem(stem):
    """天干 → 五行序号（木0 火1 土2 金3 水4）；InterpretEngine.wxIndex。"""
    return WX_NAMES.index(STEM_WX[stem][0])


def wx_index_of_branch_benqi(branch):
    """地支本气藏干 → 五行序号。"""
    return wx_index_of_stem(CANG_GAN[branch][0])


def shi_shen(day, stem):
    """十神；BaziTables.shiShen。"""
    dw, dy = STEM_WX[day]
    sw, sy = STEM_WX[stem]
    same = dy == sy
    if sw == dw:
        return "比肩" if same else "劫财"
    if SHENG[dw] == sw:
        return "食神" if same else "伤官"
    if KE[dw] == sw:
        return "偏财" if same else "正财"
    if KE[sw] == dw:
        return "七杀" if same else "正官"
    return "偏印" if same else "正印"


def di_shi(day, branch):
    """长生十二宫；BaziTables.diShi（阴干逆行）。"""
    start = DZ.index(CHANG_SHENG_START[day])
    off = (DZ.index(branch) - start + 12) % 12
    if STEM_WX[day][1] == 0:
        off = (12 - off) % 12
    return DI_SHI_STATES[off]


def year_ganzhi(year):
    """任意公历年的年干支；BaziChart.yearGanZhi。"""
    y60 = ((year - 4) % 60 + 60) % 60
    return TG[y60 % 10] + DZ[y60 % 12]


def wuxing_percents(pillars):
    """五行占比；BaziTables.wuxingPercents：天干各 1，藏干本气 1／中气 0.5／
    余气 0.3，归一化 ×100。返回 [木, 火, 土, 金, 水] 百分比。"""
    score = {w: 0.0 for w in WX_NAMES}
    weights = [1.0, 0.5, 0.3]
    for p in pillars:
        score[STEM_WX[p[0]][0]] += 1.0
        for i, h in enumerate(CANG_GAN[p[1]]):
            score[STEM_WX[h][0]] += weights[min(i, 2)]
    total = sum(score.values())
    return [score[w] / total * 100.0 for w in WX_NAMES]


def relation(a, b):
    """地支关系（冲／合）；BaziTables.relation。"""
    if CLASH.get(a) == b:
        return "冲"
    if LIUHE.get(a) == b:
        return "合"
    return None


def relation_full(a, b):
    """地支关系全分级；BaziTables.relationFull：冲 5＞刑 4＞穿 3＞合 2＞破 1；
    同支：辰午酉亥自刑 4，其余伏吟 1。返回 (关系名, 等级) 或 None。"""
    if a == b:
        return ("刑", 4) if a in ("辰", "午", "酉", "亥") else ("伏吟", 1)
    if CLASH.get(a) == b:
        return ("冲", 5)
    xing_triples = [{"寅", "巳", "申"}, {"丑", "戌", "未"}]
    if any(a in t and b in t for t in xing_triples) or (a in ("子", "卯") and b in ("子", "卯")):
        return ("刑", 4)
    if CHUAN.get(a) == b:
        return ("穿", 3)
    if relation(a, b) == "合":
        return ("合", 2)
    if PO.get(a) == b:
        return ("破", 1)
    return None


def shen_sha(pillars, day_stem):
    """神煞；BaziTables.shenSha。返回 [年柱, 月柱, 日柱, 时柱] 各所带神煞名列表。

    查法：天乙／太极／文昌／学堂／禄神／羊刃／金舆按日干查地支；桃花／驿马／
    华盖／将星／劫煞／亡神按年支、日支三合组各查一次（去重）；红鸾／天喜、
    孤辰／寡宿按年支查；月德按月支三合取天干落柱干；天德按月支查干／支。
    """
    stems = [p[0] for p in pillars]
    brs = [p[1] for p in pillars]
    yb, mb, db = brs[0], brs[1], brs[2]
    ds = day_stem
    out = [[], [], [], []]

    def add(name, branch):
        for i in range(4):
            if brs[i] == branch:
                out[i].append(name)

    tianyi = {"甲": ["丑", "未"], "戊": ["丑", "未"], "乙": ["子", "申"], "己": ["子", "申"],
              "丙": ["亥", "酉"], "丁": ["亥", "酉"], "壬": ["卯", "巳"], "癸": ["卯", "巳"],
              "庚": ["寅", "午"], "辛": ["寅", "午"]}
    for b in tianyi.get(ds, []):
        add("天乙贵人", b)
    taiji = {"甲": ["子", "午"], "乙": ["子", "午"], "丙": ["卯", "酉"], "丁": ["卯", "酉"],
             "戊": ["辰", "戌", "丑", "未"], "己": ["辰", "戌", "丑", "未"],
             "庚": ["寅", "亥"], "辛": ["寅", "亥"], "壬": ["巳", "申"], "癸": ["巳", "申"]}
    for b in taiji.get(ds, []):
        add("太极贵人", b)
    stem_branch = [
        ("文昌", {"甲": "巳", "乙": "午", "丙": "申", "丁": "酉", "戊": "申", "己": "酉",
                  "庚": "亥", "辛": "子", "壬": "寅", "癸": "卯"}),
        ("学堂", {"甲": "亥", "乙": "午", "丙": "寅", "丁": "酉", "戊": "寅", "己": "酉",
                  "庚": "巳", "辛": "子", "壬": "申", "癸": "卯"}),
        ("禄神", {"甲": "寅", "乙": "卯", "丙": "巳", "戊": "巳", "丁": "午", "己": "午",
                  "庚": "申", "辛": "酉", "壬": "亥", "癸": "子"}),
        ("羊刃", {"甲": "卯", "乙": "辰", "丙": "午", "丁": "未", "戊": "午", "己": "未",
                  "庚": "酉", "辛": "戌", "壬": "子", "癸": "丑"}),
        ("金舆", {"甲": "辰", "乙": "巳", "丙": "未", "丁": "申", "戊": "未", "己": "申",
                  "庚": "戌", "辛": "亥", "壬": "丑", "癸": "寅"}),
    ]
    for name, tab in stem_branch:
        if ds in tab:
            add(name, tab[ds])
    triads = [
        (["申", "子", "辰"], ("酉", "寅", "辰", "子", "巳", "亥")),
        (["寅", "午", "戌"], ("卯", "申", "戌", "午", "亥", "巳")),
        (["巳", "酉", "丑"], ("午", "亥", "丑", "酉", "寅", "申")),
        (["亥", "卯", "未"], ("子", "巳", "未", "卯", "申", "寅")),
    ]
    seen = set()
    for base in (yb, db):
        for members, v in triads:
            if base in members:
                for n, b in [("桃花", v[0]), ("驿马", v[1]), ("华盖", v[2]),
                             ("将星", v[3]), ("劫煞", v[4]), ("亡神", v[5])]:
                    if (n + b) not in seen:
                        seen.add(n + b)
                        add(n, b)
    hong = {"子": "卯", "丑": "寅", "寅": "丑", "卯": "子", "辰": "亥", "巳": "戌",
            "午": "酉", "未": "申", "申": "未", "酉": "午", "戌": "巳", "亥": "辰"}
    if yb in hong:
        h = hong[yb]
        add("红鸾", h)
        add("天喜", DZ[(DZ.index(h) + 6) % 12])
    gu = [(["亥", "子", "丑"], ("寅", "戌")), (["寅", "卯", "辰"], ("巳", "丑")),
          (["巳", "午", "未"], ("申", "辰")), (["申", "酉", "戌"], ("亥", "未"))]
    for members, v in gu:
        if yb in members:
            add("孤辰", v[0])
            add("寡宿", v[1])
    yuede = {"寅": "丙", "午": "丙", "戌": "丙", "申": "壬", "子": "壬", "辰": "壬",
             "亥": "甲", "卯": "甲", "未": "甲", "巳": "庚", "酉": "庚", "丑": "庚"}
    if mb in yuede:
        for i in range(4):
            if stems[i] == yuede[mb]:
                out[i].append("月德贵人")
    # 2026-11-08 天德订正（《三命通会》卷三〈论天月德〉：十一月巳、十二月庚）：
    # 子月值巳为地支、丑月值庚为天干，旧表两值错放于对方的干／支表导致互换。
    tiande_stem = {"寅": "丁", "辰": "壬", "巳": "辛", "未": "甲",
                   "申": "癸", "戌": "丙", "亥": "乙", "丑": "庚"}
    tiande_branch = {"卯": "申", "午": "亥", "酉": "寅", "子": "巳"}
    if mb in tiande_stem:
        for i in range(4):
            if stems[i] == tiande_stem[mb]:
                out[i].append("天德贵人")
    if mb in tiande_branch:
        add("天德贵人", tiande_branch[mb])
    return out


# ---------------------------------------------------------------------------
# 扶抑／调候／预测单喜忌（InterpretModule.swift InterpretEngine）
# ---------------------------------------------------------------------------
# 穷通调候精选查表（60 格）；InterpretEngine.tiaoHouTable。表述为通说要点。
# 2026-11-08 批次三：甲木十二月整行回源《穷通宝鉴》原文逐月核对；甲-子格订正
# （原文「丁先庚後，丙火佐之。癸水司權，為火金之病」，原「丙火解冻为先，癸水滋润次之」与原文抵牾）。
# 2026-11-09 乙木批：乙木十一月回源补入（丑月为三冬总论衍生格）；批次二 17 格复核，
# 订正 8 格（戊亥、庚巳、庚子、辛午、壬子、壬亥、癸子、癸午），维持 9 格。见研究文档
# C3-调候查表-乙木十二月-2026-11-09.md。
# 2026-11-09 丙火批：丙火十一月回源补入（正文＋《喜用提要》双源核对；亥月条件式，
# 提要 order 甲戊庚壬定格）。见研究文档 C3-调候查表-丙火十二月-2026-11-09.md。
# 2026-11-09 丁火批：丁火九月回源补入（正文＋《喜用提要》双源核对；寅月提要甲庚
# 与正文「姑用庚金」冲突，以正文为准；午月先次待议暂不动）。见研究文档
# C3-调候查表-丁火十二月-2026-11-09.md。
TIAO_HOU_TABLE = {
    "甲": {"寅": "先丙后癸", "卯": "庚金为先，丁火戊土次之", "辰": "庚金为先，壬水次之",
         "巳": "癸水为先，丁火次之", "午": "癸水为先，丁火次之，庚金再次", "未": "丁火为先，庚金次之",
         "申": "丁火为先，庚金次之", "酉": "丁火为先，丙火次之，庚金再次", "戌": "丁火为先，癸水壬水次之",
         "亥": "庚丁为先，丙火次之", "子": "丁火为先，庚金次之，丙火佐之", "丑": "庚金为先，丁火次之"},
    "乙": {"寅": "丙火为先，癸水次之", "卯": "丙火为先，癸水次之", "辰": "癸水为先，丙火次之",
         "巳": "癸水为先，辛金次之", "午": "癸水为先，丙火次之", "未": "丙火为先，癸水次之",
         "申": "丙火为先，癸水次之，己土再次", "酉": "癸水为先，丙火次之", "戌": "癸水为先，辛金次之",
         "亥": "丙火为先，戊土次之", "子": "丙火解冻为先", "丑": "丙火为先"},
    "丙": {"寅": "壬水为先，庚金次之", "卯": "壬水为先，己土再次", "辰": "壬水为先，甲木次之，庚金再次",
         "巳": "壬水为先，庚金次之，癸水再次", "午": "壬水为先，庚金发源次之", "未": "壬水为先，庚金次之",
         "申": "壬水为先，戊土再次", "酉": "壬水为先，癸水再次", "戌": "甲木为先，壬水次之，癸水再次",
         "亥": "甲木为先，戊土次之，庚金再次", "子": "壬水为先，戊土次之，己土再次", "丑": "壬水为先，甲木次之"},
    "丁": {"寅": "庚金为先", "卯": "庚金为先，甲木次之", "辰": "甲木为先，庚金次之",
         "巳": "甲木为先，庚金次之", "午": "壬水为先，庚金次之", "未": "甲木为先，壬水次之",
         "申": "甲木为先，丙火次之", "酉": "甲木为先，丙火次之，庚金再次", "戌": "甲木为先，庚金次之",
         "亥": "甲木为先，庚金次之", "子": "甲木为先，庚金次之", "丑": "甲木为先，庚金次之"},
    "戊": {"子": "丙火为先，甲木次之", "亥": "甲木为先，丙火次之"},
    "己": {"子": "丙火为先，甲木次之", "亥": "丙火为先，甲木次之"},
    "庚": {"巳": "壬水为先，戊土次之，丙火佐之", "子": "丁火为先，甲木次之，丙火再次"},
    "辛": {"子": "丙火为先，壬水次之", "午": "壬水为先，己土次之，癸水再次"},
    "壬": {"子": "戊土为先，丙火次之", "亥": "戊土为先，丙火次之，庚金再次"},
    "癸": {"子": "丙火解冻为先，辛金次之", "午": "庚金为先，辛金壬水次之"},
}
COLD_MONTHS = ("亥", "子", "丑")
HOT_MONTHS = ("巳", "午", "未")


def fu_yi(pct, day_wx):
    """扶抑分档；InterpretEngine.fuYi：同党＝日主行＋印行（生我者）。
    同党 ≥55% 偏强、≤40% 偏弱，其余中和。返回 (level, 生我行序号, 同党占比)。"""
    sheng_wo = (day_wx + 4) % 5
    tong_dang = pct[day_wx] + pct[sheng_wo]
    level = "偏强" if tong_dang >= 55 else ("偏弱" if tong_dang <= 40 else "中和")
    return level, sheng_wo, tong_dang


def tiao_hou_wx(day_stem, month_branch):
    """调候喜用元素（按提及顺序）；InterpretEngine.tiaoHouWx：
    查表命中取表述所指五行，否则寒月[火]、热月[水]。返回五行序号列表。"""
    hit = TIAO_HOU_TABLE.get(day_stem, {}).get(month_branch)
    if hit is not None:
        out = []
        for c in hit:
            if c in TG:
                w = wx_index_of_stem(c)
                if w not in out:
                    out.append(w)
        return out
    if month_branch in COLD_MONTHS:
        return [1]
    if month_branch in HOT_MONTHS:
        return [4]
    return []


def poster_xi_ji(pct, day_wx, day_stem, month_branch):
    """预测单喜忌；InterpretEngine.posterXiJi：扶抑初判＋调候优先。
    调候喜用直接入喜；扶抑喜用中与调候冲突者（寒月金水、热月火土）剔除；
    扶抑忌用中被调候点名者及调候喜用所生之行不入忌；其余中性。
    中和盘返回空喜忌、全中性。返回 dict(xi/ji/neutral/level/tongDang/tiaoHou)。"""
    level, sheng_wo, tong_dang = fu_yi(pct, day_wx)
    th = tiao_hou_wx(day_stem, month_branch)
    if level == "中和":
        return {"xi": [], "ji": [], "neutral": [0, 1, 2, 3, 4],
                "level": level, "tongDang": tong_dang, "tiaoHou": th}
    conflict = set()
    if month_branch in COLD_MONTHS:
        conflict = {3, 4}
    elif month_branch in HOT_MONTHS:
        conflict = {1, 2}
    conflict -= set(th)
    if level == "偏强":
        fu_yi_xi = {(day_wx + 1) % 5, (day_wx + 2) % 5, (day_wx + 3) % 5}
        fu_yi_ji = {sheng_wo, day_wx}
    else:  # 偏弱
        fu_yi_xi = {sheng_wo, day_wx}
        fu_yi_ji = {(day_wx + 1) % 5, (day_wx + 2) % 5, (day_wx + 3) % 5}
    generated = {(t + 1) % 5 for t in th}
    xi = set(th) | (fu_yi_xi - conflict)
    ji = conflict | (fu_yi_ji - set(th) - generated)
    neutral = set(range(5)) - xi - ji
    return {"xi": sorted(xi), "ji": sorted(ji), "neutral": sorted(neutral),
            "level": level, "tongDang": tong_dang, "tiaoHou": th}


def dayun_mark(xj, dayun_gz, day_stem):
    """大运逐运喜忌；InterpretEngine.dayunMark：运干五行落喜／忌／中性；
    中和盘一律中性。"""
    if xj["level"] == "中和":
        return "中性"
    w = wx_index_of_stem(dayun_gz[0])
    if w in xj["xi"]:
        return "喜"
    if w in xj["ji"]:
        return "忌"
    return "中性"


def clash_maps():
    """冲／合／三合表供后端复用；BaziTables.relation / sanHeGroups、
    AlmanacModule.swift AlmanacView clash／liuHe 表。"""
    return {
        "clash": dict(CLASH),
        "liuhe": dict(LIUHE),
        "sanhe": [dict(g) for g in SANHE_GROUPS],
    }

# ---------------------------------------------------------------------------
# 排盘输入解析（paipan.py JSON 输出结构）
# ---------------------------------------------------------------------------
class _Chart:
    """归一化命盘（内部用）。字段口径与 Swift BaziChart 对应。"""

    def __init__(self, chart):
        if not isinstance(chart, dict):
            raise ValueError("chart 须为 paipan.py 输出的 dict")
        sizhu = chart.get("四柱") or chart.get("pillars") or {}
        if isinstance(sizhu, dict):
            pillars = [sizhu.get("年柱"), sizhu.get("月柱"), sizhu.get("日柱"), sizhu.get("时柱")]
            if any(p is None for p in pillars):
                pillars = [sizhu.get("year"), sizhu.get("month"), sizhu.get("day"), sizhu.get("time")]
        else:
            pillars = list(sizhu)
        if len(pillars) != 4 or any(not isinstance(p, str) or len(p) != 2 for p in pillars):
            raise ValueError("chart 缺少有效四柱（须为年/月/日/时四柱干支）")
        self.pillars = pillars
        self.day_stem = chart.get("日主") or chart.get("day_master") or pillars[2][0]
        self.gender = (chart.get("输入") or {}).get("性别") or chart.get("gender") or "M"
        # 出生年：优先取输入钟表时间年份
        birth_year = chart.get("birth_year")
        raw_in = chart.get("输入") or {}
        if birth_year is None and raw_in.get("钟表时间"):
            birth_year = int(str(raw_in["钟表时间"])[:4])
        if birth_year is None:
            raise ValueError("chart 缺少出生年份（输入.钟表时间）")
        self.birth_year = int(birth_year)
        # 起运年：优先取起运公历年份
        qiyun = chart.get("起运") or {}
        qiyun_year = chart.get("qiyun_year")
        if qiyun_year is None and qiyun.get("起运公历"):
            qiyun_year = int(str(qiyun["起运公历"])[:4])
        self.qiyun_year = int(qiyun_year) if qiyun_year is not None else 0
        # 大运：取每步起年（paipan.py 输出含“起年”）；缺失则按起运年＋步数×10 推
        dayun_raw = chart.get("大运") or chart.get("dayun") or []
        self.dayun = []
        for i, d in enumerate(dayun_raw):
            if isinstance(d, dict):
                gz = d.get("干支") or d.get("ganzhi")
                start = d.get("起年") or d.get("start_year")
            else:
                gz, start = str(d), None
            if gz:
                self.dayun.append((gz, int(start) if start is not None
                                   else self.qiyun_year + i * 10))
        # 天干十神（日干位为“日主”）；BaziModule.swift BaziChart.stemShiShen
        ss_in = chart.get("天干十神") or {}
        if isinstance(ss_in, dict) and ss_in.get("年干"):
            self.stem_shishen = [ss_in.get("年干"), ss_in.get("月干"), "日主", ss_in.get("时干")]
        else:
            self.stem_shishen = [
                "日主" if i == 2 else shi_shen(self.day_stem, p[0])
                for i, p in enumerate(pillars)
            ]
        # 藏干／藏干十神：以 Swift BaziTables.cangGan 为准（与 paipan.py 同口径）
        self.hide_gan = [list(CANG_GAN[p[1]]) for p in pillars]
        self.hide_shishen = [[shi_shen(self.day_stem, h) for h in row]
                             for row in self.hide_gan]
        # 长生十二宫：按 BaziTables.diShi 自算
        self.di_shi = [di_shi(self.day_stem, p[1]) for p in pillars]
        self.na_yin = list(chart.get("纳音") or chart.get("nayin") or ["", "", "", ""])
        self.xun_kong = chart.get("日柱旬空") or chart.get("xunkong") or ""
        self.wuxing = wuxing_percents(pillars)
        self.day_wx = wx_index_of_stem(self.day_stem)
        self.month_branch = pillars[1][1]
        self.day_branch = pillars[2][1]
        self.year_branch = pillars[0][1]
        self.xj = poster_xi_ji(self.wuxing, self.day_wx, self.day_stem, self.month_branch)

    def dayun_start_year(self, i):
        return self.dayun[i][1]

    def current_dayun_index(self, year):
        """year 所在大运下标；未起运取 None（Swift currentDayunIndex 取 0，
        此处调用方按需处理）。YearEngine.dayunIndex 同口径。"""
        for i, (_, start) in enumerate(self.dayun):
            if start <= year <= start + 9:
                return i
        return None


def _pct_text(pct):
    return " ".join(f"{WX_NAMES[i]}{int(round(pct[i]))}" for i in range(5))


# ---------------------------------------------------------------------------
# 逐年四查（YearlyModule.swift YearEngine.report）
# ---------------------------------------------------------------------------
_SS_TEXT = {
    "正财": "财务与务实收获", "偏财": "机会财与人脉钱",
    "正官": "职位责任与名分", "七杀": "压力竞争与硬仗",
    "正印": "学习文书与贵人凭靠", "偏印": "专长钻研与非标机会",
    "食神": "输出享受与手艺变现", "伤官": "表达突破与不服管",
    "比肩": "同辈并行与独立扛事", "劫财": "合作分账与破耗风险",
}
_PALACES = ["长辈根基", "平台与日常秩序", "自身与配偶", "子女与晚景"]
_REL_TEXT = {"冲": "变动冲撞", "刑": "纠缠损耗", "穿": "暗损误会",
             "合": "牵合缔结", "破": "破耗不和", "伏吟": "重复回响"}


def _year_report(ch, year):
    """YearEngine.report：返回 {year, gz, level, lines, hits, is_turn,
    stem_ss, dayun_index}。level：关口级／主线／参考／平年。"""
    gz = year_ganzhi(year)
    day_stem = ch.day_stem
    lines = []
    hits = []  # (palace_idx, 关系名, 等级, 原局支)
    for i, p in enumerate(ch.pillars):
        r = relation_full(gz[1], p[1])
        if r is not None:
            hits.append((i, r[0], r[1], p[1]))
    hits.sort(key=lambda h: h[2], reverse=True)
    strong = sum(1 for h in hits if h[2] >= 3)
    if hits:
        top = hits[0]
        t = f"流年{gz[1]}{top[1]}{top[3]}（{_PALACES[top[0]]}）：{_REL_TEXT.get(top[1], '')}一线先动"
        if gz[1] == top[3] and top[1] == "刑":
            t += "（伏吟兼自刑）"
        if gz[1] == top[3] and top[1] == "伏吟":
            t += "：自家事重复回响，忌原地打转"
        lines.append(t + "。")
        second = next((h for h in hits[1:] if h[2] >= 3 and h[0] != top[0]), None)
        if second is not None:
            lines.append(f"又{second[1]}{second[3]}（{_PALACES[second[0]]}），引动不止一处。")
    is_turn = False
    for i, (dgz, start) in enumerate(ch.dayun):
        if start == year:
            ss = shi_shen(day_stem, dgz[0])
            lines.append(f"{'起运' if i == 0 else '换运'}之年：{dgz}运开场，运干为{ss}——"
                         f"{_SS_TEXT.get(ss, '')}成新十年的主课题，身份与平台易有调整。")
            is_turn = True
    stem_ss = shi_shen(day_stem, gz[0])
    lines.append(f"流年天干为{stem_ss}：主{_SS_TEXT.get(stem_ss, '')}。")
    di = ch.current_dayun_index(year)
    if not hits and not is_turn:
        if di is not None:
            dgz = ch.dayun[di][0]
            dss = shi_shen(day_stem, dgz[0])
            lines.insert(0, f"无强引动：按{dgz}运（{dss}）的背景过日子，不必强求变化。")
        else:
            lines.insert(0, "无强引动：尚在童限，按流年本身看。")
    gate = (strong >= 2
            or (hits and hits[0][2] >= 5 and hits[0][0] == 2)
            or (hits and hits[0][1] == "刑" and hits[0][0] == 2 and gz[1] == hits[0][3]))
    if gate:
        level = "关口级"
    elif (hits and hits[0][2] >= 4) or is_turn:
        level = "主线"
    elif not hits:
        level = "平年"
    else:
        level = "参考"
    return {"year": year, "gz": gz, "level": level, "lines": lines,
            "hits": hits, "is_turn": is_turn, "stem_ss": stem_ss,
            "dayun_index": di}


# ---------------------------------------------------------------------------
# 维度计算共用 helper（InterpretModule.swift dimensions()）
# ---------------------------------------------------------------------------
def _counts(ch):
    """十神计数（透干＋藏干，日干位除外）；dimensions() cnt。"""
    cnt = {}
    for ss in ch.stem_shishen:
        if ss != "日主":
            cnt[ss] = cnt.get(ss, 0) + 1
    for row in ch.hide_shishen:
        for ss in row:
            cnt[ss] = cnt.get(ss, 0) + 1
    return cnt


def _g(cnt, names):
    return sum(cnt.get(n, 0) for n in names)


def _group_score(ch, names):
    """主导十神加权；dimensions() groupScore：透干×2、藏本气×1、余气×0.5、
    月柱再×1.5。"""
    sc = 0.0
    for ss in ch.stem_shishen:
        if ss in names:
            sc += 2
    for pi, row in enumerate(ch.hide_shishen):
        for ci, ss in enumerate(row):
            if ss in names:
                sc += (1.0 if ci == 0 else 0.5) * (1.5 if pi == 1 else 1.0)
    return sc


def _root_info(ch, names):
    """根气判法；dimensions() rootInfo：根＝四支本气藏有该十神之干；
    余气藏干只算弱根。返回 (透干否, 本气根柱下标列表, 弱根处数)。"""
    stem_set = {st for st in TG if shi_shen(ch.day_stem, st) in names}
    root_idx, weak = [], 0
    for i, p in enumerate(ch.pillars):
        cg = CANG_GAN[p[1]]
        if cg[0] in stem_set:
            root_idx.append(i)
        elif any(h in stem_set for h in cg[1:]):
            weak += 1
    tou = any(ss in names for ss in ch.stem_shishen)
    return tou, root_idx, weak


def _root_text(r):
    tou, root_idx, weak = r
    if root_idx:
        cols = "".join(PILLAR_SHORT[i] for i in root_idx)
        base = f"根在{cols}支本气"
        return f"透干且有根（{base}）" if tou else f"藏而有根（{base}，未透干）"
    if weak > 0:
        return f"仅余气弱根 {weak} 处，根浅"
    return "无根"


def _item(title, conclusion_text, facts, rule, source, time_range=""):
    """三段式条目：盘面事实→法则→结论（结论字符串内含三段，便于追溯）。

    G2 六段结构字段：time_range 为引擎已算出的时间窗口（大运／流年／运段），
    无时间属性的条目留空串；conclusion_text 为不带三段前缀的结论原文（内部键，
    仅供 analyze() 的 advice 复用 guideHint 口径，analyze() 输出不含此键）。
    """
    conclusion = f"盘面事实：{facts}。法则：{rule}。结论：{conclusion_text}"
    return {"title": title, "conclusion": conclusion, "facts": facts,
            "rule": rule, "source": source, "time_range": time_range,
            "conclusion_text": conclusion_text}

# ---------------------------------------------------------------------------
# 30 维详批：5 总纲（InterpretEngine.interpret）
# ---------------------------------------------------------------------------
def _core_items(ch, cnt):
    pct = ch.wuxing
    day_stem, day_wx = ch.day_stem, ch.day_wx
    now_year = datetime.datetime.now().year
    out = []

    # 1 命局风景
    order = sorted(range(5), key=lambda i: pct[i], reverse=True)
    strong, weak = order[0], order[-1]
    all_stems = [p[0] for p in ch.pillars] + [h for row in ch.hide_gan for h in row]
    tong_guan = ""
    if pct[3] >= 20 and pct[0] >= 20:
        tong_guan = ("金木相战而水在局中通关（金生水、水生木），气尚流通。"
                     if any(s in ("壬", "癸") for s in all_stems)
                     else "金木相战而局中无水通关，纠结在金与木两气之间。")
    if pct[4] >= 20 and pct[1] >= 20:
        tong_guan += ("水火相战而木在局中通关（水生木、木生火），气尚流通。"
                      if any(s in ("甲", "乙") for s in all_stems)
                      else "水火相战而局中无木通关，纠结在水与火两气之间。")
    out.append(_item(
        "命局风景",
        f"五行里{WX_NAMES[strong]}最重（{int(round(pct[strong]))}%）、"
        f"{WX_NAMES[weak]}最轻（{int(round(pct[weak]))}%）；日主{ch.pillars[2]}属"
        f"{WX_NAMES[day_wx]}，力量排第 {order.index(day_wx) + 1}。{tong_guan}",
        f"五行占比 木{int(round(pct[0]))} 火{int(round(pct[1]))} "
        f"土{int(round(pct[2]))} 金{int(round(pct[3]))} 水{int(round(pct[4]))}",
        "占比为盘面计法（天干＋藏干加权），只说明分布，不直接等于强弱结论；"
        "气势通关为本应用近似口径（两行占比均 ≥20% 判相战）",
        "《滴天髓》"))

    # 2 月令格局（候选）
    month_branch = ch.month_branch
    ben_qi = CANG_GAN[month_branch][0]
    ben_qi_ss = shi_shen(day_stem, ben_qi)
    tou_idx = ch.stem_shishen.index(ben_qi_ss) if ben_qi_ss in ch.stem_shishen else None
    # 阳刃惟五阳有之（《渊海子平·论阳刃》《三命通会》卷六·论阳刃《子平真诠·论阳刃》）；
    # 阴干月令逢劫为月劫（《子平真诠·论建禄月劫》徐注：阳干为刃，阴干为劫）
    yang_day = STEM_WX[day_stem][1] == 1
    ge_name = ("建禄格" if ben_qi_ss == "比肩"
               else "羊刃格" if ben_qi_ss == "劫财" and yang_day
               else "月劫格" if ben_qi_ss == "劫财" else f"{ben_qi_ss}格")
    out.append(_item(
        "月令格局（候选）",
        f"月令{month_branch}本气{ben_qi}对日主为{ben_qi_ss}，先按{ge_name}候选看。"
        + (f"本气已透于{PILLAR_SHORT[tou_idx]}干，格象较明。"
           if tou_idx is not None else "本气未透干，格象要结合透藏与岁运再定，此处只作候选。"),
        f"月柱 {ch.pillars[1]}，本气 {ben_qi}（{ben_qi_ss}）；四柱透干查 "
        f"{'见透' if tou_idx is not None else '未透'}",
        "格以月令本气为纲，透干则格明；月令为比劫不立十神格，取建禄／阳刃（阳干）／月劫（阴干）",
        "《子平真诠》"))

    # 3 喜忌（扶抑初判）
    level, sheng_wo, tong_dang = fu_yi(pct, day_wx)
    if level == "偏强":
        xi_text = (f"扶抑上喜克、泄、耗——{WX_NAMES[(day_wx + 1) % 5]}（食伤）"
                   f"{WX_NAMES[(day_wx + 2) % 5]}（财）{WX_NAMES[(day_wx + 3) % 5]}（官杀）"
                   f"方向可用，忌再添{WX_NAMES[sheng_wo]}{WX_NAMES[day_wx]}。")
    elif level == "偏弱":
        xi_text = (f"扶抑上喜生扶——{WX_NAMES[sheng_wo]}（印）与{WX_NAMES[day_wx]}"
                   f"（比劫）为援，忌克泄耗再压。")
    else:
        xi_text = "同党异党接近，贵在流通：哪一行堵住就疏哪一行，不预设固定喜忌。"
    hit = TIAO_HOU_TABLE.get(day_stem, {}).get(month_branch)
    n_tiao = sum(len(v) for v in TIAO_HOU_TABLE.values())
    if hit is not None:
        tiao_hou = f"调候查表（通说）：{day_stem}日主生于{month_branch}月，{hit}。"
        tiao_hou_level = f"调候查表已命中（精选格，层级：典籍）；查表只覆盖 {n_tiao} 格，未入表者回落粗筛"
    elif month_branch in COLD_MONTHS:
        tiao_hou = "生于寒月，寒热大方向上另喜火暖局（这是穷通调候的粗筛，层级：粗筛，未入精选查表）。"
        tiao_hou_level = f"调候未入精选查表（本盘日主×月支不在 {n_tiao} 格内），以下只作寒热粗筛"
    elif month_branch in HOT_MONTHS:
        tiao_hou = "生于热月，寒热大方向上另喜水润局（这是穷通调候的粗筛，层级：粗筛，未入精选查表）。"
        tiao_hou_level = f"调候未入精选查表（本盘日主×月支不在 {n_tiao} 格内），以下只作寒热粗筛"
    else:
        tiao_hou = ""
        tiao_hou_level = "调候未入精选查表，且非寒月／热月，粗筛亦无寒热方向可标"
    special = ""
    m = max(pct)
    if m >= 55:
        special = (f" 注意：{WX_NAMES[pct.index(m)]}一行独旺（{int(round(m))}%），"
                   "疑似专旺／从势候选盘——这类盘的喜忌要顺气势另断，上面的扶抑口径"
                   "只作参考，不要照单全收。")
    # C10 专旺格升格断语（2026-11-09 主代理批准接线）：真成／假成／不成时追加一行，
    # 其余 verdict 返回 "" 不写行。惰性导入（zhuanwang 顶层反向引用 bazi_rules，顶层导入会循环）。
    from zhuanwang import zhuanwang_verdict_line
    zw_line = zhuanwang_verdict_line(ch.pillars, day_stem)
    if zw_line:
        zw_line = " " + zw_line
    out.append(_item(
        "喜忌（扶抑初判）",
        f"日主{level}：同党（{WX_NAMES[day_wx]}＋印{WX_NAMES[sheng_wo]}）约占 "
        f"{int(round(tong_dang))}%。{xi_text}{tiao_hou}{special}{zw_line}",
        f"日主 {ch.pillars[2]}（{WX_NAMES[day_wx]}），月令 {month_branch}",
        "扶抑取用为初判框架（只作参照）；强弱分档线（同党 ≥55% 偏强、≤40% 偏弱）"
        f"为本应用计法，非典籍原有分界；调候优先于扶抑，冲突时以调候为先；{tiao_hou_level}",
        "《穷通宝鉴》"))

    # 4 十神看点
    groups = [
        ("官杀", ["正官", "七杀"], "规矩与压力成势：对秩序、名分、责任敏感，行事有框线感。"),
        ("印星", ["正印", "偏印"], "印星成势：重学习、凭靠与安全感，遇事先找依据和退路。"),
        ("财星", ["正财", "偏财"], "财星成势：对资源与结果敏感，行事重实效，钱与机会的嗅觉靠前。"),
        ("食伤", ["食神", "伤官"], "食伤成势：表达与手艺成势，靠输出吃饭，不喜被管束。"),
        ("比劫", ["比肩", "劫财"], "比劫成势：自我与同辈成势，主见强，合作与分账要先立规矩。"),
    ]
    scored = sorted(((g[0], _g(cnt, g[1]), g[2]) for g in groups),
                    key=lambda t: t[1], reverse=True)
    top = scored[0]
    top_text = top[2]
    yin_c = _g(cnt, ["正印", "偏印"])
    shi_c = _g(cnt, ["食神", "伤官"])
    bi_c = _g(cnt, ["比肩", "劫财"])
    tou_s = set(ch.stem_shishen)
    if top[0] == "食伤" and yin_c >= 2 and ("正印" in tou_s or "偏印" in tou_s):
        top_text = ("食伤成势而印星透干制化：表达与手艺是本钱，但性子被印收着——外表守规矩、"
                    "内里有主见（伤官配印式），不按伤官裸奔的「不服管」读。")
    elif top[0] == "官杀" and shi_c >= 2 and ("食神" in tou_s or "伤官" in tou_s):
        top_text = "官杀成势而食伤透干制化：压力是常态，但有技术与表达作出口，属化压为能，不是纯挨压。"
    elif top[0] == "财星" and bi_c >= 2 and ("比肩" in tou_s or "劫财" in tou_s):
        top_text = "财星成势而比劫透干同在：对资源与结果敏感，但钱容易经同辈与合伙之手进出，财权要握在自己手里。"
    out.append(_item(
        "十神看点",
        top_text if top[1] > 0 else "十神分布未见主导成势（无据未列）。",
        "透干＋藏干合计：" + " · ".join(f"{s[0]} {s[1]}" for s in scored),
        "分布只定势的主次，具体事件要回到宫位与岁运引动，不单凭分布断事",
        "《子平真诠》"))

    # 5 岁运要点
    cur_idx = ch.current_dayun_index(now_year)
    if cur_idx is not None:
        gz = ch.dayun[cur_idx][0]
        start = ch.dayun[cur_idx][1]
        ss = shi_shen(day_stem, gz[0])
        yun_text = (f"现行{gz}大运（{start}–{start + 9}），运干对日主为{ss}——"
                    f"这十年的主课题先按{ss}看。")
        yun_facts = f"大运 {gz}，起运 {ch.qiyun_year} 年"
    else:
        yun_text = "尚未起运或已出已排大运范围，按童限与流年看。"
        yun_facts = f"起运 {ch.qiyun_year} 年"
    ln = year_ganzhi(now_year)
    day_branch = ch.day_branch
    ln_branch = ln[1]
    rel_text = "与日支{0}无直接冲合，属平流年。".format(day_branch)
    if CLASH.get(day_branch) == ln_branch:
        rel_text = (f"流年{ln_branch}冲日支{day_branch}：先动自身——身体、迁居、行程一线先有动象，"
                    "其次才及亲密关系；宜主动求变、忌被动挨冲。")
    if LIUHE.get(day_branch) == ln_branch:
        rel_text = (f"流年{ln_branch}合日支{day_branch}：牵合之象，多应关系靠近、意向达成；"
                    "是否落到缔约，还要看流年干与大运是否同推。")
    yun_marks = "、".join(
        f"{gz}（{start}起，运干{shi_shen(day_stem, gz[0])}，"
        f"喜忌{dayun_mark(ch.xj, gz, day_stem)}）"
        for gz, start in ch.dayun)
    # G2 时间范围：现行大运起止＋本年流年（引擎已算出的时间行，只收拢）
    if cur_idx is not None:
        _gz, _st = ch.dayun[cur_idx]
        yun_time_range = f"现行{_gz}大运（{_st}–{_st + 9}）· {now_year}年流年{ln}"
    else:
        yun_time_range = f"尚未起运或已出已排大运范围 · {now_year}年流年{ln}"
    out.append(_item(
        "岁运要点",
        f"{yun_text} {now_year} 年流年{ln}：{rel_text}逐运喜忌（调候优先）：{yun_marks}。",
        yun_facts,
        "应期看引动：冲合落到哪一宫，哪一线的事先动；逐运标记看运干五行：扶抑初判叠加"
        "调候优先（寒月去金水、热月去火土），中和盘标中性，不升格为定论",
        "《滴天髓》", time_range=yun_time_range))
    return out


# ---------------------------------------------------------------------------
# 30 维详批：25 维（InterpretEngine.dimensions）
# ---------------------------------------------------------------------------
def _dimensions(ch, cnt):
    pct = ch.wuxing
    day_stem, day_wx = ch.day_stem, ch.day_wx
    now_y = datetime.datetime.now().year
    guan = _g(cnt, ["正官", "七杀"])
    yin = _g(cnt, ["正印", "偏印"])
    cai = _g(cnt, ["正财", "偏财"])
    shi = _g(cnt, ["食神", "伤官"])
    bi = _g(cnt, ["比肩", "劫财"])
    sha = set()
    for row in shen_sha(ch.pillars, day_stem):
        sha.update(row)
    sheng_wo = (day_wx + 4) % 5
    tong = pct[day_wx] + pct[sheng_wo]
    level = "偏强" if tong >= 55 else ("偏弱" if tong <= 40 else "中和")
    cnt_text = f"官杀 {guan} · 印 {yin} · 财 {cai} · 食伤 {shi} · 比劫 {bi}（透干＋藏干合计）"
    out = []

    def item(t, c, fact, rule, source, time_range=""):
        out.append(_item(t, c, fact, rule, source, time_range=time_range))

    dom_list = [("官杀", _group_score(ch, ["正官", "七杀"]), "骨子里自带一根弦：对规则和评价敏感，越有压力越成形"),
                ("印星", _group_score(ch, ["正印", "偏印"]), "先想后动，安全感来自有依据、有退路"),
                ("财星", _group_score(ch, ["正财", "偏财"]), "结果导向，凡事先问值不值、有没有用"),
                ("食伤", _group_score(ch, ["食神", "伤官"]), "表达欲和主见都强，服理不服管"),
                ("比劫", _group_score(ch, ["比肩", "劫财"]), "自我驱动力强，认定的事别人很难拉回")]
    dom = max(dom_list, key=lambda t: t[1])
    tou_set = set(ch.stem_shishen)
    nature_wx = {"木": "仁厚向上、要生长空间，最烦被堵死", "火": "热情外放、反应快，最烦冷场和慢节奏",
                 "土": "稳重务实、重承诺，最烦反复无常", "金": "利落果断、讲规矩，最烦拖泥带水",
                 "水": "灵活善变通、想得多，最烦被框死"}[WX_NAMES[day_wx]]

    # 性格性情
    dom_text, zhi_note = dom[2], ""
    if dom[0] == "食伤" and yin >= 2 and ("正印" in tou_set or "偏印" in tou_set):
        dom_text = ("有表达欲也有主见，但印星透干贴身收着——外面看着老实内敛、守规矩，锋芒藏在里面；"
                    "真认死理时谁也拉不动，属伤官配印的内秀型，不是明面上的刺头")
        zhi_note = "；伤官虽最重，但印星透干制化，先按制化定性"
    elif dom[0] == "官杀" and shi >= 2 and ("食神" in tou_set or "伤官" in tou_set):
        dom_text = "压力感强，但盘里食伤透出作出口——越有压力越靠技术与表达破局，是化压为能的类型，不是纯挨压"
        zhi_note = "；官杀最重而食伤透干制化，先按制化定性"
    elif dom[0] == "财星" and bi >= 2 and ("比肩" in tou_set or "劫财" in tou_set):
        dom_text = ("对钱与结果敏感，但比劫透干同在——钱容易经同辈与合伙之手进出，"
                    "财权必须握在自己手里，分账先于交情")
        zhi_note = "；财星最重而比劫透干同夺，定性须带此戒"
    nei_wai = "外向" if dom[0] in ("食伤", "比劫", "财星") else "内向"
    si_wei = ("系统逻辑型（印星主收纳归纳）" if yin >= 2 else
              "发散联想型（食伤主生发）" if shi >= 2 else
              "结构执行型（官杀主秩序）" if guan >= 2 else "直觉综合型")
    zhi_xing = ("执行力强（官杀给目标与压力）" if guan >= 2 else
                "执行力靠自我驱动（比劫给冲劲）" if bi >= 2 else "执行力随兴趣走（对味才快）")
    item("性格性情",
         f"盘里分量最重的是{dom[0]}——{dom_text}。底色上，日主属{WX_NAMES[day_wx]}：{nature_wx}。"
         f"内外向{nei_wai}：思维偏{si_wei}；{zhi_xing}。",
         f"日主 {ch.pillars[2]}（{WX_NAMES[day_wx]}）；{cnt_text}{zhi_note}；"
         "主导按加权定（透干×2、藏本气×1、余气×0.5、月柱×1.5）",
         "性格先全局后日主：主导十神（含制化）定行为模式，日主五行只作底色；"
         "伤官见印透先按制化，不按裸象直读（回测纪律）",
         "《滴天髓》")

    # 十神做功
    guan_tou = "正官" in tou_set or "七杀" in tou_set
    yin_tou = "正印" in tou_set or "偏印" in tou_set
    if guan_tou and yin_tou:
        zuo_gong = "官印相生在做功：官星生印、印星护身，名分、平台、凭靠三者连成链——主战场在体制与专业资历里，越规范越出成绩。"
    elif shi >= 2 and cai >= 1:
        zuo_gong = "食伤生财在做功：技术、表达、产品是变现的发动机，靠输出换钱是主业态；守成要靠制度，不靠感觉。"
    elif cai >= 2 and guan >= 1:
        zuo_gong = "财官相生在做功：经营与名分互相抬轿，生意场与职场可以两条腿走，忌只押一边。"
    elif cnt.get("七杀", 0) >= 1 and yin >= 1:
        zuo_gong = "杀印相生在做功：压力被印星化掉，越压越能扛，适合在高压行业里拿结果；透支是底线。"
    elif bi >= 3 and cai >= 1:
        zuo_gong = "比劫夺财在做功（偏负面）：同辈与合伙是钱财进出的主变量，财权与分账机制必须先立，忌先交情后算账。"
    else:
        zuo_gong = "没有单一十神组合压场做功：各路十神分力，成事靠组合——平台、手艺、机会三样至少占两样。"
    item("十神做功", zuo_gong,
         f"{cnt_text}；主导 {dom[0]}；官透 {'见' if guan_tou else '不见'}、印透 {'见' if yin_tou else '不见'}",
         "做功看透干成链与制化；单星计数只作底数，不下做功定论",
         "《子平真诠》")

    # 学业文书
    yin_r = _root_info(ch, ["正印", "偏印"])
    xue_parts = []
    if yin_r[1]:
        xue_parts.append("印星有根，读书的底子在：吸收偏慢但扎实，适合长线积累的专业，文凭证书这类凭靠对你实打实加分")
    elif yin_r[2] > 0 or yin > 0:
        xue_parts.append("印星根浅：学习靠兴趣与压力驱动，方法对路比天赋重要，选应用型、技能型方向更容易出成绩")
    else:
        xue_parts.append("原局印星不现：先别按『读书不行』下结论——学历还要看下面两查（财有没有克印、求学运里有没有补印）")
    if cai >= 2 and _root_info(ch, ["正财", "偏财"])[0]:
        xue_parts.append("但财星透干克印：读书期容易被现实与赚钱的事分心，环境要替学业挡干扰（这是降档项）")
    bu_yin_note = ""
    for i, (gz, st) in enumerate(ch.dayun):
        if st <= ch.birth_year + 22 and st + 9 >= ch.birth_year + 6:
            ss = shi_shen(day_stem, gz[0])
            if ss in ("正印", "偏印"):
                bu_yin_note = (f"求学年段（6–22 岁）正走 {gz} 运，运干为{ss}——运里补印，"
                               "学历上限要往上修，不许按原局印弱断低（这是升档项）")
                break
    if bu_yin_note:
        xue_parts.append(bu_yin_note)
    if shi >= 2 and yin == 0 and not bu_yin_note:
        xue_parts.append("食伤有气而印不跟：理解与表达不差，弱在系统积累，靠考试技巧与输出型科目扬长")
    xue = "；".join(xue_parts) + "。"
    if "文昌" in sha:
        xue += "盘带文昌，考试临场与文字关口有旁证助力。"
    if "学堂" in sha:
        xue += "另带学堂，正统学业缘有旁证。"
    wen_li = ("文史哲教、政法管理一类（印官双见）" if yin >= 2 and guan >= 2 else
              "文史哲教一类（印星主文）" if yin >= 2 else
              "政法管理一类（官杀主权）" if guan >= 2 else
              "理工技艺一类（食伤主技）" if shi >= 2 else
              "商科财经一类（财星主商）" if cai >= 2 else "文理兼修，凭兴趣定")
    xue += f"文理倾向：{wen_li}。"
    kao_note = ""
    for i, (gz, st) in enumerate(ch.dayun):
        if st <= ch.birth_year + 40 and st + 9 >= ch.birth_year + 22:
            ss = shi_shen(day_stem, gz[0])
            if ss in ("正印", "偏印", "正官", "七杀"):
                kao_note = (f"考证运：{gz}运（{st}起，{st - ch.birth_year}~{st - ch.birth_year + 10}岁）"
                            f"运干{ss}，是拿证、评职称的窗口期"
                            f"{'，深造（考研／读研）亦利' if ss in ('正印', '偏印') else ''}")
                break
    if kao_note:
        xue += kao_note + "。"
    item("学业文书", xue,
         f"印星根气：{_root_text(yin_r)}；财星计数 {cai}；文昌{'见' if '文昌' in sha else '不见'}、"
         f"学堂{'见' if '学堂' in sha else '不见'}",
         "学历三查（工作室纪律）：印星根气定底、财克印降档、大运补印升档并叠加时代基线；"
         "文昌学堂只作旁证",
         "《三命通会》", time_range=kao_note)

    # 天赋能力
    talent = {
        "食伤": "表达创造型天赋：理解快、表达强、动手欲旺，适合需要输出的领域（写作、设计、技术、教学表达）；弱在久坐积累，须配一个长线基本盘。",
        "印星": "学习研究型天赋：吸收扎实、记性好、耐得住冷板凳，适合研究、教育、医疗、技术权威路线；弱在变现慢，须配一个出口。",
        "官杀": "管理执行型天赋：对规则与目标敏感，执行力与抗压性强，适合带团队、做项目、走管理线；弱在弹性，须留一块自由地。",
        "财星": "经营交易型天赋：对价值与机会敏感，谈判、运营、生意场是主场；弱在守成，须配制度锁财。",
    }.get(dom[0], "竞争协作型天赋：自我驱动强、不服输，适合竞争性、开拓性事务；弱在单打独斗，须配互补型搭档。")
    item("天赋能力", talent + f"日主{WX_NAMES[day_wx]}的底色是{nature_wx}。",
         f"主导十神 {dom[0]}；日主 {ch.pillars[2]}（{WX_NAMES[day_wx]}）",
         "天赋取向按主导十神定（类象通说）；天赋只作取向，不作定数与等级",
         "《子平真诠》")

    # 事业方向
    hang_ye = {"木": "教育、文创、医药、园林纺织", "火": "能源、电子、餐饮、传媒娱乐",
               "土": "地产、建筑、农业、仓储", "金": "金融、机械、五金、法务军警",
               "水": "物流、贸易、旅游、水产航运"}
    xi_wx = WX_NAMES[sheng_wo] if level == "偏弱" else WX_NAMES[(day_wx + 2) % 5]
    if guan >= 3:
        career = "官杀成势，事业主线在平台与秩序里：体制、大机构、纪律性强的行业，越规范的舞台越出成绩。"
    elif shi >= 3 and cai >= 1:
        career = "食伤生财，靠本事吃饭：技术、手艺、表达、产品——能把输出变成钱的路子最合你，自由度越高越强。"
    elif cai >= 3:
        career = "财星成势，事业围绕资源与经营转：生意、运营、客户与钱打交道的岗位是主场。"
    elif yin >= 3:
        career = "印星成势，事业靠专业与凭靠立身：研究、教育、医疗、技术权威路线，资历越老越值钱。"
    else:
        career = "事业没有单一主星压场，走的是复合路：平台给框、手艺给底、机会给跳板，三样里至少占两样才稳。"
    career += f"行业象上多往喜用{xi_wx}靠：{hang_ye[xi_wx]}一类。"
    if ("正官" in tou_set or "七杀" in tou_set) and ("正印" in tou_set or "偏印" in tou_set):
        career += "官印有理会：官星生印、印星护身的链条在透干上连通，平台给你的名分能落到实处。"
    phase_names = ["积累期", "起步期", "爆发期", "转型期", "守成期"]
    stages = []
    for i, (gz, st) in enumerate(ch.dayun[:5]):
        sa = st - ch.birth_year
        stages.append(f"{phase_names[i]}{sa}~{sa + 10}岁{gz}运{dayun_mark(ch.xj, gz, day_stem)}")
    career += "五阶段路线：" + "；".join(stages) + "（喜运宜进取、忌运宜守成，中性运宜稳进）。"
    ti_zhi = ("体制内、大机构是主场" if guan >= 3 else
              "创业、自营、手艺变现是主场" if shi >= 3 and cai >= 1 else
              "体制内外皆可，凭平台与手艺两条腿走")
    career += ti_zhi + "；" + ("合伙须谨慎（比劫重，账目、分工、退出机制先立字据）"
                               if bi >= 3 else "合伙可为，宜选互补型搭档") + "。"
    item("事业方向", career,
         f"{cnt_text}；身{level}（扶抑初判），喜用先取{xi_wx}",
         "十神定事业形态（类象通说）；行业以喜用五行取象（五行类象通说，与调候无关）；"
         "官印理会出何知章",
         "《滴天髓》", time_range="；".join(stages))

    # 工作形态
    if ("正官" in tou_set or "七杀" in tou_set) and ("正印" in tou_set or "偏印" in tou_set):
        form = "官印相生型：官与印透干成链（官生印、印护身），适合在体系内一级级往上走，名分、职级、编制这类东西对你不是束缚，是台阶。"
    elif guan >= 2 and yin >= 2:
        form = "官印俱见型：压力与凭靠都有分量，但未成透干相生链——平台能借力，关键一步还得靠自己的输出补上，不必死等体系提拔。"
    elif shi >= 2 and cai >= 2:
        form = "自营手艺型：给人打工容易憋屈，自己接活、做产品、开工作室反而顺；早期可以先借平台练手。"
    elif bi >= 3:
        form = "合伙须谨慎型：同辈与合伙人是你的变量，合作可以，但账目、分工、退出机制必须白纸黑字在先。"
    else:
        form = "灵活就业型：不挑体制内外，挑的是事情本身对不对味；对味时爆发力强，不对味时耗损明显。"
    item("工作形态", form, cnt_text,
         "官印相生须官印透干成链才算结构，计数凑数只称俱见；食伤生财主自营；"
         "比劫重主合伙变量",
         "《子平真诠》")

    # 财运形态
    ku_branch = CAI_KU_BRANCH[day_wx]
    ku = sum(1 for p in ch.pillars if p[1] == ku_branch)
    if cai == 0:
        wealth = "财星不入局：不是没财，是钱不主动找你——财要靠食伤去生、靠岁运去引，年轻时先攒本事，财路后开。"
    elif level == "偏弱" and cai >= 3:
        wealth = "财多身弱：机会和钱的动静都不小，但自己兜不住——求财忌贪大，先练承载（身体、团队、现金流），能守住的才是你的财。"
    elif level == "偏强" and cai >= 2:
        wealth = "身强财旺：能扛财、能聚财，求财路子正大光明地走就行；偏财机会看得懂才取，看不懂的放过。"
    else:
        wealth = "财星有根有度：正业收入是主干，偏财是点缀；钱的进出节奏平稳，败在人情与冲动，不败在没机会。"
    wealth += (f"你的财库在{ku_branch}支，盘里见 {ku} 处——财有入库之象：攒钱靠制度"
               "（自动储蓄、不动产、定期），逢冲库之年财动大、进出都猛。"
               if ku > 0 else
               f"盘里不见你的财库（{ku_branch}支），钱来钱去偏活，攒钱全靠规则外置"
               "（单独账户、固定转存）。")
    cai_r = _root_info(ch, ["正财", "偏财"])
    if shi > 0 and cai > 0 and cai_r[1]:
        wealth += "何知章「财气通门户」一查：食伤生财的链条连通、财又有根，量级往上看一档。"
    elif shi > 0 and (cai == 0 or not cai_r[1]):
        wealth += "何知章「财气通门户」一查：食伤有气但财路未通（财不见或无根），量级先按现有档看，不宜高估。"
    po_hao = []
    for y in range(now_y, now_y + 12):
        r = _year_report(ch, y)
        yb = r["gz"][1]
        reasons = []
        rel_ku = relation_full(yb, ku_branch)
        if rel_ku is not None and rel_ku[0] == "冲":
            reasons.append(f"冲财库{ku_branch}")
        rel_day = relation_full(yb, ch.day_branch)
        if rel_day is not None and rel_day[0] == "冲":
            reasons.append("冲日支")
        yss = shi_shen(day_stem, r["gz"][0])
        if yss in ("比肩", "劫财"):
            reasons.append("流年干比劫夺财")
        if reasons:
            po_hao.append(f"{y}年{r['gz']}（{'、'.join(reasons)}）")
        if len(po_hao) >= 3:
            break
    if po_hao:
        wealth += "破耗年份预警：" + "；".join(po_hao) + "——这些年份钱财进出大，忌借贷担保与冲动置产。"
    item("财运形态", wealth,
         f"财星合计 {cai}，日主{level}（扶抑初判）；财库{ku_branch}支见 {ku} 处；"
         f"财根气：{_root_text(cai_r)}",
         "财星量级看身与财的任受（扶抑通说）；财库随日主五行定（木未、火戌、土辰、"
         "水辰、金丑）；财气通门户出何知章",
         "《滴天髓》", time_range="；".join(po_hao))

    # 婚姻感情
    spouse_names = ["正财", "偏财"] if ch.gender == "M" else ["正官", "七杀"]
    spouse = _g(cnt, spouse_names)
    if spouse == 0:
        love = "配偶星不入原局：感情不是没有，是不按常规时间表来——多半要靠岁运把配偶星引出来才成事，晚一点反而稳。"
    elif spouse >= 3:
        love = "配偶星成势：异性缘与婚缘信号都强，选择多，难的不是遇不到，是定下来——定性比开始更重要。"
    else:
        love = "配偶星有根：婚缘信号清晰，节奏正常，遇到对的人推进即可，不必自我怀疑。"
    spouse_r = _root_info(ch, spouse_names)
    if spouse > 0 and spouse_r[0] and not spouse_r[1] and spouse_r[2] == 0:
        love += "但配偶星只透无根：信号浮在表面，有缘无分的信息在前，要等运年补根才落得实。"
    if spouse > 0 and not spouse_r[0]:
        spouse_stems = {st for st in TG if shi_shen(day_stem, st) in spouse_names}
        host_branches = {p[1] for p in ch.pillars
                         if any(h in spouse_stems for h in CANG_GAN[p[1]])}
        if host_branches and host_branches <= {"辰", "戌", "丑", "未"}:
            love += "配偶星只藏于墓库之支：婚事要等冲库的运年才动得起来，早年急也急不出结果。"
    if ch.gender == "F" and cnt.get("正官", 0) > 0 and cnt.get("七杀", 0) > 0:
        love += ("另：女命官杀混杂而身偏弱——感情里压力多过选择，先立住自己再谈关系。"
                 if level == "偏弱" else
                 "另：女命官杀混杂而身能任——感情线容易多线并行，定性要趁早，别拖着耗。")
    if spouse > 0 and not spouse_r[0]:
        sp_stems = {st for st in TG if shi_shen(day_stem, st) in spouse_names}
        cang_b = []
        for p in ch.pillars:
            cg = CANG_GAN[p[1]]
            if cg[0] in sp_stems and p[1] not in cang_b:
                cang_b.append(p[1])
        if cang_b:
            ru_ku = all(b in ("辰", "戌", "丑", "未") for b in cang_b)
            love += ("应期口径：配偶星藏在" + "、".join(cang_b) + "支，其禄地年、填实年"
                     + ("与冲库年" if ru_ku else "") + "是婚事易动的年份类型，具体年份见逐年。")
    db = ch.day_branch
    day_rels = []
    for i, p in enumerate(ch.pillars):
        if i == 2:
            continue
        r = relation_full(p[1], db)
        if r is not None:
            day_rels.append(f"{PILLAR_SHORT[i]}支{p[1]}与日支{r[0]}")
    love += ("夫妻宫（日支）安静无冲合：婚姻主打一个稳，波动多来自外部节奏而非结构本身。"
             if not day_rels else
             "夫妻宫有牵动：" + "、".join(day_rels) + "——关系里有动象，相处要留沟通的余地，忌冷战积压。")
    if "桃花" in sha:
        love += "带桃花，人缘魅力在线，已婚后更要立边界。"
    sp_wx_idx = (day_wx + 2) % 5 if ch.gender == "M" else (day_wx + 3) % 5
    sp_mode = {
        "正官": "规矩守约型：相处讲分寸与承诺，忌翻旧账、忌冷战",
        "七杀": "规矩守约型：相处讲分寸与承诺，忌翻旧账、忌冷战",
        "正印": "照顾包容型：相处靠体贴与退让，忌把付出当筹码",
        "偏印": "照顾包容型：相处靠体贴与退让，忌把付出当筹码",
        "食神": "表达直接型：有话直说、情绪外放，忌话赶话升级",
        "伤官": "表达直接型：有话直说、情绪外放，忌话赶话升级",
        "正财": "务实经营型：相处重过日子与分工，忌为钱伤情",
        "偏财": "务实经营型：相处重过日子与分工，忌为钱伤情",
        "比肩": "朋友伙伴型：相处像队友、重平等与空间，忌互相较劲",
        "劫财": "朋友伙伴型：相处像队友、重平等与空间，忌互相较劲",
    }.get(ch.hide_shishen[2][0], "平稳相处型：按日支本气看不出强取向，沟通节奏最重要")
    sp_xiang = {"木": "仁厚上进，文教、园林、医药一类", "火": "热情明快，传媒、能源、餐饮一类",
                "土": "稳重务实，实业、地产、仓储一类", "金": "利落果断，金融、法务、军警一类",
                "水": "灵活善变，贸易、物流、旅游一类"}[WX_NAMES[sp_wx_idx]]
    love += f"配偶象义：配偶星{WX_NAMES[sp_wx_idx]}行，伴侣偏{sp_xiang}气质。相处模式：{sp_mode}。"
    qing_guan = ("感情观随缘：不强求、等运来" if spouse == 0 else
                 "感情观重感觉：先动心、后落地" if not spouse_r[1] else
                 "感情观务实：重承诺、重过日子")
    love += f"感情观：{qing_guan}。"
    item("婚姻感情", love,
         f"{'男命以财为配偶星' if ch.gender == 'M' else '女命以官杀为配偶星'}，合计 {spouse}，"
         f"根气：{_root_text(spouse_r)}；日支 {db}",
         "配偶星定位；夫妻宫看日支冲合（通说）；藏星应期口径（禄地／填实／冲库年份类型）",
         "《三命通会》")

    # 子女缘分
    child_names = ["正官", "七杀"] if ch.gender == "M" else ["食神", "伤官"]
    child_star = _g(cnt, child_names)
    child_r = _root_info(ch, child_names)
    if child_star == 0:
        child = ("子女星不入原局：与子女的缘分偏「后发型」——多半要靠岁运把子女星引出来才成事"
                 "（得子偏晚的信息），或孩子独立早、聚少离多；缘分不在早晚，在深浅。")
    elif child_r[1]:
        child = "子女星有根，子女缘分在正常偏厚的档位。个数不凭一星下定数：要合时柱状态与时代基线一起看，这里只给缘分倾向。"
    else:
        child = "子女星见而根浅：缘分有信号但不算厚，得子的节奏多随岁运引动而定，不必为早晚焦虑。"
    time_ss = ch.stem_shishen[3]
    child += (f"时柱（子女宫）为{ch.pillars[3]}，时干十神{time_ss}。与子女的相处模式"
              "（取象参考，非典籍断法）："
              + {"食神": "子女孝顺贴心，晚景有口福与陪伴", "伤官": "子女有主见成就心强，你要学会放手",
                 "正财": "子女务实顾家，晚年经济上得力", "偏财": "子女路子活、离家发展者多，得力在关键时刻",
                 "正官": "子女守规矩有出息", "七杀": "子女个性硬、有冲劲，关系靠尊重维系",
                 "正印": "子女体贴，晚景照护有靠", "偏印": "子女有专长怪才，沟通要找对频道",
                 "比肩": "子女独立性强，像朋友多过像下属",
                 "劫财": "子女花钱手松或竞争心强，早立财务规矩"}.get(time_ss, "平常相处") + "。")
    child_chan = []
    time_branch = ch.pillars[3][1]
    gong_dong = [f"{gz}运（{st}起）" for gz, st in ch.dayun
                 if relation(gz[1], time_branch) == "冲"]
    if gong_dong:
        child_chan.append("子女宫动之运：" + "、".join(gong_dong[:2]) + "（运支冲时支）")
    child_stems = {st for st in TG if shi_shen(day_stem, st) in child_names}
    host_b = []
    for p in ch.pillars:
        cg = CANG_GAN[p[1]]
        if cg[0] in child_stems and p[1] not in host_b:
            host_b.append(p[1])
    if host_b:
        tian_shi = []
        for gz, st in ch.dayun:
            db2 = gz[1]
            if db2 in host_b:
                tian_shi.append(f"{gz}运填实")
            elif any(relation(db2, h) == "冲" for h in host_b):
                tian_shi.append(f"{gz}运冲开")
        if tian_shi:
            child_chan.append("子星藏在" + "、".join(host_b) + "支，添丁候选类型见 "
                              + "、".join(tian_shi[:2]) + "（只给运段类型，具体年份见逐年）")
        else:
            child_chan.append("子星藏在" + "、".join(host_b)
                              + "支：该支填实、冲开之运年是添丁易动的年份类型，具体年份见逐年")
    if child_chan:
        child += "时柱通道：" + "；".join(child_chan) + "。"
    item("子女缘分", child,
         f"子女星（{'男命官杀' if ch.gender == 'M' else '女命食伤'}）计数 {child_star}，"
         f"根气：{_root_text(child_r)}；时柱 {ch.pillars[3]}",
         "子女星配属；个数须走子星＋时柱＋时代基线三通道，单星不下定数；"
         "时柱通道已接（子女宫动／子星藏支填实冲开，运段级）",
         "《渊海子平》", time_range="；".join(child_chan))

    # 父母缘分
    father_r = _root_info(ch, ["偏财"])
    mother_r = _root_info(ch, ["正印", "偏印"])
    par = "先看助力（境）："
    if father_r[1]:
        par += "父星有根，父亲的助力落得到实处——给资源、给出路一类。"
    elif father_r[2] > 0:
        par += "父星只有余气弱根：父亲给得出的是零碎支持与关键时刻的一把，成体系的资源托举谈不上。"
    else:
        par += "父星无根：父亲这一线助力信号弱——多半是无力给，或给的方式间接。"
    if mother_r[1]:
        par += "母星有根，母亲是靠山之一，学业与人生关键处多有她的托举。"
    elif mother_r[2] > 0:
        par += "母星只有弱根：母亲的托举偏零碎，成体系的扶持谈不上。"
    else:
        par += "母星无根：母亲这一线要么缺位感强、要么由他人代行其职；自己成家后，安全感要靠自己建。"
    par += "再看亲疏（情）："
    par += "父星透干，父亲的存在感摆在明处，影响直接。" if father_r[0] else "父星不透，父亲的影响偏暗线——表达少不等于情薄。"
    par += "母星透干，与母亲的连结明面而直接。" if mother_r[0] else "母星不透，与母亲的连结偏内敛，靠行动不靠言语。"
    item("父母缘分", par,
         f"父星偏财：{_root_text(father_r)}；母星印：{_root_text(mother_r)}；"
         f"年月柱 {ch.pillars[0]} {ch.pillars[1]}",
         "偏财看父、正印看母；六亲分情／境两层读；只断助力与亲疏形态，不及生死",
         "《渊海子平》")

    # 兄弟姐妹
    if bi == 0:
        sib = "比劫不现：手足缘薄，独生或与兄弟姐妹疏远的信息强；人生路上同辈助力少，靠自己。"
    elif bi >= 4:
        sib = "比劫成势：兄弟姐妹多或同辈圈子重——助力大，分账与边界也要清；手足是你一生的重要变量。"
    else:
        sib = "比劫有根：手足缘分在正常档，同辈之间守望相助型；具体个数不凭一星下定数。"
    sib += ("合作原则：可合作但须白纸黑字（分工、分账、退出机制先立）。"
            if bi >= 3 else "合作原则：宜选互补型搭档，分工清楚、账目分明。")
    item("兄弟姐妹", sib, f"比劫合计 {bi}；月柱 {ch.pillars[1]}",
         "比劫为手足星、月柱为兄弟宫（六亲通说）；只给缘分厚薄，不下个数定数",
         "《渊海子平》")

    # 健康倾向
    organ = {"木": "肝胆、筋与眼睛", "火": "心与血脉、神志睡眠", "土": "脾胃与肌肉",
             "金": "肺、呼吸道与皮肤", "水": "肾、泌尿与骨、耳"}
    order_w = sorted(range(5), key=lambda i: pct[i])
    weakest, strongest = WX_NAMES[order_w[0]], WX_NAMES[order_w[-1]]
    health = (f"五行最弱的是{weakest}，{organ[weakest]}一线是相对薄弱处"
              f"（按占比看，未叠加受克程度，作保养提醒），平时的保养重点放这里；"
              f"最旺的是{strongest}，过旺也会压人，{organ[strongest]}的负担同样要留意。")
    if shi >= 3 and cai >= 3 and level == "偏弱":
        health += "另有食伤财连环泄身之象：代谢与内分泌的慢性消耗要早防，作息比补品重要。"
    health_checks = []
    if "偏印" in tou_set and cnt.get("食神", 0) > 0:
        health_checks.append("枭神夺食之象：偏印透干、食神在局，饮食、消化与表达一线要留意")
    if (cnt.get("七杀", 0) >= 2 and "食神" not in tou_set and "伤官" not in tou_set
            and "正印" not in tou_set and "偏印" not in tou_set):
        health_checks.append("七杀无制无化而旺之象：压力与急性伤损倾向一线要留意，运年引动时更须留神作息与安全")
    ke_yin_yun = [f"{gz}运（{st}起）" for gz, st in ch.dayun
                  if shi_shen(day_stem, gz[0]) in ("正财", "偏财")]
    if ke_yin_yun:
        health_checks.append("印星受克之运段：" + "、".join(ke_yin_yun[:2])
                             + "运干为财克印，恢复力低谷的提醒放在这些年段")
    if health_checks:
        health += "三查另见：" + "；".join(health_checks) + "。"
    fang_fan = []
    for gz, st in ch.dayun:
        if dayun_mark(ch.xj, gz, day_stem) == "忌":
            fang_fan.append(f"{gz}运（{st - ch.birth_year}岁起）")
        if len(fang_fan) >= 2:
            break
    if fang_fan:
        health += "调养防范期：" + "、".join(fang_fan) + "为忌神当令之运，作息、体检与慢性消耗要提前安排。"
    yang_sheng = {"木": "春季养肝（早睡、少怒、护眼）", "火": "夏季养心（午休、静心、少熬夜）",
                  "土": "长夏养脾（规律饮食、少生冷）", "金": "秋季养肺（润燥、早睡、护呼吸道）",
                  "水": "冬季养肾（藏精、保暖、少透支）"}[weakest]
    health += f"节气养生：{yang_sheng}。"
    # G2 时间范围：印星受克之运段＋调养防范期（引擎已算出的运段，只收拢）
    health_time_parts = []
    if ke_yin_yun:
        health_time_parts.append("印星受克之运段：" + "、".join(ke_yin_yun[:2]))
    if fang_fan:
        health_time_parts.append("调养防范期：" + "、".join(fang_fan))
    health_time_range = "；".join(health_time_parts)
    item("健康倾向", health,
         "五行占比 " + _pct_text(pct) + f"；日主{level}",
         "五行配脏腑五窍；三查（枭神夺食／杀旺攻身／印星受克之运）；"
         "只给部位倾向，不落病名",
         "《素问》", time_range=health_time_range)
    return out, {"guan": guan, "yin": yin, "cai": cai, "shi": shi, "bi": bi,
                 "sha": sha, "level": level, "sheng_wo": sheng_wo, "tong": tong,
                 "dom": dom, "tou_set": tou_set, "mother_r": mother_r,
                 "order_w": order_w, "weakest": weakest}

def _dimensions_tail(ch, cnt, s):
    """25 维后半段（守年～六亲情境深读）。s 为 _dimensions() 返回的共用上下文。"""
    pct = ch.wuxing
    day_stem, day_wx = ch.day_stem, ch.day_wx
    now_y = datetime.datetime.now().year
    guan, yin, cai, shi, bi = s["guan"], s["yin"], s["cai"], s["shi"], s["bi"]
    sha, level = s["sha"], s["level"]
    sheng_wo, tou_set, mother_r = s["sheng_wo"], s["tou_set"], s["mother_r"]
    order_w, weakest = s["order_w"], s["weakest"]
    ku_branch = CAI_KU_BRANCH[day_wx]
    ku = sum(1 for p in ch.pillars if p[1] == ku_branch)
    out = []

    def item(t, c, fact, rule, source, time_range=""):
        out.append(_item(t, c, fact, rule, source, time_range=time_range))

    # 中老年守年
    now_yy = now_y
    is_history = (now_yy - ch.birth_year) > 92
    gates = []
    scan_lo = ch.birth_year + 40 if is_history else max(ch.birth_year + 40, now_yy)
    for y in range(scan_lo, max(scan_lo, ch.birth_year + 92) + 1):
        r = _year_report(ch, y)
        if r["level"] == "关口级":
            gates.append(f"{y} 年（{r['gz']}，{y - ch.birth_year} 岁上下）")
        if len(gates) >= 4:
            break
    if is_history:
        gate_text = ("回看其一生（40 岁到 92 岁逐年扫）：没有出现关口级年份。"
                     "（历史命例回看口径；此条是引动扫描，不作寿元断语）"
                     if not gates else
                     "回看其一生，关口级年份在：" + "；".join(gates) +
                     "。（历史命例回看口径，只作对照，不作预言）")
    else:
        gate_text = ("从今年往后逐年扫到九十余岁，没有出现关口级年份——引动层面平稳，"
                     "按平年节奏过即可。（此条是引动扫描，不作寿元断语）"
                     if not gates else
                     "逐年四查扫下来，这些年份定级最高（关口级：强引动集中，或冲／自刑落在日柱）："
                     + "；".join(gates) + "。守年的过法三条：当年不冒进、不做不可逆的大决定、"
                     "体检与作息提前安排。能扫出来就是为了避开，不是为了吓人。这里列的是引动最重的年份，"
                     "不是寿数判断。")
    item("中老年守年", gate_text,
         "逐年四查定级扫描（关口级＝强引动 ≥2 项同现，或冲、自刑落在日柱）",
         "应期引动法；寿元专用断法须寿元星、大运地势等多类条件同现，不在 App 层冒充——"
         "此条只作守年提醒",
         "《三命通会》", time_range="；".join(gates))

    # 贵人与人际
    noble = ("带天乙贵人：这是命理里第一贵人星——你一生不缺关键时刻拉一把的人，"
             "贵人运在线，平时要经营、要惜福。"
             if "天乙贵人" in sha else
             "不带天乙贵人：贵人运不靠天给，靠事后口碑攒——把每件小事做漂亮，就是你的贵人制造机。")
    if yin >= 2:
        noble += "印星又有根，长辈缘与师长缘双在线，遇事多问一句长辈不吃亏。"
    san_he_xiao = {"申": ["猴", "鼠", "龙"], "子": ["猴", "鼠", "龙"], "辰": ["猴", "鼠", "龙"],
                   "寅": ["虎", "马", "狗"], "午": ["虎", "马", "狗"], "戌": ["虎", "马", "狗"],
                   "巳": ["蛇", "鸡", "牛"], "酉": ["蛇", "鸡", "牛"], "丑": ["蛇", "鸡", "牛"],
                   "亥": ["猪", "兔", "羊"], "卯": ["猪", "兔", "羊"], "未": ["猪", "兔", "羊"]}
    if ch.day_branch in san_he_xiao:
        noble += "贵人属相：" + "、".join(san_he_xiao[ch.day_branch]) + "（日支三合贵人，传统应用参考）。"
    gui_shen = sorted(x for x in sha if "贵人" in x or "德" in x or x in ("文昌", "学堂"))
    item("贵人与人际", noble,
         "贵人类神煞：" + ("、".join(gui_shen) if gui_shen else "不见") + f"；印星 {yin}",
         "天乙贵人为贵人总星",
         "《三命通会》")

    # 出行迁移
    move = ("带驿马：一生动象足——求学、工作、定居多有迁移变动，越动越活；适合把发展半径放大，"
            "不必困守出生地。（迁移大象紫微另有主断，此处只作八字旁证）"
            if "驿马" in sha else
            "驿马不显：走动不是你命局的主线——迁与不迁看事业与岁运的实际需要，不必为迁徙本身纠结，"
            "更不是动不如守。")
    item("出行迁移", move,
         f"驿马{'见' if '驿马' in sha else '不见'}（按年支/日支三合查）",
         "驿马主走动迁移（神煞通说）",
         "《三命通会》")

    # 置业田宅
    if pct[2] >= 25:
        home = "土气足，田宅缘厚：置业欲强、也置得下，不动产是你相对稳的资产形态，置业顺势即可，不必为置业压垮现金流。"
    elif yin >= 2:
        home = "印星主房产凭靠：置业多得长辈助力或政策红利，买房看文书与产权，手续齐全比价格更重要。"
    else:
        home = "田宅不是你的强项宫：置业顺其自然，有闲钱再置，不必为买房压垮现金流；租房与置业的福气差不大。"
    if 0 in mother_r[1] or 1 in mother_r[1]:
        home += "年月印星有根，置业一事多有长辈或家族助力之象。"
    zhi_ye_win = ""
    for gz, st in ch.dayun:
        ss = shi_shen(day_stem, gz[0])
        if ss in ("正印", "偏印", "正财", "偏财"):
            zhi_ye_win = f"置业窗口：{gz}运（{st}起）运干{ss}，是置业、换房易动的运段"
            break
    if zhi_ye_win:
        home += zhi_ye_win + "。"
    item("置业田宅", home,
         f"土占比 {int(round(pct[2]))}%，印星 {yin}，财库{ku_branch}支见 {ku} 处",
         "土为田宅之象、印为房产文书（类象通说）",
         "《三命通会》", time_range=zhi_ye_win)

    # 名声声誉
    if yin >= 2 and shi >= 2:
        fame = "印与食伤俱全：这是著书立说、靠专业名声吃饭的配置——作品、口碑、职称就是你的名片，越老越响。"
    elif guan >= 2:
        fame = "名声来自职位与口碑：官星给名分，你的名气和平台绑定，平台越高名越大。"
    else:
        fame = "名声不是主打项：你的福气在实利不在虚名，不必追流量与头衔，把事做成就是最好的名声。"
    item("名声声誉", fame,
         f"官杀 {guan} · 印 {yin} · 财 {cai} · 食伤 {shi} · 比劫 {bi}（透干＋藏干合计）",
         "印主名誉凭靠、食伤主表达传播、官主名分（类象通说）",
         "《子平真诠》")

    # 晚年光景
    time_di_shi = ch.di_shi[3]
    if time_di_shi in ("帝旺", "临官", "长生", "冠带"):
        old = (f"时柱得旺地（{time_di_shi}）：晚景自身状态有底——精气神与自理能力不弱，"
               "是越老越稳的底子；子女与钱财另见子女、财运两条。")
    elif time_di_shi in ("墓", "绝", "胎"):
        old = (f"时柱落{time_di_shi}：晚年要提前布局——钱、房、健康、陪伴四样在中年就要安排好，"
               "不指望临时抱佛脚。")
    else:
        old = (f"时柱落{time_di_shi}：晚景平稳，无大起大落；保持手边有事做、有老友来往，"
               "就是最好的晚年。")
    item("晚年光景", old,
         f"时柱 {ch.pillars[3]}，日主在时支处{time_di_shi}地",
         "时柱为晚景宫，长生十二宫定地势",
         "《三命通会》")

    # 幸运颜色与数字／适合方位（共用喜用序列；调候优先）
    # 喜用以 ch.xj（posterXiJi：扶抑＋调候优先）为准，与喜忌条同源；
    # 粗筛公式只在 xj 为空（中和盘）时作暂估。2026-11-07 实证：囿廷盘粗筛给火金水、
    # xj 给木火、案例档定论为木火——粗筛错，故改以 xj 为准。
    if ch.xj.get("xi"):
        xi_idx = list(ch.xj["xi"])
        ji_list = list(ch.xj["ji"])
    elif level == "偏弱":
        xi_idx = [sheng_wo, day_wx]
        ji_list = [(day_wx + 2) % 5]
    elif level == "偏强":
        xi_idx = [(day_wx + 1) % 5, (day_wx + 2) % 5]
        ji_list = [sheng_wo]
    else:
        xi_idx = [order_w[0]]
        ji_list = [order_w[-1]]
    xi_idx_th = list(xi_idx)
    mb = ch.month_branch
    if mb in COLD_MONTHS and 1 not in xi_idx_th:
        xi_idx_th.insert(0, 1)
    if mb in HOT_MONTHS and 4 not in xi_idx_th:
        xi_idx_th.insert(0, 4)
    xi_names = "、".join(WX_NAMES[i] for i in xi_idx_th)
    color_map = {"木": "青、绿", "火": "红、紫", "土": "黄、棕", "金": "白、金", "水": "黑、蓝"}
    num_map = {"木": "3、8", "火": "2、7", "土": "5、0（即 10）", "金": "4、9", "水": "1、6"}
    dir_map = {"木": "东方", "火": "南方", "土": "中宫一带（及西南、东北）",
               "金": "西方", "水": "北方"}
    ji_names = "、".join(WX_NAMES[i] for i in ji_list)
    ji_colors = "；".join(color_map[WX_NAMES[i]] for i in ji_list)
    ji_dirs = "；".join(f"{WX_NAMES[i]}主{dir_map[WX_NAMES[i]]}" for i in ji_list)
    xi_colors = "；".join(f"{WX_NAMES[i]}主{color_map[WX_NAMES[i]]}" for i in xi_idx_th)
    xi_nums = "；".join(f"{WX_NAMES[i]}数 {num_map[WX_NAMES[i]]}" for i in xi_idx_th)
    item("幸运颜色与数字",
         f"日常多用这几色最合你：{xi_colors}。穿衣、手机壳、车色、家居点缀都可用，"
         f"不必全身只穿一色，点缀到位即可。数字上 {xi_nums} 与你相合，选号、楼层、车牌尾数"
         f"遇上可优先。反过来，{ji_names}是你的忌向（{ji_colors}），"
         "大面积长期使用少一些。先把层级说清：这条是民间象征层的用法——图的是提醒与心安，"
         "不是典籍断法，别为它花高价买『开运物』。",
         f"喜用五行 {xi_names}；忌向 {ji_names}（身{level}，扶抑＋调候口径，与喜忌条同源"
         f"{'；中和盘本无定忌，暂以最旺之行作过用提醒' if level == '中和' else ''}）",
         "数字出河图五行数（一六水、二七火、三八木、四九金、五十土）；颜色为五行配色通说；"
         "取用属民间象征层，标注使用",
         "《周易·系辞》")
    xi_dirs = "；".join(f"{WX_NAMES[i]}主{dir_map[WX_NAMES[i]]}" for i in xi_idx_th)
    item("适合方位",
         f"你的喜用方位：{xi_dirs}。落到生活里：求学、求职、定居选城市，先看出生地往哪个喜用方向走；"
         f"书桌与办公位朝向、床头方向，也优先朝喜用方位。忌向是{ji_dirs}，"
         "长期定居与重大发展尽量避开纯忌向。这条属流派应用层——"
         "取方位之势帮扶喜用；屋内具体的门床灶吉凶另有八宅与飞星法，在风水模块里按宅盘算，"
         "不拿这一条代替。",
         f"喜用五行 {xi_names}；日主 {ch.pillars[2]}，身{level}",
         "五行配方位（木东、火南、土中、金西、水北）为通说；以喜用定方位属流派应用层",
         "《尚书·洪范》")

    # 注意事项
    group_vals = [("官杀", _group_score(ch, ["正官", "七杀"])),
                  ("印星", _group_score(ch, ["正印", "偏印"])),
                  ("财星", _group_score(ch, ["正财", "偏财"])),
                  ("食伤", _group_score(ch, ["食神", "伤官"])),
                  ("比劫", _group_score(ch, ["比肩", "劫财"]))]
    top_group = max(group_vals, key=lambda t: t[1])[0]
    excess_text = {
        "官杀": "注意一：压力与评价是你的暗耗——忌在高压下硬扛到透支，该分出去的责任要分。",
        "印星": "注意一：想得多、做得少是你的暗耗——忌无限准备，方案定了七成就先动起来。",
        "财星": "注意一：钱与机会是你的暗耗——忌贪多求快、忌为人情破财，账要算在前面。",
        "食伤": "注意一：嘴与锋芒是你的暗耗——忌话说太满、得罪人不自知，重要的话先过夜再说。",
        "比劫": "注意一：合伙与冲动是你的暗耗——忌担保、忌共同账户，钱的事一律白纸黑字。",
    }[top_group]
    organ = {"木": "肝胆、筋与眼睛", "火": "心与血脉、神志睡眠", "土": "脾胃与肌肉",
             "金": "肺、呼吸道与皮肤", "水": "肾、泌尿与骨、耳"}
    notes = [excess_text,
             f"注意二：{weakest}弱是先天短板（{organ[weakest]}一线），这一项写进每年的固定体检单，"
             "别等有感觉了才查。"]
    near_gate = None
    for y in range(now_y, now_y + 6):
        r = _year_report(ch, y)
        if r["level"] == "关口级":
            near_gate = f"{y} 年（{r['gz']}）"
            break
    if (now_y - ch.birth_year) > 92:
        notes.append("注意三：命主属高龄／历史命例，关口年按其在世年份回看（见逐年全程页），此处不按当前年扫描。")
    elif near_gate:
        notes.append(f"注意三：最近的关口年是 {near_gate}，那年按守年过——不冒进、不做不可逆的大决定、体检提前安排。")
    else:
        notes.append("注意三：近六年逐年扫下来没有关口级年份，节奏平稳，可以按主线年放心推进大事。")
    if "桃花" in sha:
        notes.append("注意四：带桃花，人缘是双刃——已婚或有伴后，异性往来的边界要立在明处。")
    if "驿马" in sha:
        notes.append("注意四：带驿马，一生动象多——出行与交通安全是常年课题，忌疲劳驾驶、忌赶夜路。")
    item("注意事项", "".join(notes),
         f"主导十神组 {top_group}；最弱五行 {weakest}；近六年关口扫描 {near_gate or '无'}；"
         f"神煞 {'、'.join(sorted(sha))}",
         "过用之弊按主导十神取象（类象通说）；关口年按逐年四查定级；健康只给体检提醒、不落病名",
         "《子平真诠》", time_range=near_gate or "")
    # 如何化解（破局调理）
    branch_wx = {"子": 4, "丑": 2, "寅": 0, "卯": 0, "辰": 2, "巳": 1, "午": 1,
                 "未": 2, "申": 3, "酉": 3, "戌": 2, "亥": 4}
    xi_set = set(xi_idx_th)
    bu_yun, dai_yun = [], []
    for gz, st in ch.dayun:
        ben_qi = CANG_GAN[gz[1]][0]
        if wx_index_of_stem(gz[0]) in xi_set or wx_index_of_stem(ben_qi) in xi_set:
            bu_yun.append(f"{gz}运（{st}–{st + 9}）")
        elif branch_wx[gz[1]] in xi_set:
            dai_yun.append(f"{gz}运（{st}–{st + 9}）")
    # G2 时间范围：补喜用大运／借势小补／流年小补（引擎已算出的时间行，只收拢）
    hua_yrs = []
    if bu_yun:
        bu_text = (f"补得到喜用{xi_names}的大运是 {'、'.join(bu_yun[:2])}"
                   "（判据：运干或运支本气属喜用之行）——那是你命里的回血期，升学、创业、"
                   "婚嫁、置业这类大事，优先压到这些十年里办。")
    elif dai_yun:
        bu_text = (f"没有整步直补喜用{xi_names}的大运；{dai_yun[0]}只是支里带一点喜用之气，"
                   "算借势小补——大事仍以守势积累为主，不必硬等。")
    else:
        for y in range(now_y, now_y + 11):
            gz = year_ganzhi(y)
            if wx_index_of_stem(gz[0]) in xi_set:
                hua_yrs.append(f"{y}（{gz}）")
            if len(hua_yrs) >= 3:
                break
        bu_text = ("大运里没有整步直补喜用" + xi_names + "的，靠流年小补："
                   + ("近十年流年天干亦少见直补，以守势积累为主" if not hua_yrs
                      else "、".join(hua_yrs) + " 这几年天干带喜用，是借势推进的窗口") + "。")
    if bu_yun:
        hua_time_range = "、".join(bu_yun[:2])
    elif dai_yun:
        hua_time_range = dai_yun[0]
    elif hua_yrs:
        hua_time_range = "、".join(hua_yrs)
    else:
        hua_time_range = ""
    real_rules = [f"把{organ[weakest]}一线写进年度体检固定项"]
    if bi >= 3:
        real_rules.append("合伙与借贷一律先立字据再谈感情")
    if level == "偏弱" and cai >= 3:
        real_rules.append("钱不贪大、杠杆不上，先练承载再谈扩张")
    if shi >= 3:
        real_rules.append("重要表态与决定先过夜，次日再发")
    real_rules.append("关口年守三条：不冒进、不做不可逆决定、体检提前")
    hua = ("先说典籍的实话：命里的『病』，典籍只负责断出来，『药』不靠摆件求、靠岁运带来——"
           f"人能用的典籍手段只有择时进退。【时间表】{bu_text}【修身路】《了凡四训》的路子："
           "改过、积善、谦德——命数之外，日用行为能改的那一半在这条路上，与任何物品无关。"
           f"【借势路】行业、城市、方位往喜用{xi_names}靠（见事业方向、适合方位），取其势帮扶。"
           "【象征路】颜色、数字、佩饰按喜用取（见幸运颜色与数字），这是民间象征层，图提醒与心安，"
           f"别花高价买『开运物』。【现实路】真正落地的是这几条：{'；'.join(real_rules)}。")
    item("如何化解（破局调理）", hua,
         f"喜用 {xi_names}；大运序列 {' '.join(gz for gz, _ in ch.dayun)}；"
         f"最弱 {weakest}；十神计数 官杀 {guan} · 印 {yin} · 财 {cai} · 食伤 {shi} · 比劫 {bi}",
         "破局五层法（工作室调研定版）：五典病药是诊断学不是治疗学，药靠原局与岁运；"
         "典籍伦理层出《了凡四训》；方位行业为流派应用层；颜色数字佩饰为民间象征层——"
         "五层分开标注，不混卖",
         "《了凡四训》", time_range=hua_time_range)

    # 行业赛道深断
    if guan >= 2 and yin >= 2:
        industry = "官印理会格：平台赋能型。极适合在公职管理、大型企事业单位、政策法规、医疗教育等体制与严规平台立身，以平台名分成就个人名声。"
    elif shi >= 2 and cai >= 2:
        industry = "食伤生财格：专业变现型。靠核心技术、表达创作、产品研发、独立手艺或非标市场机会变现，宜做领域专家或创作者，不喜条框束缚。"
    elif cai >= 3:
        industry = "财星成势格：商务运营型。极度适合供应链管理、贸易流通、资产配置、现金流运营等商务核心岗位，对数字与实效敏感。"
    else:
        industry = "综合平衡型：业务骨干路线。适合在专业技术与协调管理交叉的复合岗位发展，凭口碑与作品逐级晋升。"
    item("行业赛道深断", industry,
         f"日主 {ch.pillars[2]}，官杀 {guan} · 印 {yin} · 财 {cai} · 食伤 {shi}，"
         f"最强五行 {WX_NAMES[order_w[-1]]}",
         "何知其人贵，官星有理会；何知其人富，财气通门户。十神配置定赛道形态",
         "《滴天髓》")

    # 财富量级蓄水池
    # 注：Swift 原文此处以母星根气（motherR.rootIdx）作通门户检验的第三条件，原样移植。
    is_tong_men = shi >= 1 and cai >= 1 and len(mother_r[1]) >= 1
    ku_name = {"木": "未", "火": "戌", "土": "辰", "金": "丑", "水": "辰"}[WX_NAMES[day_wx]]
    ku_count = sum(1 for p in ch.pillars if p.endswith(ku_name))
    if is_tong_men:
        wealth_mech = "财气通门户：食伤透出生财、财星在局且本气通根，财富量级上限高。赚钱靠通道顺畅，属于源源不断型。"
    else:
        wealth_mech = "财星蓄势：虽未成典型财气通门户大格，但财星隐于原局；致富通道侧重大运与流年的引动，大运补财时爆发力强。"
    if ku_count > 0:
        wealth_mech += " 财库有根：能赚亦能守，具备极佳的储蓄与资产沉淀能力；逢冲开财库之年常有大笔现金流变动与置业契机。"
    else:
        wealth_mech += " 钱财以周转流通为主，建议养成固定资产定投习惯，以房产或强制储蓄充当人造蓄水池。"
    item("财富量级蓄水池", wealth_mech,
         f"财星 {cai} 处，{WX_NAMES[day_wx]}库为「{ku_name}」（局见 {ku_count} 处），"
         f"通门户检验 {'达成' if is_tong_men else '未成'}",
         "论财气通门户；墓库论：财有库，发则能存；库逢冲开，应在聚散",
         "《滴天髓》")

    # 六亲情境深读
    if 1 in mother_r[1] or "正印" in tou_set or "偏印" in tou_set:
        qing_jing = ("印星贴身且有根气：长辈缘分与情义极深，家族向心力强。即便年少因求学、工作与父母"
                    "聚少离多（境遇层），内心依然孝敬亲近（情义层），遇大事能得长辈精神托举。")
    else:
        qing_jing = ("印星偏弱或居于支下：早年离家自立之象明显，长辈助力有限，全凭自身拼搏立身；"
                    "六亲交往宜相敬如宾、保持独立边界，不过度依赖长辈资源。")
    item("六亲情境深读", qing_jing,
         f"父母宫月柱 {ch.pillars[1]}，印星 {yin} 处（根在 "
         + "、".join(PILLAR_SHORT[i] for i in mother_r[1]) + "支）",
         "六亲缘分分『情、境』两层——境遇看星弱宫位，情意看印星贴身与气势流通"
         "（回测纪律）",
         "《渊海子平》")
    return out


# ---------------------------------------------------------------------------
# 对外入口
# ---------------------------------------------------------------------------
# G2 现实建议：与 App InterpretEngine.guideHint() 同口径——风险类维取
# 「如何化解（破局调理）」结论，其余取「注意事项」结论；核心总纲 5 条在
# App UI 层无此行，analyze() 中留空。只复用已生成的结论原文，不新编。
_CORE_TITLES = {"命局风景", "月令格局（候选）", "喜忌（扶抑初判）", "十神看点", "岁运要点"}
_RISK_TITLES = {"财运形态", "婚姻感情", "子女缘分", "健康倾向", "工作形态",
                "事业方向", "置业田宅", "中老年守年", "晚年光景", "兄弟姐妹"}


def _guide_hint(raw_items, title):
    def _text(t):
        for it in raw_items:
            if it["title"] == t:
                return it.get("conclusion_text", "")
        return ""
    if title == "注意事项":
        return _text("如何化解（破局调理）")
    if title == "如何化解（破局调理）":
        return _text("注意事项")
    if title in _RISK_TITLES:
        return _text("如何化解（破局调理）")
    return _text("注意事项")


def analyze(chart):
    """八字详批主入口。

    返回 {"wuxing": {木/火/土/金/水: float 百分比},
            "xiji": {"xi": [五行名], "ji": [五行名], "level": str,
                     "tongDang": str（如 "52%"）, "tiaoHou": str},
            "shensha": {"年柱": [...], "月柱": [...], "日柱": [...], "时柱": [...]},
            "items": [{"id": "01".."30", "title", "conclusion",
                       "facts", "source", "mechanism", "confidence",
                       "time_range", "advice"}]}（5＋25＝30，十神看点为条件项）。
    G2 四键只在有值时写出（空值省略，与 App nil 字段同口径）；confidence 本批
    恒空不写出，标签待 G5 填。
    五行计法：天干各 1，藏干本气 1／中气 0.5／余气 0.3，归一化 ×100
    （BaziTables.wuxingPercents）。
    """
    ch = _Chart(chart)
    cnt = _counts(ch)
    wuxing = {WX_NAMES[i]: round(ch.wuxing[i], 1) for i in range(5)}
    xj = ch.xj
    hit = TIAO_HOU_TABLE.get(ch.day_stem, {}).get(ch.month_branch)
    if hit is not None:
        tiao_hou_text = ("、".join(WX_NAMES[i] for i in xj["tiaoHou"])
                         + f"（查表：{hit}）")
    elif ch.month_branch in COLD_MONTHS:
        tiao_hou_text = "火（寒热粗筛）"
    elif ch.month_branch in HOT_MONTHS:
        tiao_hou_text = "水（寒热粗筛）"
    else:
        tiao_hou_text = "无（未入精选查表，且非寒月／热月）"
    xiji = {"xi": [WX_NAMES[i] for i in xj["xi"]],
            "ji": [WX_NAMES[i] for i in xj["ji"]],
            "level": xj["level"],
            "tongDang": f"{xj['tongDang']:.0f}%",
            "tiaoHou": tiao_hou_text}
    sha_lists = shen_sha(ch.pillars, ch.day_stem)
    shensha = {PILLAR_NAMES[i]: sha_lists[i] for i in range(4)}
    raw_items = _core_items(ch, cnt)
    dims, ctx = _dimensions(ch, cnt)
    raw_items.extend(dims)
    raw_items.extend(_dimensions_tail(ch, cnt, ctx))
    items = []
    for i, it in enumerate(raw_items, start=1):
        title = it["title"]
        # G2 六段结构字段：作用机制取本条 rule 文本（与 App links「根据」／「法则」
        # 同源；命局风景／十神看点在 App 侧只有「口径」链、无机制，此处同口径留空）；
        # 可信程度本批留空待 G5；时间范围为引擎已算出的窗口；现实建议复用 guideHint。
        # 发射规则：四键只在有值时写出（空值省略，与 App nil 字段同口径；亦使
        # insight_models round-trip 在五键旧 fixture 下仍等价）。
        mechanism = it["rule"] if title not in ("命局风景", "十神看点") else ""
        advice = "" if title in _CORE_TITLES else _guide_hint(raw_items, title)
        item = {"id": f"{i:02d}", "title": title,
                "conclusion": it["conclusion"], "facts": it["facts"],
                "source": it["source"]}
        if mechanism:
            item["mechanism"] = mechanism
        if it.get("time_range"):
            item["time_range"] = it["time_range"]
        if advice:
            item["advice"] = advice
        items.append(item)
    return {"wuxing": wuxing, "xiji": xiji, "shensha": shensha, "items": items}


def yearly_detail(chart, year):
    """指定年份流年分析；YearEngine.report 四查＋大运喜忌称重。

    返回 {"year": int, "ganzhi": str, "liunian_shishen": str, "dayun": str,
            "verdict": str, "checks": {"事业": str, "财运": str, "健康": str,
            "感情": str}}。年份为纯数字 int，不用千分位逗号。
    """
    ch = _Chart(chart)
    year = int(year)
    r = _year_report(ch, year)
    gz = r["gz"]
    di = r["dayun_index"]
    if di is not None:
        dgz = ch.dayun[di][0]
        dss = shi_shen(ch.day_stem, dgz[0])
        dayun_text = f"{dgz}运（{dss}，喜忌{dayun_mark(ch.xj, dgz, ch.day_stem)}）"
        dayun_m = dayun_mark(ch.xj, dgz, ch.day_stem)
    else:
        dayun_text = "未起运（童限）" if year < ch.qiyun_year else "已出所排大运范围"
        dayun_m = "中性"
    guide = {"关口级": "守年：不冒进、不做不可逆的大决定、体检与作息提前安排。",
             "主线": "主线年：宜主动推进大事，先定方案再动手，尽量年内办完。",
             "参考": "小步推进：顺引动的那条线小幅推进，试错成本控制在可承受范围内。",
             "平年": "平年：按大运背景积累本事、钱与健康，把爆发留给主线年。"}[r["level"]]
    verdict = f"{r['level']}：{''.join(r['lines'])} {guide}"
    # 四查：事业／财运／健康／感情（均由本年四查结果＋原局事实推导）
    stem_ss = r["stem_ss"]
    hits = r["hits"]
    day_hit = next((h for h in hits if h[0] == 2), None)
    # 事业：流年干十神＋大运＋月柱（平台）／日柱引动
    career = f"流年干{stem_ss}：主{_SS_TEXT.get(stem_ss, '')}；现行大运{dayun_text}。"
    if hits:
        top = hits[0]
        career += f"最强引动为流年{top[3]}支{top[1]}原局{_PALACES[top[0]]}。"
    else:
        career += "本年无强引动，按大运背景过日子，不必强求变化。"
    # 财运：财星／比劫夺财／冲财库
    ku_branch = CAI_KU_BRANCH[ch.day_wx]
    cai_bits = []
    if stem_ss in ("正财", "偏财"):
        cai_bits.append(f"流年干为{stem_ss}，财星当值")
    if stem_ss in ("比肩", "劫财"):
        cai_bits.append("流年干比劫夺财，钱财进出大，忌借贷担保")
    if any(h[3] == ku_branch and h[1] == "冲" for h in hits):
        cai_bits.append(f"流年支冲财库{ku_branch}，财动大、进出都猛")
    if dayun_m == "喜":
        cai_bits.append("大运喜用当令，宜进取")
    elif dayun_m == "忌":
        cai_bits.append("大运忌神当道，宜守成")
    wealth = "；".join(cai_bits) if cai_bits else "本年财星未直接引动，按大运背景与正业收入看，平稳为上。"
    # 健康：最弱五行＋日支引动＋忌运防范（只给部位倾向，不落病名）
    organ = {"木": "肝胆、筋与眼睛", "火": "心与血脉、神志睡眠", "土": "脾胃与肌肉",
             "金": "肺、呼吸道与皮肤", "水": "肾、泌尿与骨、耳"}
    order_w = sorted(range(5), key=lambda i: ch.wuxing[i])
    weakest = WX_NAMES[order_w[0]]
    health_bits = [f"先天最弱{weakest}（{organ[weakest]}一线）仍是保养重点"]
    if day_hit is not None and day_hit[1] in ("冲", "刑"):
        health_bits.append(f"流年{day_hit[1]}日支，身体、行程一线先有动象，作息与体检提前安排")
    if dayun_m == "忌":
        health_bits.append("忌神当令之运，慢性消耗要提前安排")
    health = "；".join(health_bits) + "。"
    # 感情：配偶星引动／日支合冲
    spouse_names = (["正财", "偏财"] if ch.gender == "M" else ["正官", "七杀"])
    love_bits = []
    if stem_ss in spouse_names:
        love_bits.append(f"流年干为{stem_ss}，配偶星透出，婚缘易动")
    branch_ben_ss = shi_shen(ch.day_stem, CANG_GAN[gz[1]][0])
    if branch_ben_ss in spouse_names:
        love_bits.append(f"流年支本气为{branch_ben_ss}，配偶星入支，婚缘易动")
    if day_hit is not None and day_hit[1] == "合":
        love_bits.append("流年支合日支，牵合之象，多应关系靠近、意向达成")
    if day_hit is not None and day_hit[1] == "冲":
        love_bits.append("流年支冲日支，关系一线先动，宜主动沟通、忌冷战积压")
    love = "；".join(love_bits) if love_bits else "本年配偶星与夫妻宫无直接引动，感情按日常节奏过。"
    return {"year": year, "ganzhi": gz, "liunian_shishen": stem_ss,
            "dayun": dayun_text, "verdict": verdict,
            "checks": {"事业": career, "财运": wealth, "健康": health, "感情": love}}


def zeji_filter(chart, days):
    """择吉过滤；AlmanacModule.swift AlmanacView 冲／合判式＋
    BaziTables.sanHeGroups 三合。

    输入 [{"date": "YYYY-MM-DD", "ganzhi": str, "day_branch": str,
           "day_stem": str}]；输出仅保留未被冲克的日子，每项原字段＋
    {"isSpecial": bool, "reason": str}。
    剔除：流日支冲命主日支，或冲命主年支（注明原因）。
    专属大吉日：日干支五行等于喜用或生喜用，或流日支与日支六合／三合
    （三合此处按任务口径取同组半合；Swift 成局须三支齐全＋中神在列，
    见 BaziTables.pillarRelations，单日支＋流日支两支不成完整三合局）。
    """
    ch = _Chart(chart)
    xi = set(ch.xj["xi"])
    # 生喜用者：生 xi 之行
    sheng_xi = {(w + 4) % 5 for w in xi}
    out = []
    for d in days:
        if not isinstance(d, dict):
            continue
        gz = d.get("ganzhi") or ""
        day_stem = d.get("day_stem") or (gz[0] if len(gz) >= 1 else "")
        day_branch = d.get("day_branch") or (gz[1] if len(gz) >= 2 else "")
        if not day_stem or not day_branch:
            continue
        if CLASH.get(ch.day_branch) == day_branch:
            continue  # 冲克日剔除：冲日支
        if CLASH.get(ch.year_branch) == day_branch:
            continue  # 冲克日剔除：冲年支
        reasons = []
        stem_wx = wx_index_of_stem(day_stem)
        branch_wx = wx_index_of_branch_benqi(day_branch)
        if stem_wx in xi and branch_wx in xi:
            reasons.append(f"日干五行{WX_NAMES[stem_wx]}与日支五行{WX_NAMES[branch_wx]}皆为喜用")
        elif stem_wx in xi:
            reasons.append(f"日干五行{WX_NAMES[stem_wx]}为喜用")
        elif branch_wx in xi:
            reasons.append(f"日支五行{WX_NAMES[branch_wx]}为喜用")
        if stem_wx in sheng_xi or branch_wx in sheng_xi:
            reasons.append("日干支五行生喜用")
        if LIUHE.get(ch.day_branch) == day_branch:
            reasons.append("流日支与日支六合")
        elif any(ch.day_branch in g["members"] and day_branch in g["members"]
                 for g in SANHE_GROUPS):
            reasons.append("流日支与日支三合（同组半合）")
        is_special = bool(reasons)
        item = dict(d)
        item["isSpecial"] = is_special
        item["reason"] = ("专属大吉日：" + "、".join(reasons) if is_special
                          else "无冲克，可用（非专属大吉日）")
        out.append(item)
    return out


# ---------------------------------------------------------------------------
# 未移植的 Swift 规则（无据未列）
# ---------------------------------------------------------------------------
# 1. InterpretModule.swift InterpretView / VerifyStore（验真打标、朗读、术语气泡、
#    分类胶囊）：纯 UI 层，无规则可移植。
# 2. InterpretEngine.nextThreeYears()：与 yearly_detail() 同源（YearEngine＋
#    dayunMark），未另作入口；逐年逻辑已由 yearly_detail() 覆盖。
# 3. InterpretEngine.yunHint()／guideHint()：三段式中的【岁运引动】【现实避坑指南】
#    行——其内容为对已生成 items 的复用拼接（结论复用，非独立规则），本模块
#    的 conclusion 三段已含盘面事实与法则，未另设入口。
# 4. BaziModule.swift BaziEngine.paipan()／TrueSolarTime.swift 真太阳时校正／
#    BaziEngine.sili() 人元司令：排盘层，输入已是 paipan.py 成盘，不重复移植；
#    月令司令字段随 paipan.py 输出原样透传，不在本模块重算。
# 5. BaziModule.swift pillarRelations() 点柱／下钻大运流年动态高亮、chongNote
#    白话要旨：交互高亮层，关系判定本身已由 relationFull／clash_maps() 覆盖，
#    文案未逐字移植（高亮文案属 UI 层）。
# 6. InterpretModule.swift dimensions() 中“历史命例／高龄”以外的寿元断法：
#    Swift 明确“寿元专用断法须多类条件同现，不在 App 层冒充”，本模块同样不写。
# 7. 六亲生死类断语：YearlyModule.swift 对齐稿二条 App 层硬禁，本模块不写。
# 8. InterpretEngine.interpret() 第 4 条总纲标题：Swift coreTitles 集写作
#    “十神分布”，但 interpret() 实际产出标题为“十神看点”；本模块取实际产出
#    标题“十神看点”，特此注明。
# 9. dimensions() “财富量级蓄水池”通门户检验第三条件：Swift 原文取母星根气
#    （motherR.rootIdx），疑似笔误但无他处可证，本模块原样移植并在该处注释注明。
