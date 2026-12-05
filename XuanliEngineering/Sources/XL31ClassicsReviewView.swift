import SwiftUI
import UniformTypeIdentifiers

// A reviewer may explicitly load a local candidate export. It is never installed
// in the live library or added to production prompts; labels stay unverified.
struct XL31ClassicsReviewView:View {
    @State private var corpus:XL31ClassicsCorpus?
    @State private var query=""
    @State private var bookID:String?=nil
    @State private var chapterID:String?=nil
    @State private var importing=false
    @State private var status="尚未载入候选文件"
    var body:some View {
        Form {
            Section("隔离审查 · 不进入AI生产规则"){
                Text("旧库原文及自有白话候选，电子底本与许可未核验。请从研发仓库取得候选JSON；本功能不发布候选古籍包、不改写本地生产库。")
                Button("载入本地审查JSON"){importing=true}
                Text(status).font(.caption)
            }
            if let corpus{
                Section("简繁检索"){
                    TextField("全文关键词",text:$query)
                    Picker("典籍",selection:$bookID){
                        Text("全部").tag(String?.none)
                        ForEach(corpus.books,id:\.id){b in Text(b.title).tag(Optional(b.id))}
                    }.onChange(of:bookID){_,_ in chapterID=nil}
                    Picker("篇目",selection:$chapterID){
                        Text("全部").tag(String?.none)
                        ForEach(corpus.books.filter{bookID==nil || $0.id==bookID}.flatMap(\.chapters),id:\.id){c in Text(c.title).tag(Optional(c.id))}
                    }
                }
                Section("候选原文"){
                    ForEach(corpus.search(query,bookID:bookID,chapterID:chapterID)){hit in
                        VStack(alignment:.leading,spacing:5){
                            Text(hit.locator).font(.headline)
                            Text("原文："+hit.line.orig).textSelection(.enabled)
                            Text("系统白话疏解（非原文）："+hit.line.baihua)
                            if !hit.line.note.isEmpty{Text("旧库校勘注："+hit.line.note)}
                            Text(hit.id+" · 待审").font(.caption)
                            Text(hit.book.edition).font(.caption)
                            if let url=URL(string:hit.book.sourceURL){Link("旧库登记出处（待核验）",destination:url)}
                        }
                    }
                }
            }
        }.navigationTitle("古籍迁移审查")
        .fileImporter(isPresented:$importing,allowedContentTypes:[.json]){result in
            do{
                let url=try result.get(),access=url.startAccessingSecurityScopedResource()
                defer{if access{url.stopAccessingSecurityScopedResource()}}
                let v=try url.resourceValues(forKeys:[.fileSizeKey,.isRegularFileKey,.isSymbolicLinkKey])
                guard v.isRegularFile==true,v.isSymbolicLink != true,let size=v.fileSize,size<=16*1024*1024 else{throw XL31ClassicsCorpus.Invalid.contract}
                let c=try XL31ClassicsCorpus(data:Data(contentsOf:url))
                corpus=c;bookID=nil;chapterID=nil;status="已载入候选 \(c.all.count) 条；生产审批为零"
            }catch{corpus=nil;status="载入失败："+error.localizedDescription}
        }
    }
}
