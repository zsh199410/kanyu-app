import SwiftUI
import PhotosUI

@main struct XL31ObservationHarnessApp:App{
    var body:some Scene{WindowGroup{ReviewScreen()}}
}
struct ReviewScreen:View{
    @State private var ownerText=""
    @State private var kind:XL31ObservationKind = .hand
    @State private var photo:PhotosPickerItem?
    @State private var bytes:Data?
    @State private var image:UIImage?
    @State private var result:XL31Observation?
    @State private var manual=[CGPoint]()
    @State private var confirmed=false
    @State private var status="隔离验证：需输入已确认的人物UUID"
    @State private var busy=false
    var body:some View{
        NavigationStack{
            Form{
                Section("仅可见特征 · 非诊断"){
                    TextField("人物UUID（明确归属）",text:$ownerText).textInputAutocapitalization(.never).autocorrectionDisabled()
                    Picker("检测目标",selection:$kind){Text("手掌").tag(XL31ObservationKind.hand);Text("面部").tag(XL31ObservationKind.face)}
                    PhotosPicker("选择本人授权的照片",selection:$photo,matching:.images)
                    Button("检测可见点"){detect()}.disabled(busy || bytes==nil || UUID(uuidString:ownerText)==nil)
                    Text(status).font(.footnote)
                }.disabled(busy)
                if let image,let result{
                    Section("照片与实际检测点"){
                        let aspect=image.size.width/image.size.height
                        GeometryReader{g in
                            let size=g.size
                            ZStack{
                                Image(uiImage:image).resizable().frame(width:size.width,height:size.height)
                                ForEach(Array(result.points.enumerated()),id:\.offset){_,p in
                                    Circle().fill(.green).frame(width:5,height:5).position(x:CGFloat(p.x)*size.width,y:CGFloat(p.y)*size.height)
                                }
                                ForEach(Array(manual.enumerated()),id:\.offset){_,p in
                                    Circle().fill(.orange).frame(width:7,height:7).position(x:p.x*size.width,y:p.y*size.height)
                                }
                            }.contentShape(Rectangle()).gesture(DragGesture(minimumDistance:0).onEnded{v in
                                if kind == .hand,manual.count<128,size.width>0,size.height>0{
                                    let p=CGPoint(x:v.location.x/size.width,y:v.location.y/size.height)
                                    if (0...1).contains(p.x),(0...1).contains(p.y){manual.append(p);confirmed=false}
                                }
                            })
                        }.aspectRatio(aspect,contentMode:.fit)
                        Text("绿色：模型候选点；橙色：人工描点。无自动掌纹结论。")
                        if let q=result.captureQuality{Text("Vision人脸采集质量："+String(format:"%.2f",q)+"（不是特征准确率）")}
                        ForEach(Array(result.points.enumerated()),id:\.offset){_,p in
                            Text(p.label+" · "+(p.detectorConfidence.map{String(format:"%.2f",$0)} ?? "未提供逐点可信度")).font(.caption)
                        }
                        if kind == .hand{
                            Button("清除人工描点"){manual=[];confirmed=false}
                            Toggle("我已逐点核对照片中可见纹路",isOn:$confirmed).disabled(manual.count<2)
                        }
                        Button("保存本人物观察记录"){save()}.disabled(busy || (!manual.isEmpty && !confirmed))
                    }
                }
            }.navigationTitle("手掌／面部观察验证")
            .onChange(of:ownerText){_,_ in clearResult()}
            .onChange(of:kind){_,_ in clearResult()}
            .onChange(of:photo){_,item in
                clearResult();bytes=nil;image=nil
                Task{@MainActor in
                    do{
                        guard let data=try await item?.loadTransferable(type:Data.self),photo==item else{return}
                        image=try XL31VisibleDetector.image(data);bytes=data
                    }catch{if photo==item{status=error.localizedDescription}}
                }
            }
        }
    }
    private func clearResult(){result=nil;manual=[];confirmed=false}
    @MainActor private func detect(){
        guard let data=bytes,let owner=UUID(uuidString:ownerText) else{return}
        clearResult();busy=true
        let k=kind
        Task{@MainActor in
            defer{busy=false}
            do{
                let candidate=try await Task.detached{try XL31VisibleDetector.detect(bytes:data,owner:owner,kind:k)}.value
                guard UUID(uuidString:ownerText)==owner,kind==k,bytes==data else{return}
                result=candidate;status="仅检测到候选几何点，仍需人工核对"
            }catch{status=error.localizedDescription}
        }
    }
    @MainActor private func save(){
        guard let result,let owner=UUID(uuidString:ownerText),result.owner==owner else{return}
        do{
            let record=manual.isEmpty ? result : try result.confirmingTrace(manual)
            busy=true
            let store=XL31ObservationStore(root:URL.applicationSupportDirectory.appendingPathComponent("XL31PrivateObservationReview"))
            Task{@MainActor in
                defer{busy=false}
                do{try await store.save(record,owner:owner);status="本地已保存 · "+owner.uuidString}
                catch{status=error.localizedDescription}
            }
        }catch{status=error.localizedDescription}
    }
}
