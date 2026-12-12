import Foundation
@main struct ProfessionalNarrativeSmoke {
    static func main() throws {
        let f = LocalAIFact(id: "chart_0", title: "原生盘面", value: "甲子")
        let c = LocalAIFact(id: "classic_0", title: "古籍原文", value: "月令")
        let input = try ProfessionalNarrativeContract.prepare(topic: "研读", facts: [f,c])
        precondition(input.facts == [f,c] && input.prompt.utf8.count <= 8000)
        let good = #"{"text":"原生盘面与古籍分别列示。","evidenceIDs":["chart_0","classic_0"]}"#
        precondition(ProfessionalNarrativeContract.validate(good, facts: [f,c])?.evidenceIDs == [f.id,c.id])
        for invalid in [
            #"{"text":"草稿","evidenceIDs":["未知"]}"#,
            #"{"text":"草稿","evidenceIDs":["chart_0","chart_0"]}"#,
            #"{"text":"草稿","evidenceIDs":[]}"#,
            #"{"text":"","evidenceIDs":["chart_0"]}"#,
            #"{"text":"草稿","evidenceIDs":["chart_0"],"score":100}"#,
            #"{"text":"https://example.invalid","evidenceIDs":["chart_0"]}"#,
            "extra\n" + good
        ] { precondition(ProfessionalNarrativeContract.validate(invalid, facts: [f,c]) == nil) }
        precondition(ProfessionalNarrativeContract.validate(#"{"text":"","evidenceIDs":[]}"#, facts: [f,c])?.text == "")
        let long = String(repeating: "文", count: 161)
        let raw = String(decoding: try JSONEncoder().encode(ProfessionalNarrativeContract.Draft(text: long, evidenceIDs: [f.id])), as: UTF8.self)
        precondition(ProfessionalNarrativeContract.validate(raw, facts: [f,c]) == nil)
        do { _ = try ProfessionalNarrativeContract.prepare(topic: "测试", facts: [f,f]); fatalError("duplicate input") }
        catch ProfessionalNarrativeContract.Failure.invalidInput {}
        let oversized = LocalAIFact(id: "large", title: "完整原文", value: String(repeating: "文", count: 4000))
        let bounded = try ProfessionalNarrativeContract.prepare(topic: "测试", facts: [oversized,f])
        precondition(bounded.facts == [f])
        print("PASS narrative contract fixtures; no model generation or semantic verification")
    }
}
