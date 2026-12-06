import SwiftUI
import LunarSwift

enum XL22QimenResult {
    case hour(QimenEngine.Chart)
    case day(QimenEngine.RijiaChart)
    static func compute(_ row:XL22QimenInput)->Self?{
        guard row.valid,let mode=QimenJigong(rawValue:row.jigong) else{return nil}
        switch row.method{
        case "rijia":return QimenEngine.rijiaChart(for:row.clock,longitude:row.longitude).map(Self.day)
        case "zhiyun":return QimenEngine.zhiyunChart(for:row.clock,jigong:mode,angan:row.angan,longitude:row.longitude).map(Self.hour)
        case "chaibu":return QimenEngine.chart(for:row.clock,longitude:row.longitude,jigong:mode,angan:row.angan).map(Self.hour)
        default:return nil
        }
    }
    var title:String{
        switch self{case .hour(let c):return (c.yang ? "阳遁":"阴遁")+"\(c.ju)局 · "+c.sanyuan
        case .day(let c):return "日家 · "+(c.yang ? "阳遁":"阴遁")+"\(c.ju)局"}
    }
    var receipt:String{switch self{case .hour(let c):return c.receiptText();case .day(let c):return c.receiptText()}}
    var pillars:[String]{switch self{case .hour(let c):return c.pillars;case .day(let c):return c.pillars}}
    var slots:[XL14QimenSlot]{
        [4,9,2,3,5,7,8,1,6].compactMap{i in
            let title="\(i) "+(QimenEngine.palaceName[i] ?? "")
            switch self{
            case .hour(let c):
                guard let p=c.palaces[i] else{return nil}
                return XL14QimenSlot(id:String(i),title:title,star:[p.star,p.hostedStar].compactMap{$0}.joined(separator:"·"),door:p.door,god:p.god,stems:[p.tianStem,p.hostedTianStem,p.diStem].compactMap{$0}.joined(separator:"/"))
            case .day(let c):
                guard let p=c.palaces[i] else{return nil}
                return XL14QimenSlot(id:String(i),title:title,star:p.star,door:p.door,god:nil,stems:p.diStem)
            }
        }
    }
}
// Read-only presentation receipt. Xun leader is not a fixed star/door
// pair: the original engine locates its hidden stem on the actual earth plate.
struct XL22QimenHeader {
    let chart:QimenEngine.Chart
    var summary:String {
        "值符 "+chart.zhiFuStar+" · 值使 "+chart.zhiShiDoor+" · 旬空 "+chart.kongWang
    }
    var origin:String {
        guard let hour=chart.pillars.last,
              let leader=QimenEngine.xunShou(hourPillar:hour),
              leader.xun==chart.xunShou,
              let palace=chart.palaces.first(where:{$0.value.diStem==leader.dun})?.key,
              let name=QimenEngine.palaceName[palace] else {
            return "旬首 "+chart.xunShou+" · 遁干落宫待核"
        }
        return "旬首 "+leader.xun+" · 遁干 "+leader.dun+" · 地盘 "+name+"\(palace)宫"
    }
}
struct XL22Ziwei:View {
    @ObservedObject var model:XL22Model
    let edit:()->Void
    let ai:(XL22AIRequest)->Void
    @State private var chosen:String?
    @State private var showReading=false
    @State private var section=XL22ZiweiSection.chart
    @State private var period=XL22ZiweiPeriod.natal
    @State private var referenceYear=XL22ZiweiReference.currentYear
    @State private var lunarMonth=XL22ZiweiReference.currentMonth
    var body:some View {
        Group {
            if let chart=model.ziwei,let owner=model.owner {
                content(chart,owner:owner)
                    .onAppear { if chosen==nil {chosen=String(chart.mingGong)} }
                    .onChange(of:model.birth) {_,_ in resetSelection(chart)}
                    .onChange(of:period) {_,_ in focusPeriod(chart)}
                    .onChange(of:referenceYear) {_,_ in focusPeriod(chart)}
                    .onChange(of:lunarMonth) {_,_ in focusPeriod(chart)}
            } else {
                XL14Notice(title:"完善出生资料",message:"紫微使用命主真实出生时间计算。",icon:"sparkles",page:.ziwei,retry:edit)
            }
        }
    }
    private func content(_ chart:ZiweiChart,owner:UUID)->some View {
        VStack(spacing:12) {
            sectionControl
            switch section {
            case .chart:
                wheelCard(chart)
                if period != .natal {periodCard(chart)}
                if let i=chosen.flatMap(Int.init),chart.palaces.indices.contains(i) {detailCard(chart,at:i)}
                readingCard(chart)
                XL22ZiweiEncyclopedia(chart:chart)
            case .analysis:
                analysisCard(chart)
                XL22ZiweiWorkbench(chart:chart,chosen:$chosen)
                XL22ZiweiEncyclopedia(chart:chart)
            case .year:
                yearControl
                XL22ZiweiPeriodDetails(chart:chart,period:.decadal,year:referenceYear,month:lunarMonth)
                XL22ZiweiPeriodDetails(chart:chart,period:.annual,year:referenceYear,month:lunarMonth)
                monthControl
                XL22ZiweiPeriodDetails(chart:chart,period:.monthly,year:referenceYear,month:lunarMonth)
            case .combined:
                combinedCard(chart)
            }
            XL14Action("AI智能解读入口",symbol:"sparkles",page:.ziwei){
                ai(XL22AIRequest(owner:owner,title:"紫微解读",chart:summary(chart)))
            }
            XL22ChartReport(owner:owner,title:"紫微斗数资料报告",page:.ziwei,rows:XL22Ziwei.reportRows(chart),poster:XL22ChartPosterSnapshot.ziwei(owner:owner,birth:model.birth,chart:chart))
            Text("排盘依据：当前命主 · 天纪三合").font(.caption2)
                .accessibilityIdentifier("xl22.ziwei.end")
        }
    }
    private func starText(_ star:String,_ mutagen:String?)->String {star+(mutagen.map{"·"+$0} ?? "")}
    private func slots(_ chart:ZiweiChart)->[XL14ZiweiSlot] {
        chart.palaces.map { p in
            let title=p.name+" "+String(ZiweiCore.DZ[p.branch])
            let main=p.majors.map {starText($0.star,$0.mutagen)}
            let minor=p.minors.map {starText($0.star,$0.mutagen)}
            return XL14ZiweiSlot(id:String(p.branch),title:title,mainStars:main,minorStars:minor)
        }
    }
    private func wheelCard(_ chart:ZiweiChart)->some View {
        let title=chart.juName+" · 命宫 "+String(ZiweiCore.DZ[chart.mingGong])
        let leap=AppSettings.ziweiLeapNext ? "闰月归下月":"闰月归本月"
        let late=AppSettings.ziweiLateZiNext ? "晚子作次日":"晚子作当日"
        let rule="身宫 "+String(ZiweiCore.DZ[chart.shenGong])+" · "+leap+" · "+late
        return XL14Glass(page:.ziwei) {
            VStack(alignment:.leading,spacing:7) {
                XL22SectionTitle(title:"命盘",page:.ziwei)
                Text(title).font(.headline).accessibilityIdentifier("xl22.ziwei.receipt")
                Text(chart.lunarText).font(.caption)
                Text(rule).font(.caption2)
                periodControl
                XL14ZiweiWheel(slots:slots(chart),centerArt:"XL22ZiweiArt",selected:$chosen,showMajorStars:true)
            }
        }
    }
    private var sectionControl:some View {
        XL14Glass(page:.ziwei,radius:14) {
            HStack(spacing:4) {
                ForEach(XL22ZiweiSection.allCases,id:\.self){item in
                    XL22ZiweiChoice(title:item.rawValue,selected:section==item) {section=item}
                        .accessibilityIdentifier("xl22.ziwei.section."+item.key)
                }
            }
        }
    }
    private var periodControl:some View {
        HStack(spacing:4) {
            ForEach(XL22ZiweiPeriod.allCases,id:\.self){item in
                XL22ZiweiChoice(title:item.rawValue,selected:period==item){period=item}
                    .accessibilityIdentifier("xl22.ziwei.period."+item.key)
            }
        }
    }
    private var yearControl:some View {
        XL14Glass(page:.ziwei) {
            Stepper(value:$referenceYear,in:1901...2098) {
                Text("参考年份 \(String(referenceYear)) 年").font(.subheadline.monospacedDigit())
            }.accessibilityValue(String(referenceYear)).accessibilityIdentifier("xl22.ziwei.referenceYear")
        }
    }
    private var monthControl:some View {
        XL14Glass(page:.ziwei) {
            Stepper(value:$lunarMonth,in:1...12) {
                Text("农历 \(lunarMonth) 月").font(.subheadline.monospacedDigit())
            }.accessibilityIdentifier("xl22.ziwei.lunarMonth")
        }
    }
    private func periodCard(_ chart:ZiweiChart)->some View {
        VStack(spacing:8) {
            yearControl
            if period == .monthly {monthControl}
            XL22ZiweiPeriodDetails(chart:chart,period:period,year:referenceYear,month:lunarMonth)
        }
    }
    private func resetSelection(_ chart:ZiweiChart) {
        section = .chart;period = .natal;chosen=String(chart.mingGong);showReading=false
    }
    private func focusPeriod(_ chart:ZiweiChart) {
        let reference=XL22ZiweiReference(chart:chart,year:referenceYear,month:lunarMonth)
        let branch:Int?
        switch period {
        case .natal: branch=chart.mingGong
        case .decadal: branch=reference.decadal?.branch
        case .annual: branch=reference.age>0 ? reference.branch : nil
        case .monthly: branch=reference.age>0 ? reference.monthBranch : nil
        }
        chosen=branch.map(String.init)
    }
    private func analysisCard(_ chart:ZiweiChart)->some View {
        XL14Glass(page:.ziwei) {
            VStack(alignment:.leading,spacing:10) {
                XL22SectionTitle(title:"盘面解析",page:.ziwei)
                Text("命宫、身宫、三方四正与四化 · 原引擎依据")
                    .font(.caption)
                XL22ZiweiReadings(chart:chart)
                Divider()
                Text("十二宫主辅星").font(.headline)
                ForEach(chart.palaces,id:\.branch){p in
                    VStack(alignment:.leading,spacing:3) {
                        Text(p.name+" "+String(ZiweiCore.DZ[p.branch])).font(.subheadline.weight(.semibold))
                        Text(p.majors.isEmpty ? "无主星" : p.majors.map{starText($0.star,$0.mutagen)}.joined(separator:" · "))
                        Text(p.minors.isEmpty ? "无辅星" : p.minors.map{starText($0.star,$0.mutagen)}.joined(separator:" · ")).font(.caption)
                    }.frame(maxWidth:.infinity,alignment:.leading)
                    Divider()
                }
            }
        }
    }
    private func combinedCard(_ chart:ZiweiChart)->some View {
        XL14Glass(page:.ziwei) {
            VStack(alignment:.leading,spacing:10) {
                XL22SectionTitle(title:"三术合参",page:.ziwei)
                Text("当前命主的真实排盘并列核对").font(.caption)
                Text("八字").font(.headline)
                if let bazi=model.bazi {
                    Text(bazi.pillars.joined(separator:" · "))
                    Text("日主 "+bazi.rizhu).font(.caption)
                } else {Text("尚未取得八字盘").font(.caption)}
                Divider()
                Text("紫微").font(.headline)
                Text(chart.juName+" · 命宫 "+String(ZiweiCore.DZ[chart.mingGong]))
                Text(chart.palaces[chart.mingGong].majors.map{starText($0.star,$0.mutagen)}.joined(separator:" · "))
                Divider()
                Text("奇门").font(.headline)
                if let qimen=model.qimen,let input=model.qimenInput {
                    Text(qimen.title)
                    Text(XL22Model.clockText(input.clock)+" 北京时间").font(.caption)
                    Text(qimen.pillars.joined(separator:" · ")).font(.caption)
                } else {Text("当前命主尚未起局，请先完成奇门排盘。").font(.caption)}
                Text("仅并列展示已有引擎结果，不生成未经验证的合参评分或断语。").font(.caption2)
            }.frame(maxWidth:.infinity,alignment:.leading)
        }
    }
    private func detailCard(_ chart:ZiweiChart,at i:Int)->some View {
        let p=chart.palaces[i]
        let title=p.stem+String(ZiweiCore.DZ[p.branch])+" · 大限 "+p.decadal.map(String.init).joined(separator:"—")
        let stars=p.majors.map { s in
            s.star+" · "+ZiweiBrightness.of(s.star,branch:p.branch)+(s.mutagen.map{" · "+$0} ?? "")
        }
        let fly=ZiweiCore.flyFrom(chart,branch:p.branch).map { $0.kind+" "+$0.star+" → "+$0.target }
        return XL14Glass(page:.ziwei) {
            VStack(alignment:.leading,spacing:6) {
                XL22SectionTitle(title:p.name+"详解",page:.ziwei)
                Text(title)
                ForEach(stars.indices,id:\.self){i in Text(stars[i])}
                ForEach(fly.indices,id:\.self){i in Text(fly[i]).font(.caption)}
                Divider()
                XL22ZiweiPlainPalace(chart:chart,index:i)
                XL22ZiweiPalaceReading(chart:chart,index:i)
            }.frame(maxWidth:.infinity,alignment:.leading)
        }
    }
    private func readingCard(_ chart:ZiweiChart)->some View {
        let ordered=chart.palaces.sorted{($0.decadal.first ?? 0)<($1.decadal.first ?? 0)}
        return XL14Glass(page:.ziwei) {
            VStack(alignment:.leading,spacing:6) {
                XL22SectionTitle(title:"大限与三方四正",page:.ziwei)
                ScrollView(.horizontal,showsIndicators:false) {
                    HStack { ForEach(ordered,id:\.branch) { p in
                        Button {chosen=String(p.branch)} label:{
                            VStack {Text(p.name);Text(p.decadal.map(String.init).joined(separator:"—")).font(.caption2)}
                                .padding(8).overlay{RoundedRectangle(cornerRadius:8).strokeBorder(XL14Palette.gold)}
                        }.buttonStyle(.plain)
                    }}
                }
                Button(showReading ? "收起旧引擎解读":"展开旧引擎解读"){showReading.toggle()}
                if showReading { XL22ZiweiReadings(chart:chart) }
            }
        }
    }
    static func reportRows(_ chart:ZiweiChart)->[String]{
        func starText(_ star:String,_ mutagen:String?)->String {star+(mutagen.map{"·"+$0} ?? "")}
        var rows=[reportSummary(chart),"本命十二宫及主辅星"]
        for p in chart.palaces {
            let stars=p.majors.map{starText($0.star,$0.mutagen)}+p.minors.map{starText($0.star,$0.mutagen)}
            rows.append(p.name+" "+String(ZiweiCore.DZ[p.branch])+" · "+(stars.isEmpty ? "无表列星曜":stars.joined(separator:"、")))
            rows.append("大限 "+p.decadal.map(String.init).joined(separator:"—"))
            let brightness=p.majors.map{s in s.star+" · "+ZiweiBrightness.of(s.star,branch:p.branch)}
            if !brightness.isEmpty{rows.append("主星亮度表："+brightness.joined(separator:"、"))}
            let fly=ZiweiCore.flyFrom(chart,branch:p.branch).map{$0.kind+" "+$0.star+" → "+$0.target}
            if !fly.isEmpty{rows.append("宫干飞化："+fly.joined(separator:"；"))}
        }
        rows.append("本命资料及传统规则依据，不预测现实事件。")
        return rows
    }
    private func summary(_ chart:ZiweiChart)->String {Self.reportSummary(chart)}
    private static func reportSummary(_ chart:ZiweiChart)->String {
        let lines=chart.palaces.map { p -> String in
            let main=p.majors.map{$0.star}.joined(separator:"、")
            let minor=p.minors.map{$0.star}.joined(separator:"、")
            return p.name+"："+main+"；"+minor
        }
        return chart.juName+"；"+lines.joined(separator:"\n")
    }
}
private struct XL22ZiweiReadings:View {
    let chart:ZiweiChart
    var body:some View {
        let rows=ZiweiReading.cards(chart:chart)
        VStack(alignment:.leading,spacing:8) {
            ForEach(rows.indices,id:\.self){i in
                VStack(alignment:.leading,spacing:4){
                    Text(rows[i].title).font(.headline)
                    Text(rows[i].conclusion)
                    Text(rows[i].facts+" · "+rows[i].source).font(.caption2)
                }
            }
        }
    }
}
struct XL22Qimen:View {
    @ObservedObject var model:XL22Model
    let edit:()->Void
    let ai:(XL22AIRequest)->Void
    @State private var clock=Date()
    @State private var longitude=""
    @State private var method="chaibu"
    @State private var jigong="kun2"
    @State private var angan=true
    @State private var selected:String?
    @State private var issue=""
    @State private var dirty=false
    var body:some View {
        VStack(spacing:12) {
            inputCard
            if let result=model.qimen,let owner=model.owner,!dirty {resultContent(result,owner:owner)}
            else {Text("输入起局时间并计算，未排盘不显示九宫示例。").font(.caption)}
        }.onAppear{load()}
         .onChange(of:model.qimenInput){_,_ in load()}
         .onChange(of:clock){_,_ in changed()}.onChange(of:longitude){_,_ in changed()}
         .onChange(of:method){_,_ in changed()}.onChange(of:jigong){_,_ in changed()}.onChange(of:angan){_,_ in changed()}
    }
    private var inputCard:some View {
        XL14Glass(page:.qimen) {
            VStack(alignment:.leading,spacing:8) {
                XL22SectionTitle(title:"奇门通甲",page:.qimen)
                VStack(alignment:.leading,spacing:6) {
                    Text("起局时间（北京时间）")
                        .font(.subheadline)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .frame(maxWidth:.infinity,alignment:.leading)
                        .accessibilityIdentifier("xl22.qimen.clock.label")
                    DatePicker("起局时间（北京时间）",selection:$clock,displayedComponents:[.date,.hourAndMinute])
                        .labelsHidden()
                        .datePickerStyle(.compact)
                        .environment(\.locale,Locale(identifier:"zh_CN"))
                        .environment(\.timeZone,TimeZone(secondsFromGMT:28800)!)
                        .accessibilityLabel("起局时间（北京时间）")
                        .accessibilityIdentifier("xl22.qimen.clock")
                }
                Picker("定局法",selection:$method){Text("拆补").tag("chaibu");Text("置闰").tag("zhiyun");Text("日家").tag("rijia")}.pickerStyle(.segmented)
                if method != "rijia" {
                    Picker("寄宫",selection:$jigong){ForEach(QimenJigong.allCases,id:\.rawValue){Text($0.name).tag($0.rawValue)}}
                    Toggle("暗干",isOn:$angan)
                }
                XL14Field("经度（可空）",hint:"东经为正",value:$longitude,page:.qimen)
                HStack {
                    XL14Action("现在",symbol:"clock",page:.qimen){clock=Date()}
                    XL14Action("排盘分析",symbol:"square.grid.3x3",page:.qimen,enabled:model.owner != nil){calculate()}.accessibilityIdentifier("xl22.qimen.calculate")
                }
                if model.owner==nil {Button("先添加命主",action:edit)}
                if !issue.isEmpty {Text(issue).font(.caption)}
            }
        }
    }
    private func resultContent(_ result:XL22QimenResult,owner:UUID)->some View {
        VStack(spacing:12) {
            resultCard(result)
            if case .hour(let c)=result,let i=selected.flatMap(Int.init),let p=c.palaces[i] {XL22QimenDetail(index:i,palace:p)}
            XL22QimenWorkbench(result:result,selected:$selected)
            if let input=model.qimenInput{
                XL22QimenCaseWorkspace(input:input,result:result,store:model.store,selected:$selected,ai:ai)
                    .id(input.owner.uuidString+"|"+String(input.clock.timeIntervalSince1970)+"|"+input.method+"|"+input.jigong+"|"+String(input.angan)+"|"+String(input.longitude ?? 999))
            }
            XL14Action("AI解读入口",symbol:"sparkles",page:.qimen){
                ai(XL22AIRequest(owner:owner,title:"奇门解读",chart:summary(result)))
            }
            XL22ChartReport(owner:owner,title:"奇门九宫资料报告",page:.qimen,rows:[summary(result)],poster:XL22ChartPosterSnapshot.qimen(owner:owner,input:model.qimenInput,result:result))
            Text("排盘依据：当前命主 · 起局参数").font(.caption2)
                .accessibilityIdentifier("xl22.qimen.end")
        }
    }
    private func resultCard(_ result:XL22QimenResult)->some View {
        XL14Glass(page:.qimen) {
            VStack(alignment:.leading,spacing:7) {
                XL22SectionTitle(title:"本局概览",page:.qimen)
                Text(result.title).font(.title2).accessibilityIdentifier("xl22.qimen.receipt")
                Text(result.pillars.joined(separator:" · ")).font(.caption)
                if case .hour(let c)=result {
                    let header=XL22QimenHeader(chart:c)
                    Text(verbatim:header.summary).font(.subheadline)
                        .accessibilityIdentifier("xl22.qimen.zhi")
                    Text(verbatim:header.origin).font(.caption)
                        .accessibilityIdentifier("xl22.qimen.xun.origin")
                }
                XL14QimenGrid(slots:result.slots,selected:$selected)
                    .accessibilityIdentifier("xl22.qimen.grid")
                Text(result.receipt).font(.caption2)
            }
        }
    }
    static func reportRows(_ result:XL22QimenResult)->[String] {
        let rows=result.slots.map { s -> String in
            let data=[s.star,s.door,s.god,s.stems].compactMap{$0}.joined(separator:" ")
            return s.title+" "+data
        }
        return [result.title,result.receipt]+rows
    }
    private func summary(_ result:XL22QimenResult)->String {
        Self.reportRows(result).joined(separator:"\n")
    }
    private func load() {
        if let row=model.qimenInput {clock=row.clock;longitude=row.longitude.map{String($0)} ?? "";method=row.method;jigong=row.jigong;angan=row.angan}
        else {clock=Date();longitude="";method="chaibu";jigong="kun2";angan=true}
        dirty=false;selected=nil;issue=""
    }
    private func changed() {
        guard let row=model.qimenInput else{dirty=true;return}
        dirty=clock != row.clock || longitude != (row.longitude.map{String($0)} ?? "") || method != row.method || jigong != row.jigong || angan != row.angan
    }
    private func calculate() {
        guard let owner=model.owner else{return}
        let raw=longitude.trimmingCharacters(in:.whitespacesAndNewlines)
        guard raw.isEmpty || Double(raw) != nil else{issue="经度格式错误";return}
        let row=XL22QimenInput(owner:owner,clock:clock,longitude:Double(raw),method:method,jigong:jigong,angan:angan)
        guard row.valid else{issue="时间或经度超出范围";return}
        Task{if await model.saveQimen(row){load();dirty=false}else{issue=model.error ?? "起局失败"}}
    }
}
private struct XL22QimenDetail:View {
    let index:Int
    let palace:QimenEngine.Palace
    private var stemLine:String {
        let a:String=palace.diStem
        let b:String=palace.tianStem ?? "—"
        let c:String=palace.angan ?? "—"
        return ["地盘 "+a,"天盘 "+b,"暗干 "+c].joined(separator:" · ")
    }
    private var patternLines:[String] {
        palace.patterns.map { p in "\(p.name)：\(p.note)" }
    }
    var body:some View {
        let title:String="\(index)宫详解"
        let stems:String=stemLine
        let note:String?=palace.keYingNote
        let patterns:[String]=patternLines
        let flags:String=harms
        return XL14Glass(page:.qimen) {
            VStack(alignment:.leading,spacing:5) {
                XL22SectionTitle(title:title,page:.qimen)
                Text(verbatim:stems)
                if let note {Text(verbatim:note).font(.caption)}
                ForEach(patterns.indices,id:\.self){ i in Text(verbatim:patterns[i]).font(.caption)}
                Text(verbatim:flags).font(.caption2)
            }.frame(maxWidth:.infinity,alignment:.leading)
        }
    }
    private var harms:String {
        let labels=["空亡","击刑","入墓","门迫"]
        let values=[palace.siHaiKong,palace.siHaiJiXing,palace.siHaiRuMu,palace.siHaiMenPo]
        return zip(labels,values).map{$0.0+" "+($0.1 ? "是":"否")}.joined(separator:" · ")
    }
}


// B3 page-local content switches. Temporal fields use the same core functions
// and month stem formula as the frozen legacy ZiweiYearView.
private enum XL22ZiweiSection:String,CaseIterable {
    case chart="命盘",analysis="盘面解析",year="流年运势",combined="三术合参"
    var key:String {switch self{case .chart:return "chart";case .analysis:return "analysis";case .year:return "year";case .combined:return "combined"}}
}
private enum XL22ZiweiPeriod:String,CaseIterable {
    case natal="本命盘",decadal="大限",annual="流年",monthly="流月"
    var key:String {switch self{case .natal:return "natal";case .decadal:return "decadal";case .annual:return "annual";case .monthly:return "monthly"}}
}
private struct XL22ZiweiChoice:View {
    let title:String;let selected:Bool;let action:()->Void
    var body:some View {
        Button(action:action) {
            Text(title).font(.caption.weight(selected ? .semibold : .regular))
                .lineLimit(1).minimumScaleFactor(0.7)
                .frame(maxWidth:.infinity,minHeight:44)
                .foregroundStyle(selected ? XL14Page.ziwei.base : XL14Page.ziwei.ink)
                .background {RoundedRectangle(cornerRadius:10).fill(selected ? XL14Palette.gold : XL14Page.ziwei.base.opacity(0.6))}
                .overlay {RoundedRectangle(cornerRadius:10).strokeBorder(XL14Palette.gold.opacity(selected ? 1 : 0.38))}
        }.buttonStyle(.plain).accessibilityAddTraits(selected ? .isSelected : [])
    }
}
private struct XL22ZiweiReference {
    let chart:ZiweiChart
    let year:Int
    let month:Int
    private static var beijing:DateComponents {
        var cal=Calendar(identifier:.gregorian)
        cal.timeZone=TimeZone(secondsFromGMT:28800)!
        return cal.dateComponents([.year,.month,.day,.hour,.minute],from:Date())
    }
    static var currentYear:Int {min(2098,max(1901,beijing.year ?? 2026))}
    static var currentMonth:Int {
        let c=beijing
        let solar=Solar.fromYmdHms(year:currentYear,month:c.month ?? 1,day:c.day ?? 1,hour:c.hour ?? 12,minute:c.minute ?? 0)
        return min(12,max(1,abs(solar.lunar.month)))
    }
    private var yearLunar:Solar {
        Solar.fromYmdHms(year:year,month:7,day:1,hour:12,minute:0)
    }
    var stem:String {String(ZiweiCore.TG[yearLunar.lunar.yearGanIndex % 10])}
    var branch:Int {yearLunar.lunar.yearZhiIndex % 12}
    var age:Int {year-chart.birthYear+1}
    var decadal:ZiweiPalace? {
        guard age>0 else{return nil}
        return chart.palaces.first{p in
            guard let lo=p.decadal.first,let hi=p.decadal.last else{return false}
            return lo<=age && age<=hi
        }
    }
    var smallLimit:Int {ZiweiCore.xiaoxian(birthYearBranch:chart.birthYearBranch,age:age,isMale:chart.isMale)}
    var monthBranch:Int {ZiweiCore.monthPalace(chart,year:year,lunarMonth:month)}
    var monthStem:String {
        let index=(yearLunar.lunar.yearGanIndex % 5)*2+2+(month-1)
        return String(ZiweiCore.TG[index % 10])
    }
    var names:[Int:String] {ZiweiCore.yearNames(yearBranch:branch)}
    func palaceText(_ b:Int)->String {
        chart.palaces[b].name+" · "+String(ZiweiCore.DZ[b])
    }
    func transforms(_ stem:String)->[String] {
        ZiweiCore.mutagens(ofStem:stem).map {row in
            let palace=ZiweiCore.palaceOf(chart,star:row.star)?.name ?? "未安星"
            return row.star+"·"+row.kind+" → "+palace
        }
    }
}
private struct XL22ZiweiPeriodDetails:View {
    let chart:ZiweiChart;let period:XL22ZiweiPeriod;let year:Int;let month:Int
    private var reference:XL22ZiweiReference {XL22ZiweiReference(chart:chart,year:year,month:month)}
    var body:some View {
        XL14Glass(page:.ziwei) {
            VStack(alignment:.leading,spacing:8) {
                XL22SectionTitle(title:period.rawValue+"依据",page:.ziwei)
                if reference.age<=0 {
                    Text("参考年份早于出生年，不生成运势。")
                } else {
                    switch period {
                    case .natal: Text(chart.lunarText)
                    case .decadal: decadal
                    case .annual: annual
                    case .monthly: monthly
                    }
                }
            }.frame(maxWidth:.infinity,alignment:.leading)
             .accessibilityIdentifier("xl22.ziwei.data."+period.key)
        }
    }
    private var decadal:some View {
        VStack(alignment:.leading,spacing:6) {
            Text("参考 \(String(year)) 年 · 虚岁约 \(reference.age)")
            if let p=reference.decadal {
                Text("当前大限 "+reference.palaceText(p.branch)).font(.headline)
                Text(p.decadal.map(String.init).joined(separator:"—")+"岁")
                Text("本命主星："+(p.majors.isEmpty ? "无主星":p.majors.map{$0.star}.joined(separator:"、")))
                transformRows(p.stem)
            } else {Text("参考虚岁不在已有大限表范围内")}
            ForEach(chart.palaces.sorted{($0.decadal.first ?? 0)<($1.decadal.first ?? 0)},id:\.branch){p in
                HStack {
                    Text(p.name)
                    Spacer()
                    Text(p.decadal.map(String.init).joined(separator:"—")+"岁").monospacedDigit()
                }.font(.caption).foregroundStyle(p.branch==reference.decadal?.branch ? XL14Palette.gold : XL14Page.ziwei.ink)
            }
        }
    }
    private var annual:some View {
        VStack(alignment:.leading,spacing:6) {
            Text("\(String(year)) \(reference.stem)\(ZiweiCore.DZ[reference.branch])年").font(.headline)
            Text("流年命宫 "+reference.palaceText(reference.branch))
            Text("小限（虚岁约 \(reference.age)）"+reference.palaceText(reference.smallLimit))
            transformRows(reference.stem)
            LazyVGrid(columns:[GridItem(.flexible()),GridItem(.flexible()),GridItem(.flexible())],spacing:5) {
                ForEach(0..<12,id:\.self){b in
                    VStack(alignment:.leading,spacing:2) {
                        Text(reference.names[b] ?? "—").font(.caption.weight(.semibold))
                        Text("本命 "+chart.palaces[b].name).font(.caption2)
                    }.frame(maxWidth:.infinity,alignment:.leading).padding(5)
                     .background {RoundedRectangle(cornerRadius:6).fill(b==reference.branch ? XL14Palette.gold.opacity(0.28):XL14Page.ziwei.base)}
                }
            }
        }
    }
    private var monthly:some View {
        VStack(alignment:.leading,spacing:6) {
            Text("\(String(year)) 年 · 农历 \(month) 月").font(.headline)
            Text("斗君 "+reference.palaceText(ZiweiCore.doujun(chart,year:year)))
            Text("流月命宫 "+reference.palaceText(reference.monthBranch))
            Text("月干 "+reference.monthStem)
            transformRows(reference.monthStem)
            Text("沿用既有斗君流月口径；月份为1—12，不另造闰月规则。").font(.caption2)
        }
    }
    private func transformRows(_ stem:String)->some View {
        VStack(alignment:.leading,spacing:4) {
            Text(stem+"干四化").font(.caption.weight(.semibold))
            ForEach(reference.transforms(stem),id:\.self){row in
                Text(verbatim:row).font(.subheadline.weight(.medium))
                    .environment(\.locale,Locale(identifier:"zh_Hans_CN"))
            }
        }
    }
}

// Reserve the floating tab bar's hit region only on the two B pages.
// The shared navigation component, selection and all other pages are untouched.
struct XL22BViewport:ViewModifier {
    let page:XL14Page
    @ScaledMetric(relativeTo:.body) private var bottomClearance:CGFloat=76
    @ViewBuilder func body(content:Content)->some View {
        // The custom persistent tab strip overlays the page on iOS 26.
        // Run 47622053834: at maximum scroll the home footer was y=810.7...824.0
        // while the tab button started at y=769.7. Reserve the same viewport
        // clearance already used by Ziwei/Qimen for every formal page.
        let viewport=content.padding(.bottom,bottomClearance).clipped()
        if page == .ziwei || page == .qimen {
            viewport.accessibilityIdentifier("xl22."+page.rawValue+".scroll")
        } else {viewport}
    }
}

private struct XL22ZiweiWorkbench:View {
    let chart:ZiweiChart
    @Binding var chosen:String?
    @State private var expanded=false
    private var index:Int {
        if let i=chosen.flatMap(Int.init),chart.palaces.indices.contains(i){return i}
        return chart.mingGong
    }
    var body:some View{
        XL14Glass(page:.ziwei){
            VStack(alignment:.leading,spacing:8){
                XL22WorkspaceToggle(title:"十二宫专题工作台",id:"xl22.ziwei.workbench",expanded:$expanded)
                if expanded { VStack(alignment:.leading,spacing:10){
                    selectedReceipt
                    palacePicker
                    palaceDetails
                    relatedPalaces
                    transformations
                    XL22ZiweiPalaceReading(chart:chart,index:index)
                    Text("按实际命盘及宫位关系展示，不将传统星曜推演视为现实事件定论。").font(.caption2)
                }.frame(maxWidth:.infinity,alignment:.leading).padding(.top,8) }
            }
        }
    }
    private var selectedReceipt:some View{
        let p=chart.palaces[index]
        let title=p.name+" · "+p.stem+String(ZiweiCore.DZ[p.branch])
        return Text(title).font(.headline).accessibilityIdentifier("xl22.ziwei.workbench.receipt")
    }
    private var palacePicker:some View{
        let selection=Binding<Int>(get:{index},set:{chosen=String($0)})
        return Picker("查询宫位",selection:selection){
            ForEach(chart.palaces,id:\.branch){p in Text(p.name+" "+String(ZiweiCore.DZ[p.branch])).tag(p.branch)}
        }.accessibilityIdentifier("xl22.ziwei.workbench.palace")
    }
    private var palaceDetails:some View{
        let p=chart.palaces[index]
        return VStack(alignment:.leading,spacing:5){
            Text("大限 "+p.decadal.map(String.init).joined(separator:"—")).font(.caption)
            ForEach(p.majors.indices,id:\.self){i in
                let s=p.majors[i]
                Text(s.star+" · "+ZiweiBrightness.of(s.star,branch:p.branch)+(s.mutagen.map{" · "+$0} ?? "")).font(.subheadline)
            }
            if p.majors.isEmpty{Text("本宫无主星")}
            Text("辅星："+(p.minors.isEmpty ? "无":p.minors.map{$0.star}.joined(separator:"、"))).font(.caption)
        }
    }
    private var relatedPalaces:some View{
        let b=chart.palaces[index].branch
        let branches=[b,(b+4)%12,(b+8)%12,(b+6)%12]
        let rows:[String]=branches.map{i in
            let p=chart.palaces[i]
            let stars=p.majors.map{$0.star}.joined(separator:"、")
            let label=stars.isEmpty ? "无主星":stars
            return "\(p.name) \(ZiweiCore.DZ[i]) · \(label)"
        }
        return XL22WorkbenchRows(title:"本宫、三方、对宫",rows:rows)
    }
    private var transformations:some View{
        let fly=ZiweiCore.flyFrom(chart,branch:chart.palaces[index].branch)
        return VStack(alignment:.leading,spacing:5){
            Text("宫干飞化").font(.headline)
            ForEach(fly.indices,id:\.self){i in Text(fly[i].kind+" "+fly[i].star+" → "+fly[i].target).font(.caption)}
        }
    }
}
private struct XL22QimenWorkbench:View {
    let result:XL22QimenResult
    @Binding var selected:String?
    @State private var expanded=false
    private var current:String {selected ?? result.slots.first?.id ?? ""}
    var body:some View{
        XL14Glass(page:.qimen){
            VStack(alignment:.leading,spacing:8){
                XL22WorkspaceToggle(title:"九宫专项工作台",id:"xl22.qimen.workbench",expanded:$expanded)
                if expanded {workspaceContent}
            }
        }
    }
    private var workspaceContent:some View{
        VStack(alignment:.leading,spacing:10){
            selectedSummary
            palacePicker
            selectedDetail
            XL22WorkbenchRows(title:"全局九宫资料",rows:allRows)
            Text("日家盘不套用时家盘四害或值符值使；仅展示该定局法的实际字段。").font(.caption2)
        }.frame(maxWidth:.infinity,alignment:.leading).padding(.top,8)
    }
    private var palacePicker:some View{
        let choice=Binding<String>(get:{current},set:{selected=$0})
        return Picker("宫位",selection:choice){
            ForEach(result.slots){slot in Text(slot.title).tag(slot.id)}
        }.accessibilityIdentifier("xl22.qimen.workbench.palace")
    }
    @ViewBuilder private var selectedSummary:some View{
        if let slot=result.slots.first(where:{$0.id==current}){
            let star=slot.star ?? "未列"
            let door=slot.door ?? "未列"
            let god=slot.god ?? "本盘未列"
            let stems=slot.stems ?? "未列"
            VStack(alignment:.leading,spacing:4){
                Text(slot.title+" · 宫位资料").font(.headline).accessibilityIdentifier("xl22.qimen.workbench.receipt")
                Text("九星 \(star) · 八门 \(door)").font(.caption)
                Text("八神 \(god) · 干支 \(stems)").font(.caption)
            }
        }
    }
    @ViewBuilder private var selectedDetail:some View{
        if case .hour(let chart)=result,let i=Int(current),let p=chart.palaces[i]{
            XL22QimenDetail(index:i,palace:p)
        }
    }
    private var allRows:[String]{
        result.slots.map{slot in
            let detail=[slot.star,slot.door,slot.god,slot.stems].compactMap{$0}.joined(separator:" · ")
            return slot.title+" · "+detail
        }
    }

}

private struct XL22WorkbenchRows:View {
    let title:String
    let rows:[String]
    var body:some View{
        VStack(alignment:.leading,spacing:5){
            Text(title).font(.headline)
            ForEach(rows.indices,id:\.self){i in Text(rows[i]).font(.caption)}
        }.frame(maxWidth:.infinity,alignment:.leading)
    }
}

private struct XL22ZiweiPalaceReading:View{
    let chart:ZiweiChart
    let index:Int
    private var lines:[String]{
        let palace=chart.palaces[index]
        return palace.majors.compactMap{star in
            let note=ZiweiReading.palaceRoles[palace.name]?[star.star] ?? ZiweiReading.starNature[star.star]
            return note.map{star.star+" · "+$0}
        }
    }
    var body:some View{
        VStack(alignment:.leading,spacing:5){
            Text("宫位传统取象").font(.headline)
            if lines.isEmpty{Text("本宫无可直接匹配的主星释义；查三方四正，不补造断语。").font(.caption)}
            ForEach(lines.indices,id:\.self){i in Text(lines[i]).font(.caption)}
            Text("来源：正式工程星曜性情库及宫位角色注（天纪三合）。非典籍逐字原文，非现实预测。").font(.caption2)
        }.frame(maxWidth:.infinity,alignment:.leading)
    }
}
private struct XL22ZiweiEncyclopedia:View{
    let chart:ZiweiChart
    @State private var expanded=false
    @State private var star="紫微"
    private var names:[String]{ZiweiReading.starNature.keys.sorted()}
    private var placements:[String]{
        chart.palaces.compactMap{p in
            let found=p.majors.contains{$0.star==star} || p.minors.contains{$0.star==star}
            guard found else{return nil}
            let brightness=ZiweiBrightness.of(star,branch:p.branch)
            return p.name+" · "+String(ZiweiCore.DZ[p.branch])+" · "+(brightness.isEmpty ? "无表列亮度":brightness)
        }
    }
    var body:some View{
        XL14Glass(page:.ziwei){
            DisclosureGroup("星曜百科",isExpanded:$expanded){
                VStack(alignment:.leading,spacing:7){
                    Picker("主星",selection:$star){ForEach(names,id:\.self){Text($0).tag($0)}}
                    Text(star+" · 星曜释义").font(.headline).accessibilityIdentifier("xl22.ziwei.encyclopedia.star")
                    Text(ZiweiReading.starNature[star] ?? "未取得星曜释义").font(.caption)
                    XL22WorkbenchRows(title:"当前命盘实际落宫",rows:placements)
                    if placements.isEmpty{Text("当前盘未找到该星").font(.caption)}
                    Text("传统星曜取象及亮度表，不代表人的能力、资产、健康或真实事件。").font(.caption2)
                }.frame(maxWidth:.infinity,alignment:.leading).padding(.top,8)
            }
        }
    }
}

struct XL22WorkspaceToggle:View{
    let title:String
    let id:String
    @Binding var expanded:Bool
    var body:some View{
        Button{expanded.toggle()}label:{
            HStack{
                Text(title).font(.headline)
                Spacer()
                Image(systemName:expanded ? "chevron.up":"chevron.down").accessibilityHidden(true)
            }.frame(minHeight:44).contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityLabel(title).accessibilityValue(expanded ? "已展开":"已收起")
         .accessibilityIdentifier(id)
    }
}

private struct XL22ZiweiPlainPalace:View{
    let chart:ZiweiChart
    let index:Int
    private var rows:[String]{
        let p=chart.palaces[index]
        let main=p.majors.map{$0.star}.joined(separator:"、")
        let minor=p.minors.map{$0.star}.joined(separator:"、")
        let relation=[(p.branch+4)%12,(p.branch+8)%12,(p.branch+6)%12].map{chart.palaces[$0].name}.joined(separator:"、")
        return ["正在查看"+p.name+"，地支为"+String(ZiweiCore.DZ[p.branch])+"。",main.isEmpty ? "本宫没有表列主星，需要连同相关宫位阅读。":"本宫主星："+main+"。",minor.isEmpty ? "本宫没有表列辅星。":"本宫辅星："+minor+"。","三方四正是本宫与另外三个相关宫位： "+relation+"。","亮度、四化及大限属于传统排盘术语，不是能力评分或现实事件保证。"]
    }
    var body:some View{
        VStack(alignment:.leading,spacing:5){
            Text("通俗解读 · 当前宫位").font(.headline).accessibilityIdentifier("xl22.ziwei.plain.receipt")
            ForEach(rows.indices,id:\.self){i in Text(rows[i]).font(.caption)}
        }.frame(maxWidth:.infinity,alignment:.leading)
    }
}
