import SwiftUI
import ModelSwitchboardCore

extension HelpView {
    func section(title: String, bullets: [String]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.caption.bold())
                .foregroundStyle(theme.faint)
            ForEach(bullets, id: \.self) { bullet in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("•")
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(theme.faint)
                    // LocalizedStringKey renders the copy's inline `code` spans
                    // as monospaced runs instead of literal backticks.
                    Text(LocalizedStringKey(bullet))
                        .font(.footnote)
                        .foregroundStyle(theme.label)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}
