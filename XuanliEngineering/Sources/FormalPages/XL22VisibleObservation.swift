import UIKit
import Vision
import ImageIO
import CryptoKit

enum XL31ObservationError:Error,LocalizedError {
    case invalidImage,lowQuality,noSubject,multipleSubjects,insufficientEvidence,ownerMismatch,corrupt
    var errorDescription:String?{
        switch self{
        case .invalidImage:return "照片无效或过大"
        case .lowQuality:return "照片过于模糊或质量不足，请重拍"
        case .noSubject:return "未检测到目标"
        case .multipleSubjects:return "请仅保留一只手或一张脸"
        case .insufficientEvidence:return "可见依据不足，不生成识别结果"
        case .ownerMismatch:return "人物归属不一致"
        case .corrupt:return "记录损坏，停止读取"
        }
    }
}
enum XL31ObservationKind:String,Codable,CaseIterable {case hand,face}
struct XL31VisiblePoint:Codable,Equatable {
    let label:String
    let x:Double
    let y:Double
    // Vision point confidence, not a probability of an interpretation.
    let detectorConfidence:Float?
    var valid:Bool{x.isFinite && y.isFinite && (0...1).contains(x) && (0...1).contains(y) && (detectorConfidence.map{$0.isFinite && (0...1).contains($0)} ?? true)}
}
struct XL31Observation:Codable,Identifiable {
    let id:UUID
    let owner:UUID
    let kind:XL31ObservationKind
    let photoSHA256:String
    let points:[XL31VisiblePoint]
    let captureQuality:Float?
    let manualTrace:[XL31VisiblePoint]
    let method:String
    var valid:Bool{
        photoSHA256.count==64 && photoSHA256.allSatisfy{$0.isHexDigit} &&
        !points.isEmpty && points.count<=256 && points.allSatisfy(\.valid) &&
        manualTrace.count<=128 && manualTrace.allSatisfy{$0.valid && $0.detectorConfidence==nil && $0.label=="用户确认描点"} &&
        (manualTrace.isEmpty || (kind == .hand && manualTrace.count>=2)) &&
        (captureQuality.map{$0.isFinite && (0...1).contains($0)} ?? true) &&
        method=="Apple Vision · 待人工核对"
    }
    // Manual markings are observations supplied by the reviewer, never auto-recognized creases.
    func confirmingTrace(_ trace:[CGPoint])throws->Self{
        guard kind == .hand, (2...128).contains(trace.count) else{throw XL31ObservationError.insufficientEvidence}
        let marks=trace.map{XL31VisiblePoint(label:"用户确认描点",x:Double($0.x),y:Double($0.y),detectorConfidence:nil)}
        let r=Self(id:id,owner:owner,kind:kind,photoSHA256:photoSHA256,points:points,captureQuality:captureQuality,manualTrace:marks,method:method)
        guard r.valid else{throw XL31ObservationError.insufficientEvidence};return r
    }
}
enum XL31VisibleDetector {
    static func image(_ bytes:Data)throws->UIImage{
        guard !bytes.isEmpty,bytes.count<=20*1024*1024,
              let source=CGImageSourceCreateWithData(bytes as CFData,nil),
              let props=CGImageSourceCopyPropertiesAtIndex(source,0,nil) as? [CFString:Any],
              let w=(props[kCGImagePropertyPixelWidth] as? NSNumber)?.intValue,
              let h=(props[kCGImagePropertyPixelHeight] as? NSNumber)?.intValue,
              (64...8192).contains(w),(64...8192).contains(h),w*h<=24_000_000,
              let image=UIImage(data:bytes) else{throw XL31ObservationError.invalidImage}
        let format=UIGraphicsImageRendererFormat();format.scale=1
        return UIGraphicsImageRenderer(size:image.size,format:format).image{_ in image.draw(in:CGRect(origin:.zero,size:image.size))}
    }
    // Conservative engineering blur/contrast screen, not calibrated recognition accuracy.
    static func detail(_ cg:CGImage)throws->Double{
        let n=96
        var pixels=[UInt8](repeating:0,count:n*n)
        let result:Double?=pixels.withUnsafeMutableBytes{raw in
            guard let ctx=CGContext(data:raw.baseAddress,width:n,height:n,bitsPerComponent:8,bytesPerRow:n,space:CGColorSpaceCreateDeviceGray(),bitmapInfo:CGImageAlphaInfo.none.rawValue) else{return nil}
            ctx.interpolationQuality = .medium;ctx.draw(cg,in:CGRect(x:0,y:0,width:n,height:n))
            var sum=0.0,count=0
            for y in 1..<(n-1){for x in 1..<(n-1){
                let i=y*n+x
                let l=4*Double(raw[i])-Double(raw[i-1])-Double(raw[i+1])-Double(raw[i-n])-Double(raw[i+n])
                sum+=l*l;count+=1
            }}
            return sum/Double(count)
        }
        guard let result,result.isFinite else{throw XL31ObservationError.invalidImage};return result
    }
    static func detect(bytes:Data,owner:UUID,kind:XL31ObservationKind)throws->XL31Observation{
        let img=try image(bytes)
        guard let cg=img.cgImage else{throw XL31ObservationError.invalidImage}
        guard try detail(cg)>=12 else{throw XL31ObservationError.lowQuality}
        let handler=VNImageRequestHandler(cgImage:cg,options:[:])
        var points=[XL31VisiblePoint](),quality:Float?
        switch kind{
        case .hand:
            let req=VNDetectHumanHandPoseRequest();req.maximumHandCount=2
            try handler.perform([req])
            let observations=req.results ?? []
            guard !observations.isEmpty else{throw XL31ObservationError.noSubject}
            guard observations.count==1 else{throw XL31ObservationError.multipleSubjects}
            let obs=observations[0]
            let names:[(String,VNHumanHandPoseObservation.JointName)]=[
                ("腕点",.wrist),("拇指根",.thumbCMC),("拇指关节",.thumbMP),("拇指末关节",.thumbIP),("拇指尖",.thumbTip),
                ("食指根",.indexMCP),("食指近关节",.indexPIP),("食指远关节",.indexDIP),("食指尖",.indexTip),
                ("中指根",.middleMCP),("中指近关节",.middlePIP),("中指远关节",.middleDIP),("中指尖",.middleTip),
                ("无名指根",.ringMCP),("无名指近关节",.ringPIP),("无名指远关节",.ringDIP),("无名指尖",.ringTip),
                ("小指根",.littleMCP),("小指近关节",.littlePIP),("小指远关节",.littleDIP),("小指尖",.littleTip)]
            for (label,joint) in names{
                if let p=try? obs.recognizedPoint(joint),p.confidence>=0.6{
                    let mark=XL31VisiblePoint(label:label,x:Double(p.location.x),y:Double(1-p.location.y),detectorConfidence:p.confidence)
                    if mark.valid{points.append(mark)}
                }
            }
            guard ["腕点","中指根","食指根","小指根","拇指根"].allSatisfy({name in points.contains{$0.label==name}}) else{throw XL31ObservationError.insufficientEvidence}
        case .face:
            let req=VNDetectFaceLandmarksRequest();req.constellation = .constellation76Points
            let q=VNDetectFaceCaptureQualityRequest()
            try handler.perform([req,q])
            let observations=req.results ?? []
            guard !observations.isEmpty else{throw XL31ObservationError.noSubject}
            guard observations.count==1 else{throw XL31ObservationError.multipleSubjects}
            guard let landmarks=observations[0].landmarks,
                  let qualities=q.results,qualities.count==1,let v=qualities[0].faceCaptureQuality,v>=0.5 else{throw XL31ObservationError.lowQuality}
            quality=v
            let box=observations[0].boundingBox
            let regions:[(String,VNFaceLandmarkRegion2D?)]=[("左眉",landmarks.leftEyebrow),("右眉",landmarks.rightEyebrow),("左眼",landmarks.leftEye),("右眼",landmarks.rightEye),("鼻区",landmarks.nose),("嘴唇",landmarks.outerLips),("面部轮廓",landmarks.faceContour)]
            for (label,region) in regions{
                guard let region,!region.normalizedPoints.isEmpty else{continue}
                for p in region.normalizedPoints{
                    let mark=XL31VisiblePoint(label:label,x:Double(box.minX+p.x*box.width),y:Double(1-box.minY-p.y*box.height),detectorConfidence:nil)
                    if mark.valid{points.append(mark)}
                }
            }
            guard ["左眼","右眼","鼻区","嘴唇","面部轮廓"].allSatisfy({name in points.contains{$0.label==name}}) else{throw XL31ObservationError.insufficientEvidence}
        }
        let digest=SHA256.hash(data:bytes).map{String(format:"%02x",$0)}.joined()
        let record=XL31Observation(id:UUID(),owner:owner,kind:kind,photoSHA256:digest,points:points,captureQuality:quality,manualTrace:[],method:"Apple Vision · 待人工核对")
        guard record.valid else{throw XL31ObservationError.insufficientEvidence}
        return record
    }
}
// Store only explicit observations, not raw photographs. No name-based lookup,
// migration, automatic association, or identity matching.
actor XL31ObservationStore{
    let root:URL
    init(root:URL){self.root=root}
    private func folder(_ owner:UUID)->URL{root.appendingPathComponent(owner.uuidString,isDirectory:true)}
    func save(_ record:XL31Observation,owner:UUID)throws{
        guard record.owner==owner else{throw XL31ObservationError.ownerMismatch}
        guard record.valid else{throw XL31ObservationError.corrupt}
        let dir=folder(owner);try FileManager.default.createDirectory(at:dir,withIntermediateDirectories:true)
        let url=dir.appendingPathComponent(record.id.uuidString+".json")
        try JSONEncoder().encode(record).write(to:url,options:[.atomic,.completeFileProtection])
    }
    func records(owner:UUID)throws->[XL31Observation]{
        let dir=folder(owner)
        guard FileManager.default.fileExists(atPath:dir.path) else{return []}
        return try FileManager.default.contentsOfDirectory(at:dir,includingPropertiesForKeys:[.isRegularFileKey,.isSymbolicLinkKey]).filter{$0.pathExtension=="json"}.map{url in
            let v=try url.resourceValues(forKeys:[.isRegularFileKey,.isSymbolicLinkKey])
            guard v.isRegularFile==true,v.isSymbolicLink != true else{throw XL31ObservationError.corrupt}
            let r=try JSONDecoder().decode(XL31Observation.self,from:Data(contentsOf:url))
            guard r.owner==owner,r.valid,url.deletingPathExtension().lastPathComponent==r.id.uuidString else{throw XL31ObservationError.corrupt}
            return r
        }
    }
}
