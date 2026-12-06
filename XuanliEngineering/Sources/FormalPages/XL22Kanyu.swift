import SwiftUI
import Foundation

struct XL22KanyuResult {
    let input:XL22KanyuInput
    let trueNorth:Double
    let correction:Double?
    let source:String
    let period:Int
    let sitMountain:String
    let faceMountain:String
    let sitPalace:String
    let facePalace:String
    let chart:FengshuiEngine.Chart
    let eight:[String:String]
    static func compute(_ row:XL22KanyuInput)->Self?{
        guard row.valid else{return nil}
        let north:Double,source:String,correction:Double?
        if row.mode=="true_manual"{north=CompassMath.normalize(row.heading);source="手动输入真北";correction=nil}
        else{
            guard let r=CompassBearingResolver.resolve(manual:row.correction,magnetic:row.heading,deviceTrue:-1,latitude:row.latitude,longitude:row.longitude,year:row.epoch ?? 2026) else{return nil}
            north=r.trueNorth;correction=r.correction;source=r.source=="manual" ? "手动磁偏角校正":"WMM2025磁偏角校正"
        }
        let face=CompassMath.normalize(north+180)
        let sitMountain=CompassMath.mountain(for:north),faceMountain=CompassMath.mountain(for:face)
        let sitPalace=CompassMath.palace(for:north),facePalace=CompassMath.palace(for:face)
        let period=FengshuiEngine.period(forYear:row.year)
        let chart=FengshuiEngine.chart(period:period,sitMountain:sitMountain,sitPalace:sitPalace,faceMountain:faceMountain,facePalace:facePalace)
        return Self(input:row,trueNorth:north,correction:correction,source:source,period:period,sitMountain:sitMountain,faceMountain:faceMountain,sitPalace:sitPalace,facePalace:facePalace,chart:chart,eight:FengshuiEngine.youNian(house:sitPalace))
    }
    var summary:String{"\(sitMountain)山\(faceMountain)向 · \(period)运"}
}
struct XL22Kanyu:View{
    @ObservedObject var model:XL22Model
    let active:Bool;let edit:()->Void;let ai:(XL22AIRequest)->Void
    @State private var year=""
    @State private var mode="true_manual"
    @State private var bearing=""
    @State private var correction=""
    @State private var lat=""
    @State private var lon=""
    @State private var epoch=""
    @State private var issue=""
    @State private var dirty=false
    @State private var selected="中"
    @State private var showSensor=false
    @FocusState private var focused:Bool
    var body:some View{
        VStack(spacing:12){
            XL14Glass(page:.fengshui){VStack(alignment:.leading,spacing:8){
                XL22SectionTitle(title:"罗盘定向 · 四象轮论",page:.fengshui)
                Text("坐山为大门外朝内的真北度数；向山相差180°。").font(.caption)
                TextField("建成年（1864—2098）",text:$year).keyboardType(.numberPad).textFieldStyle(.roundedBorder).focused($focused).accessibilityIdentifier("xl22.kanyu.year")
                Picker("方向来源",selection:$mode){
                    Text("已知真北").tag("true_manual");Text("磁北＋手动校正").tag("magnetic_manual");Text("磁北＋WMM模型").tag("magnetic_wmm")
                }
                TextField("坐山度数（0—359.99°）",text:$bearing).keyboardType(.numbersAndPunctuation).textFieldStyle(.roundedBorder).focused($focused).accessibilityIdentifier("xl22.kanyu.bearing")
                if mode=="magnetic_manual"{TextField("磁偏角（东正西负）",text:$correction).keyboardType(.numbersAndPunctuation).textFieldStyle(.roundedBorder).focused($focused)}
                if mode=="magnetic_wmm"{
                    TextField("纬度",text:$lat).keyboardType(.numbersAndPunctuation).textFieldStyle(.roundedBorder).focused($focused)
                    TextField("经度",text:$lon).keyboardType(.numbersAndPunctuation).textFieldStyle(.roundedBorder).focused($focused)
                    TextField("测量年份（2025—2030）",text:$epoch).keyboardType(.numbersAndPunctuation).textFieldStyle(.roundedBorder).focused($focused)
                }
                XL14Action("排盘分析",symbol:"location.north.line",page:.fengshui,enabled:model.owner != nil){calculate()}.accessibilityIdentifier("xl22.kanyu.calculate")
                if model.owner==nil{Button("先添加命主",action:edit)}
                if !issue.isEmpty{Text(issue).font(.caption).foregroundStyle(.red)}
                Button(showSensor ? "关闭传感器读数":"查看设备实测方向"){showSensor.toggle()}
                if showSensor{
                    XL19HeadingView(active:active && showSensor,applyTrueHeading:{degrees in
                        mode="true_manual";bearing=String(degrees)
                        issue="已填入实测真北，请核对坐山并手动排盘；保存口径为用户确认的真北。"
                    })
                }
                Text("实测方向可手动填入，未做真机验收；保存仍为用户确认的真北输入，不冒称自动测量凭证。").font(.caption2)
            }}
            if let r=model.kanyu,let owner=model.owner,!dirty{
                XL14Glass(page:.fengshui){VStack(alignment:.leading,spacing:10){
                    XL22SectionTitle(title:"坐向与玄空飞星",page:.fengshui)
                    Text(r.summary).font(.title2.weight(.semibold)).accessibilityIdentifier("xl22.kanyu.receipt")
                    Text(r.source+" · 真北 "+String(format:"%.1f°",r.trueNorth)).font(.caption)
                    if let c=r.correction{Text("磁偏角 "+String(format:"%+.2f°",c)).font(.caption)}
                    HStack(alignment:.center,spacing:8){
                        XL22MountainDial(degrees:r.trueNorth).frame(maxWidth:180)
                        VStack(alignment:.leading,spacing:6){Text("坐 "+r.sitPalace+"宫");Text("向 "+r.facePalace+"宫");Text("下卦盘 · 不替卦").font(.caption2);Text("建成年 "+String(r.input.year)).font(.caption2)}
                    }.frame(maxWidth:.infinity)
                    LazyVGrid(columns:Array(repeating:GridItem(.flexible()),count:3),spacing:5){
                        ForEach(FengshuiEngine.displayPalaces,id:\.self){p in
                            Button{selected=p}label:{VStack(spacing:4){Text(p).font(.headline);Text("运 "+String(r.chart.base[p] ?? 0)).font(.caption2);Text("山 "+String(r.chart.mtn[p] ?? 0)+" 向 "+String(r.chart.face[p] ?? 0)).font(.caption2)}.frame(maxWidth:.infinity,minHeight:68).background(RoundedRectangle(cornerRadius:8).fill(selected==p ? XL14Palette.jade.opacity(0.22):XL14Palette.ivory)).overlay{RoundedRectangle(cornerRadius:8).strokeBorder(XL14Palette.gold)}}.buttonStyle(.plain)
                        }
                    }
                    if let a=r.chart.mtn[selected],let b=r.chart.face[selected]{
                        Text(selected+"宫 · 山"+String(a)+" / 向"+String(b)).font(.headline)
                        if let n=FengshuiEngine.comboNotes["\(a)-\(b)"]{Text(n).font(.caption)}
                    }
                }}
                XL14Glass(page:.fengshui){VStack(alignment:.leading,spacing:8){
                    XL22SectionTitle(title:"八宅与流年",page:.fengshui)
                    ForEach(CompassMath.palaces,id:\.self){p in HStack{Text(p);Spacer();Text(r.eight[p] ?? "—").foregroundStyle(XL14Palette.jade)}.font(.caption)}
                    if let birth=model.birth{
                        let gua=FengshuiEngine.mingGua(birthYear:model.bazi?.birthYear ?? 0,gender:birth.gender=="M" ? "男":"女")
                        if model.bazi != nil{Text("命卦 "+gua+" · "+FengshuiEngine.group(of:gua))}
                    }
                    let y=Calendar(identifier:.gregorian).component(.year,from:Date())
                    Text("\(y)年流年入中星 "+String(FengshuiEngine.annualStar(year:y))).font(.caption)
                    Text("不生成综合吉凶分数；旧引擎未定义该评分。").font(.caption2)
                }}
                XL22FloorPlanWorkspace(owner:owner,result:r,store:model.store).id(r.input.owner.uuidString+"|"+String(r.input.year)+"|"+r.input.mode+"|"+String(r.trueNorth))
                let report=XL22KanyuPublicationSnapshot.make(owner:owner,result:r,birth:model.birth,chart:model.bazi)
                XL22ChartReport(owner:owner,title:"堪舆坐向专业报告",page:.fengshui,rows:report?.rows ?? [],kanyu:report)
                XL14Action("生成本地AI提示词",symbol:"sparkles",page:.fengshui){ai(XL22AIRequest(owner:owner,title:"堪舆解读",chart:r.summary+"；"+r.source+"；"+FengshuiEngine.displayPalaces.map{p in p+" 运"+String(r.chart.base[p] ?? 0)+" 山"+String(r.chart.mtn[p] ?? 0)+" 向"+String(r.chart.face[p] ?? 0)}.joined(separator:"；")))}
            }else{Text("请提供建成年与坐山方向，未计算不显示示例飞星盘。").font(.caption)}
        }.onAppear{load()}.onChange(of:model.kanyuInput){_,_ in load()}
        .onChange(of:year){_,_ in changed()}.onChange(of:mode){_,_ in changed()}.onChange(of:bearing){_,_ in changed()}.onChange(of:correction){_,_ in changed()}.onChange(of:lat){_,_ in changed()}.onChange(of:lon){_,_ in changed()}.onChange(of:epoch){_,_ in changed()}
    }
    static func reportRows(_ r:XL22KanyuResult)->[String]{
        var rows=[r.summary,r.source+" · 真北 "+String(format:"%.1f°",r.trueNorth),"建成年 "+String(r.input.year)]
        for p in FengshuiEngine.displayPalaces{
            let base=r.chart.base[p].map(String.init) ?? "未列"
            let mountain=r.chart.mtn[p].map(String.init) ?? "未列"
            let face=r.chart.face[p].map(String.init) ?? "未列"
            rows.append(p+"宫 · 运 "+base+" · 山 "+mountain+" · 向 "+face+" · "+(r.eight[p] ?? "无八宅项"))
            if let a=r.chart.mtn[p],let b=r.chart.face[p],let note=FengshuiEngine.comboNotes["\(a)-\(b)"]{
                rows.append("传统组合注："+note)
            }
        }
        return rows
    }
    private func load(){
        if let r=model.kanyuInput{year=String(r.year);mode=r.mode;bearing=String(r.heading);correction=r.correction.map{String($0)} ?? "";lat=r.latitude.map{String($0)} ?? "";lon=r.longitude.map{String($0)} ?? "";epoch=r.epoch.map{String($0)} ?? ""}
        else{year="";mode="true_manual";bearing="";correction="";lat="";lon="";epoch=""}
        selected="中";dirty=false;issue=""
    }
    private func input()->XL22KanyuInput?{
        guard let owner=model.owner,let y=Int(year),let d=Double(bearing) else{return nil}
        let r=XL22KanyuInput(owner:owner,year:y,mode:mode,heading:d,correction:mode=="magnetic_manual" ? Double(correction):nil,latitude:mode=="magnetic_wmm" ? Double(lat):nil,longitude:mode=="magnetic_wmm" ? Double(lon):nil,epoch:mode=="magnetic_wmm" ? Double(epoch):nil)
        return r.valid ? r:nil
    }
    private func changed(){dirty=input() != model.kanyuInput}
    private func calculate(){
        focused=false
        guard let r=input() else{issue="请输入有效年份、方向与所需校正参数";return}
        Task{if await model.saveKanyu(r){load();dirty=false}else{issue=model.error ?? "排盘失败"}}
    }
}
struct XL22MountainDial:View{
    let degrees:Double
    var body:some View{
        GeometryReader{g in
            let s=min(g.size.width,g.size.height)
            ZStack{
                Circle().fill(XL14Palette.ivory)
                Circle().strokeBorder(XL14Palette.gold,lineWidth:2)
                Circle().inset(by:s*0.15).strokeBorder(XL14Palette.gold,lineWidth:1)
                Circle().inset(by:s*0.29).strokeBorder(XL14Palette.jade,lineWidth:1)
                ForEach(0..<24){i in
                    let a=Double(i)*Double.pi/12-Double.pi/2
                    Text(CompassMath.mountains[i]).font(.system(size:max(8,s*0.065),weight:.medium,design:.serif)).position(x:s/2+s*0.41*CGFloat(cos(a)),y:s/2+s*0.41*CGFloat(sin(a)))
                }
                Image(systemName:"location.north.fill").resizable().scaledToFit().frame(width:s*0.22,height:s*0.38).foregroundStyle(XL14Palette.red).rotationEffect(.degrees(degrees))
                Circle().fill(XL14Palette.gold).frame(width:7,height:7)
            }.frame(width:s,height:s)
        }.aspectRatio(1,contentMode:.fit).accessibilityLabel("二十四山方向 \(degrees)度")
    }
}


 // Professional report presentation only: never recalculate or overwrite a frozen
 // palace. Personal Bazi climate is separate from the building's Fengshui rules.
struct XL22KanyuPublicationSnapshot:Equatable{
    struct Cell:Equatable{let palace:String;let base:String;let mountain:String;let face:String;let eight:String}
    let owner:UUID
    let summary:String
    let bearing:String
    let cells:[Cell]
    let rows:[String]
    static func make(owner:UUID,result r:XL22KanyuResult,birth:XL22Birth?,chart:BaziChart?)->Self?{
        guard r.input.owner==owner,r.input.valid else{return nil}
        var cells=[Cell]()
        for p in FengshuiEngine.displayPalaces{
            guard let a=r.chart.base[p],let b=r.chart.mtn[p],let c=r.chart.face[p] else{return nil}
            cells.append(Cell(palace:p,base:String(a),mountain:String(b),face:String(c),eight:r.eight[p] ?? "—"))
        }
        guard cells.count==9,Set(cells.map(\.palace)).count==9 else{return nil}
        var rows=XL22Kanyu.reportRows(r)
        rows += ["【测量与排盘口径】","坐："+r.sitMountain+"山 "+r.sitPalace+"宫；向："+r.faceMountain+"山 "+r.facePalace+"宫",
                 "坐山真北："+String(format:"%.1f°",r.trueNorth)+"；向山真北："+String(format:"%.1f°",CompassMath.normalize(r.trueNorth+180)),
                 "原始方向："+String(format:"%.1f°",r.input.heading)+"；来源："+r.source,
                 "磁偏角："+(r.correction.map{String(format:"%+.2f°",$0)} ?? "未使用"),
                 "下卦盘 · 不替卦；八宅与飞星为传统流派规则，不能据此判断建筑安全。",
                 "【天人调运 · 破局指南】","宅盘先按实际坐向、运数和八宅独立列示；个人命理调候不替代宅盘。",
                 "核实现场方向、建筑年份、户型及出入口；未确认的户型不作具体布置结论。",
                 "现实优先：通风、采光、防火、电气及结构安全；不以摆件、颜色或方位替代专业评估。"]
        if let birth,let chart,birth.owner==owner,birth.valid{
            rows += XL22PublicationReading.lines(chart)
        }else{
            rows.append("个人调候：缺少当前命主有效生辰，留空，不借用他人数据。")
        }
        return Self(owner:owner,summary:r.summary,bearing:r.source+" · 真北 "+String(format:"%.1f°",r.trueNorth),cells:cells,rows:rows)
    }
}
enum XL22PublicationReading{
    // The approved Bazi display/export helper is the sole source. No second
    // favorable-element calculation, no claims of efficacy or fortune.
    static func lines(_ chart:BaziChart)->[String]{
        let x=XL22BaziLegacyReading.posterXiJi(chart:chart)
        return ["【个人调候参考】",
                "调候方向："+XL22BaziLegacyReading.elements(x.tiaoHou),
                "调候优先喜用："+XL22BaziLegacyReading.elements(x.xi)+"；忌："+XL22BaziLegacyReading.elements(x.ji),
                "传统扶抑初判："+x.level+"；中性："+XL22BaziLegacyReading.elements(x.neutral),
                "化解建议：仅作传统文化象征及自我反思；不保证改运，不替代医疗、财务或建筑专业建议。"]
    }
}
