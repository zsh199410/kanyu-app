import SwiftUI
import PhotosUI
import UIKit
import ImageIO

// Explicit local save/restore. Palace assignment is manual, not inferred from pixels.
struct XL22FloorPlanWorkspace:View {
    let owner:UUID
    let result:XL22KanyuResult
    let store:XLDataStore
    @State private var expanded=false
    @State private var picked:PhotosPickerItem?
    @State private var image:UIImage?
    @State private var marks:[XL22FloorMark]=[]
    @State private var scene="住宅"
    @State private var room="大门"
    @State private var palace="中"
    @State private var showGrid=false
    @State private var northConfirmed=false
    @State private var northBearing=0.0
    @State private var center=CGPoint(x:0.5,y:0.5)
    @State private var setCenter=false
    @State private var status=""
    @State private var saving=false
    @State private var confirmDelete=false
    @State private var ready=false
    var body:some View{
        XL14Glass(page:.fengshui){
            VStack(alignment:.leading,spacing:8){
                XL22WorkspaceToggle(title:"户型与场景工作台",id:"xl22.kanyu.floorplan",expanded:$expanded)
                if expanded { VStack(alignment:.leading,spacing:10){
                    Text(scene+" · "+result.summary).font(.headline).accessibilityIdentifier("xl22.kanyu.scene.receipt")
                    Picker("使用场景",selection:$scene){
                        ForEach(["住宅","办公室","商铺","庭院"],id:\.self){Text($0)}
                    }.accessibilityIdentifier("xl22.kanyu.scene")
                    PhotosPicker(selection:$picked,matching:.images){Label("导入户型图片",systemImage:"photo")}
                        .accessibilityIdentifier("xl22.kanyu.floorplan.import")
                    Text("手动保存到当前命主本地档案；不上传、不自动识别墙体或方位。").font(.caption2)
                    if let image {
                        orientationControls
                        canvas(image)
                        controls
                    }
                    if !status.isEmpty{Text(status).font(.caption)}
                    sceneDetails
                    saveControls
                    XL22ChartReport(owner:owner,title:"户型与场景资料报告",page:.fengshui,rows:floorReportRows,actionTitle:"导出户型场景 PDF")
                }.frame(maxWidth:.infinity,alignment:.leading).padding(.top,8) }
            }
        }.task(id:picked){await loadImage()}
         .task{await restorePlan()}
         .confirmationDialog("删除当前命主已保存的户型方案？",isPresented:$confirmDelete){
             Button("删除方案",role:.destructive){Task{await deletePlan()}}
         }
    }
    private func canvas(_ picture:UIImage)->some View{
        GeometryReader{g in
            let w=g.size.width,h=g.size.height
            ZStack{
                Image(uiImage:picture).resizable().scaledToFit().frame(width:w,height:h)
                Color.clear.contentShape(Rectangle()).gesture(SpatialTapGesture().onEnded{value in
                    guard w>0,h>0,setCenter || marks.count<30 else{return}
                    let x=max(0,min(1,value.location.x/w))
                    let y=max(0,min(1,value.location.y/h))
                    if setCenter{center=CGPoint(x:x,y:y);setCenter=false;return}
                    let assigned = northConfirmed ? XL22FloorOrientation.palace(x:Double(x-center.x)*Double(w),y:Double(y-center.y)*Double(h),northBearing:northBearing,centerRadius:Double(min(w,h))*0.13) : palace
                    marks.append(XL22FloorMark(id:UUID(),x:Double(x),y:Double(y),room:room,palace:assigned))
                    if northConfirmed{status="已按用户确认的图上北向辅助分宫："+assigned+"宫；请人工复核。"}
                })
                if showGrid{
                    Canvas{context,size in
                        let origin=CGPoint(x:center.x*size.width,y:center.y*size.height)
                        let radius=min(size.width,size.height)*0.13
                        context.stroke(Path(ellipseIn:CGRect(x:origin.x-radius,y:origin.y-radius,width:radius*2,height:radius*2)),with:.color(.yellow),lineWidth:1.5)
                        for i in 0..<8{
                            let angle=(Double(i)*45+northBearing+22.5)*Double.pi/180
                            var line=Path()
                            line.move(to:origin)
                            let distance=max(size.width,size.height)*1.5
                            line.addLine(to:CGPoint(x:origin.x+CGFloat(sin(angle))*distance,y:origin.y-CGFloat(cos(angle))*distance))
                            context.stroke(line,with:.color(.yellow.opacity(0.8)),style:StrokeStyle(lineWidth:1,dash:[4,4]))
                        }
                    }.allowsHitTesting(false)
                }
                ForEach(marks){mark in
                    Text(mark.room+"·"+mark.palace).font(.caption2.weight(.semibold))
                        .padding(4).background(XL14Palette.ivory,in:Capsule())
                        .foregroundStyle(XL14Palette.jade)
                        .position(x:CGFloat(mark.x)*w,y:CGFloat(mark.y)*h)
                        .allowsHitTesting(false)
                }
            }.clipped()
        }.aspectRatio(picture.size.width/max(1,picture.size.height),contentMode:.fit)
          .accessibilityLabel("户型标记画布").accessibilityIdentifier("xl22.kanyu.floorplan.canvas")
    }
    private var orientationControls:some View{
        VStack(alignment:.leading,spacing:6){
            Toggle("显示八方辅助线",isOn:$showGrid)
            Toggle("我已确认图上北向",isOn:$northConfirmed)
            if northConfirmed{
                Slider(value:$northBearing,in:0...359,step:1)
                Text("图上北向："+String(Int(northBearing))+"°（相对图顶顺时针）").font(.caption)
                Button(setCenter ? "请在图上点选中心":"手动指定房屋中心"){setCenter=true;showGrid=true}
                Text("辅助分宫按确认北向与中心点计算；黄圈内为辅助中心区（图短边的13%半径），并非流派精确立极；不识别墙体、门窗或实际房屋边界。").font(.caption2)
                if !marks.isEmpty{Text("调整北向或中心后，既有标记保留原宫位；请复核或重新标记。").font(.caption2)}
            }
        }
    }
    private var controls:some View{
        VStack(alignment:.leading,spacing:6){
            Picker("区域",selection:$room){ForEach(["大门","客厅","卧室","厨房","书房","办公位","收银台","庭院"],id:\.self){Text($0)}}
            Picker("人工确认宫位",selection:$palace){ForEach(FengshuiEngine.displayPalaces,id:\.self){Text($0)}}
            Text(northConfirmed ? "选择区域后点图，按确认北向辅助分宫；请人工核对。":"选择区域与宫位后点图标记；请以实测方向人工核对宫位。").font(.caption)
            HStack{
                Button("撤销标记"){if !marks.isEmpty{marks.removeLast()}}.disabled(marks.isEmpty)
                Spacer()
                Button("清除图片",role:.destructive){image=nil;picked=nil;marks=[]}
            }
            ForEach(marks){mark in
                Text(mark.room+" · "+mark.palace+"宫 · "+starText(mark.palace)).font(.caption)
            }
        }
    }
    private var sceneDetails:some View{
        VStack(alignment:.leading,spacing:6){
            Text("当前坐向来源："+result.source).font(.caption)
            ForEach(FengshuiEngine.displayPalaces,id:\.self){p in
                Text(p+"宫 · "+starText(p)).font(.caption)
            }
            Text("仅列当前坐向的传统飞星与八宅数据；建筑安全、消防、采光和通风应依据实际规范及专业意见。").font(.caption2)
        }
    }
    private var floorReportRows:[String]{
        Self.reportRows(result:result,scene:scene,hasImage:image != nil,marks:marks,
            northConfirmed:northConfirmed,northBearing:northBearing,center:center)
    }
    static func reportRows(result:XL22KanyuResult,scene:String,hasImage:Bool,marks:[XL22FloorMark],
                           northConfirmed:Bool,northBearing:Double,center:CGPoint)->[String]{
        func starText(_ p:String)->String{Self.reportStarText(result:result,p)}
        var rows=["场景："+scene,"坐向："+result.summary,"坐向来源："+result.source,"真北："+String(format:"%.1f°",result.trueNorth),"建成年："+String(result.input.year)]
        if hasImage{
            rows.append(northConfirmed ? "图上北向（用户确认）："+String(format:"%.0f°",northBearing) : "图上北向未确认；宫位为用户手动选择。")
            if northConfirmed{rows.append(String(format:"图上中心：横向 %.1f%%，纵向 %.1f%%",Double(center.x)*100,Double(center.y)*100))}
        }else{rows.append("尚未导入户型图。")}
        rows.append("用户当前标记："+String(marks.count)+" 处；不含原始照片。")
        for mark in marks{
            rows.append(mark.room+" · "+mark.palace+"宫 · "+starText(mark.palace))
            rows.append(String(format:"图上位置：横向 %.1f%%，纵向 %.1f%%",mark.x*100,mark.y*100))
            if let a=result.chart.mtn[mark.palace],let b=result.chart.face[mark.palace],let note=FengshuiEngine.comboNotes["\(a)-\(b)"]{rows.append("传统组合注："+note)}
        }
        rows.append("现有标记保留用户标记时的宫位；调整图上方向后需人工复核。")
        rows.append("九宫实际排盘资料")
        rows.append(contentsOf:FengshuiEngine.displayPalaces.map{$0+"宫 · "+starText($0)})
        rows.append("本报告为当前工作台资料；不包含建筑结构识别、现实安全判断或未经验证的评分。")
        return rows
    }
    private func starText(_ p:String)->String{Self.reportStarText(result:result,p)}
    private static func reportStarText(result:XL22KanyuResult,_ p:String)->String{
        guard let base=result.chart.base[p],let m=result.chart.mtn[p],let f=result.chart.face[p] else{return "未取得飞星"}
        return "运 "+String(base)+" 山 "+String(m)+" 向 "+String(f)+" · "+(result.eight[p] ?? "无八宅项")
    }
    private var saveControls:some View{
        HStack{
            Button("保存方案"){Task{await savePlan()}}.disabled(!ready || saving)
                .accessibilityIdentifier("xl22.kanyu.floorplan.save")
            Spacer()
            Button("删除已存方案",role:.destructive){confirmDelete=true}.disabled(!ready || saving)
        }.font(.subheadline)
    }
    @MainActor private func restorePlan()async{
        ready=false
        defer{ready=true}
        do{
            guard let saved=try await store.floorPlan(owner:owner),!Task.isCancelled else{return}
            guard saved.input==result.input else{
                status="已存方案对应不同坐向，请先恢复原坐向或明确保存新方案";return
            }
            if let bytes=saved.image{
                guard let restored=UIImage(data:bytes) else{status="已存图片损坏";return}
                image=restored
            }
            scene=saved.scene;marks=saved.marks
            if let orientation=saved.orientation{
                northBearing=orientation.northBearing;center=CGPoint(x:orientation.centerX,y:orientation.centerY)
                northConfirmed=orientation.confirmed;showGrid=orientation.confirmed
            }
            status="已恢复本地户型方案"
        }catch{status="恢复失败："+error.localizedDescription}
    }
    @MainActor private func savePlan()async{
        guard ready,!saving else{return}
        saving=true;defer{saving=false}
        let bytes=image?.jpegData(compressionQuality:0.85)
        if image != nil && bytes==nil{status="图片编码失败";return}
        let orientation=XL22FloorOrientationState(northBearing:northBearing,centerX:Double(center.x),centerY:Double(center.y),confirmed:northConfirmed)
        let row=XL22FloorPlan(owner:owner,input:result.input,scene:scene,image:bytes,marks:marks,updated:Date(),orientation:orientation)
        do{try await store.saveFloorPlan(row,owner:owner);status="方案已保存到当前命主本地档案"}
        catch{status="保存失败："+error.localizedDescription}
    }
    @MainActor private func deletePlan()async{
        guard ready,!saving else{return}
        saving=true;defer{saving=false}
        do{try await store.removeFloorPlan(owner:owner);image=nil;picked=nil;marks=[];northConfirmed=false;showGrid=false;setCenter=false;status="已删除保存方案"}
        catch{status="删除失败："+error.localizedDescription}
    }
    @MainActor private func loadImage()async{
        guard let item=picked else{return}
        do{
            guard let data=try await item.loadTransferable(type:Data.self),data.count<=40*1024*1024,
                let source=CGImageSourceCreateWithData(data as CFData,nil),
                let thumb=CGImageSourceCreateThumbnailAtIndex(source,0,[
                    kCGImageSourceCreateThumbnailFromImageAlways:true,
                    kCGImageSourceCreateThumbnailWithTransform:true,
                    kCGImageSourceThumbnailMaxPixelSize:2048
                ] as CFDictionary) else {if !Task.isCancelled{status="图片无法读取或超过40MB"};return}
            guard !Task.isCancelled,picked==item else{return}
            image=UIImage(cgImage:thumb);marks=[];center=CGPoint(x:0.5,y:0.5);northBearing=0;northConfirmed=false;showGrid=false;setCenter=false;status="图片已导入，可手动标记"
        }catch{if !Task.isCancelled{status="导入失败："+error.localizedDescription}}
    }
}

enum XL22FloorOrientation{
    // x/y are pixel offsets from the manually identified centre. The image
    // north bearing is a user-confirmed clockwise angle from image top.
    static func palace(x:Double,y:Double,northBearing:Double,centerRadius:Double=0)->String{
        guard x.isFinite,y.isFinite,northBearing.isFinite else{return "中"}
        if hypot(x,y)<=max(0.001,centerRadius){return "中"}
        let angle=atan2(x,-y)*180/Double.pi
        let bearing=CompassMath.normalize(angle-northBearing)
        return CompassMath.palace(for:bearing)
    }
}
