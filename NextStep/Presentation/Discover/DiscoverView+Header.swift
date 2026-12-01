import SwiftUI

/// The sample-mode header: what this batch is, how many of each kind, and where it came from.
///
/// A member of `DiscoverView`, not a type of its own: every number on it is the screen's view
/// model. The cards that do stand on their own are in `Component/`.
extension DiscoverView {
    var sampleHeader: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("样本模式")
                    .font(.caption2.weight(.bold))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Color.accentColor.opacity(0.12)))
                    .foregroundStyle(Color.accentColor)
                Spacer()
                Text(viewModel.sampleDateText)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text("Discover")
                    .font(.system(size: 36, weight: .bold))
                Text("今天的 Remotive 样本，和你手动粘贴的岗位。")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top, spacing: 26) {
                    count(viewModel.remotiveCount, label: "Remotive 样本")
                    count(viewModel.remotiveInternshipCount, label: "其中实习")
                    count(viewModel.manualCount, label: "手动导入")
                }
                Text("公共 API 每天只放出一小份样本，不是全部岗位；条数少不是加载失败。")
                    .font(.footnote)
                    .opacity(0.72)
                if let summary = viewModel.lastRefreshSummary {
                    Text(summary)
                        .font(.caption2.weight(.semibold))
                        .opacity(0.72)
                }
                Text("数据来源 Remotive · \(viewModel.lastRefreshText) · 岗位回链原站")
                    .font(.caption2)
                    .opacity(0.55)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color(red: 0.11, green: 0.11, blue: 0.12))
            )
            .foregroundStyle(Color.white)
        }
    }

    private func count(_ value: Int, label: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text("\(value)")
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .monospacedDigit()
            Text(label)
                .font(.caption2)
                .opacity(0.6)
        }
    }
}
