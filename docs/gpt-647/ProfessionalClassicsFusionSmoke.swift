import Foundation

@main struct ProfessionalClassicsFusionSmoke {
    static func main() {
        let f = LocalAIFact(id: "source", title: "月令", value: "原生资料")
        let e = ClassicEvidenceEntry(id: "book/ch/1", book: "测试古籍", chapter: "卷一", source: "测试出处",
            lineNumber: 1, original: "月令用神", paraphrase: "既有白话", note: "异文", sourceURL: "https://example.invalid")
        let b = ProfessionalClassicsFusion.prepare(query: " 月令 ", facts: [f], corpus: [e])!
        precondition(b.query == "月令")
        precondition(b.citations == [e])
        precondition(b.modelFacts.map(\.id) == ["chart_0", "classic_0"])
        precondition(b.modelFacts.map(\.value) == [f.value, e.original])
        let report = b.report(title: "测试", receipt: "原口径", corpusVersion: "fixture")
        for phrase in ["原口径", e.id, e.source, e.original, e.paraphrase, e.note, e.sourceURL] {
            precondition(report.contains(phrase))
        }
        precondition(ProfessionalClassicsFusion.prepare(query: "月令", facts: [f,f], corpus: [e]) == nil)
        precondition(ProfessionalClassicsFusion.prepare(query: "月令", facts: [f], corpus: [e,e]) == nil)
        precondition(ProfessionalClassicsFusion.prepare(query: " ", facts: [f], corpus: [e]) == nil)
        precondition(ProfessionalClassicsFusion.prepare(query: "无匹配", facts: [f], corpus: [e])?.citations.isEmpty == true)
        precondition(ProfessionalClassicsFusion.prepare(query: "一 二 三 四 五 六 七 八 九", facts: [f], corpus: [e]) == nil)
        precondition(ProfessionalClassicsFusion.prepare(query: "月令", facts: [], corpus: [e]) == nil)
        print("PASS fusion fixture assertions; no model inference or native UI")
    }
}
