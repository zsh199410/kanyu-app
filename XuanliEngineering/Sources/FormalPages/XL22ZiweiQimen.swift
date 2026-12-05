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
struct XL22Ziwei:View{
    @ObservedObject var model:XL22Model
    let edit:()->Void;let ai:(XL22AIRequest)->Void
    @State private var chosen:String?
    @State private var showReading=false
    var body:some View{
        if let c=model.ziwei,let owner=model.owner{
            VStack(spacing:12){
                XL14Glass(page:.ziwei){VStack(alignment:.leading,spacing:7){
                    XL22SectionTitle(title:"命盘",page:.ziwei)
                    Text(c.juName+" · 命宫 "+c.palaces[c.mingGong].name+" / "+String(ZiweiCore.DZ[c.mingGong])).font(.headline).accessibilityIdentifier("xl22.ziwei.receipt")
                    Text(c.lunarText).font(.caption)
                    Text("身宫 "+String(ZiweiCore.DZ[c.shenGong])+" · "+(AppSettings.ziweiLeapNext ? "闰月归下月":"闰月归本月")+" · "+(AppSettings.ziweiLateZiNext ? "晚子作次日":"晚子作当日")).font(.caption2)
                    XL14ZiweiWheel(slots:c.palaces.map{p in
                        XL14ZiweiSlot(id:String(p.branch),title:p.name+" "+String(ZiweiCore.DZ[p.branch]),mainStars:p.majors.map{m in m.star+(m.mutagen.map{"·"+$0} ?? "")},minorStars:p.minors.map{m in m.star+(m.mutagen.map{"·"+$0} ?? "")})
                    },centerArt:"XL22ZiweiArt",selected:$chosen)
                }}
                if let i=chosen.flatMap(Int.init),c.palaces.indices.contains(i){
                    let p=c.palaces[i]
                    XL14Glass(page:.ziwei){VStack(alignment:.leading,spacing:6){
                        XL22SectionTitle(title:p.name+"详解",page:.ziwei)
                        Text(p.stem+String(ZiweiCore.DZ[p.branch])+" · 大限 "+p.decadal.map(String.init).joined(separator:"—"))
                        ForEach(Array(p.majors.enumerated()),id:\.offset){_,s in Text(s.star+" · "+ZiweiBrightness.of(s.star,branch:p.branch)+(s.mutagen.map{" · "+$0} ?? ""))}
                        ForEach(Array(ZiweiCore.flyFrom(c,branch:p.branch).enumerated()),id:\.offset){_,x in Text(x.kind+" "+x.star+" → "+x.target).font(.caption)}
                    }.frame(maxWidth:.infinity,alignment:.leading)}
                }
                XL14Glass(page:.ziwei){VStack(alignment:.leading,spacing:6){
                    XL22SectionTitle(title:"大限与三方四正",page:.ziwei)
                    ScrollView(.horizontal,showsIndicators:false){HStack{ForEach(c.palaces.sorted{($0.decadal.first ?? 0)<($1.decadal.first ?? 0)},id:\.branch){p in Button{chosen=String(p.branch)}label:{VStack{Text(p.name);Text(p.decadal.map(String.init).joined(separator:"—")).font(.caption2)}.padding(8).overlay{RoundedRectangle(cornerRadius:8).strokeBorder(XL14Palette.gold)}}.buttonStyle(.plain)}}}
                    Button(showReading ? "收起旧引擎解读":"展开旧引擎解读"){showReading.toggle()}
                    if showReading {ForEach(Array(ZiweiReading.cards(chart:c).enumerated()),id:\.offset){_,row in VStack(alignment:.leading,spacing:4){Text(row.title).font(.headline);Text(row.conclusion);Text(row.facts+" · "+row.source).font(.caption2)}.padding(.vertical,4)}}
                }}
                XL14Action("AI智能解读入口",symbol:"sparkles",page:.ziwei){ai(XL22AIRequest(owner:owner,title:"紫微解读",chart:c.juName+"；"+c.palaces.map{p in p.name+"："+p.majors.map{$0.star}.joined(separator:"、")+"；"+p.minors.map{$0.star}.joined(separator:"、")}.joined(separator:"\n")))}
            }.onAppear{if chosen==nil{chosen=String(c.mingGong)}}.onChange(of:model.birth){_,_ in chosen=String(c.mingGong)}
        }else{XL14Notice(title:"完善出生资料",message:"紫微使用命主真实出生时间计算。",icon:"sparkles",page:.ziwei,retry:edit)}
    }
}

struct XL22Qimen:View{
    @ObservedObject var model:XL22Model
    let edit:()->Void;let ai:(XL22AIRequest)->Void
    @State private var clock=Date()
    @State private var longitude=""
    @State private var method="chaibu"
    @State private var jigong="kun2"
    @State private var angan=true
    @State private var selected:String?
    @State private var issue=""
    @State private var dirty=false
    var body:some View{
        VStack(spacing:12){
            XL14Glass(page:.qimen){VStack(alignment:.leading,spacing:8){
                XL22SectionTitle(title:"奇门通甲",page:.qimen)
                DatePicker("起局时间（北京时间）",selection:$clock).environment(\.timeZone,TimeZone(secondsFromGMT:28800)!)
                Picker("定局法",selection:$method){Text("拆补").tag("chaibu");Text("置闰").tag("zhiyun");Text("日家").tag("rijia")}.pickerStyle(.segmented)
                if method != "rijia"{
                    Picker("寄宫",selection:$jigong){ForEach(QimenJigong.allCases,id:\.rawValue){Text($0.name).tag($0.rawValue)}}
                    Toggle("暗干",isOn:$angan)
                }
                XL14Field("经度（可空）",hint:"东经为正",value:$longitude,page:.qimen)
                HStack{XL14Action("现在",symbol:"clock",page:.qimen){clock=Date()};XL14Action("排盘分析",symbol:"square.grid.3x3",page:.qimen,enabled:model.owner != nil){calculate()}.accessibilityIdentifier("xl22.qimen.calculate")}
                if model.owner==nil{Button("先添加命主",action:edit)}
                if !issue.isEmpty{Text(issue).font(.caption)}
            }}
            if let result=model.qimen,let owner=model.owner,!dirty{
                XL14Glass(page:.qimen){VStack(alignment:.leading,spacing:7){
                    XL22SectionTitle(title:"本局概览",page:.qimen)
                    Text(result.title).font(.title2).accessibilityIdentifier("xl22.qimen.receipt")
                    Text(result.pillars.joined(separator:" · ")).font(.caption)
                    if case .hour(let c)=result{Text("值符 "+c.zhiFuStar+" · 值使 "+c.zhiShiDoor+" · 旬空 "+c.kongWang).font(.caption)}
                    XL14QimenGrid(slots:result.slots,selected:$selected)
                    Text(result.receipt).font(.caption2)
                }}
                if case .hour(let c)=result,let i=selected.flatMap(Int.init),let p=c.palaces[i]{
                    XL14Glass(page:.qimen){VStack(alignment:.leading,spacing:5){
                        XL22SectionTitle(title:"\(i)宫详解",page:.qimen)
                        Text("地盘 "+p.diStem+" · 天盘 "+(p.tianStem ?? "—")+" · 暗干 "+(p.angan ?? "—"))
                        if let note=p.keYingNote{Text(note).font(.caption)}
                        ForEach(Array(p.patterns.enumerated()),id:\.offset){_,pat in Text(pat.name+"："+pat.note).font(.caption)}
                        Text("空亡 \(p.siHaiKong ? "是":"否") · 击刑 \(p.siHaiJiXing ? "是":"否") · 入墓 \(p.siHaiRuMu ? "是":"否") · 门迫 \(p.siHaiMenPo ? "是":"否")").font(.caption2)
                    }.frame(maxWidth:.infinity,alignment:.leading)}
                }
                XL14Action("AI解读入口",symbol:"sparkles",page:.qimen){ai(XL22AIRequest(owner:owner,title:"奇门解读",chart:result.title+"\n"+result.receipt+"\n"+result.slots.map{$0.title+" "+[$0.star,$0.door,$0.god,$0.stems].compactMap{$0}.joined(separator:" ")}.joined(separator:"\n")))}
            }else{Text("输入起局时间并计算，未排盘不显示九宫示例。").font(.caption)}
        }.onAppear{load()}
         .onChange(of:model.qimenInput){_,_ in load()}
         .onChange(of:clock){_,_ in changed()}.onChange(of:longitude){_,_ in changed()}
         .onChange(of:method){_,_ in changed()}.onChange(of:jigong){_,_ in changed()}.onChange(of:angan){_,_ in changed()}
    }
    private func load(){
        if let row=model.qimenInput{clock=row.clock;longitude=row.longitude.map{String($0)} ?? "";method=row.method;jigong=row.jigong;angan=row.angan}
        else{clock=Date();longitude="";method="chaibu";jigong="kun2";angan=true}
        dirty=false;selected=nil;issue=""
    }
    private func changed(){
        guard let row=model.qimenInput else{dirty=true;return}
        dirty=clock != row.clock || longitude != (row.longitude.map{String($0)} ?? "") || method != row.method || jigong != row.jigong || angan != row.angan
    }
    private func calculate(){
        guard let owner=model.owner else{return}
        let raw=longitude.trimmingCharacters(in:.whitespacesAndNewlines)
        guard raw.isEmpty || Double(raw) != nil else{issue="经度格式错误";return}
        let row=XL22QimenInput(owner:owner,clock:clock,longitude:Double(raw),method:method,jigong:jigong,angan:angan)
        guard row.valid else{issue="时间或经度超出范围";return}
        Task{if await model.saveQimen(row){load();dirty=false}else{issue=model.error ?? "起局失败"}}
    }
}
