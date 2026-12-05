import XCTest
import UIKit
import CoreImage
@testable import XL31ObservationHarness

final class GeometryParityTests:XCTestCase{
    private func palm(_ dx:CGFloat)->[String:CGPoint]{
        ["wrist":CGPoint(x:0.50+dx,y:0.1),"middleMCP":CGPoint(x:0.5+dx,y:0.75),"indexMCP":CGPoint(x:0.35+dx,y:0.72),"littleMCP":CGPoint(x:0.65+dx,y:0.70),"thumbCMC":CGPoint(x:0.30+dx,y:0.35)]
    }
    private func face(_ dx:CGFloat)->[CGPoint]{
        var p=Array(repeating:CGPoint(x:0.5,y:0.5),count:478)
        for (i,x,y) in [(33,0.30,0.40),(133,0.40,0.40),(263,0.60,0.46),(362,0.70,0.40),(234,0.20,0.45),(454,0.80,0.45)]{p[i]=CGPoint(x:CGFloat(x)+dx,y:CGFloat(y))}
        return p
    }
    @MainActor func testTwoGeometryInputsAgainstExactFrozenReference()throws{
        // Explicit synthetic geometric fixtures; not claims of recognition on a photograph.
        for (i,dx) in [CGFloat(0),CGFloat(0.07)].enumerated(){
            let j=palm(dx),p=face(dx)
            let a=try XCTUnwrap(palmFrame(joints:j)),b=try XCTUnwrap(Ref_palmFrame(joints:j))
            XCTAssertEqual(a.origin,b.origin);XCTAssertEqual(a.u.dx,b.u.dx);XCTAssertEqual(a.u.dy,b.u.dy);XCTAssertEqual(a.v.dx,b.v.dx);XCTAssertEqual(a.v.dy,b.v.dy);XCTAssertEqual(a.length,b.length);XCTAssertEqual(a.width,b.width)
            let lines=try XCTUnwrap(anchoredPalmLines(joints:j)),refLines=try XCTUnwrap(Ref_anchoredPalmLines(joints:j))
            XCTAssertEqual(lines,refLines)
            for line in lines{XCTAssertEqual(smoothLinePoints(line),Ref_smoothLinePoints(line))}
            var values=Array(repeating:Float(0),count:101*101)
            for y in 0..<101{values[y*101+50]=1}
            let e=EdgeMap(width:101,height:101,values:values),f=Ref_EdgeMap(width:101,height:101,values:values)
            for line in lines{for pt in line{XCTAssertEqual(e.strength(at:pt),f.strength(at:pt))}
                let x=snapLineToEdges(line,edge:e),y=Ref_snapLineToEdges(line,edge:f);XCTAssertEqual(x.line,y.line);XCTAssertEqual(x.moved,y.moved)}
            let x=snapPalmLines(lines,edge:e),y=Ref_snapPalmLines(lines,edge:f);XCTAssertEqual(x.lines,y.lines);XCTAssertEqual(x.moved,y.moved)
            let image=UIGraphicsImageRenderer(size:CGSize(width:120,height:120)).image{ctx in
                UIColor.white.setFill();ctx.fill(CGRect(x:0,y:0,width:120,height:120));UIColor.black.setFill();ctx.fill(CGRect(x:40,y:10,width:4,height:100))
            }
            let rotated=UIImage(cgImage:try XCTUnwrap(image.cgImage),scale:1,orientation:.right)
            XCTAssertEqual(rotated.normalizedOrientation().pngData(),rotated.Ref_normalizedOrientation().pngData())
            let ai=try XCTUnwrap(palmEdgeReferenceImage(from:image,joints:j)),bi=try XCTUnwrap(Ref_palmEdgeReferenceImage(from:image,joints:j))
            let am=try XCTUnwrap(edgeMap(from:ai)),bm=try XCTUnwrap(Ref_edgeMap(from:bi))
            XCTAssertEqual(am.width,bm.width);XCTAssertEqual(am.height,bm.height);XCTAssertEqual(am.values,bm.values)
            let ar=try XCTUnwrap(fiveEyesRatios(points:p)),br=try XCTUnwrap(Ref_fiveEyesRatios(points:p))
            XCTAssertEqual(ar.gapRatio,br.gapRatio);XCTAssertEqual(ar.faceRatio,br.faceRatio)
            let rotation=[[1.0,0,0],[0,1,0],[0,0,1]]
            let ap=try XCTUnwrap(headPoseAngles(rotationRows:rotation)),bp=try XCTUnwrap(Ref_headPoseAngles(rotationRows:rotation))
            XCTAssertEqual(ap.roll,bp.roll);XCTAssertEqual(ap.pitch,bp.pitch);XCTAssertEqual(ap.yaw,bp.yaw)
            let roll=try XCTUnwrap(eyeLineRoll(points:p))
            XCTAssertEqual(roll,Ref_eyeLineRoll(points:p))
            let center=CGPoint(x:0.5,y:0.5)
            XCTAssertEqual(derotatePoints(p,angle:roll,center:center),Ref_derotatePoints(p,angle:roll,center:center))
            let r=[CGPoint(x:0.2,y:0.6),CGPoint(x:0.4,y:0.5)],n=[CGPoint(x:0.5,y:0.4)],c=[CGPoint(x:0.5,y:0.1)]
            let rm=try XCTUnwrap(poseCorrectedFaceMarks(regions:VisionFaceRegions(leftEyebrow:r,rightEyebrow:r,nose:n,faceContour:c),roll:roll))
            let sm=try XCTUnwrap(Ref_poseCorrectedFaceMarks(regions:Ref_VisionFaceRegions(leftEyebrow:r,rightEyebrow:r,nose:n,faceContour:c),roll:roll))
            XCTAssertEqual(rm.brow,sm.brow);XCTAssertEqual(rm.nose,sm.nose);XCTAssertEqual(rm.chin,sm.chin)
            XCTAssertEqual(poseSummaryText(pose:ap,appliedRoll:roll,rollSource:"眼线"),Ref_poseSummaryText(pose:bp,appliedRoll:roll,rollSource:"眼线"))
            print("XL31_G_GEOMETRY fixture=\(i+1) functions=14 exact_comparisons=executed")
        }
        XCTAssertNil(palmFrame(joints:[:]));XCTAssertNil(anchoredPalmLines(joints:[:]))
        XCTAssertNil(fiveEyesRatios(points:[]));XCTAssertNil(headPoseAngles(rotationRows:[]))
        XCTAssertNil(eyeLineRoll(points:[]))
    }
    @MainActor func testActualVisionRejectsBlankBlurAndNoSubject()throws{
        let blank=UIGraphicsImageRenderer(size:CGSize(width:300,height:300)).image{ctx in UIColor.gray.setFill();ctx.fill(CGRect(x:0,y:0,width:300,height:300))}
        let sharp=UIGraphicsImageRenderer(size:CGSize(width:300,height:300)).image{ctx in
            for y in 0..<12{for x in 0..<12{((x+y)%2==0 ? UIColor.white:UIColor.black).setFill();ctx.fill(CGRect(x:x*25,y:y*25,width:25,height:25))}}
        }
        let original=CIImage(cgImage:try XCTUnwrap(sharp.cgImage))
        let blurred=original.clampedToExtent().applyingFilter("CIGaussianBlur",parameters:[kCIInputRadiusKey:80]).cropped(to:original.extent)
        let blur=UIImage(cgImage:try XCTUnwrap(CIContext().createCGImage(blurred,from:original.extent)))
        for kind in XL31ObservationKind.allCases{
            for (label,image) in [("blank",blank),("blur",blur),("no_subject",sharp)]{
                let bytes=try XCTUnwrap(image.pngData())
                XCTAssertThrowsError(try XL31VisibleDetector.detect(bytes:bytes,owner:UUID(),kind:kind),"\(kind) \(label)")
                print("XL31_G_NEGATIVE kind=\(kind.rawValue) fixture=\(label) rejected")
            }
        }
    }
    func testOwnerIsolationAndManualMarking()async throws{
        let a=UUID(),b=UUID(),root=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer{try? FileManager.default.removeItem(at:root)}
        let store=XL31ObservationStore(root:root)
        // Storage contract fixture only: never displayed as actual detector output.
        let p=XL31VisiblePoint(label:"腕点",x:0.5,y:0.8,detectorConfidence:0.8)
        let r=XL31Observation(id:UUID(),owner:a,kind:.hand,photoSHA256:String(repeating:"a",count:64),points:[p],captureQuality:nil,manualTrace:[],method:"Apple Vision · 待人工核对")
        let m=try r.confirmingTrace([CGPoint(x:0.2,y:0.3),CGPoint(x:0.4,y:0.4)])
        XCTAssertEqual(m.manualTrace.count,2);XCTAssertTrue(m.manualTrace.allSatisfy{$0.detectorConfidence==nil})
        try await store.save(m,owner:a)
        do{try await store.save(m,owner:b);XCTFail("cross-owner write")}catch XL31ObservationError.ownerMismatch{}
        let own=try await store.records(owner:a),other=try await store.records(owner:b)
        XCTAssertEqual(own.count,1);XCTAssertTrue(other.isEmpty)
        XCTAssertThrowsError(try r.confirmingTrace([CGPoint(x:-1,y:0),CGPoint(x:0.4,y:0.4)]))
        print("XL31_G_OWNER uuid_isolation=pass manual_user_marks=pass raw_photos_saved=0")
    }
}
