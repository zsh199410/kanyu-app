import Foundation
@main struct GeometryTests {
    static func main() {
        precondition(XL14Geometry.normalized(-1) == 359)
        precondition(XL14Geometry.normalized(360) == 0)
        precondition(XL14Geometry.normalized(.infinity) == nil)
        precondition(XL14Geometry.delta(from: 359, to: 1) == 2)
        precondition(XL14Geometry.delta(from: 1, to: 359) == -2)
        precondition(XL14Geometry.delta(from: 719, to: 1) == 2)
        precondition(XL14Geometry.sector(0, count: 0) == nil)
        precondition(XL14Geometry.sector(359, count: 12) == 0)
        precondition(XL14Geometry.sector(15, count: 12) == 1)
        precondition(XL14Geometry.sector(14.99, count: 12) == 0)
        for count in [9,12,24] { for rot in [-721.0,0,31,359,720] { for i in 0..<count { let d = XL14Geometry.center(index:i,count:count,rotation:rot)!; precondition(XL14Geometry.sector(d,count:count,rotation:rot)==i) } } }
        precondition(XL14Geometry.validSlots((0..<12).map(String.init), count:12))
        precondition(!XL14Geometry.validSlots(Array(repeating:"same",count:12),count:12))
        precondition(!XL14Geometry.validSlots([" "],count:1))
        print("PASS: 225 rotated slot round trips + 13 normalization, boundary and input guards")
    }
}
