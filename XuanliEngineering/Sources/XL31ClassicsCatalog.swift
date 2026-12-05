import Foundation

// The migrated legacy corpus is review-only, outside production Resources.
// Imported records cannot promote themselves into the trusted citation set.
struct XL31ClassicsCorpus:Decodable {
    struct Book:Decodable {
        let id:String;let title:String;let author:String;let script:String
        let source:String;let sourceURL:String;let scopeNote:String;let edition:String;let license:String
        let chapters:[Chapter]
    }
    struct Chapter:Decodable {
        let id:String;let no:String;let title:String;let status:String;let source:String;let volume:String
        let lines:[Line]
    }
    struct Line:Decodable {
        let id:String;let n:Int;let orig:String;let baihua:String;let note:String;let sourceLine:Int
    }
    let schema:Int;let sourcePath:String;let sourceBlob:String;let reviewStatus:String;let books:[Book]
    struct Hit:Identifiable {
        let book:Book;let chapter:Chapter;let line:Line
        var id:String{line.id}
        var locator:String{"《\(book.title)》·\(chapter.volume)·\(chapter.no) \(chapter.title)·第\(line.n)句"}
    }
    enum Invalid:Error{case contract}
    init(data:Data)throws {
        guard data.count<=16*1024*1024 else{throw Invalid.contract}
        self=try JSONDecoder().decode(Self.self,from:data)
        let chapters=books.flatMap(\.chapters),rows=chapters.flatMap(\.lines)
        guard schema==1,sourcePath=="Sources/ClassicsModule.swift",
              sourceBlob=="f5ea6365472932aa90fe2f007270206524434f22",reviewStatus=="quarantined",
              Set(books.map(\.id))==["ditian","ziping"],books.count==2,
              chapters.count==111,rows.count==569,Set(chapters.map(\.id)).count==111,Set(rows.map(\.id)).count==569,
              chapters.allSatisfy({!$0.lines.isEmpty && $0.status=="included" && $0.lines.map(\.n)==Array(1...$0.lines.count)}),
              rows.allSatisfy({!$0.orig.isEmpty && $0.sourceLine>0}) else{throw Invalid.contract}
    }
    var all:[Hit]{books.flatMap{b in b.chapters.flatMap{c in c.lines.map{Hit(book:b,chapter:c,line:$0)}}}}
    func resolve(id:String)->Hit?{all.first{$0.id==id}}
    func search(_ query:String,bookID:String?=nil,chapterID:String?=nil)->[Hit]{
        let q=XL31ClassicsSearch.normalize(query)
        return all.filter{hit in
            (bookID==nil || hit.book.id==bookID) && (chapterID==nil || hit.chapter.id==chapterID) &&
            (q.isEmpty || [hit.id,hit.book.title,hit.chapter.title,hit.chapter.no,hit.line.orig,hit.line.baihua,hit.line.note].contains{XL31ClassicsSearch.normalize($0).contains(q)})
        }
    }
}
enum XL31ClassicsSearch {
    static func normalize(_ s:String)->String{
        let t=s.applyingTransform(StringTransform("Traditional-Simplified"),reverse:false) ?? s
        return t.lowercased().filter{!$0.isWhitespace && !$0.isPunctuation}
    }
}
enum XL31CitationError:Error,LocalizedError {
    case noSource,invalidAnswer
    var errorDescription:String?{
        switch self{
        case .noSource:return "没有已核验且匹配的古籍原文，已阻止生成。"
        case .invalidAnswer:return "解读未通过逐条原文引用校验，未展示或保存。"
        }
    }
}
enum XL31CitationGuard {
    // The existing three-source seed is the only permitted source set.
    // Neither user imports nor the 569 review-only records may enter it.
    struct Claim:Decodable {let sourceID:String;let quote:String;let explanation:String}
    struct Plan {let sources:[XLSource];let prompt:String}
    struct Accepted {let text:String;let sourceIDs:[String]}
    static func prepare(question:String,chart:String?)throws->Plan{
        let q=question.trimmingCharacters(in:.whitespacesAndNewlines)
        guard !q.isEmpty,q.utf8.count<=4000 else{throw XLServiceError.invalidInput}
        let normalized=XL31ClassicsSearch.normalize(q)
        let aliases=XLClassicsSeed.entries.map{XLSource(id:$0.id,title:XL31ClassicsSearch.normalize($0.title),excerpt:XL31ClassicsSearch.normalize($0.excerpt))}
        let hits=XLKnowledgeIndex(entries:aliases).search(normalized,limit:4)
        let ids=Set(hits.map(\.id))
        let sources=XLClassicsSeed.entries.filter{ids.contains($0.id)}
        guard !sources.isEmpty else{throw XL31CitationError.noSource}
        let base=try XLPrompt.build(question:q,chart:chart,sources:sources)
        let spec="只输出JSON数组，每项恰含sourceID、quote、explanation三个字符串字段。sourceID必须来自本次引用资料；quote必须逐字复制该ID的完整原文；explanation为一条解释，不得包含无来源的额外结论。无依据请返回空数组。不要输出Markdown、附录或自由文本。"
        return Plan(sources:sources,prompt:base+"\n"+spec)
    }
    static func validate(_ draft:String,plan:Plan)throws->Accepted{
        guard draft.utf8.count<=65536,let data=draft.data(using:.utf8),
              let raw=try? JSONSerialization.jsonObject(with:data) as? [[String:Any]],
              !raw.isEmpty,raw.count<=4,raw.allSatisfy({Set($0.keys)==["sourceID","quote","explanation"]}),
              let claims=try? JSONDecoder().decode([Claim].self,from:data) else{throw XL31CitationError.invalidAnswer}
        var ids=[String](),output=[String]()
        for claim in claims{
            guard let source=plan.sources.first(where:{$0.id==claim.sourceID}),
                  let trusted=XLClassicsSeed.entries.first(where:{$0.id==source.id && $0.title==source.title && $0.excerpt==source.excerpt}),
                  XLClassicsSeed.sourceURL(id:trusted.id) != nil,
                  claim.quote==trusted.excerpt,
                  !claim.explanation.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty,
                  claim.explanation.utf8.count<=4000,
                  !claim.explanation.contains("\n"),!claim.explanation.contains("\r") else{throw XL31CitationError.invalidAnswer}
            if !ids.contains(source.id){ids.append(source.id)}
            output.append(source.title+" ["+source.id+"]\n原文："+trusted.excerpt+"\nAI解读："+claim.explanation)
        }
        return Accepted(text:output.joined(separator:"\n\n"),sourceIDs:ids)
    }
}
