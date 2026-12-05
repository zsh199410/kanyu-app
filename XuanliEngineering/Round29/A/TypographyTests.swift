import XCTest
import SwiftUI
import UIKit
import CoreText
@testable import XL29Typography

final class TypographyTests: XCTestCase {
    @MainActor func testRealRegisteredFontsAndRoles() throws {
        XCTAssertEqual(XL14Typography.allCases.count, 3)
        for role in XL14Typography.allCases {
            let font=try XCTUnwrap(UIFont(name:role.postScriptName,size:role.pointSize))
            XCTAssertTrue(role.available)
            XCTAssertEqual(font.fontName,role.postScriptName)
            let chars=Array("玄理阁八字紫微奇门堪舆0123456789".utf16)
            var glyphs=[CGGlyph](repeating:0,count:chars.count)
            let ct=CTFontCreateWithName(role.postScriptName as CFString,role.pointSize,nil)
            XCTAssertTrue(CTFontGetGlyphsForCharacters(ct,chars,&glyphs,chars.count))
            XCTAssertFalse(glyphs.contains(0))
        }
        XCTAssertEqual(Set(XL14Typography.allCases.map(\.postScriptName)),["NotoSerifCJKsc-Regular","NotoSerifCJKsc-SemiBold"])
        XCTAssertGreaterThan(XL14Typography.title.pointSize,XL14Typography.body.pointSize)
        XCTAssertGreaterThan(XL14Typography.numeric.pointSize,XL14Typography.body.pointSize)
    }
    @MainActor func testRealRenderedComparison() throws {
        for page in XL14Page.allCases {
            for size in [DynamicTypeSize.large,.accessibility2] {
                let view=TypographyComparison(page:page).environment(\.dynamicTypeSize,size)
                let renderer=ImageRenderer(content:view)
                renderer.scale=3
                let image=try XCTUnwrap(renderer.uiImage)
                XCTAssertGreaterThan(image.size.height,0)
                XCTAssertEqual(image.scale,3)
                let attachment=XCTAttachment(image:image)
                attachment.name="XL29-A-\(page.rawValue)-\(size)-3x"
                attachment.lifetime = .keepAlways
                add(attachment)
            }
        }
    }
}
private struct TypographyComparison: View {
    let page:XL14Page
    var body:some View {
        VStack(alignment:.leading,spacing:16) {
            Text("系统字体 · 对照").font(.headline)
            Text("玄理阁 · "+page.label).font(.system(.title,design:.serif).weight(.bold))
            Text("乾坤定位，四时有序。").font(.body)
            Text("2026 / 12 / 05").font(.title2.monospacedDigit())
            Divider()
            Text("Noto Serif · 候选").font(.headline)
            Text("玄理阁 · "+page.label).font(XL14Typography.title.font)
            Text("乾坤定位，四时有序。").font(XL14Typography.body.font)
            Text("2026 / 12 / 05").font(XL14Typography.numeric.font)
        }.fixedSize(horizontal:false,vertical:true).padding(20).frame(width:390,alignment:.leading)
        .foregroundStyle(page.ink).background(page.base)
        .environment(\.colorScheme,page.dark ? .dark:.light)
    }
}
