import SwiftUI

struct XL22Home:View {
    @ObservedObject var model:XL22Model
    let select:(XL14Page)->Void;let edit:()->Void
    var body:some View{
        VStack(spacing:12){
            XL22SectionTitle(title:"核心排盘",page:.home)
            LazyVGrid(columns:[GridItem(.flexible()),GridItem(.flexible())],spacing:9){
                tile("八字排盘","四柱 · 五行 · 大运","XL22BaziArt",.bazi)
                tile("紫微斗数","十二宫 · 星曜 · 四化","XL22ZiweiArt",.ziwei)
                tile("奇门遁甲","九宫 · 定局 · 值符值使","XL22QimenArt",.qimen)
                tile("堪舆风水","坐向 · 玄空 · 八宅","XL22KanyuArt",.fengshui)
            }
            XL14Glass(page:.home){
                VStack(alignment:.leading,spacing:8){
                    XL22SectionTitle(title:"命盘总览",page:.home)
                    if let c=model.bazi{
                        Text(c.pillars.joined(separator:" · ")).font(.title2.weight(.semibold)).accessibilityIdentifier("xl22.home.pillars")
                        Text("日主 "+c.rizhu+" · "+c.lunarText).font(.caption)
                        XL14Action("查看命局",symbol:"book",page:.home){select(.bazi)}
                    }else{Text("完善命主出生资料后显示实际命盘。");XL14Action("完善档案",symbol:"person.crop.circle.badge.plus",page:.home,action:edit)}
                }
            }
            XL22SectionTitle(title:"分析与应用",page:.home)
            HStack{XL14Action("命局分析",symbol:"chart.bar",page:.home){select(.bazi)};XL14Action("方位分析",symbol:"location.north",page:.home){select(.fengshui)}}
            Text("传统文化研习 · 仅以已输入资料计算").font(.caption2).foregroundStyle(.secondary)
        }
    }
    private func tile(_ title:String,_ detail:String,_ art:String,_ page:XL14Page)->some View{
        Button{select(page)}label:{
            ZStack(alignment:.bottomLeading){
                GeometryReader { g in
                    Image(art).resizable().scaledToFill()
                        .frame(width:g.size.width,height:g.size.height)
                        .clipped()
                }.allowsHitTesting(false).accessibilityHidden(true)
                LinearGradient(colors:[.clear,.black.opacity(0.83)],startPoint:.top,endPoint:.bottom).allowsHitTesting(false)
                VStack(alignment:.leading,spacing:3){Text(title).font(.headline);Text(detail).font(.caption2)}.foregroundStyle(.white).padding(9)
            }.frame(height:116)
                .clipShape(RoundedRectangle(cornerRadius:13))
                .overlay{RoundedRectangle(cornerRadius:13).strokeBorder(XL14Palette.gold,lineWidth:1).allowsHitTesting(false)}
                .contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityIdentifier("xl22.tile."+page.rawValue)
    }
}

struct XL22Bazi:View {
    @ObservedObject var model:XL22Model
    let edit:()->Void;let ai:(XL22AIRequest)->Void
    var body:some View{
        if let c=model.bazi,let owner=model.owner{
            VStack(spacing:12){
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
                XL14Glass(page:.bazi){
                    VStack(alignment:.leading,spacing:8){
                        XL22SectionTitle(title:"大运",page:.bazi)
                        Text(c.qiyunDirection+" · 起运 "+c.qiyunDate).font(.caption)
                        ScrollView(.horizontal,showsIndicators:false){HStack(spacing:6){ForEach(c.dayunGanZhi.indices,id:\.self){i in VStack{Text(c.dayunGanZhi[i]).font(.headline);Text(String(c.dayunStartYear(i))).font(.caption2)}.padding(8).background(RoundedRectangle(cornerRadius:8).strokeBorder(XL14Palette.gold.opacity(0.7)))}}}
                    }
                }
                XL14Glass(page:.bazi){VStack(alignment:.leading,spacing:5){XL22SectionTitle(title:"命局资料",page:.bazi);Text("胎元 "+c.taiYuan+" · 胎息 "+c.taiXi);Text("命宫 "+c.mingGong+" · 身宫 "+c.shenGong);Text(c.prevJieQiText+" · "+c.nextJieQiText).font(.caption);Text(c.nextJieQiGapText).font(.caption)}.frame(maxWidth:.infinity,alignment:.leading)}
                XL14Action("生成本地AI提示词",symbol:"sparkles",page:.bazi){ai(XL22AIRequest(owner:owner,title:"八字解读",chart:"四柱 "+c.pillars.joined(separator:" ")+"；日主 "+c.rizhu+"；五行 "+c.wuxingPercents.map{String(format:"%.1f",$0)}.joined(separator:"/")+"；大运 "+c.dayunGanZhi.joined(separator:" ")))}
            }
        }else{XL14Notice(title:"完善出生资料",message:"无出生资料不生成命盘。",icon:"person.crop.circle",page:.bazi,retry:edit)}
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
