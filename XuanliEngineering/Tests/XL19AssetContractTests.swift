import XCTest
import UIKit
@testable import XuanliEngineering

final class XL19AssetContractTests: XCTestCase {
    func testBrandAndCoversExist() {
        XCTAssertNotNil(UIImage(named: "XLBrand"))
        for key in ["combined","bazi","ziwei","qimen","fengshui"] {
            XCTAssertNotNil(UIImage(named: "XLReport_" + key), key)
        }
    }
    func testFontsRegistered() {
        XCTAssertNotNil(UIFont(name: "NotoSerifCJKsc-Regular", size: 14))
        XCTAssertNotNil(UIFont(name: "NotoSerifCJKsc-SemiBold", size: 14))
    }
    func testResourceContractAndApprovalIDs() throws {
        let url = try XCTUnwrap(Bundle.main.url(forResource: "runtime-routes", withExtension: "json"))
        let data = try Data(contentsOf: url)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String:Any])
        let routes = try XCTUnwrap(json["routes"] as? [[String:Any]])
        XCTAssertEqual(routes.count,196)
        let ids = Set(routes.compactMap { $0["id"] as? String })
        XCTAssertEqual(ids.count,196)
        XCTAssertEqual(routes.filter { ($0["mode"] as? String) == "archive_only" }.count,6)
        XCTAssertEqual(routes.filter { ($0["mode"] as? String) == "native_candidate" }.count,25)
        let aurl = try XCTUnwrap(Bundle.main.url(forResource: "approvals", withExtension: "json"))
        let approval = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf:aurl)) as? [String:Any])
        let entries = try XCTUnwrap(approval["approvals"] as? [[String:Any]])
        let approved = entries.compactMap { $0["id"] as? String }
        XCTAssertEqual(approved.count, entries.count)
        XCTAssertEqual(Set(approved).count,approved.count)
        let eligible = Set(routes.filter { ($0["mode"] as? String) != "archive_only" }.compactMap { $0["id"] as? String })
        XCTAssertTrue(Set(approved).isSubset(of: eligible))
    }
}
