import SwiftUI
import PhotosUI
import UIKit
import AVFoundation

struct XL22ObservationView:View {
    let owner:UUID?
    let store:XLDataStore
    @State private var kind:XL31ObservationKind = .hand
    @State private var consent=false
    @State private var picked:PhotosPickerItem?
    @State private var captured:Data?
    @State private var cameraPresented=false
    @State private var image:UIImage?
    @State private var record:XL31Observation?
    @State private var trace:[CGPoint]=[]
    @State private var tracing=false
    @State private var saved:[XL31Observation]=[]
    @State private var status=""
    @State private var busy=false
    @State private var confirmed=false
    @State private var deleting:UUID?
    var body:some View{
        ScrollView{
            VStack(alignment:.leading,spacing:12){
                if owner==nil{Text("请先选择命主档案。")}
                else{
                    importCard
                    if let image,let record{previewCard(image,record)}
                    recordCard
                }
                Text(status).font(.caption).accessibilityIdentifier("xl22.observation.status")
            }.padding(12)
        }.task(id:owner){await reload()}
        .task(id:picked){await inspect()}
        .task(id:captured){await inspectCapture()}
        .fullScreenCover(isPresented:$cameraPresented){
            XL22ObservationCamera{data in
                cameraPresented=false
                guard consent,owner != nil else{return}
                if let data{
                    clear()
                    captured=data
                }else{status="已取消拍照"}
            }.ignoresSafeArea()
        }
        .onChange(of:trace){_,_ in confirmed=false}
        .onChange(of:kind){_,_ in clear()}
        .onChange(of:consent){_,value in if !value{clear()}}
        .confirmationDialog("删除该本地观察记录？",isPresented:Binding(get:{deleting != nil},set:{if !$0{deleting=nil}})){
            Button("确认删除",role:.destructive){if let id=deleting{Task{await remove(id)}}}
        }
    }
    private var importCard:some View{
        XL14Glass(page:.home){
            VStack(alignment:.leading,spacing:8){
                XL22SectionTitle(title:"手相与面部可见特征",page:.home)
                Picker("观察类型",selection:$kind){
                    Text("手掌").tag(XL31ObservationKind.hand)
                    Text("面部").tag(XL31ObservationKind.face)
                }.pickerStyle(.segmented).disabled(busy)
                Toggle("我有权使用此照片，并同意在设备端分析",isOn:$consent).disabled(busy)
                    .accessibilityIdentifier("xl22.observation.consent")
                Button("拍摄照片",systemImage:"camera"){Task{await openCamera()}}
                    .disabled(!consent || busy).accessibilityIdentifier("xl22.observation.camera")
                PhotosPicker(selection:$picked,matching:.images){
                    Label("选择单人或单手照片",systemImage:"photo")
                }.disabled(!consent || busy).accessibilityIdentifier("xl22.observation.import")
                if busy{ProgressView("本地检测中")}
                Text("Apple Vision 可见点检测；不识别身份、不推断人格、健康或命运。原始照片不保存、不上传。手掌纹线只能人工确认描点。").font(.caption2)
            }
        }
    }
    private func previewCard(_ image:UIImage,_ row:XL31Observation)->some View{
        XL14Glass(page:.home){
            VStack(alignment:.leading,spacing:8){
                Text("可见点 \(row.points.count) 个").font(.headline).accessibilityIdentifier("xl22.observation.points")
                XL22ObservationOverlay(image:image,points:row.points,trace:$trace,tracing:tracing)
                if row.kind == .hand{
                    Toggle("人工描点模式",isOn:$tracing)
                    Button("清除人工描点"){trace=[];confirmed=false}
                    Text("人工描点不是自动掌纹识别。").font(.caption2)
                }
                Toggle("我已核对当前命主及可见点",isOn:$confirmed)
                Button("保存已核对记录"){Task{await save(row)}}.disabled(!confirmed || busy || trace.count==1)
                    .accessibilityIdentifier("xl22.observation.save")
                Button("清除本次照片",role:.destructive){clear()}
            }
        }
    }
    private var recordCard:some View{
        XL14Glass(page:.home){
            VStack(alignment:.leading,spacing:6){
                XL22SectionTitle(title:"当前命主观察记录",page:.home)
                if saved.isEmpty{Text("暂无已保存记录").font(.caption)}
                ForEach(saved){r in
                    HStack{
                        VStack(alignment:.leading){
                            Text(r.kind == .hand ? "手掌观察":"面部观察")
                            Text("\(r.points.count) 个可见点 · \(r.manualTrace.count) 人工描点").font(.caption)
                        }
                        Spacer()
                        Button("删除",role:.destructive){deleting=r.id}
                    }
                }
            }.frame(maxWidth:.infinity,alignment:.leading)
        }
    }
    private func clear(){picked=nil;captured=nil;image=nil;record=nil;trace=[];confirmed=false;tracing=false}
    @MainActor private func openCamera()async{
        guard consent,owner != nil,!busy else{return}
        guard UIImagePickerController.isSourceTypeAvailable(.camera) else{
            status="此设备无法使用相机，请从相册选择照片";return
        }
        busy=true
        defer{busy=false}
        let allowed:Bool
        switch AVCaptureDevice.authorizationStatus(for:.video){
        case .authorized:allowed=true
        case .notDetermined:allowed=await AVCaptureDevice.requestAccess(for:.video)
        default:allowed=false
        }
        guard !Task.isCancelled,consent else{return}
        guard allowed else{status="相机权限未授权，可在系统设置中修改或从相册选择";return}
        cameraPresented=true
    }
    @MainActor private func inspectCapture()async{
        guard let data=captured,let owner,consent else{return}
        let mode=kind
        record=nil;image=nil;trace=[];confirmed=false;busy=true
        defer{busy=false;captured=nil}
        do{
            guard data.count<=20*1024*1024 else{throw XL31ObservationError.invalidImage}
            let result=try await Task.detached(priority:.userInitiated){
                try XL31VisibleDetector.detect(bytes:data,owner:owner,kind:mode)
            }.value
            try Task.checkCancellation()
            guard captured==data,kind==mode,consent else{return}
            image=try XL31VisibleDetector.image(data);record=result
            status="已取得拍摄照片可见点，等待人工确认"
        }catch{if !Task.isCancelled{status=error.localizedDescription}}
    }
    @MainActor private func inspect()async{
        guard let item=picked,let owner,consent else{return}
        let mode=kind
        record=nil;image=nil;trace=[];confirmed=false;busy=true
        defer{busy=false}
        do{
            guard let data=try await item.loadTransferable(type:Data.self),data.count<=20*1024*1024 else{throw XL31ObservationError.invalidImage}
            let result=try await Task.detached(priority:.userInitiated){
                try XL31VisibleDetector.detect(bytes:data,owner:owner,kind:mode)
            }.value
            try Task.checkCancellation()
            guard picked==item,kind==mode,consent else{return}
            image=try XL31VisibleDetector.image(data);record=result
            status="已取得可见点，等待人工确认"
        }catch{if !Task.isCancelled{status=error.localizedDescription}}
    }
    @MainActor private func reload()async{
        saved=[];guard let owner else{return}
        do{let rows=try await store.observations(owner:owner);if !Task.isCancelled{saved=rows}}
        catch{status=error.localizedDescription}
    }
    @MainActor private func save(_ row:XL31Observation)async{
        guard let owner,owner==row.owner,confirmed,!busy else{return}
        busy=true;defer{busy=false}
        do{
            let final=trace.isEmpty ? row:try row.confirmingTrace(trace)
            try await store.saveObservation(final,owner:owner)
            clear();await reload();status="已保存可见点，未保存原照片"
        }catch{status=error.localizedDescription}
    }
    @MainActor private func remove(_ id:UUID)async{
        guard let owner else{return}
        do{try await store.removeObservation(id,owner:owner);await reload();status="已删除记录"}
        catch{status=error.localizedDescription}
    }
}
private struct XL22ObservationCamera:UIViewControllerRepresentable{
    let completion:(Data?)->Void
    func makeUIViewController(context:Context)->UIImagePickerController{
        let picker=UIImagePickerController()
        picker.sourceType = .camera
        picker.mediaTypes=["public.image"]
        picker.allowsEditing=false
        picker.delegate=context.coordinator
        return picker
    }
    func updateUIViewController(_ controller:UIImagePickerController,context:Context){}
    func makeCoordinator()->Coordinator{Coordinator(completion:completion)}
    final class Coordinator:NSObject,UIImagePickerControllerDelegate,UINavigationControllerDelegate{
        let completion:(Data?)->Void
        init(completion:@escaping(Data?)->Void){self.completion=completion}
        func imagePickerControllerDidCancel(_ picker:UIImagePickerController){completion(nil)}
        func imagePickerController(_ picker:UIImagePickerController,didFinishPickingMediaWithInfo info:[UIImagePickerController.InfoKey:Any]){
            completion((info[.originalImage] as? UIImage)?.jpegData(compressionQuality:0.85))
        }
    }
}
private struct XL22ObservationOverlay:View{
    let image:UIImage
    let points:[XL31VisiblePoint]
    @Binding var trace:[CGPoint]
    let tracing:Bool
    var body:some View{
        GeometryReader{g in
            let w=g.size.width,h=g.size.height
            ZStack{
                Image(uiImage:image).resizable().scaledToFit().frame(width:w,height:h)
                Canvas{context,size in
                    for p in points{
                        let x=CGFloat(p.x)*size.width,y=CGFloat(p.y)*size.height
                        context.fill(Path(ellipseIn:CGRect(x:x-3,y:y-3,width:6,height:6)),with:.color(.green))
                    }
                    for p in trace{
                        let x=p.x*size.width,y=p.y*size.height
                        context.fill(Path(ellipseIn:CGRect(x:x-3,y:y-3,width:6,height:6)),with:.color(.orange))
                    }
                }.allowsHitTesting(false)
                if tracing {
                    Color.clear.contentShape(Rectangle()).gesture(SpatialTapGesture().onEnded{v in
                        guard trace.count<128,w>0,h>0 else{return}
                        trace.append(CGPoint(x:max(0,min(1,v.location.x/w)),y:max(0,min(1,v.location.y/h))))
                    })
                }
            }.clipped()
        }.aspectRatio(image.size.width/max(1,image.size.height),contentMode:.fit)
    }
}
