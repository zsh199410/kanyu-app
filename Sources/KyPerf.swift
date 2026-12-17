import Foundation
import os

/// 性能观测（660 口径）：只记固定打点名的耗时（ms）与计数，绝不记录姓名、生辰、
/// 检索词、报告标题、文件路径等任何用户内容。打点名是封闭枚举，调用方无法传入自由文本。
/// 查看：Console 按 subsystem=com.kanyu.survey category=perf 过滤；Instruments 用
/// os_signpost 模板看同名区间。无真机数据前不据此做结构拆分（计划 660 口径）。
enum KyPerf {
    enum Point: String, CaseIterable {
        case launch = "launch"                       // SurveyStore.init → 根视图首帧
        case paipanBazi = "paipan.bazi"              // 专业工作台八字证据生成
        case paipanZiwei = "paipan.ziwei"            // 专业工作台紫微证据生成
        case paipanQimen = "paipan.qimen"            // 专业工作台奇门双局对照
        case classicsSearch = "classics.search"      // 离线古籍智库检索
        case classicsFusion = "classics.fusion"      // 三术×古籍依据研读
        case classicsPrewarm = "classics.prewarm"    // 语料/索引后台预热
        case reportPDF = "report.pdf"                // 资料报告 PDF 生成
        case reportImage = "report.image"            // 高清长图 PNG 渲染

        var displayName: String {
            switch self {
            case .launch: return "启动（首帧）"
            case .paipanBazi: return "八字证据生成"
            case .paipanZiwei: return "紫微证据生成"
            case .paipanQimen: return "奇门双局对照"
            case .classicsSearch: return "古籍检索"
            case .classicsFusion: return "三术×古籍研读"
            case .classicsPrewarm: return "古籍预热"
            case .reportPDF: return "报告 PDF 生成"
            case .reportImage: return "高清长图渲染"
            }
        }
        var signpostName: StaticString {
            switch self {
            case .launch: return "launch"
            case .paipanBazi: return "paipan.bazi"
            case .paipanZiwei: return "paipan.ziwei"
            case .paipanQimen: return "paipan.qimen"
            case .classicsSearch: return "classics.search"
            case .classicsFusion: return "classics.fusion"
            case .classicsPrewarm: return "classics.prewarm"
            case .reportPDF: return "report.pdf"
            case .reportImage: return "report.image"
            }
        }
    }

    private static let logger = Logger(subsystem: "com.kanyu.survey", category: "perf")
    private static let signposter = OSSignposter(logger: logger)
    private static let clock = ContinuousClock()

    struct Span {
        fileprivate let point: Point
        fileprivate let state: OSSignpostIntervalState
        fileprivate let start: ContinuousClock.Instant
        func end(count: Int? = nil) { KyPerf.finish(self, count: count) }
    }

    static func begin(_ point: Point) -> Span {
        Span(point: point, state: signposter.beginInterval(point.signpostName), start: clock.now)
    }

    /// 同步测一段闭包；count 只许传条数/页数/字数这类计数，不得传内容。
    static func measure<T>(_ point: Point, count: (T) -> Int? = { _ in nil },
                           _ body: () throws -> T) rethrows -> T {
        let span = begin(point)
        do {
            let result = try body()
            span.end(count: count(result))
            return result
        } catch {
            span.end()
            throw error
        }
    }

    // MARK: 658 最近记录（内存环形缓冲，只存打点名/耗时/计数/时刻，无用户内容）

    struct Record: Identifiable, Equatable {
        let id: UUID
        let point: Point
        let milliseconds: Double
        let count: Int?
        let date: Date
    }
    static let maxRecords = 60
    private static var records: [Record] = []

    /// 最近记录，最新在前。供只读性能面板展示，不落盘、不上传。
    static func recentRecords() -> [Record] {
        stateLock.lock(); defer { stateLock.unlock() }
        return records.reversed()
    }
    static func clearRecords() {
        stateLock.lock(); defer { stateLock.unlock() }
        records.removeAll()
    }
    /// 659 慢打点阈值（毫秒，仅标注提醒，不作优化结论）：
    /// 启动/长图/PDF 天然慢给宽阈值，检索/排盘给严阈值。
    static func slowThresholdMs(for point: Point) -> Double {
        switch point {
        case .launch: return 1000
        case .paipanBazi, .paipanZiwei, .paipanQimen: return 500
        case .classicsSearch: return 300
        case .classicsFusion: return 500
        case .classicsPrewarm: return 2000
        case .reportPDF: return 5000
        case .reportImage: return 5000
        }
    }
    static func isSlow(_ record: Record) -> Bool {
        record.milliseconds > slowThresholdMs(for: record.point)
    }

    /// 659 性能记录导出文本（纯函数）：只含打点名/耗时/计数/时刻。
    static func exportText(records: [Record]) -> String {
        var lines = ["三术合参性能记录（本机内存记录）",
                     "只含打点名、耗时、计数与时刻，不含姓名、生辰、检索词。",
                     "慢标注阈值仅作提醒，不作优化结论。"]
        for record in records {
            let slow = isSlow(record) ? "（偏慢）" : ""
            let count = record.count.map { " count=\($0)" } ?? ""
            lines.append("\(record.date.formatted(date: .abbreviated, time: .standard)) "
                + "\(record.point.displayName) "
                + String(format: "%.1f ms", record.milliseconds) + slow + count)
        }
        return lines.joined(separator: "\n")
    }

    // MARK: 660 趋势小图数据（纯函数）

    /// 某打点最近 limit 次耗时，旧到新（records 入参为新到旧）。
    static func trendValues(records: [Record], point: Point,
                            limit: Int = 12) -> [Double] {
        Array(records.filter { $0.point == point }
            .prefix(limit).map(\.milliseconds).reversed())
    }

    /// 趋势归一化到 0...1（以最大值计）；空/全零返回等长 0，不造假峰值。
    static func normalizedTrend(_ values: [Double]) -> [Double] {
        guard let peak = values.max(), peak > 0 else {
            return values.map { _ in 0 }
        }
        return values.map { max(0, $0) / peak }
    }

    // MARK: 661 汇总统计（纯函数，只算耗时数字）

    struct Stats: Equatable {
        let count: Int
        let averageMs: Double
        let slowestMs: Double
        let medianMs: Double
        let slowCount: Int
    }

    /// 某打点的次数/平均/最慢/中位/偏慢次数；无记录返回 nil，不造 0。
    static func stats(records: [Record], point: Point) -> Stats? {
        let values = records.filter { $0.point == point }.map(\.milliseconds)
        guard !values.isEmpty else { return nil }
        let sorted = values.sorted()
        let mid = sorted.count / 2
        let median = sorted.count.isMultiple(of: 2)
            ? (sorted[mid - 1] + sorted[mid]) / 2 : sorted[mid]
        return Stats(count: values.count,
                     averageMs: values.reduce(0, +) / Double(values.count),
                     slowestMs: sorted.last ?? 0,
                     medianMs: median,
                     slowCount: values.filter {
                         $0 > slowThresholdMs(for: point)
                     }.count)
    }

    /// 662 全部打点汇总（纯函数）：次数/平均/最慢/中位/偏慢次数，
    /// 偏慢按各打点自己的阈值判；无记录返回 nil，不造 0。
    static func overallStats(records: [Record]) -> Stats? {
        guard !records.isEmpty else { return nil }
        let values = records.map(\.milliseconds)
        let sorted = values.sorted()
        let mid = sorted.count / 2
        let median = sorted.count.isMultiple(of: 2)
            ? (sorted[mid - 1] + sorted[mid]) / 2 : sorted[mid]
        return Stats(count: values.count,
                     averageMs: values.reduce(0, +) / Double(values.count),
                     slowestMs: sorted.last ?? 0,
                     medianMs: median,
                     slowCount: records.filter { isSlow($0) }.count)
    }

    /// 纯函数：把一条记录并入缓冲并封顶（旧的先出），供测试锁定语义。
    static func appending(_ record: Record, to buffer: [Record], limit: Int = maxRecords) -> [Record] {
        var next = buffer + [record]
        if next.count > limit { next.removeFirst(next.count - limit) }
        return next
    }

    private static func finish(_ span: Span, count: Int?) {
        signposter.endInterval(span.point.signpostName, span.state)
        let d = span.start.duration(to: clock.now)
        let ms = Double(d.components.seconds) * 1000
            + Double(d.components.attoseconds) / 1e15
        stateLock.lock()
        records = appending(Record(id: UUID(), point: span.point, milliseconds: ms,
                                   count: count, date: Date()), to: records)
        stateLock.unlock()
        if let count {
            logger.info("\(span.point.rawValue, privacy: .public) \(ms, format: .fixed(precision: 1), privacy: .public)ms count=\(count, privacy: .public)")
        } else {
            logger.info("\(span.point.rawValue, privacy: .public) \(ms, format: .fixed(precision: 1), privacy: .public)ms")
        }
    }

    // MARK: 启动（锚点在 SurveyStore.init 首行，终点在根视图首帧 onAppear；
    // 口径为 store-init→首帧，不含 dyld/pre-main，完整冷启动看 Instruments App Launch）

    private static let stateLock = NSLock()
    private static var launchSpan: Span?
    private static var prewarmStarted = false

    static func anchorLaunch() {
        stateLock.lock(); defer { stateLock.unlock() }
        guard launchSpan == nil else { return }
        launchSpan = begin(.launch)
    }

    static func markFirstFrame() {
        stateLock.lock()
        let span = launchSpan
        launchSpan = nil
        stateLock.unlock()
        span?.end()
    }

    // MARK: 古籍语料/索引后台预热（首帧后 utility 优先级，只跑一次）

    /// 提前建 corpus 并把归一化字段缓存填满，首查不再在主线程逐条 folding。
    /// fieldCache 上限 512（ClassicRetrievalIndex 核心段，658 主改、本批不动），
    /// 故预热封顶 512 条；借道公开 API hitFields("",…) 触发其内部 normalizedFields
    /// 入缓存（空查询 terms 为空、zip 参数仍求值），不新增对 658 文件的改动。
    /// 658 若提供正式 prewarm 入口，替换循环体一行即可。
    static func prewarmClassics() {
        stateLock.lock()
        guard !prewarmStarted else { stateLock.unlock(); return }
        prewarmStarted = true
        stateLock.unlock()
        Task.detached(priority: .utility) {
            let span = KyPerf.begin(.classicsPrewarm)
            let corpus = LocalClassicsResearchView.corpus
            for entry in corpus.prefix(512) {
                _ = ClassicRetrievalIndex.hitFields("", entry: entry)
            }
            span.end(count: min(corpus.count, 512))
        }
    }
}
