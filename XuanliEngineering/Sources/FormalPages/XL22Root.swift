import SwiftUI

struct XL22Root: View {
    @StateObject private var model=XL22Model.make()
    @SceneStorage("xl22.page") private var pageKey=XL14Page.home.rawValue
    @State private var editing=false
    @State private var request:XL22AIRequest?
    private var selection:Binding<XL14Page>{
        Binding(get:{XL14Page(rawValue:pageKey) ?? .home},set:{pageKey=$0.rawValue})
    }
    var body:some View {
        XL14Shell(selection:selection){page in
            NavigationStack {
                ZStack {
                    XL14Background(page:page)
                    ScrollView {
                        VStack(spacing:12) {
                            XL22Header(page:page)
                            XL22ProfileBar(model:model,page:page,edit:{editing=true})
                            if let issue=model.error {Text(issue).font(.caption).foregroundStyle(.red)}
                            if model.busy {ProgressView("读取档案")}
                            switch page {
                            case .home: XL22Home(model:model,select:{selection.wrappedValue=$0},edit:{editing=true})
                            case .bazi: XL22Bazi(model:model,edit:{editing=true},ai:{request=$0})
                            case .ziwei: XL14Notice(title:"B批尚未接入",message:"本批不宣称紫微页面完成。",icon:"sparkles",page:page)
                            case .qimen: XL14Notice(title:"B批尚未接入",message:"本批不宣称奇门页面完成。",icon:"square.grid.3x3",page:page)
                            case .fengshui: XL14Notice(title:"C批尚未接入",message:"本批不宣称堪舆页面完成。",icon:"location.north.line",page:page)
                            }
                        }.padding(.horizontal,12).padding(.bottom,16)
                    }
                }.foregroundStyle(page.ink).toolbar(.hidden,for:.navigationBar).toolbar(.hidden,for:.tabBar)
            }
        }.task{await model.restore()}
         .sheet(isPresented:$editing){XL22ProfileEditor(model:model)}
         .sheet(item:$request){XL22AISheet(request:$0)}
         .onChange(of:model.owner){_,_ in request=nil}
    }
}
struct XL22Header:View {
    let page:XL14Page
    private var image:String {switch page{case .home:return "XL22HomeArt";case .bazi:return "XL22BaziArt";case .ziwei:return "XL22ZiweiArt";case .qimen:return "XL22QimenArt";case .fengshui:return "XL22KanyuArt"}}
    private var subtitle:String {switch page{case .home:return "八字 · 紫微 · 奇门 · 堪舆";case .bazi:return "四柱排盘 · 命局分析";case .ziwei:return "命宫 · 三方四正";case .qimen:return "定局 · 九宫 · 值符值使";case .fengshui:return "罗盘定向 · 玄空八宅"}}
    var body:some View {
        HStack(spacing:8){
            Image("XLBrand").resizable().scaledToFit().frame(width:46,height:46).accessibilityHidden(true)
            VStack(alignment:.leading,spacing:4){
                Text(page == .ziwei ? "紫微斗数" : "玄理阁").font(.custom("NotoSerifCJKsc-SemiBold",size:29,relativeTo:.title))
                if page != .home && page != .ziwei {Text(page.label).font(.headline)}
                Text(subtitle).font(.caption2)
            };Spacer(minLength:0)
            Image(image).resizable().scaledToFill().frame(width:96,height:82).clipped().clipShape(RoundedRectangle(cornerRadius:10)).accessibilityHidden(true)
        }.padding(8).accessibilityElement(children:.combine)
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
                Button("档案",action:edit).accessibilityIdentifier("xl22.edit")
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
