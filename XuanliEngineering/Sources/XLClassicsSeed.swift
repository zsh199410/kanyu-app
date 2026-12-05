import Foundation

// Public-domain original text excerpts; no modern translation or commentary.
// Source IDs are stable and resolve to the cited original chapter.
enum XLClassicsSeed {
    static let entries: [XLSource] = [
        XLSource(id: "shangshu:hongfan:five", title: "《尚書·洪範》五行", excerpt: "五行：一曰水，二曰火，三曰木，四曰金，五曰土。"),
        XLSource(id: "zhouyi:tuan:qian", title: "《周易·彖》乾", excerpt: "大哉乾元，萬物資始，乃統天。"),
        XLSource(id: "zhouyi:tuan:kun", title: "《周易·彖》坤", excerpt: "牝馬地類，行地無疆，柔順利貞。")
    ]
    static func sourceURL(id: String) -> URL? {
        switch id {
        case "shangshu:hongfan:five":
            return URL(string: "https://zh.wikisource.org/wiki/尚書/洪範".addingPercentEncoding(withAllowedCharacters: .urlFragmentAllowed) ?? "")
        case "zhouyi:tuan:qian", "zhouyi:tuan:kun":
            return URL(string: "https://zh.wikisource.org/wiki/周易/彖".addingPercentEncoding(withAllowedCharacters: .urlFragmentAllowed) ?? "")
        default: return nil
        }
    }
}
