import UIKit
import SwiftUI

struct CompanyInitials: View {
    let name: String

    private var initials: String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "?" : String(trimmed.prefix(2)).uppercased()
    }

    var body: some View {
        Text(initials)
            .font(.caption.weight(.bold))
            .frame(width: 34, height: 34)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(Color(uiColor: .tertiarySystemFill))
            )
            .foregroundStyle(.secondary)
    }
}
