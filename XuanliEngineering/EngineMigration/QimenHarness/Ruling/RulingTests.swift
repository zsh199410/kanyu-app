import Foundation
import XCTest
@testable import XLQimenHarness
@testable import XLQimenReference

final class RulingTests: XCTestCase {
    private func flatten(_ value: Any, path: String, out: inout [String:String]) {
        if let date = value as? Date { out[path] = String(date.timeIntervalSinceReferenceDate.bitPattern); return }
        if let uuid = value as? UUID { out[path] = uuid.uuidString; return }
        let m = Mirror(reflecting: value)
        if m.displayStyle == .dictionary {
            out[path + ".#count"] = String(m.children.count)
            for child in m.children {
                let pair = Array(Mirror(reflecting: child.value).children)
                if pair.count == 2 {
                    flatten(pair[1].value, path: path + "[" + String(reflecting:pair[0].value) + "]", out: &out)
                }
            }
            return
        }
        if m.displayStyle == .set {
            out[path] = m.children.map { String(reflecting:$0.value) }.sorted().joined(separator:"|")
            return
        }
        if m.displayStyle == .optional {
            out[path + ".#present"] = m.children.isEmpty ? "false" : "true"
            if let child=m.children.first { flatten(child.value,path:path+".some",out:&out) }
            return
        }
        if m.children.isEmpty {
            out[path] = String(describing:value); return
        }
        if m.displayStyle == .collection { out[path + ".#count"] = String(m.children.count) }
        for (i,child) in m.children.enumerated() {
            flatten(child.value,path:path+"."+(child.label ?? String(i)),out:&out)
        }
    }

    private func snapshot(_ value: Any) -> [String:String] {
        var out:[String:String]=[:]; flatten(value,path:"root",out:&out); return out
    }
    private let branches=["子","丑","寅","卯","辰","巳","午","未","申","酉","戌","亥"]
    private let stems=["甲","乙","丙","丁","戊","己","庚","辛","壬","癸"]
    private let hidden=["子":"戊","戌":"己","申":"庚","午":"辛","辰":"壬","寅":"癸"]
    private let sequence=["戊","己","庚","辛","壬","癸","丁","丙","乙"]
    private let ring=[1,8,3,4,9,2,7,6]
    private let homeStar=[1:"蓬",2:"芮",3:"冲",4:"辅",6:"心",7:"柱",8:"任",9:"英"]
    private let homeDoor=[1:"休",2:"死",3:"伤",4:"杜",6:"开",7:"惊",8:"生",9:"景"]
    private func mod(_ x:Int,_ m:Int)->Int { (x % m + m) % m }
    private func emit(_ tag:String,_ row:[String:Any]) throws {
        let data=try JSONSerialization.data(withJSONObject:row,options:[.sortedKeys])
        print(tag+" "+String(decoding:data,as:UTF8.self))
    }
    private func compare(_ a:XLQimenHarness.QimenEngine.Chart,_ b:XLQimenReference.QimenEngine.Chart,
                         label:String, stem:String, branch:String, mode:XLQimenHarness.QimenJigong,
                         ignoreDate:Bool, tag:String) throws -> Bool {
        let changed = stem=="甲" && branch != "子"
        var x=snapshot(a),y=snapshot(b)
        if ignoreDate { x.removeValue(forKey:"root.date");y.removeValue(forKey:"root.date") }
        XCTAssertEqual(a.receiptText(),b.receiptText(),label+" receipt")
        if !changed {
            XCTAssertEqual(x,y,label+" unchanged"); return false
        }
        let dun=try XCTUnwrap(hidden[branch])
        let offset=try XCTUnwrap(sequence.firstIndex(of:dun))
        let raw=mod(a.ju-1+(a.yang ? offset : -offset),9)+1
        let oldRaw=a.ju
        let host:Int
        switch mode.rawValue {
        case "kun2": host=2
        case "gen8": host=8
        case "yanggen_yinkun": host=a.yang ? 8:2
        case "yangkun_yingen": host=a.yang ? 2:8
        default: throw NSError(domain:"unknown mode",code:1)
        }
        let anchor=raw==5 ? host:raw
        XCTAssertEqual(a.hourPalace,raw,label+" new hour")
        XCTAssertEqual(b.hourPalace,oldRaw,label+" old hour")
        XCTAssertEqual(a.zhishiRawPalace,raw,label+" raw door")
        XCTAssertEqual(a.zhiShiPalace,anchor,label+" hosted door")
        XCTAssertEqual(a.zhiFuStar,raw==5 ? "禽":try XCTUnwrap(homeStar[raw],label+" home star missing"),label+" zhifu star")
        XCTAssertEqual(a.zhiFuPalace,raw==5 ? 2:raw,label+" zhifu")
        XCTAssertEqual(a.tianRuiPalace,2,label+" rui")
        XCTAssertEqual(a.qinPalace,2,label+" qin")
        let gods=a.yang ? ["值符","螣蛇","太阴","六合","白虎","玄武","九地","九天"] : ["值符","九天","九地","玄武","白虎","六合","太阴","螣蛇"]
        let ai=try XCTUnwrap(ring.firstIndex(of:anchor))
        for p in 1...9 {
            let ap=try XCTUnwrap(a.palaces[p]),bp=try XCTUnwrap(b.palaces[p])
            let di=sequence[mod((p-a.ju)*(a.yang ? 1:-1),9)]
            XCTAssertEqual(ap.diStem,di,label+" earth")
            XCTAssertEqual(ap.star,homeStar[p],label+" star")
            XCTAssertEqual(ap.door,homeDoor[p],label+" door")
            XCTAssertEqual(ap.tianStem,p==5 ? nil:di,label+" sky")
            XCTAssertEqual(ap.hostedStar,p==2 ? "禽":nil,label+" hosted star")
            XCTAssertEqual(ap.hostedTianStem,p==2 ? a.palaces[5]?.diStem:nil,label+" hosted stem")
            let g=ring.firstIndex(of:p).map { gods[mod($0-ai,8)] }
            XCTAssertEqual(ap.god,g,label+" god")
            XCTAssertEqual(ap.angan,bp.angan,label+" unchanged hidden stem")
            XCTAssertEqual(ap.patterns.contains{$0.name=="伏吟"},p != 5,label+" fuyin")
            XCTAssertEqual(ap.patterns.contains{$0.name=="三奇得使"},false,label+" no strict sanqi")
        }
        var diffs=[[String:String]]()
        for field in Set(x.keys).union(y.keys).sorted() where x[field] != y[field] {
            var reason:String?=nil
            if ["root.hourPalace","root.zhiFuPalace","root.tianRuiPalace","root.qinPalace"].contains(field) { reason="本旬遁仪改变值符起点及禽芮位置" }
            for p in 1...9 {
                let prefix="root.palaces[\(p)]."
                guard field.hasPrefix(prefix) else { continue }
                let f=String(field.dropFirst(prefix.count))
                let key=String(f.split(separator:".")[0].split(separator:"[")[0])
                if ["star","tianStem","hostedStar","hostedTianStem","god"].contains(key) { reason="值符起点改变后转盘派生" }
                if ["patterns","siHaiJiXing","siHaiRuMu","keYingName","keYingNote","changshengTian"].contains(key),
                   a.palaces[p]?.tianStem != b.palaces[p]?.tianStem { reason="天盘干变化导致该宫派生规则变化" }
            }
            XCTAssertNotNil(reason,label+" unexpected "+field)
            diffs.append(["field":field,"old":y[field] ?? "<absent>","new":x[field] ?? "<absent>","reason":reason ?? "UNEXPLAINED"])
        }
        XCTAssertTrue(diffs.contains{$0["field"]=="root.hourPalace"},label)
        try emit(tag,["case":label,"oldHour":oldRaw,"newHour":raw,"diff":diffs])
        return true
    }
    func testFullRulingMatrix() throws {
        var total=0,unchanged=0,changed=0,nonJia=0,jiaZi=0
        for ju in 1...9 { for yang in [false,true] { for mode in XLQimenHarness.QimenJigong.allCases { for angan in [false,true] { for i in 0..<60 {
            let stem=stems[i%10],branch=branches[i%12]
            let rm=try XCTUnwrap(XLQimenReference.QimenJigong(rawValue:mode.rawValue))
            let before=Date()
            let a=try XCTUnwrap(XLQimenHarness.QimenEngine.chart(ju:ju,yang:yang,hourStem:stem,hourBranch:branch,jigong:mode,angan:angan))
            let b=try XCTUnwrap(XLQimenReference.QimenEngine.chart(ju:ju,yang:yang,hourStem:stem,hourBranch:branch,jigong:rm,angan:angan))
            let after=Date()
            XCTAssertTrue((before...after).contains(a.date));XCTAssertTrue((before...after).contains(b.date))
            let label="\(yang ? "yang":"yin")-\(ju)-\(mode.rawValue)-angan\(angan)-\(stem)\(branch)"
            total += 1
            if try compare(a,b,label:label,stem:stem,branch:branch,mode:mode,ignoreDate:true,tag:"XL26_CASE") { changed += 1 }
            else { unchanged += 1; if stem=="甲" { jiaZi += 1 } else { nonJia += 1 } }
        } } } } }
        XCTAssertEqual(total,8640);XCTAssertEqual(nonJia,7776);XCTAssertEqual(jiaZi,144);XCTAssertEqual(changed,720)
        print("XL26_MATRIX total=\(total) unchanged=\(unchanged) changed=\(changed) nonJia=\(nonJia) jiaZi=\(jiaZi)")
    }
    func testRulingsOneTwoAndThree() throws {
        let a=try XCTUnwrap(XLQimenHarness.QimenEngine.chart(ju:5,yang:true,hourStem:"乙",hourBranch:"丑"))
        XCTAssertEqual(a.zhishiRawPalace,6);XCTAssertEqual(a.zhiShiPalace,6);XCTAssertEqual(a.zhiShiDoor,"死")
        let b=try XCTUnwrap(XLQimenHarness.QimenEngine.chart(ju:3,yang:false,hourStem:"壬",hourBranch:"辰"))
        XCTAssertEqual(b.palaces[1]?.door,"杜");XCTAssertEqual(b.palaces[9]?.door,"开");XCTAssertEqual(b.zhiShiPalace,2)
        XCTAssertEqual(b.palaces[9]?.tianStem,"乙");XCTAssertEqual(b.palaces[9]?.diStem,"辛")
        XCTAssertTrue(b.palaces[9]?.patterns.contains{$0.name=="三奇得使"} ?? false)
        let c=try XCTUnwrap(XLQimenHarness.QimenEngine.chart(ju:7,yang:false,hourStem:"甲",hourBranch:"辰"))
        XCTAssertEqual(c.hourPalace,3);XCTAssertEqual(c.zhiFuPalace,3);XCTAssertEqual(c.zhiFuStar,"冲");XCTAssertEqual(c.zhiShiPalace,3)
        XCTAssertEqual(c.palaces[3]?.angan,"戊")
    }
    func testDatePaths() throws {
        let fmt=DateFormatter();fmt.locale=Locale(identifier:"en_US_POSIX");fmt.dateFormat="yyyy-MM-dd HH:mm";fmt.timeZone=TimeZone(secondsFromGMT:28800)
        for text in ["2026-10-17 08:00","2026-11-07 08:00","2024-12-26 22:59","2024-12-26 23:01","2026-06-18 08:00","2026-06-21 00:00","2026-06-22 00:00","2004-08-01 08:20"] {
            let date=try XCTUnwrap(fmt.date(from:text))
            for lon:Double? in [nil,107.8] {
                for mode in XLQimenHarness.QimenJigong.allCases { for angan in [true,false] {
                    let rm=try XCTUnwrap(XLQimenReference.QimenJigong(rawValue:mode.rawValue))
                    for zhiyun in [false,true] {
                        let a=try XCTUnwrap(zhiyun ? XLQimenHarness.QimenEngine.zhiyunChart(for:date,jigong:mode,angan:angan,longitude:lon) : XLQimenHarness.QimenEngine.chart(for:date,longitude:lon,jigong:mode,angan:angan))
                        let b=try XCTUnwrap(zhiyun ? XLQimenReference.QimenEngine.zhiyunChart(for:date,jigong:rm,angan:angan,longitude:lon) : XLQimenReference.QimenEngine.chart(for:date,longitude:lon,jigong:rm,angan:angan))
                        let hour=try XCTUnwrap(a.pillars.last)
                        _ = try compare(a,b,label:"date-\(text)-\(String(describing:lon))-\(mode.rawValue)-\(angan)-\(zhiyun)",stem:String(hour.prefix(1)),branch:String(hour.suffix(1)),mode:mode,ignoreDate:false,tag:"XL26_DATE")
                    }
                } }
                XCTAssertEqual(snapshot(XLQimenHarness.QimenEngine.rijiaChart(for:date,longitude:lon)),snapshot(XLQimenReference.QimenEngine.rijiaChart(for:date,longitude:lon)))
            }
        }
    }
}
