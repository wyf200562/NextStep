import UIKit
import SwiftUI

struct FilteredEmptyState: View {
    let sampleCount: Int
    let totalCount: Int
    let showAll: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            Text("今天的样本里没有实习")
                .font(.headline)
            Text("Remotive 公共 API 每天只放出一小份样本，今天 \(sampleCount) 条里 0 条实习。这不是加载失败。")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button(action: showAll) {
                Text("查看全部 \(totalCount) 条岗位")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 11)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Color(uiColor: .secondarySystemFill))
                    )
                    .foregroundStyle(.primary)
            }
            .buttonStyle(.plain)
            Text("手动导入的岗位会出现在这里；也可以点右上角的 ＋ 粘贴一份 JD。明天会有新样本。")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .padding(.horizontal, 8)
    }
}
