import UIKit
import SwiftUI

struct DiscoverEmptyState: View {
    let retry: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "safari")
                .font(.system(size: 38))
                .foregroundStyle(Color.accentColor)
            Text("还没有岗位")
                .font(.title3.weight(.semibold))
            Text("公共 API 每天只放出一小份样本，不是全部岗位；条数少不是加载失败。")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button("重试", action: retry)
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: 280)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color(uiColor: .secondarySystemFill))
                )
                .foregroundStyle(.primary)
                .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .padding(.horizontal, 8)
    }
}
