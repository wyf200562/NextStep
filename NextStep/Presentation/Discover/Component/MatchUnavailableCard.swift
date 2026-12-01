import SwiftUI

struct MatchUnavailableCard: View {
    var body: some View {
        DetailCard {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "sparkles.slash")
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text("匹配暂不可用")
                        .font(.subheadline.weight(.semibold))
                    Text("岗位仍可浏览、导入。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

