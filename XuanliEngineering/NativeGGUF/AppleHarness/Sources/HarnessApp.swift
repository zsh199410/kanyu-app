import SwiftUI
@main struct XLNativeHarnessApp: App {
    private let lifecycle = XL31ModelLifecycle()
    var body: some Scene {
        WindowGroup {
            VStack(spacing: 12) {
                Text("玄理阁 · GGUF原生验证").font(.headline)
                Text("独立测试目标，不是正式 App。权重仅由测试 bundle 提供。")
            }.padding().task { await lifecycle.startMemoryWarnings() }
        }
    }
}
