#!/usr/bin/env python3
"""G14 多流派对照 · v1.2 新集实跑（协议 v1.2）。

运行：~/workspace/kanyu-web/.venv/bin/python ~/workspace/kanyu-web/tools/tests/test_g14_zuogong_v12.py
只用新集预注册测试数据（tools/tests/g14_preregistered_v12.json，2026-11-09 冻结，
后备池 7 例＋新增人物 5 例），不含真实出生月日时。

依据《G14-预注册协议-2026-11-09.md》：
- §二新集：12 例全部可评分（无降权、无前瞻），计分基数 36 条。
- §四 R8：评分口径（全中/半中/不中，人身封顶 0.5，阴性计分）。
- §四 R9：通过阈值（a–e），只在新集上判定；旧集只作回归对照（见 test_g14_zuogong.py）。

隔离纪律：本文件读答案键打分；引擎模块 app/zuogong.py 不读答案键
（本文件以静态检查守门：源码不含 g14_preregistered、不做文件 I/O）。

阈值 verdict 处理：与旧集测试同口径——本测试断言精确计数与结构
（12 例、36 条、逐例得分），阈值 (a)–(e) 的通过/未通过以报告形式打印
（main 末尾），由主代理按协议裁决是否升版——不断言阈值本身。
"""

import json
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "app"))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import zuogong  # noqa: E402
from test_g14_zuogong import (  # noqa: E402
    case_to_chart, check, check_threshold, passed, score_case,
)

HERE = os.path.dirname(os.path.abspath(__file__))
V12_PATH = os.path.join(HERE, "g14_preregistered_v12.json")
ZUOGONG_SRC = os.path.join(HERE, "..", "..", "app", "zuogong.py")


def load_v12():
    with open(V12_PATH, encoding="utf-8") as f:
        return json.load(f)


def score_v12():
    """12 例实跑＋双组打分（全部可评分）。返回汇总 dict。"""
    data = load_v12()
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
        scored_ids.append(case["id"])
        if case["type"] == "negative":
            negative_ids.append(case["id"])
        entry = {
            "id": case["id"],
            "person": case["person"],
            "type": case["type"],
            "target_year": year,
            "main_chain": (run["main_chain"]["kind"] if run["main_chain"] else None),
            "zuogong": score_case(run["zuogong"], case),
            "control": score_case(run["control"], case),
        }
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
        # 协议 §五已裁决的冲突实例（G14-01/02，方法层面文档，新集沿用同一阈值 (d)）
        "conflicts_documented": [
            {"id": "冲突-01", "case": "G14-01", "person": "史量才",
             "zuogong": "食伤制杀", "item07": "官印相生", "verdict": "徐注＋做功层胜"},
            {"id": "冲突-02", "case": "G14-02", "person": "谭延闿",
             "zuogong": "食神制杀", "item07": "食伤生财", "verdict": "徐注＋做功层胜"},
        ],
    }


def main():
    # A. 新集名单精确计数（冻结构成）
    data = load_v12()
    check("规则版本 v1.2", zuogong.RULES_VERSION == "1.2")
    check("数据版本 1.2（12 例与答案键已冻结）", data["version"] == "1.2")
    check("协议文件名", data["protocol"] == "G14-预注册协议-2026-11-09.md")
    cases = data["cases"]
    check("12 例", len(cases) == 12)
    check("编号连续 V2-01…V2-12",
          [c["id"] for c in cases] == ["V2-%02d" % i for i in range(1, 13)])
    check("阴性 3 例", sum(1 for c in cases if c["type"] == "negative") == 3)
    check("阳性 9 例", sum(1 for c in cases if c["type"] == "positive") == 9)
    check("无降权/前瞻", all(c["type"] in ("positive", "negative") for c in cases))
    check("婚/子女/财 5 例",
          sum(1 for c in cases if c["event_class"] in ("婚", "子女", "财")) == 5)
    check("财类独立例 1 例",
          sum(1 for c in cases if c["event_class"] == "财") == 1)
    check("后备池 7 例（毛泽东/蒋介石/爱因斯坦）",
          sum(1 for c in cases if c["person"] in ("毛泽东", "蒋介石", "爱因斯坦")) == 7)
    check("新增人物 5 例（居里/丘吉尔/罗斯福/周恩来）",
          sum(1 for c in cases if c["person"] in
              ("玛丽·居里", "温斯顿·丘吉尔", "富兰克林·罗斯福", "周恩来")) == 5)
    for c in cases:
        check("%s 四柱 4 柱" % c["id"], len(c["pillars"]) == 4)
        check("%s 大运 ≥8 步" % c["id"], len(c["dayun"]) >= 8)
        check("%s 不存出生月日时" % c["id"],
              "birth_datetime" not in c and "born" not in c and "birthday" not in c)
        if c["type"] == "positive":
            check("%s 阳性例有且仅 1 条事实" % c["id"], len(c["facts"]) == 1)
        else:
            check("%s 阴性例无事实" % c["id"], c["facts"] == [])

    # B. 隔离纪律：引擎模块不读答案键
    with open(ZUOGONG_SRC, encoding="utf-8") as f:
        src = f.read()
    check("引擎源码不含答案键路径", "g14_preregistered" not in src)
    check("引擎不 import json", "import json" not in src)
    check("引擎不做文件 I/O", "open(" not in src)

    # C. 12 例实跑：判断形状与精确计数
    results = score_v12()
    check("12 例可评分", len(results["scored_ids"]) == 12)
    check("做功组 36 条", len(results["zuogong_scores"]) == 36)
    check("对照组 36 条", len(results["control_scores"]) == 36)
    check("阴性 3 例", len(results["negative_ids"]) == 3)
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

    # D. 打印逐例得分与阈值 verdict（报告，不作断言）
    conds = check_threshold(results)
    print("\n[G14 预注册 v1.2 实跑（新集，36 条）]")
    for cid in ["V2-%02d" % i for i in range(1, 13)]:
        e = results["per_case"][cid]
        print("  %s %s %s（%d）：做功 %s / 对照 %s，主功链 %s" % (
            cid, e["person"], e["type"], e["target_year"],
            e["zuogong"]["total"], e["control"]["total"], e["main_chain"]))
    print("  做功组：%.1f/36（%.1f%%）；对照组：%.1f/36（%.1f%%）" % (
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
