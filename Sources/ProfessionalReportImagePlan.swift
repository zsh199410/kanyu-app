import Foundation

/// Pixel budget for readable 2x A4-derived report images. Never drops pages.
enum ProfessionalReportImagePlan {
    enum Failure: Error { case invalidPage, tooManyPages }
    struct Group: Equatable {
        let range: Range<Int>
        let height: Int
    }
    static let width = 1190
    static let maxHeight = 8192
    static let maxPages = 128
    static func groups(heights: [Int]) throws -> [Group] {
        guard !heights.isEmpty, heights.allSatisfy({ (1...maxHeight).contains($0) }) else { throw Failure.invalidPage }
        guard heights.count <= maxPages else { throw Failure.tooManyPages }
        var result: [Group] = []
        var start = 0
        var total = 0
        for (i, height) in heights.enumerated() {
            if total + height > maxHeight {
                result.append(.init(range: start..<i, height: total))
                start = i
                total = 0
            }
            total += height
        }
        result.append(.init(range: start..<heights.count, height: total))
        return result
    }
}
