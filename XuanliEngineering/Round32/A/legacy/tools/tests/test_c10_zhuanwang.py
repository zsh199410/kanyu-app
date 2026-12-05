# -*- coding: utf-8 -*-
"""C10 专旺格定量判定测试（口径 v1.0，2026-11-09）。
6 则公开命例（千里命稿 4 则＋朱祖夏 2 则）＋炎上格公开例（千里命稿·外格篇，2026-11-09 补入）＋边界合成例（已标注合成）。
只用四柱干支串，不含任何真实人物出生信息。"""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "..", "app"))
import zhuanwang

N = [0]


def check(name, cond):
    N[0] += 1
    if not cond:
        print("FAIL:", name)
        raise SystemExit(1)
    print("ok:", name)


def pillars_of(four):
    return [four[i:i + 2] for i in range(0, 8, 2)]


# 公开例 1：曲直格真成（千里命稿）— 木 46.9% 未达 55%，条件 1 用 (a)
r = zhuanwang.zhuan_wang_check(pillars_of("壬寅癸卯甲辰甲子"), "甲")
check("曲直格真成 verdict", r["verdict"] == "真成")
check("曲直格木占比 46.9%", abs(r["wang_pct"] - 46.9) < 0.15)
check("曲直格条件1用三会/三合", r["cond1_via"] == "三会/三合")
check("曲直格条件3无逆", r["cond3"] == "无逆")

# 公开例 2：稼穑格真成（千里命稿）— 财癸透时干不破格
r = zhuanwang.zhuan_wang_check(pillars_of("戊戌己未戊辰癸丑"), "戊")
check("稼穑格真成 verdict", r["verdict"] == "真成")
check("稼穑格土占比 62.5%", abs(r["wang_pct"] - 62.5) < 0.15)
check("稼穑格条件3无逆（局支化掉）", r["cond3"] == "无逆")
check("稼穑格财星只作备注", any("逢财" in n for n in r["notes"]))

# 公开例 3：从革格真成（千里命稿）
r = zhuanwang.zhuan_wang_check(pillars_of("戊申辛酉庚戌乙酉"), "庚")
check("从革格真成 verdict", r["verdict"] == "真成")
check("从革格金占比 57.3%", abs(r["wang_pct"] - 57.3) < 0.15)
check("从革格条件3无逆（局支化掉）", r["cond3"] == "无逆")

# 公开例 4：润下格真成（千里命稿）
r = zhuanwang.zhuan_wang_check(pillars_of("壬申壬子壬辰庚子"), "壬")
check("润下格真成 verdict", r["verdict"] == "真成")
check("润下格水占比 60.4%", abs(r["wang_pct"] - 60.4) < 0.15)
check("润下格条件3无逆（局支化掉）", r["cond3"] == "无逆")

# 公开例 5：朱祖夏失败例（破格）— 壬透干＋辰水库有效库根
r = zhuanwang.zhuan_wang_check(pillars_of("甲戌丙寅丙午壬辰"), "丙")
check("朱祖夏失败例不成 verdict", r["verdict"] == "不成")
check("朱祖夏失败例条件3强逆", r["cond3"] == "强逆")
check("朱祖夏失败例库根有效", r["cond3_detail"]["ku_root"] is True)

# 公开例 6：朱祖夏不真例（假成）— 丁透干，戌火库在金局内化掉
r = zhuanwang.zhuan_wang_check(pillars_of("戊申辛酉庚戌丁丑"), "庚")
check("朱祖夏不真例假成 verdict", r["verdict"] == "假成")
check("朱祖夏不真例条件3弱逆", r["cond3"] == "弱逆")
check("朱祖夏不真例透干无根", r["cond3_detail"]["tou"] is True
      and r["cond3_detail"]["ben_root"] is False
      and r["cond3_detail"]["ku_root"] is False)

# 公开例 7：炎上格真成（千里命稿·外格篇）— 丁巳 丙午 丙寅 乙未，巳午未三会火局；克星水全无
r = zhuanwang.zhuan_wang_check(pillars_of("丁巳丙午丙寅乙未"), "丙")
check("炎上格真成 verdict", r["verdict"] == "真成")
check("炎上格火占比 55.0%", abs(r["wang_pct"] - 55.0) < 0.15)
check("炎上格条件1用三会/三合", r["cond1_via"] == "三会/三合")
check("炎上格条件3无逆", r["cond3"] == "无逆")

# 合成例 8：条件 1 不成立（日主丙火，火 37.6% 无局；月令午得令、通根 1 处）
r = zhuanwang.zhuan_wang_check(pillars_of("戊子丁午丙寅乙卯"), "丙")
check("条件1不成立 verdict", r["verdict"] == "非专旺候选")
check("条件1不成立 cond1 False", r["cond1"] is False)
check("条件1不成立 cond2 True", r["cond2"] is True)

# 合成例 9：条件 2 得令不成立（日主甲木，木 62.5% 达标；月令丑土不得令）
r = zhuanwang.zhuan_wang_check(pillars_of("甲子乙丑甲寅乙卯"), "甲")
check("条件2得令不成立 verdict", r["verdict"] == "非专旺候选")
check("条件2得令不成立 cond1 True", r["cond1"] is True)
check("条件2得令不成立 cond2 False", r["cond2"] is False)

# 合成例 10：从势候选（旺行木≠日主土）
r = zhuanwang.zhuan_wang_check(pillars_of("壬寅癸卯戊辰甲子"), "戊")
check("从势候选 verdict", r["verdict"] == "非专旺（从势候选）")
check("从势候选条件3未算", r["cond3"] is None)

# 合成例 11：食伤泄秀不破格（曲直格例藏干寅中气丙为食伤）
r = zhuanwang.zhuan_wang_check(pillars_of("壬寅癸卯甲辰甲子"), "甲")
check("食伤泄秀为喜备注", any("食伤泄秀为喜" in n for n in r["notes"]))

# 升格断语行（§七，2026-11-09 主代理批准接线）：7 则公开例逐字断言＋2 则空行
check("曲直格真成断语", zhuanwang.zhuanwang_verdict_line(
    pillars_of("壬寅癸卯甲辰甲子"), "甲")
    == "专旺格真成：木独旺成势（寅卯辰东方），不见克星。用神取木，喜水相助、食伤泄秀，忌金克伐。逢财藏干须有食伤通关。")
check("稼穑格真成断语", zhuanwang.zhuanwang_verdict_line(
    pillars_of("戊戌己未戊辰癸丑"), "戊")
    == "专旺格真成：土独旺成势（辰戌丑未），不见克星。用神取土，喜火相助、食伤泄秀，忌木克伐。逢财透干须有食伤通关。")
check("从革格真成断语", zhuanwang.zhuanwang_verdict_line(
    pillars_of("戊申辛酉庚戌乙酉"), "庚")
    == "专旺格真成：金独旺成势（申酉戌西方），不见克星。用神取金，喜土相助、食伤泄秀，忌火克伐。逢财透干须有食伤通关。")
check("润下格真成断语", zhuanwang.zhuanwang_verdict_line(
    pillars_of("壬申壬子壬辰庚子"), "壬")
    == "专旺格真成：水独旺成势（申子辰水局），不见克星。用神取水，喜金相助、食伤泄秀，忌土克伐。")
check("炎上格真成断语", zhuanwang.zhuanwang_verdict_line(
    pillars_of("丁巳丙午丙寅乙未"), "丙")
    == "专旺格真成：火独旺成势（巳午未南方），不见克星。用神取火，喜木相助、食伤泄秀，忌水克伐。逢财藏干须有食伤通关。")
check("朱祖夏失败例不成断语", zhuanwang.zhuanwang_verdict_line(
    pillars_of("甲戌丙寅丙午壬辰"), "丙")
    == "专旺格不成：火虽成势，时干壬水通根坐辰库，克伐旺神，专旺破格。改按身旺论，不取专旺用神。")
check("朱祖夏不真例假成断语", zhuanwang.zhuanwang_verdict_line(
    pillars_of("戊申辛酉庚戌丁丑"), "庚")
    == "专旺格假成：金虽独旺成势，但时干丁火虚浮无根，格不纯粹。用神仍取金，须防火介入。")
check("条件1不成立无断语行", zhuanwang.zhuanwang_verdict_line(
    pillars_of("戊子丁午丙寅乙卯"), "丙") == "")
check("从势候选无断语行", zhuanwang.zhuanwang_verdict_line(
    pillars_of("壬寅癸卯戊辰甲子"), "戊") == "")

print("PASS: %d checks" % N[0])
