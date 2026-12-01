import SwiftUI

struct SourceBadge: View {
    let method: JobIntakeMethod

    private var color: Color {
        method == .remotive ? .secondary : .accentColor
    }

    var body: some View {
        Text(method.displayName)
            .font(.caption2.weight(.bold))
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Capsule().fill(color.opacity(0.13)))
            .foregroundStyle(color)
    }
}

