import SwiftUI

struct ProfileGateCard: View {
    let onOpenProfile: () -> Void

    var body: some View {
        DetailCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 10) {
                    Image(systemName: "person.crop.circle.badge.questionmark")
                        .font(.title3)
                        .foregroundStyle(Color.accentColor)
                        .accessibilityHidden(true)
                    Text("画像还差一点")
                        .font(.headline)
                }

                Text("至少填写目标方向和 3 个技能后显示匹配分。岗位信息仍然可以先看。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                VStack(alignment: .leading, spacing: 7) {
                    Text("还需要满足")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    condition("目标方向：至少 1 个")
                    condition("技能：至少 3 个")
                }

                Button(action: onOpenProfile) {
                    Text("去完善画像")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .fill(Color.accentColor)
                        )
                        .foregroundStyle(Color.white)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func condition(_ text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "circle.dashed")
                .font(.caption)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            Text(text)
                .font(.subheadline)
        }
    }
}

