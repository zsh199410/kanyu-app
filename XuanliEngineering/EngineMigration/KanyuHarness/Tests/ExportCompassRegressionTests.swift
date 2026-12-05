import XCTest
import PDFKit
@testable import XLKanyuHarness

final class ExportCompassRegressionTests: XCTestCase {
    func testCompassRejectsInvalidInputs() {
        for latitude in [Double.nan, .infinity, -.infinity, -91, 91] {
            XCTAssertNil(CompassDeclination.declination(latitude: latitude, longitude: 107.77, year: 2026))
        }
        for longitude in [Double.nan, .infinity, -181, 181] {
            XCTAssertNil(CompassDeclination.declination(latitude: 30.654, longitude: longitude, year: 2026))
        }
        for year in [Double.nan, .infinity, 2024, 2031] {
            XCTAssertNil(CompassDeclination.declination(latitude: 30.654, longitude: 107.77, year: year))
        }
        XCTAssertNil(CompassDeclination.field(latitude: 0, longitude: 0, year: 2026, height: .nan))
    }

    func testCompassValidLocationStillProducesFiniteField() throws {
        let field = try XCTUnwrap(CompassDeclination.magneticField(latitude: 30.654, longitude: 107.77, year: 2026))
        XCTAssertTrue(field.declination.isFinite)
        XCTAssertGreaterThan(field.total, 20000)
        XCTAssertLessThan(field.total, 70000)
        XCTAssertNil(CompassDeclination.declination(latitude: 90, longitude: 0, year: 2026))
    }
}
