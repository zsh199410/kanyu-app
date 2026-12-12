import Foundation
@main struct ProfessionalFloorMeasureSmoke {
    static func main() {
        typealias M = ProfessionalFloorMeasureMath
        let a = M.Point(x: 0.1,y: 0.1), b = M.Point(x: 0.3,y: 0.1)
        let c = M.Point(x: 0.1,y: 0.5), d = M.Point(x: 0.1,y: 0.9)
        func measure(_ reference: [M.Point], _ target: [M.Point], _ known: Double, _ w: Double = 1000, _ h: Double = 500) -> Double? {
            M.meters(reference: reference, target: target, width: w, height: h, known: known)
        }
        precondition(abs(measure([a,b],[c,d],2)! - 2) < 1e-9)
        precondition(abs(measure([a,b],[c,d],2,500,250)! - 2) < 1e-9)
        precondition(measure([a,a],[c,d],2) == nil)
        precondition(measure([a,b],[c,c],2) == nil)
        precondition(measure([a],[c,d],2) == nil)
        precondition(measure([a,b],[c,d],0) == nil)
        precondition(measure([a,b],[c,d],.nan) == nil)
        precondition(measure([a,b],[c,d],2,0,500) == nil)
        precondition(measure([a,b],[c,d],2,1000,.infinity) == nil)
        precondition(measure([M.Point(x: -1,y: 0),b],[c,d],2) == nil)
        precondition(measure([a,M.Point(x: 0.105,y: 0.1)],[c,d],2) == nil)
        print("PASS 11 floor ratio assertions (synthetic coordinates, not real measurements)")
    }
}
