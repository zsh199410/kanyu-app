import XCTest
import UIKit
import Vision
import CryptoKit
@testable import XL31ObservationHarness

final class RealPhotoTests:XCTestCase {
    struct Manifest:Decodable {let status:String;let fixtures:[Fixture]}
    struct Fixture:Decodable {let id:String;let filename:String;let sha256:String;let committedSHA256Matched:Bool}
    private func fixture(_ id:String)throws->(Fixture,Data) {
        let bundle=Bundle(for:Self.self)
        let manifest=try JSONDecoder().decode(Manifest.self,from:Data(contentsOf:try XCTUnwrap(bundle.url(forResource:"fixture-manifest",withExtension:"json"))))
        let f=try XCTUnwrap(manifest.fixtures.first{$0.id==id})
        let data=try Data(contentsOf:try XCTUnwrap(bundle.url(forResource:id,withExtension:"jpg")))
        let digest=SHA256.hash(data:data).map{String(format:"%02x",$0)}.joined()
        guard digest==f.sha256 else{throw XL31ObservationError.corrupt}
        return (f,data)
    }
    private func receipt(_ fields:[String:Any]){
        if let b=try? JSONSerialization.data(withJSONObject:fields,options:[.sortedKeys]),let s=String(data:b,encoding:.utf8){
            print("XL31_G_REAL "+s)
        }
    }
    private func positive(_ id:String,body:(Data)throws->[String:Any])throws{
        var details:[String:Any]=["fixture":id,"accepted":false,"sha256":NSNull(),"point_count":NSNull(),"confidence":NSNull()]
        do{
            let (f,bytes)=try fixture(id)
            details["sha256"]=f.sha256;details["committed_sha256_matched"]=f.committedSHA256Matched
            for (key,value) in try body(bytes){details[key]=value}
            details["accepted"]=true;receipt(details)
        }catch{
            details["rejection"]=String(describing:error);receipt(details);throw error
        }
    }
    // Numeric-only independent probes: keep production detector and acceptance thresholds unchanged.
    @MainActor private func probe(_ data:Data,fixture:String) {
        var fields:[String:Any]=["fixture":fixture,"hand_observations":NSNull(),"face_observations":NSNull(),"landmark76_count":NSNull(),"capture_quality":NSNull()]
        defer {
            if let b=try? JSONSerialization.data(withJSONObject:fields,options:[.sortedKeys]),let s=String(data:b,encoding:.utf8){print("XL31_G_PROBE "+s)}
        }
        do {
            let image=try XL31VisibleDetector.image(data)
            guard let cg=image.cgImage else {fields["image_error"]="missing_cgimage";return}
            fields["pixel_width"]=cg.width;fields["pixel_height"]=cg.height
            if fixture=="hand" {
                let request=VNDetectHumanHandPoseRequest()
                request.maximumHandCount=1
                do {
                    try VNImageRequestHandler(cgImage:cg,options:[:]).perform([request])
                    let observations=request.results ?? []
                    fields["hand_observations"]=observations.count
                    if let observation=observations.first {
                        let points=try observation.recognizedPoints(.all)
                        fields["point_count"]=points.count
                        fields["points_at_0_6"]=points.values.filter{$0.confidence>=0.6}.count
                        if let minimum=points.values.map({Double($0.confidence)}).min(){fields["minimum_confidence"]=minimum}
                    }
                } catch {fields["hand_request_error"]=String(describing:error)}
            } else {
                let quality=VNDetectFaceCaptureQualityRequest()
                do {
                    try VNImageRequestHandler(cgImage:cg,options:[:]).perform([quality])
                    let faces=quality.results ?? []
                    fields["quality_observations"]=faces.count
                    if let q=faces.first?.faceCaptureQuality {fields["capture_quality"]=Double(q)}
                } catch {fields["quality_request_error"]=String(describing:error)}
                let landmarks=VNDetectFaceLandmarksRequest()
                landmarks.constellation = .constellation76Points
                do {
                    try VNImageRequestHandler(cgImage:cg,options:[:]).perform([landmarks])
                    let faces=landmarks.results ?? []
                    fields["face_observations"]=faces.count
                    if let face=faces.first {
                        fields["landmark76_count"]=face.landmarks?.allPoints?.pointCount ?? 0
                        fields["face_confidence"]=Double(face.confidence)
                        fields["roll_available"]=face.roll != nil
                        fields["yaw_available"]=face.yaw != nil
                        fields["pitch_available"]=face.pitch != nil
                    }
                } catch {fields["landmarks_request_error"]=String(describing:error)}
            }
        } catch {fields["image_error"]=String(describing:error)}
    }
    @MainActor func testRealPalm()throws{
        try positive("hand"){data in
            self.probe(data,fixture:"hand")
            let owner=UUID()
            let result=try XL31VisibleDetector.detect(bytes:data,owner:owner,kind:.hand)
            let confidence=result.points.compactMap(\.detectorConfidence)
            guard result.owner==owner,result.manualTrace.isEmpty,result.points.count>=5,
                  confidence.count==result.points.count,let low=confidence.min(),low>=0.6 else{throw XL31ObservationError.insufficientEvidence}
            let mean=confidence.reduce(0,+)/Float(confidence.count)
            return ["point_count":result.points.count,"possible_points":21,"confidence":Double(low),"mean_confidence":Double(mean),"manual_trace_count":0,"detector":"Apple Vision hand joints","automatic_crease_claim":false]
        }
    }
    @MainActor func testRealFace76AndPose()throws{
        try positive("face"){data in
            self.probe(data,fixture:"face")
            let owner=UUID()
            let result=try XL31VisibleDetector.detect(bytes:data,owner:owner,kind:.face)
            let image=try XL31VisibleDetector.image(data)
            let cg=try XCTUnwrap(image.cgImage)
            let req=VNDetectFaceLandmarksRequest()
            req.constellation = .constellation76Points
            try VNImageRequestHandler(cgImage:cg,options:[:]).perform([req])
            guard let observations=req.results,observations.count==1 else{throw XL31ObservationError.noSubject}
            let obs=observations[0]
            let lm=try XCTUnwrap(obs.landmarks)
            let all=try XCTUnwrap(lm.allPoints)
            guard all.pointCount==76,result.owner==owner,
                  let q=result.captureQuality,q>=0.5 else{throw XL31ObservationError.insufficientEvidence}
            // Independent Vision-76 geometry: eye/contour horizontal extents in image
            // pixel space. Not the legacy MediaPipe-478 indexed algorithm.
            func extent(_ region:VNFaceLandmarkRegion2D?)throws->(lo:Double,hi:Double){
                let region=try XCTUnwrap(region)
                let xs=region.normalizedPoints.map{Double($0.x)*Double(obs.boundingBox.width)*Double(cg.width)}
                guard let lo=xs.min(),let hi=xs.max(),lo.isFinite,hi.isFinite,hi>lo else{throw XL31ObservationError.insufficientEvidence}
                return(lo,hi)
            }
            let eyes=try [extent(lm.leftEye),extent(lm.rightEye)].sorted{$0.lo<$1.lo}
            let face=try extent(lm.faceContour)
            let eyeUnit=((eyes[0].hi-eyes[0].lo)+(eyes[1].hi-eyes[1].lo))/2
            let gap=(eyes[1].lo-eyes[0].hi)/eyeUnit
            let ratio=(face.hi-face.lo)/eyeUnit
            guard eyeUnit>0,gap.isFinite,gap>0,ratio.isFinite,ratio>0 else{throw XL31ObservationError.insufficientEvidence}
            let roll=try XCTUnwrap(obs.roll).doubleValue
            let yaw=try XCTUnwrap(obs.yaw).doubleValue
            let pitch=try XCTUnwrap(obs.pitch).doubleValue
            guard [roll,yaw,pitch].allSatisfy(\.isFinite) else{throw XL31ObservationError.insufficientEvidence}
            return ["point_count":all.pointCount,"visible_region_points":result.points.count,"confidence":Double(obs.confidence),"capture_quality":Double(q),"per_point_confidence_available":false,"five_eyes_gap_ratio":gap,"five_eyes_face_ratio":ratio,"roll_rad":roll,"yaw_rad":yaw,"pitch_rad":pitch,"detector":"Apple Vision 76","geometry_method":"Vision eye and contour horizontal extents; not MediaPipe-478 parity","legacy_model_executed":false]
        }
    }
}
