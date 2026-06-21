import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: FundStore

    var body: some View {
        NavigationSplitView {
            SidebarView()
                .frame(minWidth: 320)
                .navigationSplitViewColumnWidth(min: 320, ideal: 340, max: 420)
        } detail: {
            DetailView()
        }
        .toolbar {
            ToolbarItemGroup {
                Button {
                    Task { await store.refreshRealtime() }
                } label: {
                    Label("刷新行情", systemImage: "arrow.clockwise")
                }
                .help("刷新实时行情")

                Button {
                    Task { await store.refreshHoldings() }
                } label: {
                    Label("获取持仓", systemImage: "square.and.arrow.down")
                }
                .help("从天天基金获取当前基金持仓")
            }
        }
    }
}
