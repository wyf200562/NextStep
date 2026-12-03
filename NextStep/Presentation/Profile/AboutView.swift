import os
import SwiftData
import SwiftUI


/// The pushed 关于 page: version, Remotive data-source attribution, and the project link.
struct AboutView: View {
    var body: some View {
        List {
            Section("版本") {
                LabeledContent("版本号", value: AppInfo.version)
                LabeledContent("构建号", value: AppInfo.build)
            }

            Section("数据来源与合规") {
                Text("岗位数据来自 Remotive 公共 API。岗位标题、公司与描述版权归原发布方所有。")
                Text("岗位卡片和详情中的来源链接会回到 Remotive 或原始发布页面；NextStep 不在仓库或演示数据集中复制真实 JD 全文。")
                Link(destination: AppInfo.remotiveURL) {
                    Label("访问 Remotive", systemImage: "safari")
                }
            }

            Section("开源链接") {
                Link(destination: AppInfo.githubURL) {
                    Label("GitHub", systemImage: "link")
                }
                .accessibilityLabel("在 GitHub 上查看 NextStep")
            }

            #if DEBUG
            DebugDemoDataSection()
            #endif
        }
        .navigationTitle("关于")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    guard let container = try? AppContainer.makeInMemory() else {
        return AnyView(Text("预览容器创建失败"))
    }
    return NavigationStack {
        AboutView()
    }
    .environment(container)
    .modelContainer(container.modelContainer)
}
