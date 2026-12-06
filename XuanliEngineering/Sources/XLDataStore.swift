import Foundation

enum XLDataError: Error, LocalizedError {
    case invalidRecord, corrupt, capacity, unknownOwner
    var errorDescription: String? {
        switch self {
        case .invalidRecord: return "资料格式或长度不合规"
        case .corrupt: return "本地资料损坏，已停止读写"
        case .capacity: return "本地资料超过容量限制，请先整理"
        case .unknownOwner: return "档案不存在"
        }
    }
}

struct XLProfile: Codable, Identifiable, Equatable {
    let id: UUID
    let name: String
}

struct XLHistoryRecord: Codable, Identifiable, Equatable {
    let id: UUID
    let owner: UUID
    let createdAt: Date
    let question: String
    let answer: String
    let provider: String
    let sourceIDs: [String]
}

// One actor instance per application. No implicit writes during inference.
actor XLDataStore {
    private let root: URL
    private let fm = FileManager.default
    private let maxFile = 16 * 1024 * 1024
    init(root: URL) { self.root = root }

    private func read<T: Decodable>(_ type: T.Type, from url: URL, empty: @autoclosure () -> T) throws -> T {
        guard fm.fileExists(atPath: url.path) else { return empty() }
        let v = try url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey])
        guard v.isRegularFile == true, v.isSymbolicLink != true, let size = v.fileSize, size <= maxFile else { throw XLDataError.corrupt }
        do { return try JSONDecoder().decode(type, from: Data(contentsOf: url)) }
        catch { throw XLDataError.corrupt }
    }

    private func write<T: Encodable>(_ value: T, to url: URL) throws {
        let data = try JSONEncoder().encode(value)
        guard data.count <= maxFile else { throw XLDataError.capacity }
        try fm.createDirectory(at: root, withIntermediateDirectories: true)
        #if os(iOS)
        var folder = root
        var values = URLResourceValues(); values.isExcludedFromBackup = true
        try folder.setResourceValues(values)
        try data.write(to: url, options: [.atomic, .completeFileProtection])
        #else
        try data.write(to: url, options: .atomic)
        #endif
    }

    private var profileURL: URL { root.appendingPathComponent("profiles.json") }
    private var libraryURL: URL { root.appendingPathComponent("library.json") }
    private func historyURL(_ owner: UUID) -> URL { root.appendingPathComponent("history-" + owner.uuidString + ".json") }

    func profiles() throws -> [XLProfile] {
        let rows = try read([XLProfile].self, from: profileURL, empty: [])
        guard rows.count <= 100, Set(rows.map(\.id)).count == rows.count,
              rows.allSatisfy({ !$0.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && $0.name.utf8.count <= 120 }) else { throw XLDataError.corrupt }
        return rows
    }

    func createProfile(name: String) throws -> XLProfile {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, name.utf8.count <= 120 else { throw XLDataError.invalidRecord }
        var rows = try profiles(); guard rows.count < 100 else { throw XLDataError.capacity }
        let row = XLProfile(id: UUID(), name: name)
        rows.append(row); try write(rows, to: profileURL); return row
    }

    private func requireOwner(_ owner: UUID) throws {
        guard try profiles().contains(where: { $0.id == owner }) else { throw XLDataError.unknownOwner }
    }

    private func valid(_ record: XLHistoryRecord, owner: UUID) -> Bool {
        record.owner == owner && !record.question.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && record.question.utf8.count <= 4000 &&
        !record.answer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && record.answer.utf8.count <= 65536 &&
        ["system", "https"].contains(record.provider) && record.sourceIDs.count <= 4 && record.sourceIDs.allSatisfy { !$0.isEmpty && $0.utf8.count <= 120 }
    }

    func history(owner: UUID) throws -> [XLHistoryRecord] {
        try requireOwner(owner)
        let rows = try read([XLHistoryRecord].self, from: historyURL(owner), empty: [])
        guard rows.count <= 100, Set(rows.map(\.id)).count == rows.count,
              rows.allSatisfy({ valid($0, owner: owner) }) else { throw XLDataError.corrupt }
        return rows
    }

    func append(_ record: XLHistoryRecord, owner: UUID) throws {
        guard valid(record, owner: owner) else { throw XLDataError.invalidRecord }
        var rows = try history(owner: owner)
        guard !rows.contains(where: { $0.id == record.id }) else { throw XLDataError.invalidRecord }
        guard rows.count < 100 else { throw XLDataError.capacity }
        rows.insert(record, at: 0); try write(rows, to: historyURL(owner))
    }

    func removeRecord(id: UUID, owner: UUID) throws {
        var rows = try history(owner: owner)
        rows.removeAll { $0.id == id }; try write(rows, to: historyURL(owner))
    }

    func clearHistory(owner: UUID) throws {
        try requireOwner(owner)
        let url = historyURL(owner)
        if fm.fileExists(atPath: url.path) { try fm.removeItem(at: url) }
    }

    private func validateLibrary(_ rows: [XLSource]) throws {
        guard rows.count <= 2000, Set(rows.map(\.id)).count == rows.count,
              rows.allSatisfy({ !$0.id.isEmpty && $0.id.utf8.count <= 120 && !$0.title.isEmpty && $0.title.utf8.count <= 480 && !$0.excerpt.isEmpty && $0.excerpt.utf8.count <= 8000 }) else { throw XLDataError.invalidRecord }
    }

    func library() throws -> [XLSource] {
        let rows = try read([XLSource].self, from: libraryURL, empty: [])
        try validateLibrary(rows); return rows
    }

    // Import a user-approved, rights-cleared JSON array. No automatic network ingestion.
    func replaceLibrary(data: Data) throws -> Int {
        guard data.count <= maxFile else { throw XLDataError.capacity }
        let rows = try JSONDecoder().decode([XLSource].self, from: data)
        try validateLibrary(rows); try write(rows, to: libraryURL); return rows.count
    }

    func searchLibrary(query: String) throws -> [XLSource] {
        guard query.utf8.count <= 4000 else { throw XLDataError.invalidRecord }
        return XLKnowledgeIndex(entries: try library()).search(query, limit: 4)
    }

    func clearLibrary() throws {
        if fm.fileExists(atPath: libraryURL.path) { try fm.removeItem(at: libraryURL) }
    }
}

 
// Formal-page birth inputs use the same actor and owner registry. A separate
// per-owner record keeps the existing profile/history format backwards compatible.
struct XL22Birth: Codable, Equatable {
    let owner: UUID
    let clock: Date
    let gender: String
    let longitude: Double?
    var valid: Bool {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 28800)!
        let year = calendar.component(.year, from: clock)
        return clock.timeIntervalSince1970.isFinite && (1901...2098).contains(year)
            && ["M","F"].contains(gender)
            && (longitude.map { $0.isFinite && (-180...180).contains($0) } ?? true)
    }
}
extension XLDataStore {
    private func birthURL(_ owner: UUID) -> URL { root.appendingPathComponent("birth-" + owner.uuidString + ".json") }
    func birth(owner: UUID) throws -> XL22Birth? {
        try requireOwner(owner)
        let row = try read(Optional<XL22Birth>.self, from: birthURL(owner), empty: nil)
        if let row, row.owner != owner || !row.valid { throw XLDataError.corrupt }
        return row
    }
    func saveBirth(_ row: XL22Birth, owner: UUID) throws {
        try requireOwner(owner)
        guard row.owner == owner, row.valid else { throw XLDataError.invalidRecord }
        _ = try birth(owner: owner)
        try write(row, to: birthURL(owner))
    }
}

 
struct XL22QimenInput:Codable,Equatable {
    let owner:UUID
    let clock:Date
    let longitude:Double?
    let method:String
    let jigong:String
    let angan:Bool
    var valid:Bool {
        var cal=Calendar(identifier:.gregorian);cal.timeZone=TimeZone(secondsFromGMT:28800)!
        return clock.timeIntervalSince1970.isFinite && (1901...2098).contains(cal.component(.year,from:clock))
            && (longitude.map{$0.isFinite && (-180...180).contains($0)} ?? true)
            && ["chaibu","zhiyun","rijia"].contains(method)
            && ["kun2","gen8","yanggen_yinkun","yangkun_yingen"].contains(jigong)
    }
}
extension XLDataStore {
    private func qimenURL(_ owner:UUID)->URL {root.appendingPathComponent("qimen-"+owner.uuidString+".json")}
    func qimenInput(owner:UUID)throws->XL22QimenInput?{
        try requireOwner(owner)
        let row=try read(Optional<XL22QimenInput>.self,from:qimenURL(owner),empty:nil)
        if let row,row.owner != owner || !row.valid {throw XLDataError.corrupt}
        return row
    }
    func saveQimen(_ row:XL22QimenInput,owner:UUID)throws{
        try requireOwner(owner);guard row.owner==owner,row.valid else{throw XLDataError.invalidRecord}
        _=try qimenInput(owner:owner);try write(row,to:qimenURL(owner))
    }
}


// Raw survey parameters, not invented sensor samples or stored forecast claims.
struct XL22KanyuInput:Codable,Equatable {
    let owner:UUID
    let year:Int
    let mode:String
    let heading:Double
    let correction:Double?
    let latitude:Double?
    let longitude:Double?
    let epoch:Double?
    var valid:Bool{
        guard (1864...2098).contains(year),heading.isFinite,(0..<360).contains(heading) else{return false}
        switch mode{
        case "true_manual":return correction==nil && latitude==nil && longitude==nil && epoch==nil
        case "magnetic_manual":return correction.map{$0.isFinite && (-180...180).contains($0)}==true && latitude==nil && longitude==nil && epoch==nil
        case "magnetic_wmm":return correction==nil && latitude.map{$0.isFinite && (-90...90).contains($0)}==true && longitude.map{$0.isFinite && (-180...180).contains($0)}==true && epoch.map{$0.isFinite && (2025...2030).contains($0)}==true
        default:return false
        }
    }
}
extension XLDataStore {
    private func kanyuURL(_ owner:UUID)->URL {root.appendingPathComponent("kanyu-"+owner.uuidString+".json")}
    func kanyuInput(owner:UUID)throws->XL22KanyuInput?{
        try requireOwner(owner)
        let row=try read(Optional<XL22KanyuInput>.self,from:kanyuURL(owner),empty:nil)
        if let row,row.owner != owner || !row.valid{throw XLDataError.corrupt}
        return row
    }
    func saveKanyu(_ row:XL22KanyuInput,owner:UUID)throws{
        try requireOwner(owner);guard row.owner==owner,row.valid else{throw XLDataError.invalidRecord}
        _=try kanyuInput(owner:owner);try write(row,to:kanyuURL(owner))
    }
}


// Local, explicitly saved survey and question records. Inputs bind each record
// to the precise calculated chart; owner identity is verified by the same actor.
struct XL22FloorMark:Codable,Equatable,Identifiable {
    let id:UUID
    let x:Double
    let y:Double
    let room:String
    let palace:String
    static let rooms=["大门","客厅","卧室","厨房","书房","办公位","收银台","庭院"]
    var valid:Bool{
        x.isFinite && y.isFinite && (0...1).contains(x) && (0...1).contains(y)
        && Self.rooms.contains(room) && FengshuiEngine.displayPalaces.contains(palace)
    }
}
struct XL22FloorPlan:Codable,Equatable {
    let owner:UUID
    let input:XL22KanyuInput
    let scene:String
    let image:Data?
    let marks:[XL22FloorMark]
    let updated:Date
    var orientation:XL22FloorOrientationState? = nil
    static let scenes=["住宅","办公室","商铺","庭院"]
    var valid:Bool{
        owner==input.owner && input.valid && Self.scenes.contains(scene)
        && updated.timeIntervalSince1970.isFinite
        && (orientation.map{$0.valid} ?? true)
        && marks.count<=30 && Set(marks.map(\.id)).count==marks.count
        && marks.allSatisfy{$0.valid}
        && (image.map{!$0.isEmpty && $0.count<=8*1024*1024} ?? marks.isEmpty)
    }
}
struct XL22QimenCase:Codable,Equatable {
    let owner:UUID
    let input:XL22QimenInput
    let topic:String
    let question:String
    let observation:String
    let palace:Int
    let updated:Date
    static let topics=["事项梳理","出行","工作","合作","学习","其他"]
    var valid:Bool{
        owner==input.owner && input.valid && Self.topics.contains(topic)
        && (1...9).contains(palace)
        && !question.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty
        && question.utf8.count<=4000 && observation.utf8.count<=8000
        && updated.timeIntervalSince1970.isFinite
    }
}
extension XLDataStore {
    private func floorURL(_ owner:UUID)->URL{root.appendingPathComponent("floorplan-"+owner.uuidString+".json")}
    func floorPlan(owner:UUID)throws->XL22FloorPlan?{
        try requireOwner(owner)
        let row=try read(Optional<XL22FloorPlan>.self,from:floorURL(owner),empty:nil)
        if let row,row.owner != owner || !row.valid{throw XLDataError.corrupt}
        return row
    }
    func saveFloorPlan(_ row:XL22FloorPlan,owner:UUID)throws{
        try requireOwner(owner)
        guard row.owner==owner,row.valid,try kanyuInput(owner:owner)==row.input else{throw XLDataError.invalidRecord}
        _=try floorPlan(owner:owner)
        try write(row,to:floorURL(owner))
    }
    func removeFloorPlan(owner:UUID)throws{
        try requireOwner(owner)
        let url=floorURL(owner)
        if fm.fileExists(atPath:url.path){try fm.removeItem(at:url)}
    }
    private func qimenCaseURL(_ owner:UUID)->URL{root.appendingPathComponent("qimen-case-"+owner.uuidString+".json")}
    func qimenCase(owner:UUID)throws->XL22QimenCase?{
        try requireOwner(owner)
        let row=try read(Optional<XL22QimenCase>.self,from:qimenCaseURL(owner),empty:nil)
        if let row,row.owner != owner || !row.valid{throw XLDataError.corrupt}
        return row
    }
    func saveQimenCase(_ row:XL22QimenCase,owner:UUID)throws{
        try requireOwner(owner)
        guard row.owner==owner,row.valid,try qimenInput(owner:owner)==row.input else{throw XLDataError.invalidRecord}
        _=try qimenCase(owner:owner)
        try write(row,to:qimenCaseURL(owner))
    }
    func removeQimenCase(owner:UUID)throws{
        try requireOwner(owner)
        let url=qimenCaseURL(owner)
        if fm.fileExists(atPath:url.path){try fm.removeItem(at:url)}
    }
}


// User-confirmed visible landmarks only; no photos, identity matching or traits.
extension XLDataStore {
    private func observationURL(_ owner:UUID)->URL{root.appendingPathComponent("observations-"+owner.uuidString+".json")}
    func observations(owner:UUID)throws->[XL31Observation]{
        try requireOwner(owner)
        let rows=try read([XL31Observation].self,from:observationURL(owner),empty:[])
        guard rows.count<=100,Set(rows.map(\.id)).count==rows.count,
              rows.allSatisfy({$0.owner==owner && $0.valid}) else{throw XLDataError.corrupt}
        return rows
    }
    func saveObservation(_ row:XL31Observation,owner:UUID)throws{
        guard row.owner==owner,row.valid else{throw XLDataError.invalidRecord}
        var rows=try observations(owner:owner)
        guard rows.count<100,!rows.contains(where:{$0.id==row.id}) else{throw XLDataError.capacity}
        rows.insert(row,at:0);try write(rows,to:observationURL(owner))
    }
    func removeObservation(_ id:UUID,owner:UUID)throws{
        var rows=try observations(owner:owner)
        rows.removeAll{$0.id==id};try write(rows,to:observationURL(owner))
    }
}

struct XL22FloorOrientationState:Codable,Equatable{
    let northBearing:Double
    let centerX:Double
    let centerY:Double
    let confirmed:Bool
    var valid:Bool{
        northBearing.isFinite && (0..<360).contains(northBearing)
        && centerX.isFinite && (0...1).contains(centerX)
        && centerY.isFinite && (0...1).contains(centerY)
    }
}
