import SwiftUI
import PhotosUI
import UIKit
import ImageIO

// Session-local drawing surface. Palace assignment is manual, not inferred from pixels.
struct XL22FloorPlanWorkspace:View {
    let owner:UUID
    let result:XL22KanyuResult
    @State private var expanded=false
    @State private var picked:PhotosPickerItem?
    @State private var image:UIImage?
    @State private var marks:[Mark]=[]
    @State private var scene="住宅"
    @State private var room="大门"
    @State private var palace="中"
    @State private var status=""
    private struct Mark:Identifiable {
        let id=UUID()
        let point:CGPoint
        let room:String
        let palace:String
    }
    var body:some View{
        XL14Glass(page:.fengshui){
            DisclosureGroup("户型与场景工作台",isExpanded:$expanded){
                VStack(alignment:.leading,spacing:10){
                    Picker("使用场景",selection:$scene){
                        ForEach(["住宅","办公室","商铺","庭院"],id:\.self){Text($0)}
                    }.accessibilityIdentifier("xl22.kanyu.scene")
                    PhotosPicker(selection:$picked,matching:.images){Label("导入户型图片",systemImage:"photo")}
                        .accessibilityIdentifier("xl22.kanyu.floorplan.import")
                    Text("图片仅在本次工作台会话内处理；不上传、不自动识别墙体或方位。").font(.caption2)
                    if let image {
                        canvas(image)
                        controls
                    }
                    if !status.isEmpty{Text(status).font(.caption)}
                    sceneDetails
                }.frame(maxWidth:.infinity,alignment:.leading).padding(.top,8)
            }.accessibilityIdentifier("xl22.kanyu.floorplan")
        }.task(id:picked){await loadImage()}
         .onChange(of:scene){_,_ in marks=[]}
    }
    private func canvas(_ picture:UIImage)->some View{
        GeometryReader{g in
            let w=g.size.width,h=g.size.height
            ZStack{
                Image(uiImage:picture).resizable().scaledToFit().frame(width:w,height:h)
                Color.clear.contentShape(Rectangle()).gesture(SpatialTapGesture().onEnded{value in
                    guard w>0,h>0,marks.count<30 else{return}
                    let x=max(0,min(1,value.location.x/w))
                    let y=max(0,min(1,value.location.y/h))
                    marks.append(Mark(point:CGPoint(x:x,y:y),room:room,palace:palace))
                })
                ForEach(marks){mark in
                    Text(mark.room+"·"+mark.palace).font(.caption2.weight(.semibold))
                        .padding(4).background(XL14Palette.ivory,in:Capsule())
                        .foregroundStyle(XL14Palette.jade)
                        .position(x:mark.point.x*w,y:mark.point.y*h)
                        .allowsHitTesting(false)
                }
            }.clipped()
        }.aspectRatio(picture.size.width/max(1,picture.size.height),contentMode:.fit)
          .accessibilityLabel("户型标记画布").accessibilityIdentifier("xl22.kanyu.floorplan.canvas")
    }
    private var controls:some View{
        VStack(alignment:.leading,spacing:6){
            Picker("区域",selection:$room){ForEach(["大门","客厅","卧室","厨房","书房","办公位","收银台","庭院"],id:\.self){Text($0)}}
            Picker("人工确认宫位",selection:$palace){ForEach(FengshuiEngine.displayPalaces,id:\.self){Text($0)}}
            Text("选择区域与宫位后点图标记；请以实测方向人工核对宫位。").font(.caption)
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
            Text(scene+" · "+result.summary).font(.headline).accessibilityIdentifier("xl22.kanyu.scene.receipt")
            Text("当前坐向来源："+result.source).font(.caption)
            ForEach(FengshuiEngine.displayPalaces,id:\.self){p in
                Text(p+"宫 · "+starText(p)).font(.caption)
            }
            Text("仅列当前坐向的传统飞星与八宅数据；建筑安全、消防、采光和通风应依据实际规范及专业意见。").font(.caption2)
        }
    }
    private func starText(_ p:String)->String{
        guard let base=result.chart.base[p],let m=result.chart.mtn[p],let f=result.chart.face[p] else{return "未取得飞星"}
        return "运 "+String(base)+" 山 "+String(m)+" 向 "+String(f)+" · "+(result.eight[p] ?? "无八宅项")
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
            image=UIImage(cgImage:thumb);marks=[];status="图片已导入，可手动标记"
        }catch{if !Task.isCancelled{status="导入失败："+error.localizedDescription}}
    }
}
