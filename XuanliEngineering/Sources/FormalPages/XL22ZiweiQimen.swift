import SwiftUI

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
struct XL22Ziwei:View {
    @ObservedObject var model:XL22Model
    let edit:()->Void
    let ai:(XL22AIRequest)->Void
    @State private var chosen:String?
    @State private var showReading=false
    var body:some View {
        Group {
            if let chart=model.ziwei,let owner=model.owner {
                content(chart,owner:owner)
                    .onAppear { if chosen==nil {chosen=String(chart.mingGong)} }
                    .onChange(of:model.birth) {_,_ in chosen=String(chart.mingGong)}
            } else {
                XL14Notice(title:"完善出生资料",message:"紫微使用命主真实出生时间计算。",icon:"sparkles",page:.ziwei,retry:edit)
            }
        }
    }
    private func content(_ chart:ZiweiChart,owner:UUID)->some View {
        VStack(spacing:12) {
            wheelCard(chart)
            if let i=chosen.flatMap(Int.init),chart.palaces.indices.contains(i) {detailCard(chart,at:i)}
            readingCard(chart)
            XL14Action("AI智能解读入口",symbol:"sparkles",page:.ziwei){
                ai(XL22AIRequest(owner:owner,title:"紫微解读",chart:summary(chart)))
            }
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
                XL14ZiweiWheel(slots:slots(chart),centerArt:"XL22ZiweiArt",selected:$chosen)
            }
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
    private func summary(_ chart:ZiweiChart)->String {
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
                        .fixedSize(horizontal:true,vertical:false)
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
            XL14Action("AI解读入口",symbol:"sparkles",page:.qimen){
                ai(XL22AIRequest(owner:owner,title:"奇门解读",chart:summary(result)))
            }
        }
    }
    private func resultCard(_ result:XL22QimenResult)->some View {
        XL14Glass(page:.qimen) {
            VStack(alignment:.leading,spacing:7) {
                XL22SectionTitle(title:"本局概览",page:.qimen)
                Text(result.title).font(.title2).accessibilityIdentifier("xl22.qimen.receipt")
                Text(result.pillars.joined(separator:" · ")).font(.caption)
                if case .hour(let c)=result {Text("值符 "+c.zhiFuStar+" · 值使 "+c.zhiShiDoor+" · 旬空 "+c.kongWang).font(.caption)}
                XL14QimenGrid(slots:result.slots,selected:$selected)
                Text(result.receipt).font(.caption2)
            }
        }
    }
    private func summary(_ result:XL22QimenResult)->String {
        let rows=result.slots.map { s -> String in
            let data=[s.star,s.door,s.god,s.stems].compactMap{$0}.joined(separator:" ")
            return s.title+" "+data
        }
        return result.title+"\n"+result.receipt+"\n"+rows.joined(separator:"\n")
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
