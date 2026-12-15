import Foundation
import os

/// Build 660 性能观测：只记固定打点名的耗时（ms）与计数，绝不记录姓名、生辰、
/// 检索词、报告标题、文件路径等任何用户内容。打点名是封闭枚举，调用方无法传入自由文本。
/// 查看：Console 按 subsystem=com.kanyu.survey category=perf 过滤；Instruments 用
/// os_signpost 模板看同名区间。无真机数据前不据此做结构拆分（计划 660 口径）。
enum KyPerf {
    enum Point: String {
        case launch = "launch"                       // SurveyStore.init → 根视图首帧
        case paipanBazi = "paipan.bazi"              // 专业工作台八字证据生成
        case paipanZiwei = "paipan.ziwei"            // 专业工作台紫微证据生成
        case paipanQimen = "paipan.qimen"            // 专业工作台奇门双局对照
        case classicsSearch = "classics.search"      // 离线古籍智库检索
        case classicsFusion = "classics.fusion"      // 三术×古籍依据研读
        case classicsPrewarm = "classics.prewarm"    // 语料/索引后台预热
        case reportPDF = "report.pdf"                // 资料报告 PDF 生成
        case reportImage = "report.image"            // 高清长图 PNG 渲染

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

    private static func finish(_ span: Span, count: Int?) {
        signposter.endInterval(span.point.signpostName, span.state)
        let d = span.start.duration(to: clock.now)
        let ms = Double(d.components.seconds) * 1000
            + Double(d.components.attoseconds) / 1e15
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
