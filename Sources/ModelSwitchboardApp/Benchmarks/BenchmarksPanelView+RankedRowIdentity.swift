import SwiftUI
import ModelSwitchboardCore

extension BenchmarksPanelView {
    func rankedRowIdentity(_ row: BenchmarkLatestRow, names: BenchmarkRowNames) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(names.name(row))
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(theme.label)
                .lineLimit(1)
                .truncationMode(.tail)
            if let runtime = names.runtime(row) {
                Text(runtime)
                    .font(.system(size: 10))
                    .foregroundStyle(theme.sub)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
