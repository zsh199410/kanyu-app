import Foundation
import UIKit
import XLNativeGGUF

struct XL31ModelIdentity:Equatable,Sendable {
    let url:URL; let sha256:String
    init(url:URL,sha256:String){self.url=url.standardizedFileURL;self.sha256=sha256.lowercased()}
}
struct XL31LifecycleSnapshot:Equatable {
    enum Phase:String {case unloaded,loading,ready,generating,cancelling,unloading,failed}
    let phase:Phase;let model:XL31ModelIdentity?;let loads:Int;let unloads:Int;let activeJobs:Int;let rss:UInt64;let error:String?
}
private final class XL31CancelTicket:@unchecked Sendable {
    private let lock=NSLock();private var requested=false
    private let session:XL20NativeSession
    init(_ session:XL20NativeSession){self.session=session}
    var cancelled:Bool{lock.lock();defer{lock.unlock()};return requested}
    func request(){lock.lock();requested=true;lock.unlock();session.cancel()}
}
private final class XL31WarningObserver {
    let token:NSObjectProtocol
    init(_ callback:@escaping ()->Void){
        token=NotificationCenter.default.addObserver(forName:UIApplication.didReceiveMemoryWarningNotification,object:nil,queue:nil){_ in callback()}
    }
    deinit{NotificationCenter.default.removeObserver(token)}
}
actor XL31ModelLifecycle {
    typealias Phase=XL31LifecycleSnapshot.Phase
    private var phase:Phase = .unloaded
    private var identity:XL31ModelIdentity?
    private var session:XL20NativeSession?
    private var ticket:XL31CancelTicket?
    private var loads=0,unloads=0,activeJobs=0
    private var lastError:String?
    private var observer:XL31WarningObserver?
    private var evictAfterJob=false
    private let queue=DispatchQueue(label:"com.kanyu.xuanli.lifecycle",qos:.userInitiated)
    func startMemoryWarnings(){
        guard observer==nil else{return}
        observer=XL31WarningObserver{[weak self] in Task{await self?.memoryWarning()}}
    }
    func snapshot()->XL31LifecycleSnapshot{
        .init(phase:phase,model:identity,loads:loads,unloads:unloads,activeJobs:activeJobs,rss:xl31_current_rss_bytes(),error:lastError)
    }
    private func transition(_ next:Phase){
        phase=next
        print("XL31_D_STATE phase=\(next.rawValue) loads=\(loads) unloads=\(unloads) active=\(activeJobs)")
    }
    private func worker<T>(_ job:@escaping () throws -> T) async throws -> T {
        try await withCheckedThrowingContinuation{ continuation in
            queue.async{do{continuation.resume(returning:try job())}catch{continuation.resume(throwing:error)}}
        }
    }
    private func busy()->XL20NativeError{.init(code:Int32(XL_BUSY))}
    private var idle:Bool{phase == .ready || phase == .unloaded || phase == .failed}
    func load(_ model:XL31ModelIdentity,maximumBudget:UInt64=768*1024*1024,simulatorFixture:Bool=false) async throws{
        guard idle else{throw busy()}
        if phase == .ready && identity == model {
            guard let session,session.budgetBytes <= maximumBudget else{throw XL20NativeError(code:Int32(XL_BUDGET))}
            return
        }
        lastError=nil;activeJobs=1;transition(.loading)
        do{
            if let old=session{
                transition(.unloading);try await worker{try old.unload()}
                session=nil;identity=nil;unloads+=1;transition(.loading)
            }
            let new=try await worker{
                let candidate=try XL20NativeSession()
                #if targetEnvironment(simulator)
                if simulatorFixture{
                    do{try candidate.load(url:model.url,expectedSHA256:model.sha256,maximumBudget:maximumBudget)}
                    catch let e as XL20NativeError where e.code == Int32(XL_BUDGET){
                        guard maximumBudget == 768*1024*1024 else{throw e}
                        try candidate.loadSimulatorFixture(url:model.url,expectedSHA256:model.sha256)
                    }
                }else{try candidate.load(url:model.url,expectedSHA256:model.sha256,maximumBudget:maximumBudget)}
                #else
                guard !simulatorFixture else{throw XL20NativeError(code:Int32(XL_INVALID))}
                try candidate.load(url:model.url,expectedSHA256:model.sha256,maximumBudget:maximumBudget)
                #endif
                return candidate
            }
            session=new;identity=model;loads+=1
        }catch{activeJobs=0;lastError=String(describing:error);transition(.failed);throw error}
        activeJobs=0;transition(.ready)
        if evictAfterJob{evictAfterJob=false;try await unload()}
    }
    func unload() async throws{
        guard idle else{throw busy()}
        guard let old=session else{identity=nil;lastError=nil;evictAfterJob=false;transition(.unloaded);return}
        activeJobs=1;transition(.unloading)
        do{try await worker{try old.unload()}}
        catch{activeJobs=0;lastError=String(describing:error);transition(.failed);throw error}
        session=nil;identity=nil;unloads+=1;lastError=nil;activeJobs=0;evictAfterJob=false;transition(.unloaded)
    }
    func generate(prompt:String,limit:Int32=32,firstToken:(()->Void)?=nil) async throws -> XL20NativeReceipt{
        guard phase == .ready,let current=session else{throw idle ? XL20NativeError(code:Int32(XL_LOAD)) : busy()}
        let control=XL31CancelTicket(current)
        ticket=control;activeJobs=1;lastError=nil;transition(.generating)
        let result:XL20NativeReceipt
        do{
            result=try await withTaskCancellationHandler(operation:{
                try await worker{try current.generate(prompt:prompt,limit:limit,firstToken:firstToken,shouldCancel:{control.cancelled})}
            },onCancel:{control.request()})
            if control.cancelled{throw XL20NativeError(code:Int32(XL_CANCELLED))}
        }catch{
            ticket=nil;activeJobs=0;lastError=String(describing:error);transition(.ready)
            if evictAfterJob{evictAfterJob=false;try await unload()}
            throw error
        }
        ticket=nil;activeJobs=0;transition(.ready)
        if evictAfterJob{evictAfterJob=false;try await unload()}
        return result
    }
    @discardableResult func cancelGeneration()->Bool{
        guard (phase == .generating || phase == .cancelling),let ticket else{return false}
        transition(.cancelling);ticket.request();return true
    }
    func memoryWarning() async{
        if !idle{evictAfterJob=true;return}
        do{try await unload()}catch{lastError=String(describing:error)}
    }
}
