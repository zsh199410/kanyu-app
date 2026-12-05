#!/usr/bin/env python3
"""Generate a test-only instrumented oracle from the locked originals.
Never copy old verdict prose into the app target or into evidence receipts.
"""
import pathlib, subprocess
root=pathlib.Path(__file__).resolve().parents[3]
cross=root/'Sources/BaziZiweiCrossEngine.swift'
year=root/'Sources/YearlyModule.swift'
for p,sha in [(cross,'2ee4c663aaf7ec16eb8a2ec3a767732ea9ef9e2b'),(year,'274699ad576444b63d2ba72fba4d765f1ad6b4e6')]:
    assert subprocess.check_output(['git','hash-object',str(p)],text=True).strip()==sha,p
s=cross.read_text().split('/// 双术合参卡片（')[0]
y=year.read_text().split('// MARK: - 大运时间线')[0]
assert 'let gz = BaziChart.yearGanZhi(year)' in y
y=y.replace('enum YearEngine {','enum XL32LegacyYearEngine {')
s=s.replace('enum BaziZiweiCrossEngine {','''enum XL32LegacyCross {
    static var fields:[String:String]=[:]
    static var year=2026
    static var annual:[String]=[]
    static func put<T>(_ key:String,_ value:T){fields[key]=String(reflecting:value)}
    static func run(bazi:BaziChart,ziwei:ZiweiChart,referenceYear:Int)->[String:String] {
        fields=[:];annual=[];year=referenceYear
        let vs=verdicts(bazi:bazi,ziwei:ziwei)
        for (name,v) in zip(["career","wealth","love","health"],vs){
            switch v.kind {
            case .tongPin:put("kinds."+name,"tongPin")
            case .huBu:put("kinds."+name,"huBu")
            case .fenQi:put("kinds."+name,"fenQi")
            }
        }
        put("pillars",bazi.pillars);put("referenceYear",referenceYear);put("annualHits",annual)
        return fields
    }
''')
def once(a,b):
    global s
    assert s.count(a)==1,a
    s=s.replace(a,b,1)
def before(a,lines):
    once(a,lines+'\n'+a)
once('let nowY = Calendar.current.component(.year, from: Date())','let nowY = year')
once('YearEngine.report(chart: bazi, year: y).gz','XL32LegacyYearEngine.report(chart: bazi, year: y).gz')
before('            if !reasons.isEmpty { out.append(','''            if !reasons.isEmpty {
                let codes=reasons.map { r -> String in
                    if r == "冲财库\\(ku)" {return "storeClash"}
                    if r == "冲日支" {return "dayClash"}
                    precondition(r == "流年干比劫夺财")
                    return "peerStem"
                }
                annual.append("\\(y)|\\(gz)|"+codes.joined(separator:","))
            }''')
# Record locals from the original functions, before their original branches.
before('        if baziStrong && zwStable {','''        put("counts.guan",guan);put("counts.yin",yin);put("counts.shi",shi);put("counts.cai",cai)
        put("flags.stable",zwStable);put("flags.pioneer",zwPioneer);put("flags.strong",baziStrong);put("flags.food",baziPioneer);put("flags.jianLu",jianLu)
        put("stars.guan",gz);put("stars.ming",mingP.majors.map{$0.star});put("stars.quan",huaQuan);put("stars.guanLu",huaLu)
        put("branches.monthStem",String(monthBenQi));put("branches.monthSS",monthBenQiSS);put("detailBranches.geName",geName)
        put("detailBranches.direction",baziStrong ? "strong":(baziPioneer ? "food":(jianLu ? "jianLu":"none")))
        put("detailBranches.rhythm",zwStable ? "stable":(zwPioneer ? "pioneer":"none"))''')
before('        if cai >= 2 && root && (luHit || !caiStars.intersection(goodStars).isEmpty) {','''        put("counts.ku",kuN);put("counts.dayWx",dayWx(bazi));put("flags.caiRoot",root)
        put("flags.luHit",luHit);put("flags.good",!caiStars.intersection(goodStars).isEmpty)
        put("stars.cai",caiP.majors.map{$0.star});put("stars.luCai",luCai);put("stars.luTian",luTian);put("stars.jiCai",jiCai)
        put("branches.ku",String(ku));put("detailBranches.mode",leiXing)''')
once('        var bestW = 0','        var bestW = 0\n        var relation="",relationPillar="",relationBranch=""')
once('                bestW = r.1','                bestW = r.1\n                relation=r.0;relationPillar=String(i);relationBranch=String(p.last!)')
before('        if spouse >= 1 && root && jiFu.isEmpty {','''        put("counts.spouse",spouse);put("counts.relationWeight",bestW)
        put("flags.spouseRoot",root);put("flags.hong",hong);put("flags.guChen",guChen);put("flags.guaSu",guaSu)
        put("stars.fu",fuP.majors.map{$0.star});put("stars.jiFu",jiFu)
        put("branches.day",String(bazi.dayPillar.last!));put("branches.relation",relation);put("branches.relationPillar",relationPillar);put("branches.relationBranch",relationBranch)''')
before('        if weakFlag == !shaHit.isEmpty {','''        put("weakestElementIndex",weakest);put("weakestElementPercent",pct[weakest]);put("counts.weakestRounded",Int(pct[weakest].rounded()))
        put("branches.weakestWx",weakestWx);put("flags.weak",weakFlag);put("stars.ji",jiP.majors.map{$0.star});put("stars.sha",shaHit)''')
# Instrument original return sites, not reimplement branch selection.
import re
for label,key,count in [('事业','career',4),('财运','wealth',4),('婚姻','love',4),('健康','health',3)]:
    pattern=r'(?m)^(\s*)return Verdict\(title: "'+label+r'"'
    n=[0]
    def mark(m):
        n[0]+=1
        return m.group(1)+'put("detailBranches.'+key+'","'+key+'.'+str(n[0])+'")\n'+m.group(1)+'return Verdict(title: "'+label+'"'
    s=re.sub(pattern,mark,s)
    assert n[0]==count,(key,n[0])
# The generated file lives exclusively in the XCTest target; it never ships.
test=r'''
import XCTest
@testable import XuanliEngineering

final class XL32LegacyParityTests:XCTestCase {
    @MainActor func testLockedLegacyAllFields()throws{
        var checked=0, differences=0
        let fixtures=[("A","1990-01-01 12:00","M",nil as Double?),("B","1993-06-15 08:00","F",107.8 as Double?)]
        let owners=[UUID(),UUID()]
        for (index,fixture) in fixtures.enumerated(){
            let clock=try XCTUnwrap(XL22Model.parseClock(fixture.1))
            let profile=XLProfile(id:owners[index],name:"Cross fixture")
            let birth=XL22Birth(owner:profile.id,clock:clock,gender:fixture.2,longitude:fixture.3)
            let bz=BaziEngine.paipan(clock:clock,gender:birth.gender,longitude:birth.longitude)
            let zw=ZiweiEngine.chart(clock:clock,gender:birth.gender,longitude:birth.longitude)
            for year in [1901,2026,2098] {
                let old=XL32LegacyCross.run(bazi:bz,ziwei:zw,referenceYear:year)
                let result=try XL32CrossCalculation.calculate(profile:profile,birth:birth,referenceYear:year)
                var new:[String:String]=[:]
                func put<T>(_ k:String,_ v:T){new[k]=String(reflecting:v)}
                for (k,v) in result.counts{put("counts."+k,v)}
                for (k,v) in result.flags{put("flags."+k,v)}
                for (k,v) in result.stars{put("stars."+k,v)}
                for (k,v) in result.branches{put("branches."+k,v)}
                for (k,v) in result.kinds{put("kinds."+k,v)}
                for (k,v) in result.detailBranches{put("detailBranches."+k,v)}
                put("pillars",result.pillars);put("referenceYear",result.referenceYear);put("annualHits",result.annualHits)
                put("weakestElementIndex",result.weakestElementIndex);put("weakestElementPercent",result.weakestElementPercent)
                XCTAssertEqual(result.owner,profile.id)
                for k in Set(old.keys).union(new.keys).sorted(){
                    checked+=1
                    let a=old[k] ?? "<missing>",b=new[k] ?? "<missing>"
                    let ok=a==b
                    if !ok {differences+=1}
                    print("XL32_B_FIELD case=\(fixture.0) year=\(year) field=\(k) equal=\(ok) old=\(a) new=\(b)")
                    XCTAssertEqual(a,b,"case=\(fixture.0) year=\(year) field=\(k)")
                }
                XCTAssertEqual(Set(old.keys),Set(new.keys))
            }
            XCTAssertThrowsError(try XL32CrossCalculation.calculate(profile:profile,birth:XL22Birth(owner:owners[1-index],clock:clock,gender:birth.gender,longitude:birth.longitude)))
            XCTAssertThrowsError(try XL32CrossCalculation.calculate(profile:profile,birth:birth,referenceYear:1900))
            XCTAssertThrowsError(try XL32CrossCalculation.calculate(profile:profile,birth:birth,referenceYear:2099))
        }
        print("XL32_B_PARITY cases=2 years_per_case=3 fields=\(checked) differences=\(differences) source_blobs_locked=true")
        XCTAssertGreaterThan(checked,0)
        XCTAssertEqual(differences,0)
    }
}
'''
out=root/'XuanliEngineering/Tests/XL32GeneratedLegacyParityTests.swift'
assert not out.exists(),out
out.write_text('import XCTest\n@testable import XuanliEngineering\n'+y+'\n'+s+'\n'+test)
print('XL32_B_ORACLE generated from locked originals; test target only')
