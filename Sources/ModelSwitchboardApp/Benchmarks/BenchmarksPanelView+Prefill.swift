import SwiftUI
import ModelSwitchboardCore

extension BenchmarksPanelView {
    func prefillSection(_ cases: [BenchmarkPrefillCase]) -> some View {
        let maxResponseMS = max(cases.compactMap(\.totalMS).max() ?? 1, 1)

        return VStack(alignment: .leading, spacing: 0) {
            Text("RESPONSE TIME BY CONTEXT")
                .font(.system(size: 10, weight: .semibold))
                .kerning(0.8)
                .foregroundStyle(theme.faint)
                .padding(EdgeInsets(top: 0, leading: 4, bottom: 4, trailing: 4))

            ForEach(Array(cases.enumerated()), id: \.offset) { _, benchCase in
                prefillRow(benchCase, maxResponseMS: maxResponseMS)
            }
        }
        .padding(EdgeInsets(top: 0, leading: 10, bottom: 8, trailing: 10))
    }
}
