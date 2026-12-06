import SwiftUI

struct XL22QimenCaseWorkspace:View{
    let input:XL22QimenInput
    let result:XL22QimenResult
    let store:XLDataStore
    @Binding var selected:String?
    let ai:(XL22AIRequest)->Void
    @State private var expanded=false
    @State private var topic="事项梳理"
    @State private var question=""
    @State private var observation=""
    @State private var status=""
    @State private var ready=false
    @State private var saving=false
    @State private var confirmDelete=false
    private var slot:XL14QimenSlot?{
        result.slots.first(where:{$0.id==selected}) ?? result.slots.first
    }
    private var valid:Bool{
        !question.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty &&
        question.utf8.count<=4000 && observation.utf8.count<=8000 && slot != nil
    }
    var body:some View{
        XL14Glass(page:.qimen){
            VStack(alignment:.leading,spacing:8){
                XL22WorkspaceToggle(title:"实战事项工作台",id:"xl22.qimen.case",expanded:$expanded)
                if expanded {VStack(alignment:.leading,spacing:10){
                    inputFields
                    if let slot {facts(slot)}
                    actions
                    if !status.isEmpty{Text(status).font(.caption).accessibilityIdentifier("xl22.qimen.case.status")}
                    Text("问题与观察由使用者填写；仅将真实盘面交给本地解释，不生成结果保证或行动吉凶概率。").font(.caption2)
                }.padding(.top,8).frame(maxWidth:.infinity,alignment:.leading)}
            }
        }.task{await restore()}
         .confirmationDialog("删除当前命主已存事项？",isPresented:$confirmDelete){
             Button("删除",role:.destructive){Task{await remove()}}
         }
    }
    private var inputFields:some View{
        VStack(alignment:.leading,spacing:6){
            Picker("事项类别",selection:$topic){ForEach(XL22QimenCase.topics,id:\.self){Text($0)}}
            TextField("输入实际问题",text:$question,axis:.vertical)
                .textFieldStyle(.roundedBorder).accessibilityIdentifier("xl22.qimen.case.question")
            TextField("记录实际观察或结果",text:$observation,axis:.vertical).textFieldStyle(.roundedBorder)
            Picker("核查宫位",selection:Binding(get:{slot?.id ?? ""},set:{selected=$0})){
                ForEach(result.slots){s in Text(s.title).tag(s.id)}
            }
        }
    }
    private func facts(_ slot:XL14QimenSlot)->some View{
        VStack(alignment:.leading,spacing:5){
            Text(slot.title+" · "+result.title).font(.headline).accessibilityIdentifier("xl22.qimen.case.receipt")
            Text(result.pillars.joined(separator:" · ")).font(.caption)
            Text([slot.star,slot.door,slot.god,slot.stems].compactMap{$0}.joined(separator:" · ")).font(.caption)
        }
    }
    private var actions:some View{
        VStack(alignment:.leading,spacing:8){
            XL14Action("保存事项",symbol:"square.and.arrow.down",page:.qimen,enabled:ready && valid && !saving){
                Task{await save()}
            }.accessibilityIdentifier("xl22.qimen.case.save")
            XL14Action("本地AI事项解读",symbol:"sparkles",page:.qimen,enabled:valid){openAI()}
            Button("删除已存事项",role:.destructive){confirmDelete=true}.disabled(!ready || saving)
        }
    }
    private func openAI(){
        guard let slot,valid else{return}
        let fields=[slot.star,slot.door,slot.god,slot.stems].compactMap{$0}.joined(separator:" · ")
        let chart=[result.title,result.receipt,result.pillars.joined(separator:" "),slot.title,fields,"事项："+topic,"用户问题："+question].joined(separator:"\n")
        ai(XL22AIRequest(owner:input.owner,title:"奇门事项解读",chart:chart))
    }
    @MainActor private func restore()async{
        ready=false;defer{ready=true}
        do{
            guard let row=try await store.qimenCase(owner:input.owner),!Task.isCancelled else{return}
            guard row.input==input else{status="已存事项对应另一次起局，不自动套用";return}
            topic=row.topic;question=row.question;observation=row.observation;selected=String(row.palace)
            status="已恢复当前起局的事项记录"
        }catch{status="恢复失败："+error.localizedDescription}
    }
    @MainActor private func save()async{
        guard ready,valid,!saving,let palace=slot.flatMap({Int($0.id)}) else{return}
        saving=true;defer{saving=false}
        let row=XL22QimenCase(owner:input.owner,input:input,topic:topic,question:question,observation:observation,palace:palace,updated:Date())
        do{try await store.saveQimenCase(row,owner:input.owner);status="已保存至当前命主本地档案"}
        catch{status="保存失败："+error.localizedDescription}
    }
    @MainActor private func remove()async{
        guard ready,!saving else{return}
        saving=true;defer{saving=false}
        do{try await store.removeQimenCase(owner:input.owner);question="";observation="";status="已删除事项记录"}
        catch{status="删除失败："+error.localizedDescription}
    }
}
