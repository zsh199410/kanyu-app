import XCTest
import PDFKit
import UIKit
@testable import XuanliEngineering

final class XL31PublicationTests:XCTestCase {
    @MainActor func testTwelvePagesPosterAndSameNameOwnership()throws{
        let date=Date(timeIntervalSince1970:946684800)
        let p=XLProfile(id:UUID(),name:"出版验证"),q=XLProfile(id:UUID(),name:"出版验证")
        let a=XL22Birth(owner:p.id,clock:date,gender:"M",longitude:nil)
        let b=XL22Birth(owner:q.id,clock:date.addingTimeInterval(86400*40),gender:"F",longitude:107.8)
        let asOf=Date(timeIntervalSince1970:1796428800)
        let root=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString,isDirectory:true)
        defer{try? FileManager.default.removeItem(at:root)}
        XCTAssertThrowsError(try XL31PublicationSnapshot(profile:p,birth:b,asOf:asOf))
        let s=try XL31PublicationSnapshot(profile:p,birth:a,asOf:asOf),t=try XL31PublicationSnapshot(profile:q,birth:b,asOf:asOf)
        XCTAssertEqual(s.pillars,BaziEngine.paipan(clock:a.clock,gender:a.gender,longitude:a.longitude).pillars)
        XCTAssertEqual(t.pillars,BaziEngine.paipan(clock:b.clock,gender:b.gender,longitude:b.longitude).pillars)
        XCTAssertNotEqual(s.pillars,t.pillars);XCTAssertNotEqual(s.fingerprint,t.fingerprint)
        XCTAssertThrowsError(try XL31Publication.export(s,expectedOwner:q.id,root:root))
        let x=try XL31Publication.export(s,expectedOwner:p.id,root:root,diagnosticFixture:true)
        let y=try XL31Publication.export(t,expectedOwner:q.id,root:root,diagnosticFixture:true)
        XCTAssertNotEqual(x.pdf,y.pdf);XCTAssertNotEqual(x.poster,y.poster)
        XCTAssertEqual(x.pdf.deletingLastPathComponent().deletingLastPathComponent().lastPathComponent,p.id.uuidString)
        XCTAssertEqual(y.pdf.deletingLastPathComponent().deletingLastPathComponent().lastPathComponent,q.id.uuidString)
        for (files,snap,other) in [(x,s,t),(y,t,s)]{
            let pdf=try Data(contentsOf:files.pdf),png=try Data(contentsOf:files.poster),manifest=try Data(contentsOf:files.manifest)
            let doc=try XCTUnwrap(PDFDocument(data:pdf))
            XCTAssertEqual(doc.pageCount,12)
            try XL31Publication.verifyPDF(pdf,snapshot:snap)
            XCTAssertThrowsError(try XL31Publication.verifyPDF(pdf,snapshot:other))
            let receipt=try JSONDecoder().decode(XL31PublicationManifest.self,from:manifest)
            XCTAssertEqual(receipt.ownerUUID,snap.owner.uuidString)
            XCTAssertEqual(receipt.pages,snap.pages);XCTAssertEqual(receipt.pageCount,12)
            XCTAssertEqual(receipt.pdfSHA256,XL31PublicationSnapshot.sha(pdf))
            XCTAssertEqual(receipt.posterSHA256,XL31PublicationSnapshot.sha(png))
            XCTAssertEqual(receipt.sourceIDs,XLClassicsSeed.entries.map(\.id))
            XCTAssertEqual(receipt.sourceIDs.count,3)
            XCTAssertEqual(receipt.posterPixels,[1800,2700]);XCTAssertFalse(receipt.visualApproved)
            let image=try XCTUnwrap(UIImage(data:png)?.cgImage)
            XCTAssertEqual(image.width,1800);XCTAssertEqual(image.height,2700)
            let toc=XL31Publication.normalized(try XCTUnwrap(doc.page(at:1)?.string))
            for page in snap.pages{
                let pdfPage=try XCTUnwrap(doc.page(at:page.number-1))
                let raw=try XCTUnwrap(pdfPage.string)
                let radicals=raw.unicodeScalars.filter{(0x2E80...0x2EFF).contains($0.value) || (0x2F00...0x2FD5).contains($0.value)}
                XCTAssertTrue(radicals.isEmpty,"Raw PDF text contains radical codepoints on page \(page.number)")
                XCTAssertFalse(raw.contains(String(snap.fingerprint.prefix(12))))
                let text=XL31Publication.normalized(raw)
                XCTAssertTrue(text.contains(XL31Publication.normalized(page.title)))
                XCTAssertTrue(text.contains(XL31Publication.normalized("第 \(page.number) 页 / 共 12 页")))
                XCTAssertTrue(page.lines.allSatisfy{text.contains(XL31Publication.normalized($0))})
                print("XL31_F_RAW_PAGE owner=\(snap.owner) page=\(page.number) radical_count=\(radicals.count) raw_sha=\(XL31PublicationSnapshot.sha(Data(raw.utf8)))")
                let rawAttachment=XCTAttachment(data:Data(raw.utf8),uniformTypeIdentifier:"public.plain-text")
                rawAttachment.name="XL31F-\(snap.owner)-raw-text-\(page.number)"
                rawAttachment.lifetime = .keepAlways;add(rawAttachment)
                XCTAssertFalse(text.contains(other.owner.uuidString))
                if page.number != 2 {XCTAssertTrue(toc.contains(XL31Publication.normalized("\(page.number)  "+page.title)))}
                let preview=pdfPage.thumbnail(of:CGSize(width:1190,height:1684),for:.mediaBox)
                let a=XCTAttachment(image:preview);a.name="XL31F-\(snap.owner)-page-\(page.number)";a.lifetime = .keepAlways;add(a)
            }
            for (name,bytes,type) in [("professional",pdf,"com.adobe.pdf"),("poster-3x",png,"public.png"),("manifest",manifest,"public.json")]{
                let a=XCTAttachment(data:bytes,uniformTypeIdentifier:type);a.name="XL31F-\(snap.owner)-"+name;a.lifetime = .keepAlways;add(a)
            }
            print("XL31_F_RECEIPT owner=\(snap.owner) pages=\(doc.pageCount) toc=pass text=pass poster=\(image.width)x\(image.height) pdf_sha=\(receipt.pdfSHA256) png_sha=\(receipt.posterSHA256) sources=\(receipt.sourceIDs.joined(separator:",")) visual_approved=false")
        }
    }
}
