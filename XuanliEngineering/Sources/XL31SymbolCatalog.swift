import Foundation

// Runtime lookup, never a release approval. Engine keys are exact and namespaced.
// No raster may be loaded via this catalog until separate review and binding.
struct XL31SymbolCatalog {
    enum Group:String,CaseIterable {
        case zodiac,solar_terms,ten_gods,ziwei_main_stars,qimen_doors,qimen_nine_stars,qimen_eight_gods,ziwei_auxiliary_stars
        var expected:Int {
            switch self {
            case .zodiac:return 12
            case .solar_terms:return 24
            case .ten_gods:return 10
            case .ziwei_main_stars,.ziwei_auxiliary_stars:return 14
            case .qimen_doors,.qimen_eight_gods:return 8
            case .qimen_nine_stars:return 9
            }
        }
    }
    struct Entry:Decodable,Equatable {
        let engine_key:String
        let route_id:String?
        let label:String?
        let animal:String?
        let render:String?
        var displayText:String { label ?? animal ?? engine_key }
    }
    private struct Routes:Decodable {
        struct Route:Decodable {let id:String;let mode:String}
        let routes:[Route]
    }
    enum ContractError:Error {case invalid,missing}
    private let index:[Group:[String:Entry]]
    init(symbols:Data,routes:Data)throws {
        let doc=try JSONDecoder().decode([String:[Entry]].self,from:Self.groupsOnly(symbols))
        let rr=try JSONDecoder().decode(Routes.self,from:routes).routes
        var modes=[String:String]()
        for row in rr {
            guard modes.updateValue(row.mode,forKey:row.id)==nil else {throw ContractError.invalid}
        }
        var map=[Group:[String:Entry]]()
        for group in Group.allCases {
            guard let entries=doc[group.rawValue],entries.count==group.expected else {throw ContractError.invalid}
            var keys=[String:Entry]()
            for e in entries {
                guard !e.engine_key.isEmpty,keys.updateValue(e,forKey:e.engine_key)==nil else {throw ContractError.invalid}
                if let id=e.route_id {
                    guard let mode=modes[id],["raster_candidate","native_candidate"].contains(mode) else {throw ContractError.invalid}
                } else {
                    guard e.render=="native_text" else {throw ContractError.invalid}
                }
            }
            map[group]=keys
        }
        self.index=map
    }
    private static func groupsOnly(_ data:Data)throws->Data {
        guard let root=try JSONSerialization.jsonObject(with:data) as? [String:Any] else {throw ContractError.invalid}
        let keys=Set(Group.allCases.map(\.rawValue))
        return try JSONSerialization.data(withJSONObject:root.filter{keys.contains($0.key)})
    }
    static func load(bundle:Bundle = .main)throws->Self {
        guard let s=bundle.url(forResource:"symbol-routing",withExtension:"json"),
              let r=bundle.url(forResource:"runtime-routes",withExtension:"json") else {throw ContractError.missing}
        return try Self(symbols:Data(contentsOf:s),routes:Data(contentsOf:r))
    }
    func resolve(_ group:Group,engineKey:String)->Entry? {index[group]?[engineKey]}
    // Text is the only renderable output while raster routes are not approved.
    func safeText(_ group:Group,engineKey:String)->String? {resolve(group,engineKey:engineKey)?.displayText}
}
