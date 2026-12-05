#!/usr/bin/env python3
"""G14 v1.2 新集答案键冻结生成器（2026-11-09）。

生成 tools/tests/g14_preregistered_v12.json：后备池 7 例（毛泽东/蒋介石/爱因斯坦
三盘，不同目标年，旧集 JSON 复用四柱＋大运）＋新增人物 5 例（居里/丘吉尔/
罗斯福/周恩来，四柱＋大运均经 tools/paipan.py --no-tst 复核，见
~/workspace/bazi/research/G14-新集人物核查-2026-11-09.md）。

冻结后不得改：再改须升版协议并重跑全量。运行：python3 build_g14_v12.py。
"""
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))
OLD = os.path.join(HERE, "g14_preregistered.json")
OUT = os.path.join(HERE, "g14_preregistered_v12.json")

with open(OLD, encoding="utf-8") as f:
    old = json.load(f)

by_person = {}
for c in old["cases"]:
    by_person.setdefault(c["person"], c)


def base(person):
    """旧盘复用：四柱＋大运＋起运年＋出生年＋性别＋日主。"""
    c = by_person[person]
    return {
        "pillars": list(c["pillars"]),
        "dayun": [list(x) for x in c["dayun"]],
        "qiyun_year": c["qiyun_year"],
        "birth_year": c["birth_year"],
        "gender": c["gender"],
        "day_master": c["day_master"],
    }


# 新增人物（paipan --no-tst 复核，本地钟表时间；时柱经均时差核对不越界）
NEW = {
    "玛丽·居里": {
        "pillars": ["丁卯", "庚戌", "辛卯", "甲午"],
        "dayun": [["辛亥", 1868], ["壬子", 1878], ["癸丑", 1888], ["甲寅", 1898],
                  ["乙卯", 1908], ["丙辰", 1918], ["丁巳", 1928], ["戊午", 1938],
                  ["己未", 1948]],
        "qiyun_year": 1868, "birth_year": 1867, "gender": "F", "day_master": "辛",
    },
    "温斯顿·丘吉尔": {
        "pillars": ["甲戌", "乙亥", "辛卯", "己丑"],
        "dayun": [["丙子", 1877], ["丁丑", 1887], ["戊寅", 1897], ["己卯", 1907],
                  ["庚辰", 1917], ["辛巳", 1927], ["壬午", 1937], ["癸未", 1947],
                  ["甲申", 1957]],
        "qiyun_year": 1877, "birth_year": 1874, "gender": "M", "day_master": "辛",
    },
    "富兰克林·罗斯福": {
        "pillars": ["辛巳", "辛丑", "己巳", "甲戌"],
        "dayun": [["庚子", 1890], ["己亥", 1900], ["戊戌", 1910], ["丁酉", 1920],
                  ["丙申", 1930], ["乙未", 1940], ["甲午", 1950], ["癸巳", 1960],
                  ["壬辰", 1970]],
        "qiyun_year": 1890, "birth_year": 1882, "gender": "M", "day_master": "己",
    },
    "周恩来": {
        "pillars": ["戊戌", "甲寅", "丁卯", "癸卯"],
        "dayun": [["乙卯", 1898], ["丙辰", 1908], ["丁巳", 1918], ["戊午", 1928],
                  ["己未", 1938], ["庚申", 1948], ["辛酉", 1958], ["壬戌", 1968],
                  ["癸亥", 1978]],
        "qiyun_year": 1898, "birth_year": 1898, "gender": "M", "day_master": "丁",
    },
}


def fact(year, event_class, description, source):
    return {"year": year, "event_class": event_class, "person": "本人",
            "description": description, "source": source}


def case(cid, person, data, target_year, typ, event_class, facts, note):
    d = dict(data)
    d.update({"id": cid, "person": person, "target_year": target_year,
              "type": typ, "event_class": event_class, "facts": facts,
              "note": note})
    return d


cases = [
    case("V2-01", "毛泽东", base("毛泽东"), 1935, "positive", "职位",
         [fact(1935, "职位", "1935-01 遵义会议当选政治局常委",
               "维基百科毛泽东条目；《毛泽东年谱》")],
         "毛泽东 1893-12-26 辰时，族谱＋纪念馆依据；与旧集 G14-05/06/09 同盘。"),
    case("V2-02", "蒋介石", base("蒋介石"), 1926, "positive", "职位",
         [fact(1926, "职位", "1926-07-09 就任国民革命军总司令并誓师北伐",
               "维基百科北伐条目；《国民革命军总司令部》条目")],
         "蒋介石 1887-10-31 午时，命理界通说（韦千里转述），弱依据；与旧集 G14-11 同盘同口径。"),
    case("V2-03", "蒋介石", base("蒋介石"), 1949, "positive", "变动/迁徙",
         [fact(1949, "变动/迁徙", "1949-12-10 抵台", "维基百科蒋介石条目")],
         "蒋介石同盘；1949 迁台。"),
    case("V2-04", "蒋介石", base("蒋介石"), 1927, "positive", "婚",
         [fact(1927, "婚", "1927-12-01 与宋美龄在上海结婚", "维基百科蒋介石条目")],
         "蒋介石同盘；1927 婚。"),
    case("V2-05", "爱因斯坦", base("爱因斯坦"), 1933, "positive", "变动/迁徙",
         [fact(1933, "变动/迁徙", "1933-10-17 抵达美国，定居普林斯顿",
               "Britannica Today in History, Oct 17")],
         "爱因斯坦 1879-03-14 11:30，AA；与旧集 G14-04/07/08/10 同盘。"),
    case("V2-06", "爱因斯坦", base("爱因斯坦"), 1904, "positive", "子女",
         [fact(1904, "子女", "1904-05-14 长子汉斯·阿尔伯特出生于伯尔尼",
               "维基百科爱因斯坦条目；Geneastar")],
         "爱因斯坦同盘；1904 长子出生。"),
    case("V2-07", "爱因斯坦", base("爱因斯坦"), 1910, "positive", "子女",
         [fact(1910, "子女", "1910-07-28 次子爱德华出生于苏黎世",
               "维基百科爱因斯坦条目；Geneastar")],
         "爱因斯坦同盘；1910 次子出生。"),
    case("V2-08", "玛丽·居里", NEW["玛丽·居里"], 1911, "positive", "财",
         [fact(1911, "财", "1911-12-10 独得诺贝尔化学奖全部奖金",
               "nobelprize.org；居里家族协会年表")],
         "居里 1867-11-07 12:00 正午，华沙，AA（民事登记第 29 号）；12:00 可能为取整值，"
         "11:53/12:00/12:30 三说均落午时，时柱稳健；paipan --no-tst 复核：丁卯 庚戌 辛卯 甲午。"),
    case("V2-09", "温斯顿·丘吉尔", NEW["温斯顿·丘吉尔"], 1928, "negative", "阴性",
         [],
         "丘吉尔 1874-11-30 01:30，布伦海姆宫，A（父当日家书）；paipan --no-tst 复核："
         "甲戌 乙亥 辛卯 己丑。阴性年 1928 经 Hillsdale 年表逐条核对，无六类事件。"),
    case("V2-10", "富兰克林·罗斯福", NEW["富兰克林·罗斯福"], 1908, "negative", "阴性",
         [],
         "罗斯福 1882-01-30 20:45，海德公园，AA（家族日记）；paipan --no-tst 复核："
         "辛巳 辛丑 己巳 甲戌。阴性年 1908 经 NPS 年表核对，无条目。"),
    case("V2-11", "玛丽·居里", NEW["玛丽·居里"], 1893, "negative", "阴性",
         [],
         "居里同盘；阴性年 1893 经家族协会年表核对，仅 7 月获物理学学士学位"
         "（学位不在六类内）。"),
    case("V2-12", "周恩来", NEW["周恩来"], 1925, "positive", "婚",
         [fact(1925, "婚", "1925-08-08 与邓颖超在广州结婚", "维基百科邓颖超条目")],
         "周恩来 1898-03-05 卯时，淮安，本人亲笔族谱；paipan --no-tst 复核："
         "戊戌 甲寅 丁卯 癸卯（卯时在惊蛰之前，月柱仍甲寅）。"),
]

doc = {
    "version": "1.2",
    "protocol": "G14-预注册协议-2026-11-09.md",
    "note": "v1.2 新集答案键密封文件（2026-11-09 冻结）。12 例全部可评分（无降权、无前瞻），"
            "计分基数 36 条。只存测试数据区（tools/tests/），不进 app/ 引擎包、不进 App 包。"
            "引擎模块不得读取本文件。外国出生用 paipan --no-tst（本地钟表时间，不做真太阳时"
            "校正；工具 --lon 口径默认输入为北京时间，境外生辰用 --lon 会错算数小时）；"
            "时柱均经均时差核对不越界。后备例（未入选）：乔布斯 1980 财（AA，时辰酉/戌待裁决）、"
            "甘地 1905 阴性（Rodden C，卯/辰边界待复核）、丘吉尔 1913 阴性、邓小平 1963 阴性、"
            "丘吉尔 1953 财、邓小平 1939 婚；鲁迅/宋庆龄/钱学森/达尔文/林肯/牛顿判不可用，"
            "见 ~/workspace/bazi/research/G14-新集人物核查-2026-11-09.md。",
    "cases": cases,
}

with open(OUT, "w", encoding="utf-8") as f:
    json.dump(doc, f, ensure_ascii=False, indent=1)
    f.write("\n")
print("wrote %s (%d cases)" % (OUT, len(cases)))
