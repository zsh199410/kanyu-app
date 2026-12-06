import SwiftUI

struct XL22Home:View {
    @ObservedObject var model:XL22Model
    let select:(XL14Page)->Void;let edit:()->Void;let open:(XL22Tool)->Void
    var body:some View{
        VStack(spacing:12){
            // Locked home reference: native 2x2 entrance cards, then three
            // application cards and compact tools. Artwork remains independent
            // of labels and data. Existing high-resolution art is provisional.
            LazyVGrid(columns:[GridItem(.flexible()),GridItem(.flexible())],spacing:8){
                tile("核心排盘","八字 · 四柱排盘","排盘","XL22BaziArt","xl22.tile.bazi"){select(.bazi)}
                tile("命盘总览","四术实际资料","命盘","XL22ZiweiArt","xl22.home.overview"){open(.overview)}
                tile("运势分析","大运 · 流年资料","运势","XL22HomeArt","xl22.home.annual"){open(.annual)}
                tile("命理解读","当前命主 · 本地提示","解读","XL22QimenArt","xl22.home.interpretation"){open(.interpretation)}
            }.overlay(alignment:.center){
                Image("XLBrand").resizable().scaledToFit().frame(width:46,height:46)
                    .padding(4).background(Circle().fill(XL14Palette.ivory))
                    .overlay{Circle().strokeBorder(XL14Palette.gold,lineWidth:1.5)}
                    .shadow(color:.black.opacity(0.2),radius:4,y:2)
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
                application("综合","四术资料","XL22HomeArt",.overview)
                application("身心补","古籍文化","XL22BaziArt",.classics)
                application("专属图","命书海报","XL22KanyuArt",.publication)
            }
            XL22SectionTitle(title:"常用工具",page:.home)
            LazyVGrid(columns:Array(repeating:GridItem(.flexible()),count:3),spacing:8){
                quick("古籍","books.vertical",.classics)
                quick("流年","calendar",.annual)
                quick("记录","clock.arrow.circlepath",.history)
                quick("命书","doc.richtext",.publication)
                quick("模型","cpu",.models)
                quick("设置","gearshape",.settings)
            }
            Text(XLSystemInference.available ? "系统本地模型可用 · GGUF 正式接入待验" : "系统本地模型不可用 · 可管理本地模型文件")
                .font(.caption).foregroundStyle(.secondary)
            Text("传统文化研习 · 仅以已输入资料计算").font(.caption2).foregroundStyle(.secondary)
        }
    }
    private func tile(_ title:String,_ detail:String,_ artLabel:String,_ art:String,_ id:String,_ action:@escaping ()->Void)->some View{
        Button(action:action){
            ZStack(alignment:.topLeading){
                GeometryReader { g in
                    Image(art).resizable().scaledToFill().frame(width:g.size.width,height:g.size.height).clipped()
                }.allowsHitTesting(false).accessibilityHidden(true)
                LinearGradient(colors:[XL14Palette.ivory.opacity(0.98),XL14Palette.ivory.opacity(0.82),.clear],startPoint:.top,endPoint:.bottom).allowsHitTesting(false)
                VStack(alignment:.leading,spacing:4){
                    HStack(spacing:5){
                        Text(artLabel).font(.system(size:10,weight:.semibold)).padding(4)
                            .foregroundStyle(XL14Palette.ivory).background(XL14Palette.red,in:RoundedRectangle(cornerRadius:5))
                        Text(title).font(.custom("NotoSerifCJKsc-SemiBold",size:19,relativeTo:.headline)).minimumScaleFactor(0.75)
                    }
                    Text(detail).font(.caption2).lineLimit(1).minimumScaleFactor(0.8)
                    Spacer(minLength:0)
                }.foregroundStyle(XL14Palette.jade).padding(9)
            }.frame(height:116).clipShape(RoundedRectangle(cornerRadius:14))
                .overlay{RoundedRectangle(cornerRadius:14).strokeBorder(LinearGradient(colors:[.white,XL14Palette.gold,XL14Palette.gold],startPoint:.topLeading,endPoint:.bottomTrailing),lineWidth:1.5).allowsHitTesting(false)}
                .shadow(color:.black.opacity(0.14),radius:4,y:2)
                .contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityLabel(title+" "+detail).accessibilityIdentifier(id)
    }
    private func application(_ title:String,_ detail:String,_ art:String,_ tool:XL22Tool)->some View{
        Button{open(tool)}label:{
            ZStack(alignment:.topLeading){
                GeometryReader{g in Image(art).resizable().scaledToFill().frame(width:g.size.width,height:g.size.height).clipped()}
                    .allowsHitTesting(false).accessibilityHidden(true)
                LinearGradient(colors:[Color.black.opacity(0.82),Color.black.opacity(0.08)],startPoint:.top,endPoint:.bottom)
                VStack(alignment:.leading,spacing:4){
                    Text(title).font(.custom("NotoSerifCJKsc-SemiBold",size:19,relativeTo:.headline))
                    Text(detail).font(.caption2)
                    Spacer(minLength:0)
                }.foregroundStyle(XL14Palette.ivory).padding(8)
            }.frame(height:116).clipShape(RoundedRectangle(cornerRadius:13))
                .overlay{RoundedRectangle(cornerRadius:13).strokeBorder(XL14Palette.gold,lineWidth:1.3).allowsHitTesting(false)}
                .contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityIdentifier("xl22.home.application."+tool.rawValue)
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
