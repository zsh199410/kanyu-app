import SwiftUI

// Independent service bench; no FormalPages wiring until Round27 acceptance.
struct XL31PublicationView:View {
    let store:XLDataStore
    let navigationTitleText:String
    @State private var profiles:[XLProfile]=[]
    @State private var selected:UUID?
    @State private var files:XL31PublicationFiles?
    @State private var status="请选择已有且已保存生辰的档案"
    @State private var busy=false
    init(store:XLDataStore,initialOwner:UUID?=nil,navigationTitleText:String="命书与海报验证"){self.store=store;self.navigationTitleText=navigationTitleText;_selected=State(initialValue:initialOwner)}
    var body:some View{
        Form{
            Section("专业出版候选"){
                Text("12页固定排盘资料、1800×2700海报。仅引用现有3条原典，未核实断语不生成。仅供传统文化研习，视觉未验收。")
                Picker("归属人物",selection:$selected){
                    Text("请选择").tag(UUID?.none)
                    ForEach(profiles){p in Text(p.name+" · "+p.id.uuidString.prefix(8)).tag(Optional(p.id))}
                }.disabled(busy)
                if let selected{Text("UUID："+selected.uuidString).font(.caption)}
                Button("生成PDF与海报"){generate()}.disabled(selected==nil || busy)
                if busy{ProgressView()}
                Text(status).font(.footnote)
            }
            if let files,files.owner==selected{
                Section("仅导出当前人物"){
                    ShareLink(item:files.pdf){Label("分享12页PDF",systemImage:"doc.richtext")}
                    ShareLink(item:files.poster){Label("分享高清海报",systemImage:"photo")}
                    ShareLink(item:files.manifest){Label("分享内容与归属清单",systemImage:"list.bullet.rectangle")}
                }
            }
        }.navigationTitle(navigationTitleText)
        .task{do{profiles=try await store.profiles()}catch{status=error.localizedDescription}}
        .onChange(of:selected){_,_ in files=nil;status="请确认当前人物后生成"}
    }
    @MainActor private func generate(){
        guard !busy,let owner=selected else{return}
        busy=true;files=nil;status="生成并核验中"
        Task{@MainActor in
            defer{busy=false}
            do{
                let current=try await store.profiles()
                guard let p=current.first(where:{$0.id==owner}),let birth=try await store.birth(owner:owner),selected==owner else{throw XL31PublicationError.invalidInput}
                let s=try XL31PublicationSnapshot(profile:p,birth:birth)
                let root=URL.applicationSupportDirectory.appendingPathComponent("XL31PrivateExports",isDirectory:true)
                let result=try XL31Publication.export(s,expectedOwner:owner,root:root)
                guard selected==owner else{return}
                files=result;status="12页及海报归属、内容核验通过；视觉待审"
            }catch{status=error.localizedDescription}
        }
    }
}
