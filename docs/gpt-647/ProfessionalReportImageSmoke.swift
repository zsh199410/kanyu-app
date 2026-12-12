import Foundation

@main struct ProfessionalReportImageSmoke {
    static func main() throws {
        let one = try ProfessionalReportImagePlan.groups(heights: [1684])
        precondition(one == [.init(range: 0..<1, height: 1684)])
        let ten = try ProfessionalReportImagePlan.groups(heights: Array(repeating: 1684, count: 10))
        precondition(ten.map(\.range) == [0..<4, 4..<8, 8..<10])
        precondition(ten.map(\.height) == [6736, 6736, 3368])
        precondition(ten.flatMap { Array($0.range) } == Array(0..<10))
        let boundary = try ProfessionalReportImagePlan.groups(heights: [4096,4096,1])
        precondition(boundary == [.init(range: 0..<2, height: 8192), .init(range: 2..<3, height: 1)])
        let exact = try ProfessionalReportImagePlan.groups(heights: [8192])
        precondition(exact == [.init(range: 0..<1, height: 8192)])
        for invalid in [[], [0], [-1], [8193]] as [[Int]] {
            do { _ = try ProfessionalReportImagePlan.groups(heights: invalid); fatalError("invalid page accepted") }
            catch ProfessionalReportImagePlan.Failure.invalidPage {}
        }
        do { _ = try ProfessionalReportImagePlan.groups(heights: Array(repeating: 1, count: 129)); fatalError("too many pages") }
        catch ProfessionalReportImagePlan.Failure.tooManyPages {}
        print("PASS 11 page grouping assertions; native PDF rendering not tested")
    }
}
