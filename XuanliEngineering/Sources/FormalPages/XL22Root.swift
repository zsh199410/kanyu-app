import SwiftUI
import UIKit

private enum XL22Modal:Identifiable {
    case profile
    case ai(XL22AIRequest)
    case tool(XL22Tool)
    var id:String {switch self{case .profile:return "profile";case .ai(let request):return request.id.uuidString;case .tool(let tool):return "tool."+tool.rawValue}}
}

struct XL22Root: View {
    @StateObject private var model=XL22Model.make()
    @State private var modal:XL22Modal?
    private var selection:Binding<XL14Page>{
        Binding(get:{model.page},set:{model.setPage($0)})
    }
    var body:some View {
        XL14Shell(selection:selection){page in
            NavigationStack {
                ZStack {
                    XL22LayeredPageBackground(page:page,active:model.page == page && modal == nil)
                    ScrollView {
                        VStack(spacing:12) {
                            XL22Header(page:page)
                            XL22ProfileBar(model:model,page:page,edit:{modal = .profile})
                            if let issue=model.error {Text(issue).font(.caption).foregroundStyle(.red)}
                            if model.busy {ProgressView("读取档案")}
                            switch page {
                            case .home: XL22Home(model:model,select:{selection.wrappedValue=$0},edit:{modal = .profile},open:openTool)
                            case .bazi: XL22Bazi(model:model,edit:{modal = .profile},ai:{modal = .ai($0)})
                            case .ziwei: XL22Ziwei(model:model,edit:{modal = .profile},ai:{modal = .ai($0)}).id(model.owner)
                            case .qimen: XL22Qimen(model:model,edit:{modal = .profile},ai:{modal = .ai($0)}).id(model.owner)
                            case .fengshui: XL22Kanyu(model:model,active:model.page == .fengshui,edit:{modal = .profile},ai:{modal = .ai($0)}).id(model.owner)
                            }
                        }.padding(.horizontal,12).padding(.bottom,16)
                    }.modifier(XL22BViewport(page:page))
                }.foregroundStyle(page.ink).toolbar(.hidden,for:.navigationBar).toolbar(.hidden,for:.tabBar)
            }
        }.task{await model.restore()}
         .sheet(item:$modal){ item in
             switch item {
             case .profile: XL22ProfileEditor(model:model)
             case .ai(let request): XL22AISheet(request:request)
             case .tool(let tool): XL22ToolSheet(tool:tool,model:model)
             }
         }
         .onChange(of:model.owner){_,_ in
             if case .some(.ai(_)) = modal {modal=nil}
             if case .some(.tool(_)) = modal {modal=nil}
         }
    }
    private func openTool(_ tool:XL22Tool) {
        if tool == .interpretation {
            guard let owner=model.owner,let chart=model.bazi else {modal = .profile;return}
            modal = .ai(XL22AIRequest(owner:owner,title:"命理解读",chart:"四柱 "+chart.pillars.joined(separator:" · ")+"；日主 "+chart.rizhu+"；大运 "+chart.dayunGanZhi.joined(separator:" · ")))
        } else {modal = .tool(tool)}
    }
}
struct XL22Header:View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let page:XL14Page
    private var image:String {switch page{case .home:return "XL22HomeArt";case .bazi:return "XL22BaziArt";case .ziwei:return "XL22ZiweiArt";case .qimen:return "XL22QimenArt";case .fengshui:return "XL22KanyuArt"}}
    private var subtitle:String {switch page{case .home:return "八字 · 紫微 · 奇门 · 堪舆";case .bazi:return "四柱排盘 · 命局分析";case .ziwei:return "命宫 · 三方四正";case .qimen:return "定局 · 九宫 · 值符值使";case .fengshui:return "罗盘定向 · 玄空八宅"}}
    // The final red-sun original always takes precedence. The independently
    // reviewed archive landscape is a reversible preview, not visual approval.
    // Archive source: legacy-candidates/lv_pro_HeaderHomeLandscape.png.
    private var homeBanner:UIImage? {
        UIImage(named:"XL22HomeSunriseHeader") ?? UIImage(named:"XL22HomeLandscapePreview")
    }
    private var heading:some View {
        HStack(spacing:8){
            Image("XLBrand").resizable().scaledToFit().frame(width:46,height:46).accessibilityHidden(true)
            VStack(alignment:.leading,spacing:4){
                HStack(spacing:5){
                    Text(page == .ziwei ? "紫微斗数" : "玄理阁").font(.custom("NotoSerifCJKsc-SemiBold",size:29,relativeTo:.title))
                    if page == .home{
                        Text("国学").font(.system(.caption2,design:.serif).weight(.semibold))
                            .foregroundStyle(XL14Palette.ivory)
                            .padding(4).background(XL14Palette.red,in:RoundedRectangle(cornerRadius:3))
                    }
                }
                if page != .home && page != .ziwei {Text(page.label).font(.headline)}
                Text(subtitle).font(.caption2)
            }
        }
    }
    var body:some View {
        Group {
            if page == .home && dynamicTypeSize.isAccessibilitySize {
                // Keep enlarged native text on an opaque surface rather than
                // extending the title across the artwork or its gradient.
                VStack(alignment:.leading,spacing:8){
                    heading
                        .frame(maxWidth:.infinity,alignment:.leading)
                        .fixedSize(horizontal:false,vertical:true)
                    if let banner = homeBanner {
                        Image(uiImage:banner).resizable().scaledToFit()
                            .frame(maxWidth:.infinity)
                            .allowsHitTesting(false).accessibilityHidden(true)
                    } else {
                        Image(image).resizable().scaledToFit()
                            .frame(maxWidth:.infinity,maxHeight:120)
                            .allowsHitTesting(false).accessibilityHidden(true)
                    }
                }.padding(8)
                    .background(XL14Palette.ivory)
                    .clipShape(RoundedRectangle(cornerRadius:10))
            } else if page == .home, let banner = homeBanner {
                // Let the artwork participate in layout: a wide image must
                // determine its full-width height, not inherit the height of
                // a short text-only background. Larger Dynamic Type can
                // increase the container without cropping the artwork.
                ZStack(alignment:.leading) {
                    Image(uiImage:banner).resizable().scaledToFit()
                        .frame(maxWidth:.infinity)
                        .overlay {
                            LinearGradient(stops:[
                                .init(color:XL14Palette.ivory.opacity(0.96),location:0),
                                .init(color:XL14Palette.ivory.opacity(0.85),location:0.28),
                                .init(color:XL14Palette.ivory.opacity(0.20),location:0.52),
                                .init(color:.clear,location:0.70)
                            ],startPoint:.leading,endPoint:.trailing)
                        }
                        .allowsHitTesting(false).accessibilityHidden(true)
                    heading
                        .padding(8)
                        .frame(maxWidth:.infinity,alignment:.leading)
                }
                .frame(maxWidth:.infinity,minHeight:98,alignment:.leading)
                .background(XL14Palette.ivory)
                .clipShape(RoundedRectangle(cornerRadius:10))
            } else {
                HStack(spacing:8){
                    heading
                    Spacer(minLength:0)
                    Image(image).resizable().scaledToFill().frame(width:96,height:82).clipped().clipShape(RoundedRectangle(cornerRadius:10)).accessibilityHidden(true)
                }.padding(8)
            }
        }.accessibilityElement(children:.combine)
    }
}
struct XL22ProfileBar:View {
    @ObservedObject var model:XL22Model
    let page:XL14Page;let edit:()->Void
    var body:some View {
        XL14Glass(page:page,radius:14){
            HStack{
                Image(systemName:"person.crop.circle").font(.title2).accessibilityHidden(true)
                VStack(alignment:.leading){
                    Text(model.current?.name ?? "尚未选择命主").font(.headline).accessibilityIdentifier("xl22.owner")
                    if let b=model.birth{Text(XL22Model.clockText(b.clock)+" · 北京时间").font(.caption2)}
                };Spacer()
                Menu("切换命主"){
                    ForEach(model.profiles){p in Button(p.name){Task{await model.select(p.id)}}}
                    Button("添加或编辑",action:edit)
                }.accessibilityIdentifier("xl22.switch")
                Button(action:edit){Text("档案").frame(minWidth:44,minHeight:44).contentShape(Rectangle())}.buttonStyle(.plain).accessibilityIdentifier("xl22.edit")
            }
        }
    }
}
struct XL22ProfileEditor:View {
    @ObservedObject var model:XL22Model
    @Environment(\.dismiss) private var dismiss
    @State private var name=""
    @State private var clock=""
    @State private var gender="M"
    @State private var longitude=""
    @State private var issue=""
    var body:some View{
        NavigationStack{
            Form{
                Section("新建人物"){
                    TextField("姓名",text:$name).accessibilityIdentifier("xl22.name")
                    Button("创建人物"){Task{if await model.create(name:name){name="";load()}}}.disabled(name.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty).accessibilityIdentifier("xl22.create")
                }
                if let owner=model.owner{
                    Section("出生信息（北京时间）"){
                        TextField("yyyy-MM-dd HH:mm",text:$clock).keyboardType(.numbersAndPunctuation).accessibilityIdentifier("xl22.clock")
                        Picker("性别",selection:$gender){Text("男").tag("M");Text("女").tag("F")}
                        TextField("经度（可空）",text:$longitude).keyboardType(.numbersAndPunctuation).accessibilityIdentifier("xl22.longitude")
                        Button("保存并排盘"){
                            guard let date=XL22Model.parseClock(clock) else {issue="请输入有效北京时间";return}
                            let raw=longitude.trimmingCharacters(in:.whitespacesAndNewlines)
                            guard raw.isEmpty || Double(raw) != nil else {issue="经度格式错误";return}
                            let row=XL22Birth(owner:owner,clock:date,gender:gender,longitude:Double(raw))
                            guard row.valid else {issue="日期须在1901—2098年，经度须在±180°内";return}
                            Task{if await model.save(row){dismiss()}else{issue=model.error ?? "保存失败"}}
                        }.accessibilityIdentifier("xl22.save")
                    }
                }
                if !issue.isEmpty{Text(issue).foregroundStyle(.red)}
            }.navigationTitle("命主档案").toolbar{ToolbarItem(placement:.cancellationAction){Button("关闭"){dismiss()}}}
            .onAppear{load()}.onChange(of:model.owner){_,_ in load()}
        }
    }
    private func load(){clock=model.birth.map{XL22Model.clockText($0.clock)} ?? "";gender=model.birth?.gender ?? "M";longitude=model.birth?.longitude.map{String($0)} ?? ""}
}
struct XL22SectionTitle:View {
    let title:String;let page:XL14Page
    var body:some View{HStack{Image(systemName:"seal").foregroundStyle(XL14Palette.gold);Text(title).font(.custom("NotoSerifCJKsc-SemiBold",size:19,relativeTo:.headline));Spacer()}.foregroundStyle(page.ink)}
}
