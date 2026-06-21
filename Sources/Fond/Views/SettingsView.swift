import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: FundStore

    var body: some View {
        Form {
            Toggle("启动后自动刷新行情", isOn: $store.autoRefresh)
            Slider(value: $store.refreshInterval, in: 1...60, step: 1) {
                Text("刷新频率")
            }
            Text("当前频率：\(Int(store.refreshInterval)) 秒")
                .foregroundStyle(.secondary)
        }
        .padding(24)
        .frame(width: 420)
    }
}
