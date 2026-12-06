import Foundation

/// Local retrieval is deliberately independent of a model or GPU.
/// Rules below are engineering-authored constraints, not ancient quotations.
/// Only the already-reviewed seed can enter the citation set.
enum XL33LocalRAG {
    enum Domain:String{
        case bazi="八字", ziwei="紫微", qimen="奇门", kanyu="堪舆", general="综合"
        static func identify(_ title:String)->Self{
            if title.contains("紫微"){return .ziwei}
            if title.contains("奇门"){return .qimen}
            if title.contains("堪舆") || title.contains("风水") || title.contains("户型"){return .kanyu}
            if title.contains("八字") || title.contains("命理"){return .bazi}
            return .general
        }
        var rules:[String]{
            switch self{
            case .bazi:return ["沿用已输入四柱、日主及实际月令；不得重排或补造时柱。","身强弱和调候沿用确定性引擎的明确依据，五行占比不是身强弱评分。"]
            case .ziwei:return ["按实际宫位、星曜及四化记录解释，不把未提供的星曜填入其他宫。","三方四正须有相应宫位资料；缺项明确说明。"]
            case .qimen:return ["保留实际起局时间、方法及选定宫位；不代填用户事项与观察。","值符、值使、星门神干只读取实际盘面，不保证事项成败。"]
            case .kanyu:return ["沿用已确认坐向、元运、户型标记和定向方法；北向未确认时不得推断房间宫位。","没有比例尺不得推断实际长度或面积。"]
            case .general:return ["区分各术输入、来源和流派口径；缺项不补造，不跨命主拼接。"]
            }
        }
    }
    struct Receipt {
        let domain:Domain
        let sources:[XLSource]
        let rules:[String]
        let prompt:String
        let citationPlan:XL31CitationGuard.Plan?
    }
    static func prepare(question:String,chart:String,title:String)throws->Receipt{
        let q=question.trimmingCharacters(in:.whitespacesAndNewlines)
        guard !q.isEmpty,q.utf8.count<=4000,chart.utf8.count<=12000 else{throw XLServiceError.invalidInput}
        let domain=Domain.identify(title)
        var plan:XL31CitationGuard.Plan?
        do{plan=try XL31CitationGuard.prepare(question:q,chart:chart)}
        catch XL31CitationError.noSource{plan=nil}
        let sources=plan?.sources ?? []
        let common=["只依据当前命主真实排盘，不生成现实事件保证或医疗、投资、法律结论。","没有匹配的已审核原文时，不引用古籍或伪造出处。"]
        let rules=common+domain.rules
        let body=try XLPrompt.build(question:q,chart:chart,sources:sources)
        let sourceNotice=sources.isEmpty ? "本次没有匹配的已审核原文。不得生成古籍引用。":"只允许逐字引用本次检索的原文及其来源ID。"
        let prompt=[XLPrompt.instruction,"领域："+domain.rawValue,"工程解读规则（不是古籍引用）：",rules.joined(separator:"\n"),sourceNotice,body].joined(separator:"\n")
        return Receipt(domain:domain,sources:sources,rules:rules,prompt:prompt,citationPlan:plan)
    }
}
