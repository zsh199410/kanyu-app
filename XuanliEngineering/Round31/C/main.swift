import Foundation
let data=try Data(contentsOf:URL(fileURLWithPath:CommandLine.arguments[1]))
let c=try XL31ClassicsCorpus(data:data)
precondition(c.all.count==569)
for hit in c.all{
    let row=c.resolve(id:hit.id)!
    precondition(row.line.orig==hit.line.orig && row.line.baihua==hit.line.baihua && row.line.note==hit.line.note)
    precondition(c.search("",bookID:hit.book.id,chapterID:hit.chapter.id).contains{$0.id==hit.id})
}
let a=c.search("论十干十二支").map(\.id),b=c.search("論十干十二支").map(\.id)
precondition(!a.isEmpty && a==b)
precondition(c.search("天地之间").map(\.id)==c.search("天地之間").map(\.id))
precondition(c.search("天地之间").contains{$0.id=="zp-01-1"})
precondition(c.search("",bookID:"ziping",chapterID:"zp-01").count==15)
do{_ = try XL31CitationGuard.prepare(question:"zzzzzzzzzzzz",chart:nil);fatalError("no-source generation permitted")}catch XL31CitationError.noSource{}
let p=try XL31CitationGuard.prepare(question:"五行",chart:nil)
precondition(!p.sources.isEmpty)
let first=p.sources[0]
func draft(_ id:String,_ quote:String,_ explanation:String)throws->String{
    String(data:try JSONSerialization.data(withJSONObject:[["sourceID":id,"quote":quote,"explanation":explanation]]),encoding:.utf8)!
}
let accepted=try XL31CitationGuard.validate(draft(first.id,first.excerpt,"传统五行分类。"),plan:p)
precondition(accepted.sourceIDs==[first.id] && accepted.text.contains(first.excerpt))
for invalid in [try draft("zp-01-1","天地之間，一氣而己。","解释"),try draft(first.id,"伪造原文","解释"),"[]","自由文本",try draft(first.id,first.excerpt,"一条\n另一条") ]{
    do{_ = try XL31CitationGuard.validate(invalid,plan:p);fatalError("invalid citation accepted")}catch XL31CitationError.invalidAnswer{}
}
print("XL31_C_SEARCH all_ids=569 chapter_lookup=569 simplified_traditional=pass")
print("XL31_C_CITATION no_source=blocked forged_id=blocked quote_mismatch=blocked empty=blocked free_text=blocked multiline=blocked valid=pass")
