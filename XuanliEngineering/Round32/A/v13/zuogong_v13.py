"""G14 v1.3 research candidate. No answer keys, dates/case IDs or scoring imports.
The locked v1.2 engine remains the sole source for R1-R4 and R7."""
import zuogong as v12

RULES_VERSION = "1.3"
ABSTAIN = "证据不足"
FAMILY = {"婚", "子女"}

def abstain(year, slot, reason, original=None):
    j = v12._judgment(ABSTAIN, "未定", year, slot + "：" + reason)
    j["luoshi"] = "未判定"
    j["abstained"] = True
    j["original_event"] = original
    return j

def annual_chain_evidence(chain, pillars, lg, lz):
    if not chain or chain["weak"]:
        return []
    hits = []
    for role, stem, pos in (
        ("功神", chain["gong_stem"], chain["gong_pos"]),
        ("用神", chain["yong_stem"], chain["yong_pos"]),
    ):
        if lg == stem or v12.GAN_HE_PARTNER.get(lg) == stem:
            hits.append("流年干" + lg + "直接引动" + role + stem)
        branch = pillars[pos][1]
        rel = v12.relation_full(lz, branch)
        if rel is not None and rel[0] in ("合", "冲", "刑", "穿", "破", "伏吟"):
            hits.append("流年支" + lz + rel[0] + role + "坐支" + branch)
    return list(dict.fromkeys(hits))

def family_supported(event, day_stem, lg, hits):
    ss = v12.shi_shen(day_stem, lg)
    if event == "婚":
        return ss in ("正财", "偏财") and any(
            role == "日支" and rel in ("合", "冲") for role, rel in hits)
    if event == "子女":
        return ss in ("食神", "伤官") and any(role == "时支" for role, _ in hits)
    return True

def annotate(j, why):
    j = dict(j)
    j["basis"] += "；v1.3：" + why
    j["abstained"] = False
    return j

def judgments_for_year(chart, year):
    pillars, day_stem, dayun, qiyun_year = v12._chart_parts(chart)
    main, subs, _ = v12.main_chain(pillars, day_stem)
    lg, lz = v12.year_ganzhi(year)
    hits = v12._j2_gate_b(lz, pillars)
    original = v12.judgments_for_year(chart, year)
    j1, j2, j3 = original
    result = []
    # R6.1: year-specific evidence rather than a decade-long background.
    # Keep genuine v1.2 no-signal negatives, but distinguish blocked/weak
    # chains from a prediction of no event.
    if main is None:
        result.append(abstain(year, "J1", "无可检验主功链", j1["event_class"]))
    elif j1["event_class"] == "守年/平年":
        trig = v12.year_triggers(pillars, day_stem, dayun, qiyun_year, year, main)
        if main["weak"] or trig["luoshi"] == "不落实":
            result.append(abstain(year, "J1", "弱功或穿破不落实不等于无事件", j1["event_class"]))
        else:
            result.append(annotate(j1, "保留原无引动判断"))
    else:
        evidence = annual_chain_evidence(main, pillars, lg, lz)
        if evidence and family_supported(j1["event_class"], day_stem, lg, hits):
            result.append(annotate(j1, "；".join(evidence)))
        else:
            result.append(abstain(year, "J1", "缺目标年直接功链/六亲宫位证据", j1["event_class"]))

    # R6.2: a specific secondary claim must have independent current-year
    # support. A lone ten-god role or decade signal cannot name an event.
    if j2["event_class"] == "守年/平年":
        result.append(annotate(j2, "保留原门槛未引动判断"))
    else:
        event = j2["event_class"]
        support = []
        if j2["basis"].startswith("副功链"):
            for sub in subs:
                trig = v12.year_triggers(pillars, day_stem, dayun, qiyun_year, year, sub)
                if trig["triggers"] and trig["luoshi"] != "不落实":
                    support = annual_chain_evidence(sub, pillars, lg, lz)
                    break
        elif main is not None and not main["weak"]:
            ss = v12.shi_shen(day_stem, lg)
            if v12._j2_gate_a(lg, ss, main) and hits:
                # Require the annual stem itself to support the emitted role.
                direct = v12.LIUNIAN_STAR_EVENT.get(ss)
                palace = v12._palace_event(ss, True, hits)
                if (direct and direct[0] == event and direct[1] == j2["person"]) or (
                    palace and palace[0] == event and palace[1] == j2["person"]):
                    support = ["流年干十神角色与流年支宫位同时引动"]
        duplicate = (result[0]["event_class"], result[0]["person"]) == (event, j2["person"])
        if support and not duplicate and family_supported(event, day_stem, lg, hits):
            result.append(annotate(j2, "；".join(support)))
        else:
            reason = "重复事件不算第二个独立主张" if duplicate else "缺独立目标年功链或星宫双证据"
            result.append(abstain(year, "J2", reason, event))

    # R6.3: do not escalate decade-only damage to an annual physical claim.
    if main is None:
        result.append(abstain(year, "J3", "无功链，无法判断穿破", j3["event_class"]))
    else:
        trig = v12.year_triggers(pillars, day_stem, dayun, qiyun_year, year, main)
        annual = [p for p in trig["po"] if p["description"].startswith("流年")]
        hard = [p for p in annual if p["kind"] in ("穿", "冲", "刑")
                and p["target"] in ("日支", "功神")]
        if j3["event_class"] == "人身":
            if hard and len(annual) >= 2:
                result.append(annotate(j3, "原独立信号门槛并须两项来自目标年；仅传统研究标签，非健康预测"))
            else:
                result.append(abstain(year, "J3", "目标年独立硬穿破证据不足", "人身"))
        elif j3["event_class"] == "破耗" and not annual:
            result.append(abstain(year, "J3", "仅大运背景穿破，不判该年破耗", "破耗"))
        else:
            result.append(annotate(j3, "保留原穿破分级"))
    assert len(result) == 3
    return result

def run_case(chart, year):
    run = v12.run_case(chart, year)
    run["zuogong"] = judgments_for_year(chart, year)
    return run
