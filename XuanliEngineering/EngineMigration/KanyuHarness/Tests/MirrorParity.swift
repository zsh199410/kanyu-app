import Foundation
import XCTest

// Canonical recursive Mirror snapshot: compare every stored leaf, including nil,
// array order, dictionary keys and enum values. Never compare randomized dict order.
final class XLParity {
    private(set) var comparisons = 0
    private(set) var differences = 0
    private(set) var cases = 0
    private func flatten(_ value: Any, path: String, out: inout [String:String]) {
        if let date = value as? Date { out[path] = String(date.timeIntervalSinceReferenceDate.bitPattern); return }
        if let uuid = value as? UUID { out[path] = uuid.uuidString; return }
        let m = Mirror(reflecting: value)
        if m.displayStyle == .dictionary {
            out[path + ".#count"] = String(m.children.count)
            for child in m.children {
                let pair = Array(Mirror(reflecting: child.value).children)
                if pair.count == 2 {
                    flatten(pair[1].value, path: path + "[" + String(reflecting:pair[0].value) + "]", out: &out)
                }
            }
            return
        }
        if m.displayStyle == .set {
            out[path] = m.children.map { String(reflecting:$0.value) }.sorted().joined(separator:"|")
            return
        }
        if m.displayStyle == .optional {
            out[path + ".#present"] = m.children.isEmpty ? "false" : "true"
            if let child=m.children.first { flatten(child.value,path:path+".some",out:&out) }
            return
        }
        if m.children.isEmpty {
            out[path] = String(describing:value); return
        }
        if m.displayStyle == .collection { out[path + ".#count"] = String(m.children.count) }
        for (i,child) in m.children.enumerated() {
            flatten(child.value,path:path+"."+(child.label ?? String(i)),out:&out)
        }
    }
    func compare(_ a: Any,_ b: Any, label: String, ignore: Set<String> = []) {
        cases += 1
        var left:[String:String]=[:], right:[String:String]=[:]
        flatten(a,path:"root",out:&left);flatten(b,path:"root",out:&right)
        for field in Set(left.keys).union(right.keys).sorted() where !ignore.contains(field) {
            comparisons += 1
            if left[field] != right[field] {
                differences += 1
                print("XL21_PARITY_DIFF case=\(label) field=\(field) migrated=\(String(describing:left[field])) reference=\(String(describing:right[field]))")
            }
            XCTAssertEqual(left[field],right[field],"\(label) \(field)")
        }
    }
    func finish() {
        print("XL21_PARITY cases=\(cases) stored_leaf_comparisons=\(comparisons) differences=\(differences)")
        XCTAssertGreaterThan(comparisons,0);XCTAssertEqual(differences,0)
    }
}
