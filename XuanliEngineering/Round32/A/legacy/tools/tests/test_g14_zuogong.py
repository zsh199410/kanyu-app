#!/usr/bin/env python3
"""G14 多流派对照 · 预注册测试（协议 v1.2）。

运行：~/workspace/kanyu-web/.venv/bin/python ~/workspace/kanyu-web/tools/tests/test_g14_zuogong.py
只用预注册测试数据（tools/tests/g14_preregistered.json），不含真实出生月日时。

依据《G14-预注册协议-2026-11-09.md》：
- §二：12 例预注册测试集（答案键见 g14_preregistered.json）。
- §四 R8：评分口径（全中/半中/不中，人身封顶 0.5，阴性计分）。
- §四 R9：通过阈值（a–e）。

隔离纪律：本文件读答案键打分；引擎模块 app/zuogong.py 不读答案键
（本文件以静态检查守门：源码不含 g14_preregistered、不做文件 I/O）。

阈值 verdict 处理：本测试断言精确计数与结构（12 例、30 条、逐例得分），
阈值 (a)–(e) 的通过/未通过以报告形式打印（main 末尾），由主代理按协议
裁决是否升版——不断言阈值本身，避免一次回测结论把回归套件染红；
阈值判定逻辑本身以固定 synthetic 输入断言（见 main 内 D 节）。
"""

import json
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "app"))

import zuogong  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
PREREG_PATH = os.path.join(HERE, "g14_preregistered.json")
ZUOGONG_SRC = os.path.join(HERE, "..", "..", "app", "zuogong.py")

passed = []


def check(name, cond):
    if cond:
        passed.append(name)
    else:
        print("FAIL: %s" % name)


# R8：半中——事件类相关（对称；婚/子女无相关类，须精确命中）
RELATED = {
    frozenset({"学业/声名", "事业/名声"}),
    frozenset({"事业/名声", "体制/名分"}),
    frozenset({"事业/名声", "变动/迁徙"}),
    frozenset({"财", "事业/名声"}),
    frozenset({"人身", "破耗"}),
    frozenset({"人身", "暗损"}),
    frozenset({"破耗", "暗损"}),
}

# R8 阴性例：误报口径——六类事件类（人身≈丧，计入误报；破耗/暗损不计）
SIX_CLASSES = {"婚", "子女", "学业/声名", "财", "事业/名声", "体制/名分", "变动/迁徙", "人身"}


def _related(a, b):
    return a != b and frozenset({a, b}) in RELATED


def load_preregistered():
    with open(PREREG_PATH, encoding="utf-8") as f:
        return json.load(f)


def case_to_chart(case):
    """测试数据 → paipan 风格 chart dict（只含四柱＋大运＋出生年份，不含出生月日时）。"""
    return {
        "四柱": {"年柱": case["pillars"][0], "月柱": case["pillars"][1],
                 "日柱": case["pillars"][2], "时柱": case["pillars"][3]},
        "日主": case["day_master"],
        "birth_year": case["birth_year"],
        "qiyun_year": case["qiyun_year"],
        "大运": [{"干支": gz, "起年": start} for gz, start in case["dayun"]],
        "gender": case["gender"],
    }


def score_judgment(judgment, facts, case_type, used_facts):
    """R8 单条打分。facts 为该例答案键事实列表；used_facts 为已消耗事实下标集合。"""
    ec = judgment["event_class"]
    person = judgment["person"]
    year = judgment["year"]
    if case_type == "negative":
        if ec in SIX_CLASSES:
            return 0.0  # 误报
        if ec == "守年/平年":
            return 1.0  # 正确否定
        return 0.5  # 破耗/暗损：未误报六类，但未明确否定
    if case_type == "pending":
        return None
    # positive
    score = 0.0
    for idx, fact in enumerate(facts):
        if idx in used_facts:
            continue
        if year != fact["year"] or person != fact["person"]:
            continue
        if ec == fact["event_class"]:
            # 人身灾厄类封顶 0.5（协议 R8）
            score = 0.5 if fact["event_class"] == "人身" else 1.0
            used_facts.add(idx)
            break
        if _related(ec, fact["event_class"]):
            score = 0.5
            used_facts.add(idx)
            break
    # R6 落实度：半落实的判断降半级（全中→半中）；不落实的判断不降级（J3 穿破判断本身）
    if judgment.get("luoshi") == "半落实":
        score = min(score, 0.5)
    return score


def score_case(judgments, case):
    """R8 单例打分：返回 {scores, total}。pending 例返回 None。"""
    if case["type"] == "pending":
        return None
    used = set()
    scores = [score_judgment(j, case["facts"], case["type"], used) for j in judgments]
    return {"scores": scores, "total": sum(scores)}


def check_threshold(results):
    """R9 通过阈值判定。results 为 score_all() 的返回。返回 {passed, conditions}。"""
    zg = results["zuogong"]
    ct = results["control"]
    conds = {}
    # (a) 做功组归一化率 > 对照组
    conds["a_rate"] = zg["rate"] > ct["rate"]
    # (b) 特异性：非人身类判断全中率 ≥ 50%（v1.1：分母分子均排除守年/平年）
    non_person = [s for j, s in zip(results["zuogong_judgments"], results["zuogong_scores"])
                  if j["event_class"] not in ("人身", "守年/平年")]
    full = [s for s in non_person if s == 1.0]
    conds["b_specificity"] = len(non_person) > 0 and len(full) / len(non_person) >= 0.5
    conds["b_detail"] = (len(full), len(non_person))
    # (c) 阴性误报 ≤ 3/9：3 例阴性年 × 3 条判断中误报六类事件者 ≤ 3 条
    neg_flat = []
    for case_id in results["negative_ids"]:
        neg_flat.extend(results["per_case"][case_id]["zuogong"]["scores"])
    conds["c_negative"] = sum(1 for s in neg_flat if s == 0.0) <= 3
    conds["c_detail"] = (sum(1 for s in neg_flat if s == 0.0), len(neg_flat))
    # (d) 冲突实例 ≥ 1（协议 §五：冲突-01 史量才、冲突-02 谭延闿，已裁决）
    conds["d_conflicts"] = len(results["conflicts_documented"]) >= 1
    # (e) 样本量说明（非断言，报告用）
    conds["e_n"] = (len(results["scored_ids"]), len(results["zuogong_scores"]))
    conds["passed"] = all([conds["a_rate"], conds["b_specificity"],
                           conds["c_negative"], conds["d_conflicts"]])
    return conds


def score_all():
    """12 例实跑＋双组打分。返回汇总 dict（不含答案键原文，只含分数与判断）。"""
    data = load_preregistered()
    cases = data["cases"]
    scored_ids = []
    negative_ids = []
    per_case = {}
    zg_judgments = []
    zg_scores = []
    ct_judgments = []
    ct_scores = []
    for case in cases:
        chart = case_to_chart(case)
        year = case["target_year"]
        run = zuogong.run_case(chart, year)
        entry = {
            "id": case["id"],
            "person": case["person"],
            "type": case["type"],
            "target_year": year,
            "main_chain": (run["main_chain"]["kind"] if run["main_chain"] else None),
            "zuogong": None,
            "control": None,
        }
        if case["type"] == "pending":
            entry["zuogong"] = {"scores": None, "total": None}
            entry["control"] = {"scores": None, "total": None}
        elif case["id"] == "G14-03":
            # 降权例：单独计分，不计入阈值分子分母
            entry["zuogong"] = score_case(run["zuogong"], case)
            entry["control"] = score_case(run["control"], case)
        else:
            scored_ids.append(case["id"])
            if case["type"] == "negative":
                negative_ids.append(case["id"])
            entry["zuogong"] = score_case(run["zuogong"], case)
            entry["control"] = score_case(run["control"], case)
            zg_judgments.extend(run["zuogong"])
            zg_scores.extend(entry["zuogong"]["scores"])
            ct_judgments.extend(run["control"])
            ct_scores.extend(entry["control"]["scores"])
        per_case[case["id"]] = entry
    n_scored = len(zg_scores)
    return {
        "scored_ids": scored_ids,
        "negative_ids": negative_ids,
        "per_case": per_case,
        "zuogong_judgments": zg_judgments,
        "zuogong_scores": zg_scores,
        "control_judgments": ct_judgments,
        "control_scores": ct_scores,
        "zuogong": {"total": sum(zg_scores), "n": n_scored,
                    "rate": sum(zg_scores) / n_scored if n_scored else 0.0},
        "control": {"total": sum(ct_scores), "n": n_scored,
                    "rate": sum(ct_scores) / n_scored if n_scored else 0.0},
        # 协议 §五已裁决的冲突实例（G14-01/02）
        "conflicts_documented": [
            {"id": "冲突-01", "case": "G14-01", "person": "史量才",
             "zuogong": "食伤制杀", "item07": "官印相生", "verdict": "徐注＋做功层胜"},
            {"id": "冲突-02", "case": "G14-02", "person": "谭延闿",
             "zuogong": "食神制杀", "item07": "食伤生财", "verdict": "徐注＋做功层胜"},
        ],
    }


def main():
    # A. 预注册名单精确计数
    data = load_preregistered()
    check("规则版本 v1.2", zuogong.RULES_VERSION == "1.2")
    check("数据版本 1.0（12 例与答案键未动）", data["version"] == "1.0")
    check("协议文件名", data["protocol"] == "G14-预注册协议-2026-11-09.md")
    cases = data["cases"]
    check("12 例", len(cases) == 12)
    check("编号连续 G14-01…G14-12",
          [c["id"] for c in cases] == ["G14-%02d" % i for i in range(1, 13)])
    check("阴性 3 例", sum(1 for c in cases if c["type"] == "negative") == 3)
    check("阳性 8 例", sum(1 for c in cases if c["type"] == "positive") == 8)
    check("前瞻 1 例", sum(1 for c in cases if c["type"] == "pending") == 1)
    check("婚/子女/学业/财 5 例",
          sum(1 for c in cases if c["event_class"] in ("婚", "子女", "学业/声名", "财")) == 5)
    for c in cases:
        check("%s 四柱 4 柱" % c["id"], len(c["pillars"]) == 4)
        check("%s 大运 ≥8 步" % c["id"], len(c["dayun"]) >= 8)
        check("%s 不存出生月日时" % c["id"],
              "birth_datetime" not in c and "born" not in c and "birthday" not in c)
    g03 = next(c for c in cases if c["id"] == "G14-03")
    check("G14-03 降权标注", "降权" in g03["note"])
    g12 = next(c for c in cases if c["id"] == "G14-12")
    check("G14-12 前瞻待定", g12["type"] == "pending" and "pending_key" in g12 and g12["facts"] == [])

    # B. 隔离纪律：引擎模块不读答案键
    with open(ZUOGONG_SRC, encoding="utf-8") as f:
        src = f.read()
    check("引擎源码不含答案键路径", "g14_preregistered" not in src)
    check("引擎不 import json", "import json" not in src)
    check("引擎不做文件 I/O", "open(" not in src)

    # C. 功链判定：6 张已知盘的主功链（手算＋spike 交叉核对）
    expected = {
        "史量才": "食伤制杀",
        "谭延闿": "食伤制杀",
        "杨杏佛": "食伤生财",
        "毛泽东": "化用",
        "蒋介石": "印制食伤",
        "爱因斯坦": "印制食伤",
        "周囿廷": "食伤制杀",
    }
    seen = {}
    for case in cases:
        chart = case_to_chart(case)
        pillars, day_stem, _, _ = zuogong._chart_parts(chart)
        main, _, _ = zuogong.main_chain(pillars, day_stem)
        seen[case["person"]] = main["kind"] if main else None
    for person, kind in expected.items():
        check("%s 主功链 %s" % (person, kind), seen[person] == kind)
    data_cases = {c["person"]: c for c in cases}
    for person, item07 in (("史量才", "官印相生"), ("谭延闿", "食伤生财")):
        chart = case_to_chart(data_cases[person])
        check("%s item 07 分流 %s（冲突核对）" % (person, item07),
              zuogong._item07_branch(chart) == item07)

    # D. 阈值判定逻辑本身（固定 synthetic 输入）
    fake = {
        "scored_ids": ["X1", "X2"],
        "negative_ids": ["X2"],
        "per_case": {"X2": {"zuogong": {"scores": [1.0, 1.0, 0.5]}}},
        "zuogong_judgments": [
            {"event_class": "婚"}, {"event_class": "子女"}, {"event_class": "守年/平年"}],
        "zuogong_scores": [1.0, 1.0, 0.5],
        "control_judgments": [],
        "control_scores": [0.0, 0.0, 0.0],
        "zuogong": {"total": 2.5, "n": 3, "rate": 2.5 / 3},
        "control": {"total": 0.0, "n": 3, "rate": 0.0},
        "conflicts_documented": [{"id": "冲突-01"}],
    }
    conds = check_threshold(fake)
    check("阈值逻辑 (a) 做功>对照", conds["a_rate"] is True)
    check("阈值逻辑 (b) 特异性", conds["b_specificity"] is True)
    check("阈值逻辑 (c) 阴性误报", conds["c_negative"] is True)
    check("阈值逻辑 (d) 冲突 ≥1", conds["d_conflicts"] is True)
    check("阈值逻辑全部通过", conds["passed"] is True)
    # D2. (b) v1.1 排除守年/平年：同一组输入，v1.0 口径会算 2/3 通过，
    # v1.1 口径只计主张具体事件的判断（婚 0.0），0/1 不通过。
    fake2 = dict(fake)
    fake2["zuogong_judgments"] = [
        {"event_class": "婚"}, {"event_class": "守年/平年"}, {"event_class": "守年/平年"}]
    fake2["zuogong_scores"] = [0.0, 1.0, 1.0]
    conds2 = check_threshold(fake2)
    check("阈值逻辑 (b) v1.1 排除守年/平年（0/1 不通过）",
          conds2["b_specificity"] is False)
    check("阈值逻辑 (b) v1.1 排除后分母为 1", conds2["b_detail"] == (0, 1))

    # E. 12 例实跑：判断形状与精确计数
    results = score_all()
    check("10 例可评分", len(results["scored_ids"]) == 10)
    check("做功组 30 条", len(results["zuogong_scores"]) == 30)
    check("对照组 30 条", len(results["control_scores"]) == 30)
    check("阴性 3 例", len(results["negative_ids"]) == 3)
    check("G14-03 降权例单独有分",
          results["per_case"]["G14-03"]["zuogong"]["total"] is not None)
    check("G14-12 前瞻例不计分",
          results["per_case"]["G14-12"]["zuogong"]["total"] is None)
    for case in cases:
        chart = case_to_chart(case)
        run = zuogong.run_case(chart, case["target_year"])
        for group in ("zuogong", "control"):
            js = run[group]
            check("%s %s 3 条判断" % (case["id"], group), len(js) == 3)
            for j in js:
                check("%s %s 判断字段齐全" % (case["id"], group),
                      set(j) >= {"event_class", "person", "year", "basis", "luoshi", "source"}
                      and j["year"] == case["target_year"]
                      and j["luoshi"] in ("落实", "半落实", "不落实")
                      and j["source"] == group)

    # G. v1.2 规则单元检查
    # G1 穿破去重＋落实度加权：12 例逐年扫描的 po 无重复（关系，来源，目标）键；
    # po_score 与 luoshi 须与加权口径一致（直冲日支/功神的穿/冲/刑 2 分，其他 1 分）
    for case in cases:
        chart = case_to_chart(case)
        pillars, day_stem, dayun, qiyun_year = zuogong._chart_parts(chart)
        main, _, _ = zuogong.main_chain(pillars, day_stem)
        if main is None:
            continue
        trig = zuogong.year_triggers(pillars, day_stem, dayun, qiyun_year,
                                     case["target_year"], main)
        keys = [(p["kind"], p["src"], p["tgt"]) for p in trig["po"]]
        check("%s 穿破信号去重" % case["id"], len(keys) == len(set(keys)))
        hard = [p for p in trig["po"] if p["kind"] in ("穿", "冲", "刑")
                and p["target"] in ("日支", "功神")]
        score = 2 * len(hard) + (len(trig["po"]) - len(hard))
        check("%s 落实度加权分 %d" % (case["id"], score),
              trig["po_score"] == score)
        expect = "落实" if score == 0 else ("半落实" if score <= 2 else "不落实")
        check("%s 落实度 %s" % (case["id"], expect), trig["luoshi"] == expect)
    # G2 J3 分级（合成信号）
    def _po(kind, target):
        return {"kind": kind, "target": target, "src": "午", "tgt": "子",
                "description": "合成"}
    check("J3 无信号→守年", zuogong._j3_classify([]) == "守年/平年")
    check("J3 单信号冲用神→破耗",
          zuogong._j3_classify([_po("冲", "用神")]) == "破耗")
    check("J3 单信号冲日支→破耗（不足 2 条）",
          zuogong._j3_classify([_po("冲", "日支")]) == "破耗")
    check("J3 日支冲＋他信号→人身",
          zuogong._j3_classify([_po("冲", "日支"), _po("刑", "用神")]) == "人身")
    check("J3 功神穿＋财党杀→人身",
          zuogong._j3_classify([_po("穿", "功神"), _po("财党杀", "用神")]) == "人身")
    check("J3 两非硬信号→破耗",
          zuogong._j3_classify([_po("财党杀", "用神"), _po("劫争财", "用神")]) == "破耗")
    # G3 J2 门槛 helper（v1.2 修正⑤⑥⑦；修正③作废）
    fake_chain = {"gong_stem": "甲", "yong_stem": "癸",
                  "gong_shen": "正官", "yong_shen": "七杀"}
    check("J2 门槛(a) 十神相同通过",
          zuogong._j2_gate_a("庚", "正官", fake_chain) is True)  # 流年干十神==功神十神
    check("J2 门槛(a) 流年干生功神干通过",
          zuogong._j2_gate_a("壬", "正财", fake_chain) is True)  # 壬水生甲木
    check("J2 门槛(a) 流年干克用神干通过",
          zuogong._j2_gate_a("戊", "正财", fake_chain) is True)  # 戊土克癸水
    check("J2 门槛(a) 无匹配不通过",
          zuogong._j2_gate_a("乙", "比肩", fake_chain) is False)  # 乙既非正官/七杀，又不生克甲/癸
    pillars_b = ["甲子", "乙子", "丙子", "丁子"]  # 日支/时支全为子（合成）
    check("J2 门槛(b) 宫位引动通过",
          zuogong._j2_gate_b("午", pillars_b) == [("日支", "冲"), ("时支", "冲")])  # 午冲子
    check("J2 门槛(b) 无宫位引动",
          zuogong._j2_gate_b("辰", pillars_b) == [])  # 辰与子无合/冲/刑/穿
    check("J2 补充表 食伤透干＋时柱→子女",
          zuogong._palace_event("食神", True, [("时支", "冲")]) == ("子女", "子女"))
    check("J2 补充表 合/冲日支→婚",
          zuogong._palace_event("正官", True, [("日支", "冲")]) == ("婚", "配偶"))
    check("J2 补充表 财透干＋日支→婚",
          zuogong._palace_event("正财", True, [("日支", "穿")]) == ("婚", "配偶"))
    check("J2 补充表 非透干不适用",
          zuogong._palace_event("食神", False, [("时支", "冲")]) is None)
    check("J2 补充表 印星无映射",
          zuogong._palace_event("正印", True, [("时支", "穿")]) is None)

    # F. 打印逐例得分与阈值 verdict（报告，不作断言）
    conds = check_threshold(results)
    print("\n[G14 预注册 v1.2 实跑（旧集回归对照）]")
    for cid in ["G14-%02d" % i for i in range(1, 13)]:
        e = results["per_case"][cid]
        tag = ""
        if cid == "G14-03":
            tag = "（降权，单独列）"
        if cid == "G14-12":
            tag = "（前瞻待到期，不计分）"
        print("  %s %s %s：做功 %s / 对照 %s %s" % (
            cid, e["person"], e["type"], e["zuogong"]["total"], e["control"]["total"], tag))
    print("  做功组：%.1f/30（%.1f%%）；对照组：%.1f/30（%.1f%%）" % (
        results["zuogong"]["total"], results["zuogong"]["rate"] * 100,
        results["control"]["total"], results["control"]["rate"] * 100))
    print("  阈值：(a)做功>对照 %s；(b)特异性 %s（全中 %d/%d）；"
          "(c)阴性误报 %s（误报 %d/%d）；(d)冲突 ≥1 %s；(e)n=%s" % (
        conds["a_rate"], conds["b_specificity"], conds["b_detail"][0], conds["b_detail"][1],
        conds["c_negative"], conds["c_detail"][0], conds["c_detail"][1],
        conds["d_conflicts"], conds["e_n"]))
    print("  结论：%s" % ("通过" if conds["passed"] else "未通过"))

    print("PASS: %d checks" % len(passed))
    return 0


if __name__ == "__main__":
    sys.exit(main())
