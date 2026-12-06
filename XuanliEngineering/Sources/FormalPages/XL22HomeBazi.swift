import SwiftUI

struct XL22Home:View {
    @ObservedObject var model:XL22Model
    let select:(XL14Page)->Void;let edit:()->Void;let open:(XL22Tool)->Void
    var body:some View{
        VStack(spacing:12){
            // Locked home reference: native 2x2 entrance cards, then three
            // application cards and compact tools. Artwork remains independent
            // of labels and data. Four distinct archived motifs use native composition; the red-plum and three application motifs are reference-aligned candidates pending screenshot review.
            LazyVGrid(columns:[GridItem(.flexible()),GridItem(.flexible())],spacing:8){
                tile("核心排盘","八字 · 四柱排盘","排盘","XL22HomeCoreMountains","xl22.tile.bazi"){select(.bazi)}
                tile("命盘总览","四柱格局 · 星曜分布","命盘","XL22HomeCardOverview","xl22.home.overview"){open(.overview)}
                tile("运势分析","大运 · 流年资料","运势","XL22HomeCardAnnual","xl22.home.annual"){open(.annual)}
                tile("命理解读","性格特质 · 发展建议","解读","XL22HomeRedPlum","xl22.home.interpretation"){open(.interpretation)}
            }.overlay(alignment:.center){
                homeMedallion
                    .allowsHitTesting(false).accessibilityHidden(true)
            }
            XL14Glass(page:.home,radius:14){
                VStack(alignment:.leading,spacing:8){
                    XL22SectionTitle(title:"命盘总览",page:.home)
                    if let c=model.bazi{
                        Text(c.pillars.joined(separator:" · ")).font(.title2.weight(.semibold)).accessibilityIdentifier("xl22.home.pillars")
                        Text("日主 "+c.rizhu+" · "+c.lunarText).font(.caption)
                        XL14Action("查看命局",symbol:"book",page:.home){select(.bazi)}
                    }else{Text("完善命主出生资料后显示实际命盘。");XL14Action("完善档案",symbol:"person.crop.circle.badge.plus",page:.home,action:edit)}
                }.frame(maxWidth:.infinity,alignment:.leading)
            }
            HStack(spacing:5){
                XL14Action("紫微命盘",symbol:"star.circle",page:.home){select(.ziwei)}.accessibilityIdentifier("xl22.tile.ziwei")
                XL14Action("奇门起局",symbol:"square.grid.3x3",page:.home){select(.qimen)}.accessibilityIdentifier("xl22.tile.qimen")
                XL14Action("堪舆定向",symbol:"location.north",page:.home){select(.fengshui)}.accessibilityIdentifier("xl22.tile.fengshui")
            }
            LazyVGrid(columns:Array(repeating:GridItem(.flexible()),count:3),spacing:7){
                application("综合","四术资料","XL22HomeGeneral",.overview)
                application("身心补","古籍文化","XL22HomeWellness",.classics)
                application("专属图","命书海报","XL22HomePersonalChart",.publication)
            }
            XL22SectionTitle(title:"常用工具",page:.home)
            LazyVGrid(columns:Array(repeating:GridItem(.flexible()),count:3),spacing:8){
                quick("古籍","books.vertical",.classics)
                quick("流年","calendar",.annual)
                quick("记录","clock.arrow.circlepath",.history)
                quick("命书","doc.richtext",.publication)
                quick("模型","cpu",.models)
                quick("手相面相","hand.raised",.observation)
                quick("设置","gearshape",.settings)
            }
            Text("玄理阁 AI Pro · 离线知识检索 · 原版模型运行待验")
                .font(.caption).foregroundStyle(.secondary)
            Text("传统文化研习 · 仅以已输入资料计算").font(.caption2).foregroundStyle(.secondary)
        }
    }
    // Decorative reference-aligned jade/gold medallion; not a computed chart.
    private var homeMedallion:some View {
        ZStack {
            Circle().fill(LinearGradient(colors:[XL14Palette.gold,Color(red:0.20,green:0.14,blue:0.07),XL14Palette.gold],startPoint:.topLeading,endPoint:.bottomTrailing))
            Circle().strokeBorder(XL14Palette.ivory,lineWidth:1.4).padding(2)
            Circle().strokeBorder(XL14Palette.gold,lineWidth:2).padding(5)
            ForEach(0..<8) { index in
                Text(["☰","☱","☲","☳","☴","☵","☶","☷"][index])
                    .font(.system(size:11,weight:.semibold))
                    .foregroundStyle(XL14Palette.ivory)
                    .rotationEffect(.degrees(Double(index)*45))
                    .offset(y:-31)
                    .rotationEffect(.degrees(Double(index)*45))
            }
            Image("XL22HomeTaijiMedallion").resizable().scaledToFit().frame(width:49,height:49)
                .background(Circle().fill(XL14Palette.gold))
                .overlay {Circle().strokeBorder(XL14Palette.ivory,lineWidth:1)}
        }
        // Preserve the existing jade/gold artwork but return to the locked
        // reference's approximately 110px diameter on a 3x display.
        // Scale the entire drawing, not only the center image, so the ring
        // and trigrams cannot extend into the entrance card titles.
        .frame(width:78,height:78)
        .shadow(color:.black.opacity(0.24),radius:4,y:2)
        .scaleEffect(36.0 / 78.0)
        .frame(width:36,height:36)
    }
    private func tile(_ title:String,_ detail:String,_ artLabel:String,_ art:String,_ id:String,_ action:@escaping ()->Void)->some View{
        Button(action:action){
            ZStack(alignment:.topLeading){
                GeometryReader { g in
                    entranceArtwork(art,size:g.size)
                }.allowsHitTesting(false).accessibilityHidden(true)
                LinearGradient(stops:[.init(color:XL14Palette.ivory.opacity(0.98),location:0),
                    .init(color:XL14Palette.ivory.opacity(0.86),location:0.37),
                    .init(color:.clear,location:0.68)],startPoint:.top,endPoint:.bottom).allowsHitTesting(false)
                VStack(alignment:.leading,spacing:4){
                    HStack(spacing:5){
                        Text(artLabel).font(.system(size:10,weight:.semibold)).padding(4)
                            .foregroundStyle(XL14Palette.ivory).background(XL14Palette.red,in:RoundedRectangle(cornerRadius:5))
                        Text(title).font(.custom("NotoSerifCJKsc-SemiBold",size:19,relativeTo:.headline)).minimumScaleFactor(0.75)
                    }
                    Text(detail).font(.caption2).lineLimit(1).minimumScaleFactor(0.8)
                    Spacer(minLength:0)
                    HStack{Spacer();Image(systemName:"chevron.right").font(.caption.weight(.semibold))
                        .padding(6).background(XL14Palette.ivory.opacity(0.88),in:Circle())
                        .accessibilityHidden(true)}
                }.foregroundStyle(XL14Palette.jade).padding(9)
            }.frame(height:116).clipShape(RoundedRectangle(cornerRadius:14))
                .overlay{RoundedRectangle(cornerRadius:14).strokeBorder(LinearGradient(colors:[.white,XL14Palette.gold,XL14Palette.gold],startPoint:.topLeading,endPoint:.bottomTrailing),lineWidth:1.5).allowsHitTesting(false)}
                .shadow(color:.black.opacity(0.14),radius:4,y:2)
                .contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityLabel(title+" "+detail).accessibilityIdentifier(id)
    }
    // Separate decorative layers: the compass is artwork, never a measurement.
    private func entranceArtwork(_ art:String,size:CGSize)->some View{
        ZStack(alignment:.bottomTrailing){
            XL14Palette.ivory
            switch art {
            case "XL22HomeCoreMountains":
                Image(art).resizable().scaledToFit()
                    .frame(width:size.width,height:size.height*0.62,alignment:.bottom).clipped()
            case "XL22HomeCardOverview":
                Image(art).resizable().scaledToFit()
                    .frame(width:size.width*0.83,height:size.height*1.08)
                    .offset(x:size.width*0.20,y:size.height*0.37)
            case "XL22HomeCardAnnual":
                Image(art).resizable().scaledToFit().frame(width:size.width)
                Image("XL22HomeCardCrane").resizable().scaledToFit()
                    .frame(width:size.width*0.41,height:size.height*0.62)
                    .padding(.trailing,8).padding(.bottom,5)
            case "XL22HomeRedPlum":
                // Crop the existing candidate's inset decorative frame; the
                // native entrance card already provides its own gold outline.
                Image(art).resizable().scaledToFill()
                    .frame(width:size.width,height:size.height*0.78,alignment:.bottomTrailing)
                    .scaleEffect(1.14,anchor:.center).clipped()
            default:
                EmptyView()
            }
        }.frame(width:size.width,height:size.height).clipped()
    }
    private func application(_ title:String,_ detail:String,_ art:String,_ tool:XL22Tool)->some View{
        Button{open(tool)}label:{
            ZStack(alignment:.topLeading){
                GeometryReader{g in
                    ZStack(alignment:.bottom){
                        applicationTone(art)
                        Image(art).resizable().scaledToFill()
                            .frame(width:g.size.width,height:g.size.height*0.78,alignment:.bottom).clipped()
                    }.frame(width:g.size.width,height:g.size.height).clipped()
                }.allowsHitTesting(false).accessibilityHidden(true)
                LinearGradient(stops:[.init(color:applicationTone(art),location:0),.init(color:applicationTone(art).opacity(0.92),location:0.28),.init(color:.clear,location:0.62)],startPoint:.top,endPoint:.bottom).allowsHitTesting(false)
                VStack(alignment:.leading,spacing:4){
                    Text(title).font(.custom("NotoSerifCJKsc-SemiBold",size:19,relativeTo:.headline))
                    Text(detail).font(.caption2)
                    Spacer(minLength:0)
                }.foregroundStyle(art == "XL22HomeWellness" ? XL14Palette.jade : XL14Palette.ivory).padding(8)
            }.frame(height:116).clipShape(RoundedRectangle(cornerRadius:13))
                .overlay{RoundedRectangle(cornerRadius:13).strokeBorder(XL14Palette.gold,lineWidth:1.3).allowsHitTesting(false)}
                .contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityIdentifier("xl22.home.application."+tool.rawValue)
    }
    private func applicationTone(_ art:String)->Color{
        switch art{
        case "XL22HomeGeneral":return XL14Palette.jade
        case "XL22HomePersonalChart":return XL14Palette.red
        default:return XL14Palette.ivory
        }
    }
    private func quick(_ title:String,_ icon:String,_ tool:XL22Tool)->some View{
        Button{open(tool)}label:{
            VStack(spacing:5){Image(systemName:icon).font(.title2).foregroundStyle(XL14Palette.gold);Text(title).font(.caption.weight(.semibold))}
                .frame(maxWidth:.infinity,minHeight:62)
                .background(XL14Palette.ivory,in:RoundedRectangle(cornerRadius:11))
                .overlay{RoundedRectangle(cornerRadius:11).strokeBorder(XL14Palette.gold.opacity(0.8),lineWidth:1).allowsHitTesting(false)}
                .foregroundStyle(XL14Palette.jade)
                .contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityIdentifier("xl22.home.quick."+tool.rawValue)
    }
}

struct XL22Bazi:View {
    @ObservedObject var model:XL22Model
    let edit:()->Void;let ai:(XL22AIRequest)->Void
    @State private var mode:XL22BaziMode = .complete
    @State private var section:XL22BaziSection = .chart
    var body:some View{
        if let chart=model.bazi,let owner=model.owner{
            VStack(spacing:12){
                XL22BaziSummary(chart:chart)
                modeControl
                if mode == .plain {
                    XL22BaziPlain(chart:chart)
                    XL22StrengthEvidenceCard(chart:chart,plain:true)
                    XL22BaziTopicReadings(chart:chart,plain:true)
                } else if mode == .professional {
                    XL22BaziProfessional(chart:chart)
                } else {
                    sectionControl
                    XL22BaziSectionContent(c:chart,section:section)
                }
                aiButton(chart,owner:owner)
                XL22ChartReport(owner:owner,title:"八字命局资料报告",page:.bazi,rows:XL22BaziReportRows.make(chart),actionTitle:"导出八字资料 PDF")
            }
        }else{XL14Notice(title:"完善出生资料",message:"无出生资料不生成命盘。",icon:"person.crop.circle",page:.bazi,retry:edit)}
    }
    private var modeControl:some View{
        HStack(spacing:5){
            ForEach(XL22BaziMode.allCases,id:\.self){item in
                XL14Action(item.rawValue,symbol:item == .plain ? "text.bubble":"book.closed",page:.bazi,selected:mode == item){
                    mode=item
                    if item == .complete{section = .chart}
                }.accessibilityLabel(item.rawValue)
            }
        }
    }
    private var sectionControl:some View{
        ScrollView(.horizontal,showsIndicators:false){
            HStack(spacing:6){
                ForEach(XL22BaziSection.allCases,id:\.self){item in
                    Button{section=item}label:{
                        Text(item.rawValue).font(.caption.weight(.semibold)).padding(.horizontal,10).frame(minHeight:44)
                            .foregroundStyle(section == item ? XL14Palette.ivory:XL14Palette.jade)
                            .background(section == item ? XL14Palette.jade:XL14Palette.ivory,in:Capsule())
                            .overlay{Capsule().strokeBorder(XL14Palette.gold,lineWidth:0.8)}
                    }.buttonStyle(.plain).accessibilityAddTraits(section == item ? .isSelected:[])
                    .accessibilityIdentifier("xl22.bazi.section."+item.key)
                }
            }
        }
    }
    private func aiButton(_ c:BaziChart,owner:UUID)->some View{
        let distribution=c.wuxingPercents.map{String(format:"%.1f",$0)}.joined(separator:"/")
        let text="四柱 "+c.pillars.joined(separator:" ")+"；日主 "+c.rizhu+"；五行 "+distribution+"；大运 "+c.dayunGanZhi.joined(separator:" ")
        return XL14Action("生成本地AI提示词",symbol:"sparkles",page:.bazi){ai(XL22AIRequest(owner:owner,title:"八字解读",chart:text))}
    }
}

private enum XL22BaziSection:String,CaseIterable {
    case chart="八字排盘",analysis="命局分析",years="大运流年",relations="十神关系",elements="五行详解",conclusion="综合论断"
    var key:String{switch self{case .chart:return "chart";case .analysis:return "analysis";case .years:return "years";case .relations:return "relations";case .elements:return "elements";case .conclusion:return "conclusion"}}
}

private struct XL22BaziSectionContent:View{
    let c:BaziChart
    let section:XL22BaziSection
    var body:some View{
        VStack(spacing:12){
            switch section{
            case .chart:pillars;elements;decades;chartData
            case .analysis:XL22BaziProfessional(chart:c,section:.analysis)
            case .years:decades;XL22BaziProfessional(chart:c,section:.years)
            case .relations:XL22BaziProfessional(chart:c,section:.relations)
            case .elements:elements;XL22BaziProfessional(chart:c,section:.elements)
            case .conclusion:XL22BaziProfessional(chart:c,section:.conclusion)
            }
        }
    }
    private var pillars:some View{
        XL14Glass(page:.bazi){
            VStack(alignment:.leading,spacing:8){
                XL22SectionTitle(title:"八字排盘",page:.bazi)
                Text(c.lunarText).font(.caption)
                Text("钟表时间 "+XL22Model.clockText(c.birthDate)).font(.caption2)
                if let d=c.trueSolarDate{Text("真太阳时 "+XL22Model.clockText(d)).font(.caption2)}
                HStack(alignment:.top,spacing:4){
                    ForEach(0..<4,id:\.self){i in
                        VStack(spacing:5){
                            Text(["年柱","月柱","日柱","时柱"][i]).font(.caption2)
                            Text(c.stemShiShen[i]).font(.caption2)
                            Text(c.pillars[i]).font(.custom("NotoSerifCJKsc-SemiBold",size:27,relativeTo:.title2)).foregroundStyle(XL14Palette.jade)
                            Text(c.hideGan[i].joined(separator:" ")).font(.caption2)
                            Text(c.diShi[i]).font(.caption2)
                            Text(c.naYin[i]).font(.caption2)
                        }.frame(maxWidth:.infinity).padding(.vertical,6).background(RoundedRectangle(cornerRadius:6).fill(XL14Palette.ivory.opacity(0.65)))
                    }
                }.accessibilityIdentifier("xl22.bazi.pillars")
                Text(c.pillars.joined(separator:" ")).font(.caption).accessibilityIdentifier("xl22.bazi.receipt")
            }
        }
    }
    private var elements:some View{
        XL14Glass(page:.bazi){
            VStack(alignment:.leading,spacing:9){
                XL22SectionTitle(title:"五行分布",page:.bazi)
                HStack{
                    XL22FiveElements(values:c.wuxingPercents).frame(width:112,height:112)
                    VStack(alignment:.leading,spacing:4){ForEach(0..<5,id:\.self){i in HStack{Circle().fill(XL22FiveElements.colors[i]).frame(width:8,height:8);Text(["木","火","土","金","水"][i]);Spacer();Text(c.wuxingPercents[i],format:.number.precision(.fractionLength(1))) + Text("%")}.font(.caption)}}
                }
                Text("日主 "+c.rizhu+" · 旬空 "+c.xunKong).font(.headline)
                Text("五行占比不等于身强弱评分；未接入独立强弱引擎，不展示虚构分数。").font(.caption2)
            }
        }
    }
    private var decades:some View{
        XL22BaziDecades(chart:c)
    }
    private var chartData:some View{
        XL14Glass(page:.bazi){VStack(alignment:.leading,spacing:5){XL22SectionTitle(title:"命局资料",page:.bazi);Text("胎元 "+c.taiYuan+" · 胎息 "+c.taiXi);Text("命宫 "+c.mingGong+" · 身宫 "+c.shenGong);Text(c.prevJieQiText+" · "+c.nextJieQiText).font(.caption);Text(c.nextJieQiGapText).font(.caption)}.frame(maxWidth:.infinity,alignment:.leading)}
    }
}


private struct XL22BaziDecades:View {
    let chart:BaziChart
    @State private var index=0
    private var activeIndex:Int? {
        chart.dayunGanZhi.indices.contains(index) ? index : nil
    }
    var body:some View{
        XL14Glass(page:.bazi){
            VStack(alignment:.leading,spacing:8){
                XL22SectionTitle(title:"大运流年",page:.bazi)
                Text(chart.qiyunDirection+" · 起运 "+chart.qiyunDate).font(.caption)
                strip
                if let i=activeIndex {XL22BaziDecadeDetail(chart:chart,index:i)}
                Text("按旧版大运起始年份显示十年区间；公历年份干支为年度参考，不代替立春瞬时排盘。").font(.caption2)
            }.frame(maxWidth:.infinity,alignment:.leading)
        }
    }
    private var strip:some View{
        ScrollView(.horizontal,showsIndicators:false){
            HStack(spacing:6){
                ForEach(chart.dayunGanZhi.indices,id:\.self){i in
                    Button{index=i}label:{
                        VStack(spacing:4){
                            Text(chart.dayunGanZhi[i]).font(.headline)
                            Text(String(chart.dayunStartYear(i))).font(.caption2)
                        }.padding(8)
                        .frame(minHeight:44)
                        .background(index==i ? XL14Palette.jade.opacity(0.18):XL14Palette.ivory,in:RoundedRectangle(cornerRadius:8))
                        .overlay{RoundedRectangle(cornerRadius:8).strokeBorder(XL14Palette.gold,lineWidth:index==i ? 1.8:0.7)}
                    }.buttonStyle(.plain).accessibilityAddTraits(index==i ? .isSelected:[])
                    .accessibilityIdentifier("xl22.bazi.decade."+String(i))
                }
            }
        }.accessibilityIdentifier("xl22.bazi.decades")
    }
}
private struct XL22BaziDecadeDetail:View{
    let chart:BaziChart
    let index:Int
    @State private var selectedYear:Int?
    private var start:Int{chart.dayunStartYear(index)}
    private var years:[Int]{Array(start..<(start+10))}
    private var currentYear:Int{
        if let selectedYear,years.contains(selectedYear){return selectedYear}
        return start
    }
    var body:some View{
        VStack(alignment:.leading,spacing:6){
            Text(chart.dayunGanZhi[index]+"大运 · "+String(start)+"—"+String(start+9)).font(.headline)
                .accessibilityIdentifier("xl22.bazi.decade.receipt")
            Text("运干喜忌初判："+XL22BaziLegacyReading.dayunMark(chart:chart,index:index)).font(.caption)
            ForEach(years,id:\.self){year in
                let gz=BaziChart.yearGanZhi(year)
                let ss=BaziTables.shiShen(day:chart.rizhu.first!,stem:gz.first!)
                Button{selectedYear=year}label:{
                    HStack{
                        Text(String(year)+" 年")
                        Spacer()
                        Text(gz)
                        Text(ss)
                    }.font(.caption).padding(.vertical,5)
                    .contentShape(Rectangle())
                }.buttonStyle(.plain)
                .accessibilityIdentifier("xl22.bazi.decade.year."+String(year))
                .accessibilityAddTraits(currentYear==year ? .isSelected:[])
            }
            XL22AnnualEvidence(chart:chart,year:currentYear)
        }.frame(maxWidth:.infinity,alignment:.leading)
    }
}
private struct XL22AnnualEvidence:View {
    let chart:BaziChart
    let year:Int
    private var report:XL22BaziLegacyReading.YearEngine.YearReport{
        XL22BaziLegacyReading.YearEngine.report(chart:chart,year:year)
    }
    var body:some View{
        VStack(alignment:.leading,spacing:6){
            Divider()
            Text(String(year)+" 年 · "+report.gz).font(.headline)
                .accessibilityIdentifier("xl22.bazi.annual.receipt")
            Text("传统引动等级："+report.level).font(.caption)
            ForEach(report.lines.indices,id:\.self){i in Text(report.lines[i]).font(.caption)}
            Text("旧版逐年四查规则；引动等级并非真实事件发生概率或健康、财务风险评估。").font(.caption2)
        }.frame(maxWidth:.infinity,alignment:.leading)
    }
}
private struct XL22BaziSummary:View{
    let chart:BaziChart
    private var rows:[(String,String)]{
        let x=XL22BaziLegacyReading.posterXiJi(chart:chart)
        let pattern=XL22BaziLegacyReading.pattern(chart)
        return [("日主",chart.rizhu),("命格初判",x.level),("格局候选",pattern.name),("调候参考",XL22BaziLegacyReading.elements(x.tiaoHou)),("喜用初判",XL22BaziLegacyReading.elements(x.xi)),("忌神初判",XL22BaziLegacyReading.elements(x.ji))]
    }
    var body:some View{
        XL14Glass(page:.bazi,radius:12){
            LazyVGrid(columns:Array(repeating:GridItem(.flexible()),count:3),spacing:8){
                ForEach(rows.indices,id:\.self){i in
                    VStack(spacing:3){
                        Text(rows[i].0).font(.caption2)
                        Text(rows[i].1).font(.subheadline.weight(.semibold)).multilineTextAlignment(.center)
                    }.frame(maxWidth:.infinity,minHeight:45)
                    .background(XL14Palette.ivory.opacity(0.6),in:RoundedRectangle(cornerRadius:7))
                }
            }.accessibilityIdentifier("xl22.bazi.summary")
        }
    }
}

private enum XL22BaziMode:String,CaseIterable {
    case professional="专业版",plain="白话版",complete="完整命局"
}

private struct XL22BaziPlain:View {
    let chart:BaziChart
    private let names=["木","火","土","金","水"]
    private var distribution:String {
        zip(names,chart.wuxingPercents).map{pair in pair.0+" "+String(format:"%.1f",pair.1)+"%"}.joined(separator:" · ")
    }
    var body:some View{
        XL14Glass(page:.bazi){
            VStack(alignment:.leading,spacing:12){
                XL22SectionTitle(title:"白话命局",page:.bazi)
                Text("四柱："+chart.pillars.joined(separator:" · ")).accessibilityIdentifier("xl22.bazi.plain.pillars")
                Text("日主是出生日的天干。此命局日主为"+chart.rizhu+"，传统八字以此作为分析其他干支关系的起点。")
                Text("五行分布："+distribution)
                Text("这些比例反映原排盘的天干、藏干加权分布，不等于命局强弱、喜用神或吉凶结论。")
                Text("十神是相对于日主的五行和阴阳关系；不直接等同于性格或命运。原局各柱十神见专业版。")
                let reading=XL22BaziLegacyReading.posterXiJi(chart:chart)
                Text("旧版扶抑初步归类："+reading.level+"。这只是按日主与生扶元素的占比做的初筛，不是独立强弱评分。")
                Text("传统调候用于参考出生月份的寒热。"+XL22BaziLegacyReading.climate(chart))
                Text("旧版调候优先参考元素："+XL22BaziLegacyReading.elements(reading.xi)+"；不是现实事件预测。")
                Text("大运："+chart.qiyunDirection+"，起运日期 "+chart.qiyunDate+"。")
                Text("每步大运对应传统十年干支周期，完整命局可查各步起始年份。")
                Text("以上根据当前命主原始排盘生成；传统术数解读仅供文化研习。").font(.caption2).foregroundStyle(.secondary)
            }.frame(maxWidth:.infinity,alignment:.leading)
        }
    }
}

private struct XL22BaziProfessional:View {
    let chart:BaziChart
    var section:XL22BaziSection? = nil
    private let labels=["年柱","月柱","日柱","时柱"]
    private var relations:[String] {
        guard let day=chart.rizhu.first,let element=BaziTables.wx[day]?.0 else{return []}
        var seen=Set<String>()
        var rows:[String]=[]
        for (i,pillar) in chart.pillars.enumerated(){
            guard let stem=pillar.first,let branch=pillar.last else{continue}
            for r in BaziTables.pillarRelations(pillars:chart.pillars,dayWx:BaziTables.wxIdxOfName(element),sourcePillar:i,sourceStem:stem,sourceBranch:branch,sourceLabel:labels[i]){
                if seen.insert(r.text).inserted{rows.append(r.text)}
            }
        }
        return rows
    }
    var body:some View{
        VStack(spacing:12){
            if section == nil || section == .relations {pillarCard;relationsCard}
            if section == nil || section == .analysis || section == .conclusion {readingCard;specialCard}
            if section == nil || section == .years {yearsCard}
            if section == nil || section == .conclusion {topicsCard;XL22BaziTopicReadings(chart:chart)}
            if section == nil || section == .elements || section == .analysis {strengthEvidenceCard}
        }
    }
    private var pillarCard:some View{
        XL14Glass(page:.bazi){
            VStack(alignment:.leading,spacing:8){
                XL22SectionTitle(title:"专业细盘",page:.bazi)
                Text("四柱十神 · 藏干 · 神煞").font(.caption).accessibilityIdentifier("xl22.bazi.professional")
                let stars=BaziTables.shenSha(chart)
                ForEach(0..<4,id:\.self){i in
                    VStack(alignment:.leading,spacing:4){
                        Text(labels[i]+" "+chart.pillars[i]+" · "+chart.stemShiShen[i]).font(.headline)
                        Text("藏干十神："+zip(chart.hideGan[i],chart.hideShiShen[i]).map{pair in pair.0+" "+pair.1}.joined(separator:" · ")).font(.caption)
                        Text("地势 "+chart.diShi[i]+" · 纳音 "+chart.naYin[i]).font(.caption)
                        Text("神煞："+(stars[i].isEmpty ? "无表列项目" : stars[i].joined(separator:" · "))).font(.caption)
                    }.frame(maxWidth:.infinity,alignment:.leading).padding(.vertical,4)
                }
                Text("神煞为传统查表结果，不作为独立吉凶判断。").font(.caption2)
            }.frame(maxWidth:.infinity,alignment:.leading)
        }
    }
    private var relationsCard:some View{
        XL14Glass(page:.bazi){
            VStack(alignment:.leading,spacing:6){
                XL22SectionTitle(title:"原局干支关系",page:.bazi)
                let rows=relations
                if rows.isEmpty{Text("原引擎未列出对应关系。").font(.caption)}
                ForEach(rows,id:\.self){line in Text(line).font(.caption)}
                Text("按既有查表引擎展示关系；不另行断定合化成立或事件发生。").font(.caption2).foregroundStyle(.secondary)
            }.frame(maxWidth:.infinity,alignment:.leading)
        }
    }
    private var readingCard:some View{
        XL14Glass(page:.bazi){
            VStack(alignment:.leading,spacing:6){
                XL22SectionTitle(title:"解读依据与边界",page:.bazi)
                Text("主要十神（按原表计频）："+BaziTables.dominantShiShen(chart:chart))
                Text("独立身强弱引擎尚未正式接入；以下沿用旧版扶抑初判，不将比例冒称独立评分。").font(.caption)
                let reading=XL22BaziLegacyReading.posterXiJi(chart:chart)
                let pattern=XL22BaziLegacyReading.pattern(chart)
                Divider()
                Text("扶抑初判："+reading.level+" · 同党 "+String(format:"%.1f",reading.tongDang)+"%").font(.headline).accessibilityIdentifier("xl22.bazi.legacy.strength")
                Text("旧版分档：同党≥55%偏强、≤40%偏弱；属于应用初判，非独立强弱定论。").font(.caption)
                Text("月令格局候选："+pattern.name).font(.headline).accessibilityIdentifier("xl22.bazi.legacy.pattern")
                Text(pattern.evidence).font(.caption)
                Text(pattern.check).font(.caption)
                Text("成败核查仅检查十神见否，未综合合冲刑及身旺量级。").font(.caption2)
                Divider()
                Text(XL22BaziLegacyReading.climate(chart)).font(.subheadline).accessibilityIdentifier("xl22.bazi.legacy.climate")
                Text("调候方向："+XL22BaziLegacyReading.elements(reading.tiaoHou))
                Text("调候优先喜用："+XL22BaziLegacyReading.elements(reading.xi)).accessibilityIdentifier("xl22.bazi.legacy.favorable")
                Text("忌："+XL22BaziLegacyReading.elements(reading.ji)+" · 中性："+XL22BaziLegacyReading.elements(reading.neutral))
                Text("中和盘不预设喜忌；普通扶抑与专旺特殊格局分列，不以此初判代替特殊格局取用。").font(.caption2)
                Divider()
                Text("大运逐运参考（旧版按运干标记）").font(.headline)
                ForEach(chart.dayunGanZhi.indices,id:\.self){i in
                    HStack{
                        Text(String(chart.dayunStartYear(i))+" 年 · "+chart.dayunGanZhi[i])
                        Spacer()
                        Text(XL22BaziLegacyReading.dayunMark(chart:chart,index:i))
                    }.font(.caption)
                }
            }.frame(maxWidth:.infinity,alignment:.leading)
        }
    }
    private var specialCard:some View{
        let result=Zhuanwang.check(pillars:chart.pillars,dayStem:chart.rizhu.first!)
        let description=Zhuanwang.verdictLine(pillars:chart.pillars,dayStem:chart.rizhu.first!)
        var rows:[String]=[]
        let percentage=String(format:"%.1f",result.wangPct)
        rows.append("旺行 \(result.wangWx) · 日主行 \(result.dayWx) · 旺行占比 \(percentage)%")
        let first=result.cond1 ? "符合":"未符合"
        let second=result.cond2 ? "符合":"未符合"
        rows.append("一行成势：\(first) · \(result.cond1Via)")
        rows.append("得令通根：\(second) · 本气根 \(result.cond2Roots) 处")
        rows.append("逆星条件："+(result.cond3 ?? "未执行"))
        if !result.juName.isEmpty {rows.append("会合局："+result.juName)}
        rows.append(contentsOf:result.reasons)
        rows.append(contentsOf:result.notes)
        if !description.isEmpty {rows.append(description)}
        return XL22SpecialReadingCard(verdict:result.verdict,rows:rows)
    }
    private var yearsCard:some View{
        XL14Glass(page:.bazi){
            VStack(alignment:.leading,spacing:8){
                XL22SectionTitle(title:"未来三年岁运参考",page:.bazi)
                let rows=XL22BaziLegacyReading.nextThreeYears(chart:chart)
                ForEach(rows.indices,id:\.self){i in
                    let y=rows[i]
                    VStack(alignment:.leading,spacing:4){
                        Text(String(y.year)+" 年 · "+y.ganzhi).font(.headline)
                        Text("年干十神 "+y.stemSS+" · 年支本气十神 "+y.branchSS).font(.caption)
                        Text("对应大运标记："+y.mark).font(.caption)
                        Text(y.note).font(.caption)
                    }.frame(maxWidth:.infinity,alignment:.leading)
                }
                Text("沿用旧版历年干支与大运运干标记；年界按公历年份显示，非逐日立春换年；大运喜忌不是该年必然吉凶。").font(.caption2).foregroundStyle(.secondary)
            }.frame(maxWidth:.infinity,alignment:.leading)
        }
    }
    private var topicsCard:some View{
        XL14Glass(page:.bazi){
            VStack(alignment:.leading,spacing:8){
                XL22SectionTitle(title:"专题命局依据",page:.bazi)
                let all=chart.stemShiShen+chart.hideShiShen.flatMap{$0}
                ForEach(["官杀","印星","财星","食伤","比劫"],id:\.self){group in
                    let names=XL22BaziLegacyReading.groupNames(group)
                    let count=all.filter{names.contains($0)}.count
                    VStack(alignment:.leading,spacing:3){
                        Text(group+" · "+String(count)+" 项").font(.headline)
                        Text(names.joined(separator:"、")+"（天干＋藏干计数）").font(.caption)
                    }.frame(maxWidth:.infinity,alignment:.leading)
                }
                let partner=BaziTables.peiOuXing(chart:chart)
                Text("传统配偶星："+partner.names.joined(separator:"、")+" · "+(partner.present ? "原局见" : "原局未见")).font(.caption)
                Text("日支本气十神："+partner.palace).font(.caption)
                Text("仅列可复核盘面依据，不能据此判断实际婚姻、财务、健康、寿命或职业结果；完整专题断语尚需独立审查。").font(.caption2).foregroundStyle(.secondary)
            }.frame(maxWidth:.infinity,alignment:.leading)
        }
    }
    private var strengthEvidenceCard:some View{
        XL22StrengthEvidenceCard(chart:chart)
    }

}


// Evidence only: separate month qi, actual roots and stem support from legacy
// percentage classification. No new strength weights or special-pattern verdict.
struct XL22StrengthEvidence {
    let dayElement:String
    let monthStem:Character
    let monthElement:String
    let monthRole:String
    let mainRoots:[Int]
    let residualRoots:[Int]
    let supportStems:[Int]
    let supportRoles:[String]
    static func compute(pillars:[String])->Self?{
        guard pillars.count==4,
              pillars.allSatisfy({$0.count==2}),
              let day=pillars[2].first,
              let dayElement=BaziTables.wx[day]?.0,
              let monthBranch=pillars[1].last,
              let monthStem=BaziTables.cangGan[monthBranch]?.first,
              let monthElement=BaziTables.wx[monthStem]?.0 else{return nil}
        var main:[Int]=[],residual:[Int]=[],support:[Int]=[],roles:[String]=[]
        for (i,pillar) in pillars.enumerated(){
            guard let stem=pillar.first,let branch=pillar.last,
                  BaziTables.wx[stem] != nil,let hidden=BaziTables.cangGan[branch],
                  let first=hidden.first else{return nil}
            if BaziTables.wx[first]?.0==dayElement {main.append(i)}
            else if hidden.dropFirst().contains(where:{BaziTables.wx[$0]?.0==dayElement}){residual.append(i)}
            if i != 2 {
                let role=BaziTables.shiShen(day:day,stem:stem)
                if ["比肩","劫财","正印","偏印"].contains(role){support.append(i);roles.append(role)}
            }
        }
        return Self(dayElement:dayElement,monthStem:monthStem,monthElement:monthElement,
                    monthRole:BaziTables.shiShen(day:day,stem:monthStem),
                    mainRoots:main,residualRoots:residual,supportStems:support,supportRoles:roles)
    }
}
private struct XL22StrengthEvidenceCard:View {
    let chart:BaziChart
    var plain=false
    private let labels=["年柱","月柱","日柱","时柱"]
    private func positions(_ indices:[Int])->String{
        indices.isEmpty ? "未见" : indices.map{labels[$0]}.joined(separator:"、")
    }
    private func rows(_ e:XL22StrengthEvidence)->[String]{
        let month="月令本气：\(e.monthStem)\(e.monthElement) · \(e.monthRole)"
        let roots="同五行本气根："+positions(e.mainRoots)
        let weak="同五行余气根："+positions(e.residualRoots)
        let supports=zip(e.supportStems,e.supportRoles).map{labels[$0.0]+"·"+$0.1}.joined(separator:"、")
        return [month,roots,weak,"比劫与印星透干："+(supports.isEmpty ? "未见":supports)]
    }
    var body:some View{
        XL14Glass(page:.bazi){
            VStack(alignment:.leading,spacing:7){
                XL22SectionTitle(title:plain ? "白话强弱依据":"身强弱独立盘面依据",page:.bazi)
                if let evidence=XL22StrengthEvidence.compute(pillars:chart.pillars){
                    Text("日主 "+chart.rizhu+" · "+evidence.dayElement).font(.headline)
                    let facts=rows(evidence)
                    ForEach(facts.indices,id:\.self){i in Text(facts[i]).font(.caption)}
                    if plain{
                        Text("月令是出生月份的地支；本气和余气是地支内部所藏的天干。比劫代表同类，印星代表生扶。三类资料分开核对，不仅凭数量确定身强或身弱。").font(.caption)
                    }
                    Text("独立规则证据已列出；尚无经验证的综合权重与从格定型算法，不生成强弱分数。").font(.caption2)
                }else{Text("原局资料不足，不能核查。").font(.caption)}
            }.frame(maxWidth:.infinity,alignment:.leading)
        }.accessibilityIdentifier("xl22.bazi.strength.evidence")
    }
}

private struct XL22SpecialReadingCard:View {
    let verdict:String
    let rows:[String]
    var body:some View{
        XL14Glass(page:.bazi){
            VStack(alignment:.leading,spacing:8){
                XL22SectionTitle(title:"专旺格专项核查",page:.bazi)
                Text(verdict).font(.headline).accessibilityIdentifier("xl22.bazi.zhuanwang")
                ForEach(rows.indices,id:\.self){i in Text(rows[i]).font(.caption)}
                Text("旧版C10 v1.0规则：只判专旺；从势仍是待分型候选。结果为传统术数规则产物，不是现实预测。").font(.caption2).foregroundStyle(.secondary)
            }.frame(maxWidth:.infinity,alignment:.leading)
        }
    }
}

struct XL22FiveElements:View{
    let values:[Double]
    static let colors:[Color]=[.green,.red,.brown,.yellow,.blue]
    var body:some View{
        ZStack{
            Circle().stroke(XL14Palette.gold.opacity(0.2),lineWidth:18)
            if values.count==5,values.allSatisfy({$0.isFinite && $0>=0}),values.reduce(0,+)>0{
                ForEach(0..<5,id:\.self){i in
                    let sum=values.reduce(0,+)
                    let start=values.prefix(i).reduce(0,+)/sum
                    Circle().trim(from:start,to:start+values[i]/sum).stroke(Self.colors[i],style:StrokeStyle(lineWidth:18,lineCap:.butt)).rotationEffect(.degrees(-90))
                }
            }
            Text("五行").font(.caption.weight(.semibold))
        }.padding(10).accessibilityLabel("五行占比分布图")
    }
}

// Read-only compatibility port of Sources/InterpretModule.swift blob bb9df503ce0800056f98125547d9e0db679d30c5.
// Original function bodies retained; only the namespace and presentation adapter are new.
// This is the legacy preliminary classification, not an independent strength engine.
enum XL22BaziLegacyReading {
    private static let wxNames = ["木", "火", "土", "金", "水"]
    private static func wxIndex(of stem: Character) -> Int {
        switch stem { case "甲", "乙": return 0; case "丙", "丁": return 1
        case "戊", "己": return 2; case "庚", "辛": return 3; default: return 4 }
    }

    // 扶抑分档（喜忌条、C8、预测单的唯一来源）：同党＝日主行＋印行
    static func fuYi(chart ch: BaziChart) -> (level: String, shengWo: Int, tongDang: Double) {
        let dayWx = wxIndex(of: ch.rizhu.first!)
        let shengWo = (dayWx + 4) % 5  // 生我者：木←水 火←木 土←火 金←土 水←金
        let tongDang = ch.wuxingPercents[dayWx] + ch.wuxingPercents[shengWo]
        let level = tongDang >= 55 ? "偏强" : (tongDang <= 40 ? "偏弱" : "中和")
        return (level, shengWo, tongDang)
    }

    // 调候喜用元素（按提及顺序）：穷通精选查表命中则取表述所指五行，否则寒月[火]、热月[水]
    static func tiaoHouWx(chart ch: BaziChart) -> [Int] {
        let dayStem = ch.rizhu.first!
        let monthBranch = ch.monthPillar.last!
        if let hit = tiaoHouTable[dayStem]?[monthBranch] {
            var out: [Int] = []
            for c in hit where "甲乙丙丁戊己庚辛壬癸".contains(c) {
                let w = wxIndex(of: c)
                if !out.contains(w) { out.append(w) }
            }
            return out
        }
        if ["亥", "子", "丑"].contains(monthBranch) { return [1] }
        if ["巳", "午", "未"].contains(monthBranch) { return [4] }
        return []
    }

    /// 预测单喜忌（本工作室定论）：扶抑初判＋调候优先。
    /// 规则：调候喜用（查表＞寒热粗筛）直接入喜；扶抑喜用中与调候冲突者（寒月金水、热月火土）剔除；
    /// 扶抑忌用中被调候点名者、及调候喜用所生之行，不入忌；其余为中性（可用）。
    /// 例·周囿廷（己未日、子月、偏强）：调候[火木]、冲突[金水] → 喜[火木]、忌[金水]、中性[土]，与案例档定论一致。
    static func posterXiJi(chart ch: BaziChart) -> (xi: [Int], ji: [Int], neutral: [Int], level: String, tongDang: Double, tiaoHou: [Int]) {
        let dayWx = wxIndex(of: ch.rizhu.first!)
        let (level, shengWo, tongDang) = fuYi(chart: ch)
        let th = tiaoHouWx(chart: ch)
        if level == "中和" { return ([], [], [0, 1, 2, 3, 4], level, tongDang, th) }
        let monthBranch = ch.monthPillar.last!
        var conflict: Set<Int> = []
        if ["亥", "子", "丑"].contains(monthBranch) { conflict = [3, 4] }
        else if ["巳", "午", "未"].contains(monthBranch) { conflict = [1, 2] }
        conflict.subtract(th)
        let fuYiXi: Set<Int> = level == "偏强" ? [(dayWx + 1) % 5, (dayWx + 2) % 5, (dayWx + 3) % 5] : [shengWo, dayWx]
        let fuYiJi: Set<Int> = level == "偏强" ? [shengWo, dayWx] : [(dayWx + 1) % 5, (dayWx + 2) % 5, (dayWx + 3) % 5]
        let generated: Set<Int> = Set(th.map { ($0 + 1) % 5 })  // 生：木→火 火→土 土→金 金→水 水→木
        let xi = Set(th).union(fuYiXi.subtracting(conflict))
        let ji = conflict.union(fuYiJi.subtracting(th).subtracting(generated))
        let neutral = Set([0, 1, 2, 3, 4]).subtracting(xi).subtracting(ji)
        return (xi.sorted(), ji.sorted(), neutral.sorted(), level, tongDang, th)
    }

    /// 大运逐运喜忌（与预测单同口径：调候优先；中和盘标中性）
    static func dayunMark(chart ch: BaziChart, index i: Int) -> String {
        guard i < ch.dayunGanZhi.count else { return "中性" }
        let xj = posterXiJi(chart: ch)
        if xj.level == "中和" { return "中性" }
        let w = wxIndex(of: ch.dayunGanZhi[i].first!)
        if xj.xi.contains(w) { return "喜" }
        if xj.ji.contains(w) { return "忌" }
        return "中性"
    }

    /// 取解盘条目结论（按标题顺序回退），供海报与速览卡共用；调用方先算一次 interpret() 再传 items
    // 穷通调候精选查表（2026-10-31 批次二 19 格；2026-11-08 批次三补齐甲木十二月整行；2026-11-09 乙木批补齐乙木十二月整行＋批次二 17 格复核，共 40 格）；
    // 批次三回源：《穷通宝鉴》甲木十二月原文逐月核对（libokang 全文版，与维基文库整理表交叉核对一致），表述为通说要点，非原文照录。
    // 订正：甲-子原格「丙火解冻为先，癸水滋润次之」与原文抵牾——原文「十一月甲木，木性生寒，丁先庚後，丙火佐之。癸水司權，為火金之病」，癸水为病非次用，已改「丁火为先，庚金次之，丙火佐之」。
    // 乙木批订正 8 格（戊亥、庚巳、庚子、辛午、壬子、壬亥、癸子、癸午），乙丑为三冬总论衍生格。见研究文档 C3-调候查表-乙木十二月-2026-11-09.md。
    // 未入表的格子一律回落寒热粗筛并标注层级，不许凭记忆补填。
    private static let tiaoHouTable: [Character: [Character: String]] = [
        "甲": ["寅": "先丙后癸", "卯": "庚金为先，丁火戊土次之", "辰": "庚金为先，壬水次之",
             "巳": "癸水为先，丁火次之", "午": "癸水为先，丁火次之，庚金再次", "未": "丁火为先，庚金次之",
             "申": "丁火为先，庚金次之", "酉": "丁火为先，丙火次之，庚金再次", "戌": "丁火为先，癸水壬水次之",
             "亥": "庚丁为先，丙火次之", "子": "丁火为先，庚金次之，丙火佐之", "丑": "庚金为先，丁火次之"],
        "乙": ["寅": "丙火为先，癸水次之", "卯": "丙火为先，癸水次之", "辰": "癸水为先，丙火次之",
             "巳": "癸水为先，辛金次之", "午": "癸水为先，丙火次之", "未": "丙火为先，癸水次之",
             "申": "丙火为先，癸水次之，己土再次", "酉": "癸水为先，丙火次之", "戌": "癸水为先，辛金次之",
             "亥": "丙火为先，戊土次之", "子": "丙火解冻为先", "丑": "丙火为先"],
        "丙": ["寅": "壬水为先，庚金次之", "卯": "壬水为先，己土再次", "辰": "壬水为先，甲木次之，庚金再次",
             "巳": "壬水为先，庚金次之，癸水再次", "午": "壬水为先，庚金发源次之", "未": "壬水为先，庚金次之",
             "申": "壬水为先，戊土再次", "酉": "壬水为先，癸水再次", "戌": "甲木为先，壬水次之，癸水再次",
             "亥": "甲木为先，戊土次之，庚金再次", "子": "壬水为先，戊土次之，己土再次", "丑": "壬水为先，甲木次之"],
        "丁": ["寅": "庚金为先", "卯": "庚金为先，甲木次之", "辰": "甲木为先，庚金次之",
             "巳": "甲木为先，庚金次之", "午": "壬水为先，庚金次之", "未": "甲木为先，壬水次之",
             "申": "甲木为先，丙火次之", "酉": "甲木为先，丙火次之，庚金再次", "戌": "甲木为先，庚金次之",
             "亥": "甲木为先，庚金次之", "子": "甲木为先，庚金次之", "丑": "甲木为先，庚金次之"],
        "戊": ["子": "丙火为先，甲木次之", "亥": "甲木为先，丙火次之"],
        "己": ["子": "丙火为先，甲木次之", "亥": "丙火为先，甲木次之"],
        "庚": ["巳": "壬水为先，戊土次之，丙火佐之", "子": "丁火为先，甲木次之，丙火再次"],
        "辛": ["子": "丙火为先，壬水次之", "午": "壬水为先，己土次之，癸水再次"],
        "壬": ["子": "戊土为先，丙火次之", "亥": "戊土为先，丙火次之，庚金再次"],
        "癸": ["子": "丙火解冻为先，辛金次之", "午": "庚金为先，辛金壬水次之"],
    ]

    // C2 格局成败核查（2026-11-07，学习日志第 49 轮回灌）：
    // 来源：《子平正法》之十六〈论用神格局成败救应〉（后学陈氏，新浪博客，现代博客对《子平真诠》〈论用神成败救应〉的逐格展开，非典籍原文）。
    // 只查十神见否（透干＋藏干）；合、冲、刑与身旺量级未入本查，未见忌字不等于全格无破。
    // 输出三档：格有成象／成中有败／有败有救，并点名在局的忌字与救字。
    private static func chengBaiCheck(chart ch: BaziChart, benQiSS: String) -> String {
        let posNames = ["年", "月", "日", "时"]
        func whereIs(_ ss: String) -> String {
            if let i = ch.stemShiShen.firstIndex(of: ss) {
                return "透于\(posNames[i])干"
            }
            for i in 0..<4 {
                if let j = ch.hideShiShen[i].firstIndex(of: ss) {
                    return "藏于\(posNames[i])支\(ch.hideGan[i][j])"
                }
            }
            return "在局"
        }
        func present(_ ss: String) -> Bool {
            return ch.stemShiShen.contains(ss) || ch.hideShiShen.flatMap { $0 }.contains(ss)
        }
        func found(_ names: [String]) -> [String] {
            return names.filter { present($0) }
        }
        func describe(_ names: [String]) -> String {
            return names.map { "\($0)（\(whereIs($0))）" }.joined(separator: "、")
        }
        // 伤官格：忌形态为「生财带煞」（财与煞同现）；救形态「生财透杀而杀逢合」涉及合化，本查不判定
        if benQiSS == "伤官" {
            let cai = found(["正财", "偏财"])
            let sha = found(["七杀"])
            if cai.isEmpty || sha.isEmpty {
                return "格有成象：本查常见形态内未见「生财带煞」（财与七杀须同现才计忌）。"
            }
            return "成中有败：生财带煞——\(describe(cai))与\(describe(sha))同现；救形态「生财透杀而杀逢合」涉及合化，本查不判定。"
        }
        // 阳刃格（仅阳干）：忌形态为「无官煞」与「透官被伤」；救为重印护官杀；「透杀被合」涉及合化，本查不判定
        if benQiSS == "劫财" && BaziTables.wx[ch.rizhu.first!]?.1 == 1 {
            let guan = found(["正官"])
            let sha = found(["七杀"])
            let shang = found(["伤官"])
            let yin = found(["正印", "偏印"])
            if guan.isEmpty && sha.isEmpty {
                return "成中有败：刃格无官煞（正官、七杀皆未在局）；救形态「重印护官杀」须先有官杀可护，本查未见救字。"
            }
            if !guan.isEmpty && !shang.isEmpty {
                if yin.isEmpty {
                    return "成中有败：透官被伤——\(describe(shang))坏官，未见印星护官。"
                }
                return "有败有救：透官被伤——\(describe(shang))坏官，\(describe(yin))在局可护官。"
            }
            return "格有成象：官杀在局，本查常见形态内未见「透官被伤」；「透杀被合」涉及合化，本查不判定。"
        }
        // 建禄月劫格（比肩＋阴干劫财）：忌形态为「无财官透煞印」；救形态「伤被合／煞被合」涉及合化，本查不判定
        if benQiSS == "比肩" || (benQiSS == "劫财" && BaziTables.wx[ch.rizhu.first!]?.1 == 0) {
            let caiGuan = found(["正财", "偏财", "正官"])
            let shaYin = found(["七杀", "正印", "偏印"])
            if caiGuan.isEmpty && !shaYin.isEmpty {
                return "成中有败：无财官而透煞印——\(describe(shaYin))在局；救形态「用官遇伤而伤被合／用财带煞而煞被合」涉及合化，本查不判定。"
            }
            return "格有成象：本查常见形态内未见「无财官透煞印」。"
        }
        // 其余七格：按附录逐格忌／救表查十神见否
        let table: [String: (ji: [String], jiu: [String])] = [
            "正官": (["伤官"], ["正印", "偏印"]),
            "正财": (["比肩", "劫财", "七杀"], ["食神", "伤官", "正官"]),
            "偏财": (["比肩", "劫财", "七杀"], ["食神", "伤官", "正官"]),
            "正印": (["正财", "偏财"], ["比肩", "劫财"]),
            "偏印": (["正财", "偏财"], ["比肩", "劫财"]),
            "食神": (["偏印"], ["七杀"]),
            "七杀": (["正财", "偏财", "正印", "偏印"], ["食神", "伤官"]),
        ]
        guard let entry = table[benQiSS] else {
            return "本查未覆盖该格。"
        }
        let jiFound = found(entry.ji)
        let jiuFound = found(entry.jiu)
        if jiFound.isEmpty {
            return "格有成象：本查常见形态内未见忌字。"
        }
        if jiuFound.isEmpty {
            return "成中有败：忌字\(describe(jiFound))在局坏格，未见救字。"
        }
        if benQiSS == "食神" {
            return "有败有救：忌字\(describe(jiFound))在局，\(describe(jiuFound))在局可就杀成格（格转煞格，另按煞格看）。"
        }
        return "有败有救：忌字\(describe(jiFound))在局，救字\(describe(jiuFound))在局。"
    }

    static func nextThreeYears(chart ch: BaziChart) -> [(year: Int, ganzhi: String, stemSS: String, branchSS: String, mark: String, note: String)] {
        let nowYear = Calendar.current.component(.year, from: Date())
        let day = ch.rizhu.first!
        return (0..<3).map { k in
            let y = nowYear + k
            let gz = BaziChart.yearGanZhi(y)
            let stemSS = BaziTables.shiShen(day: day, stem: gz.first!)
            let branchSS = BaziTables.shiShen(day: day, stem: BaziTables.cangGan[gz.last!]!.first!)
            let di = ch.dayunGanZhi.isEmpty ? 0 : max(0, min(ch.dayunGanZhi.count - 1, (y - ch.qiyunYear) / 10))
            let mark = ch.dayunGanZhi.isEmpty ? "中性" : dayunMark(chart: ch, index: di)
            let yb = gz.last!
            var best = 0; var bestName = ""; var bestPillar = ""
            for p in ch.pillars {
                if let r = BaziTables.relationFull(p.last!, yb), r.1 > best { best = r.1; bestName = r.0; bestPillar = p }
            }
            let rel = best > 0 ? "流年\(yb)与原局\(bestPillar)支\(bestName)" : "与原局四支无刑冲合会牵动"
            let guide = mark == "喜" ? "喜用当令，宜进取" : (mark == "忌" ? "忌神当道，宜守成" : "平运可用，宜稳进")
            let note = "流年干\(stemSS)、支\(branchSS)；\(rel)；\(mark)（\(guide)）"
            return (y, gz, stemSS, branchSS, mark, note)
        }
    }

    static func groupNames(_ group:String)->[String] {
        switch group {
        case "官杀":return ["正官","七杀"]
        case "印星":return ["正印","偏印"]
        case "财星":return ["正财","偏财"]
        case "食伤":return ["食神","伤官"]
        case "比劫":return ["比肩","劫财"]
        default:return []
        }
    }
    static func elements(_ indices:[Int])->String {
        indices.isEmpty ? "无固定项目" : indices.map{wxNames[$0]}.joined(separator:"、")
    }
    static func climate(_ chart:BaziChart)->String {
        let stem=chart.rizhu.first!, branch=chart.monthPillar.last!
        if let hit=tiaoHouTable[stem]?[branch] {return "调候精选查表（通说要点，非原文）："+hit}
        let indices=tiaoHouWx(chart:chart)
        return indices.isEmpty ? "未入精选表，寒热粗筛无方向" : "未入精选表；寒热粗筛："+elements(indices)
    }
    static func pattern(_ chart:BaziChart)->(name:String,evidence:String,check:String) {
        let day=chart.rizhu.first!, branch=chart.monthPillar.last!
        let benQi=BaziTables.cangGan[branch]!.first!
        let ss=BaziTables.shiShen(day:day,stem:benQi)
        let yangDay=BaziTables.wx[day]?.1 == 1
        let name=ss == "比肩" ? "建禄格" : (ss == "劫财" ? (yangDay ? "羊刃格" : "月劫格") : ss+"格")
        let position=chart.stemShiShen.firstIndex(of:ss)
        let evidence="月令 "+String(branch)+" · 本气 "+String(benQi)+" · "+ss+" · "+(position.map{["年","月","日","时"][$0]+"干见透"} ?? "未透干")
        return (name,evidence,chengBaiCheck(chart:chart,benQiSS:ss))
    }
}


 // Read-only report presentation using the same chart and legacy rules as the visible page.
enum XL22BaziReportRows {
    static func make(_ chart:BaziChart)->[String]{
        let labels=["年柱","月柱","日柱","时柱"]
        guard chart.pillars.count==4,chart.stemShiShen.count==4,
              chart.hideGan.count==4,chart.hideShiShen.count==4,
              chart.diShi.count==4,chart.naYin.count==4,
              chart.wuxingPercents.count==5,!chart.rizhu.isEmpty else{return []}
        var rows=["四柱："+chart.pillars.joined(separator:" · "),"日主："+chart.rizhu]
        for i in labels.indices{
            let hidden=zip(chart.hideGan[i],chart.hideShiShen[i]).map{$0.0+" "+$0.1}.joined(separator:" · ")
            rows.append(labels[i]+"："+chart.pillars[i]+" · "+chart.stemShiShen[i])
            rows.append("藏干十神："+hidden+"；地势："+chart.diShi[i]+"；纳音："+chart.naYin[i])
        }
        let distribution=zip(["木","火","土","金","水"],chart.wuxingPercents).map{$0.0+" "+String(format:"%.1f%%",$0.1)}.joined(separator:" · ")
        rows.append("五行分布："+distribution)
        rows.append("五行比例不等于独立身强弱评分。")
        let reading=XL22BaziLegacyReading.posterXiJi(chart:chart)
        let pattern=XL22BaziLegacyReading.pattern(chart)
        rows.append("旧版扶抑初判："+reading.level+"；同党："+String(format:"%.1f%%",reading.tongDang))
        rows.append("月令格局候选："+pattern.name)
        rows.append(pattern.evidence)
        rows.append(pattern.check)
        rows.append(XL22BaziLegacyReading.climate(chart))
        rows.append("调候优先喜用："+XL22BaziLegacyReading.elements(reading.xi)+"；忌："+XL22BaziLegacyReading.elements(reading.ji))
        rows.append("起运："+chart.qiyunDirection+" · "+chart.qiyunDate)
        for i in chart.dayunGanZhi.indices{
            rows.append("大运 "+String(chart.dayunStartYear(i))+"年 · "+chart.dayunGanZhi[i]+" · 运干参考："+XL22BaziLegacyReading.dayunMark(chart:chart,index:i))
        }
        for year in XL22BaziLegacyReading.nextThreeYears(chart:chart){
            rows.append("流年 "+String(year.year)+"年 · "+year.ganzhi+" · 年干十神 "+year.stemSS+" · 年支本气十神 "+year.branchSS+" · 运干参考 "+year.mark)
        }
        rows.append("传统规则资料；不提供独立强弱定论或现实事件、健康、财务结果预测。")
        return rows
    }
}
