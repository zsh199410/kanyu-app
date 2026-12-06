import SwiftUI

/// Provisional native layered treatment, not an approved substitute for locked art.
struct XL22LayeredPageBackground:View {
    let page:XL14Page
    let active:Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    private var art:String {
        switch page {
        case .home:return "XL22HomeArt"
        case .bazi:return "XL22BaziArt"
        case .ziwei:return "XL22ZiweiArt"
        case .qimen:return "XL22QimenArt"
        case .fengshui:return "XL22KanyuArt"
        }
    }
    private var glow:Color{
        switch page{
        case .home:return XL14Palette.jade
        case .bazi:return XL14Palette.gold
        case .ziwei:return Color(red:0.49,green:0.32,blue:0.76)
        case .qimen:return Color(red:0.72,green:0.39,blue:0.18)
        case .fengshui:return Color(red:0.34,green:0.48,blue:0.30)
        }
    }
    var body:some View{
        GeometryReader{g in
            ZStack{
                page.base
                if !reduceTransparency {
                    LinearGradient(colors:[glow.opacity(page.dark ? 0.27:0.13),page.base,.clear],startPoint:.topTrailing,endPoint:.bottomLeading)
                    RadialGradient(colors:[glow.opacity(page.dark ? 0.28:0.14),.clear],center:.topTrailing,startRadius:0,endRadius:max(1,g.size.width*0.85))
                    Image(art).resizable().scaledToFill()
                        .frame(width:g.size.width,height:g.size.height*0.40)
                        .clipped()
                        .mask{LinearGradient(colors:[.black,.black.opacity(0.60),.clear],startPoint:.top,endPoint:.bottom)}
                        .opacity(page.dark ? 0.15:0.10)
                        .frame(maxHeight:.infinity,alignment:.top)
                    XL22BackgroundOrnament(page:page)
                        .opacity(page.dark ? 0.20:0.12)
                    if page.dark {
                        XL14Particles(page:page,active:active && !reduceMotion && !ProcessInfo.processInfo.arguments.contains("--xl22-ui-test")).opacity(0.40)
                    }
                    LinearGradient(colors:[.clear,page.base.opacity(0.78)],startPoint:.center,endPoint:.bottom)
                }
            }.frame(width:g.size.width,height:g.size.height).clipped()
        }.ignoresSafeArea().allowsHitTesting(false).accessibilityHidden(true)
    }
}

private struct XL22BackgroundOrnament:View {
    let page:XL14Page
    var body:some View{
        Canvas{context,size in
            let center=CGPoint(x:size.width*0.83,y:size.height*0.21)
            let radius=min(size.width,size.height)*0.42
            for n in 1...4 {
                let r=radius*CGFloat(n)/4
                let rect=CGRect(x:center.x-r,y:center.y-r,width:r*2,height:r*2)
                context.stroke(Path(ellipseIn:rect),with:.color(XL14Palette.gold),lineWidth:n==4 ? 1:0.5)
            }
            let segments=page == .qimen ? 8:page == .fengshui ? 24:12
            for i in 0..<segments {
                let angle=Double(i)*2*Double.pi/Double(segments)
                let dx=CGFloat(cos(angle)),dy=CGFloat(sin(angle))
                var p=Path()
                p.move(to:CGPoint(x:center.x+dx*radius*0.75,y:center.y+dy*radius*0.75))
                p.addLine(to:CGPoint(x:center.x+dx*radius,y:center.y+dy*radius))
                context.stroke(p,with:.color(XL14Palette.gold),lineWidth:0.8)
            }
        }.allowsHitTesting(false)
    }
}
