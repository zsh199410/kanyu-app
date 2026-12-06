import SwiftUI

enum XL22Tool:String,Identifiable {
    case overview,annual,interpretation,classics,history,publication,models,settings,observation
    var id:String{rawValue}
    var title:String{
        switch self{
        case .overview:return "命盘总览"
        case .annual:return "运势资料"
        case .interpretation:return "命理解读"
        case .classics:return "古籍知识库"
        case .history:return "历史记录"
        case .publication:return "命书与海报"
        case .models:return "模型管理"
        case .observation:return "手相面相"
        case .settings:return "设置"
        }
    }
}
struct XL22ToolSheet:View{
    let tool:XL22Tool
    @ObservedObject var model:XL22Model
    @Environment(\.dismiss) private var dismiss
    var body:some View{
        if tool == .settings {XL29SettingsView()}
        else {
            NavigationStack{
                Group{
                    switch tool {
                    case .overview:overview
                    case .annual:annual
                    case .classics:XLClassicsView(store:model.store)
                    case .history:XL22OwnerHistory(store:model.store,owner:model.owner)
                    case .publication:XL31PublicationView(store:model.store,initialOwner:model.owner,navigationTitleText:tool.title)
                    case .models:XL33SingleModelView(navigationTitleText:tool.title)
                    case .observation:XL22ObservationView(owner:model.owner,store:model.store).id(model.owner)
                    case .settings,.interpretation:Text("请从正式入口进入")
                    }
                }.navigationTitle(tool.title)
                 .toolbar{ToolbarItem(placement:.cancellationAction){Button("关闭"){dismiss()}}}
            }
        }
    }
    private var overview:some View{
        Form{
            Section("当前命主"){Text(model.current?.name ?? "尚未选择命主")}
            Section("八字"){
                if let c=model.bazi {Text(c.pillars.joined(separator:" · "));Text("日主 "+c.rizhu)}
                else {Text("尚无出生资料")}
            }
            Section("紫微"){
                if let c=model.ziwei {Text(c.juName+" · 命宫 "+String(ZiweiCore.DZ[c.mingGong]));Text(c.palaces[c.mingGong].majors.map{$0.star}.joined(separator:" · "))}
                else {Text("尚无出生资料")}
            }
            Section("奇门"){
                if let c=model.qimen {Text(c.title);Text(c.pillars.joined(separator:" · "))}
                else {Text("尚未起局")}
            }
            Section("堪舆"){
                if let c=model.kanyu {Text(c.summary);Text(c.source)}
                else {Text("尚未计算坐向")}
            }
            Section{Text("仅并列实际排盘资料；不生成未经验证的合参分数或预测。").font(.footnote)}
        }
    }
    private var annual:some View{
        Form{
            Section("当前命主"){Text(model.current?.name ?? "尚未选择命主")}
            if let c=model.bazi {
                Section("大运"){
                    ForEach(c.dayunGanZhi.indices,id:\.self){i in
                        LabeledContent(c.dayunGanZhi[i],value:String(c.dayunStartYear(i))+" 年起")
                    }
                }
                Section("流年干支"){
                    let year=Calendar.current.component(.year,from:Date())
                    ForEach(year..<(year+12),id:\.self){y in
                        LabeledContent(String(y)+" 年",value:BaziChart.yearGanZhi(y))
                    }
                }
                Section{Text("仅展示原引擎大运与流年干支，不生成未经验证的事件断语。").font(.footnote)}
            }else {Text("请先完善出生资料。")}
        }
    }
}
private struct XL22OwnerHistory:View {
    let store:XLDataStore
    let owner:UUID?
    @State private var records:[XLHistoryRecord]=[]
    @State private var pending:XLHistoryRecord?
    @State private var status=""
    @State private var busy=false
    var body:some View{
        Form{
            if owner==nil{Text("请先选择命主。")}
            else{
                Section("当前命主的本地问答"){
                    if records.isEmpty{Text("暂无记录")}
                    ForEach(records){r in
                        NavigationLink{
                            ScrollView{VStack(alignment:.leading,spacing:12){
                                Text(r.question).font(.headline)
                                Text(r.createdAt,style:.date).font(.caption)
                                Text(r.answer).textSelection(.enabled)
                            }.padding()}
                        }label:{Text(r.question).lineLimit(2)}
                        Button("删除本条记录",role:.destructive){pending=r}.disabled(busy)
                    }
                }
            }
            if !status.isEmpty{Text(status).font(.footnote)}
        }.task(id:owner){await reload()}
         .confirmationDialog("确认删除本条问答？",isPresented:Binding(get:{pending != nil},set:{if !$0{pending=nil}}),presenting:pending){r in
             Button("确认删除",role:.destructive){remove(r)}
         }
    }
    @MainActor private func reload()async{
        records=[]
        guard let owner else{return}
        do{let result=try await store.history(owner:owner);guard !Task.isCancelled else{return};records=result}
        catch{status=error.localizedDescription}
    }
    @MainActor private func remove(_ r:XLHistoryRecord){
        guard !busy,let owner,owner==r.owner else{return}
        busy=true
        Task{@MainActor in
            defer{busy=false}
            do{try await store.removeRecord(id:r.id,owner:owner);await reload()}
            catch{status=error.localizedDescription}
        }
    }
}
