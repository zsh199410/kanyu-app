import XCTest
import SwiftUI
import UIKit
@testable import XL29Icons
final class IconTests:XCTestCase {
    @MainActor func testAllVariantsAndBrand() throws {
        var names=Set<String>()
        for page in XL14Page.allCases {
            let off=XL14NavigationSymbols.name(page,selected:false)
            let on=XL14NavigationSymbols.name(page,selected:true)
            XCTAssertNotEqual(off,on)
            for name in [off,on] {XCTAssertNotNil(UIImage(systemName:name),name);names.insert(name)}
        }
        XCTAssertEqual(names.count,10)
        XCTAssertNotNil(UIImage(named:"XLBrand"))
    }
    @MainActor func testRenderedStates() throws {
        for chrome in [XL14Page.home,.ziwei,.qimen] {
            let view=VStack(spacing:16) {
                XL14Brand(logo:"XLBrand")
                ForEach(XL14Page.allCases) {page in
                    HStack {
                        Text(page.label).frame(width:72)
                        XL14NavigationIcon(page:page,selected:false,chrome:chrome)
                        XL14NavigationIcon(page:page,selected:true,chrome:chrome)
                    }
                }
            }.padding(20).frame(width:390).foregroundStyle(chrome.ink).background(chrome.base)
            let renderer=ImageRenderer(content:view);renderer.scale=3
            let image=try XCTUnwrap(renderer.uiImage)
            XCTAssertGreaterThan(image.size.height,0)
            XCTAssertEqual(image.scale,3)
            let a=XCTAttachment(image:image);a.name="XL29-B-\(chrome.rawValue)-3x";a.lifetime = .keepAlways;add(a)
        }
    }
}
