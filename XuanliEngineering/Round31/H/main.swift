import Foundation
let args=CommandLine.arguments
guard args.count==3 else {fatalError("expected symbols and routes")}
let sd=try Data(contentsOf:URL(fileURLWithPath:args[1]))
let rd=try Data(contentsOf:URL(fileURLWithPath:args[2]))
let catalog=try XL31SymbolCatalog(symbols:sd,routes:rd)
let doc=try JSONSerialization.jsonObject(with:sd) as! [String:Any]
var count=0
for g in XL31SymbolCatalog.Group.allCases {
    let rows=doc[g.rawValue] as! [[String:Any]]
    precondition(rows.count==g.expected)
    for row in rows {
        let key=row["engine_key"] as! String
        let entry=catalog.resolve(g,engineKey:key)!
        precondition(entry.engine_key==key)
        precondition(entry.route_id==(row["route_id"] as? String))
        precondition(catalog.safeText(g,engineKey:key)==((row["label"] as? String) ?? (row["animal"] as? String) ?? key))
        print("XL31_SYMBOL_CHECK group=\(g.rawValue) key=\(key) candidate=\(entry.route_id ?? "native_text")")
        count += 1
    }
    precondition(catalog.resolve(g,engineKey:"不存在")==nil)
}
precondition(count==99)
print("XL31_SYMBOL_COUNT \(count)")
