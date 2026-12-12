import XCTest
@testable import Kanyu

final class ProfessionalQimenSubjectTests: XCTestCase {
    func testAllTopicsUseNativeGlossaryAndMarkerPositions() throws {
        let a = try XCTUnwrap(QimenEngine.chart(ju: 1, yang: true, hourStem: "甲", hourBranch: "子"))
        let b = try XCTUnwrap(QimenEngine.chart(ju: 1, yang: true, hourStem: "乙", hourBranch: "丑"))
        for subject in ProfessionalQimenSubject.allCases {
            let rows = ProfessionalQimenSubjectEvidence.facts(subject: subject, first: a, second: b)
            XCTAssertEqual(Set(rows.map(\.id)).count, rows.count)
            let original = try XCTUnwrap(QimenGlossary.yongShen.first { $0.0 == subject.rawValue })
            XCTAssertTrue(rows[0].value.contains(original.1))
            let markers = ProfessionalQimenSubjectEvidence.markers(subject)
            XCTAssertEqual(rows.count, markers.count + 1)
            for (i, marker) in markers.enumerated() {
                for chart in [a,b] {
                    for (n,p) in chart.palaces where marker.matches(n,p,chart) {
                        XCTAssertTrue(rows[i+1].value.contains("\(n)宫"))
                    }
                }
            }
        }
    }

    func testWealthDoorAndStemLayerMarkers() throws {
        let a = try XCTUnwrap(QimenEngine.chart(ju: 1, yang: true, hourStem: "甲", hourBranch: "子"))
        let markers = ProfessionalQimenSubjectEvidence.markers(.wealth)
        XCTAssertEqual(markers.count, 2)
        for (n,p) in a.palaces {
            XCTAssertEqual(markers[0].matches(n,p,a), p.door == "生")
            XCTAssertEqual(markers[1].matches(n,p,a), p.diStem == "戊" || p.tianStem == "戊" || p.hostedTianStem == "戊")
        }
    }
}
