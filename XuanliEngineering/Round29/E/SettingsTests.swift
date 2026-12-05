import XCTest
@testable import XL29Settings
final class SettingsTests:XCTestCase {
    func testActualIdentityAndMissingFields() {
        let x=XL29BuildIdentity(info:["CFBundleDisplayName":"工程验证","CFBundleShortVersionString":"5.0","CFBundleVersion":"42"],bundleID:"com.test")
        XCTAssertEqual(x.name,"工程验证");XCTAssertEqual(x.version,"5.0");XCTAssertEqual(x.build,"42");XCTAssertEqual(x.bundleID,"com.test")
        let y=XL29BuildIdentity(info:[:],bundleID:nil)
        XCTAssertEqual(y.version,"未登记");XCTAssertEqual(y.build,"未登记");XCTAssertEqual(y.bundleID,"未登记")
        XCTAssertEqual(XL29UpdateAvailability.status,"更新服务尚未配置")
    }
}
