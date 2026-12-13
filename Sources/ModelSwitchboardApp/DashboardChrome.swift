import SwiftUI

struct DashboardSegmentedTabs<Option: Hashable>: View {
    let options: [Option]
    let label: (Option) -> String
    @Binding var selection: Option
    let theme: DashboardTheme

    @Namespace var tabChipNamespace
    @Environment(\.accessibilityReduceMotion) var reduceMotion

    var body: some View {
        DashboardSegmentedTabsLayout(spacing: 2) {
            ForEach(options, id: \.self) { option in
                tabButton(option)
            }
        }
        .padding(2)
        .background(theme.cellBg, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(theme.panelBorder.opacity(0.8), lineWidth: 1)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Filter")
    }
}

/// Segment layout with equal padding: each tab gets its label's own width
/// plus an equal share of the leftover space, so every selected pill hugs its
/// label the same way. Equal-width segments made short labels float in a wide
/// pill and long ones cramped. When labels do not fit, widths shrink
/// proportionally and the labels scale down (`minimumScaleFactor`).
struct DashboardSegmentedTabsLayout: Layout {
    var spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let ideals = subviews.map { $0.sizeThatFits(.unspecified) }
        let natural = ideals.reduce(0) { $0 + $1.width } + spacing * CGFloat(max(subviews.count - 1, 0))
        return CGSize(width: proposal.width ?? natural, height: ideals.map(\.height).max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let widths = Self.widths(
            ideal: subviews.map { $0.sizeThatFits(.unspecified).width },
            available: bounds.width,
            spacing: spacing
        )
        var x = bounds.minX
        for (subview, width) in zip(subviews, widths) {
            subview.place(
                at: CGPoint(x: x, y: bounds.minY),
                anchor: .topLeading,
                proposal: ProposedViewSize(width: width, height: bounds.height)
            )
            x += width + spacing
        }
    }

    static func widths(ideal: [CGFloat], available: CGFloat, spacing: CGFloat) -> [CGFloat] {
        guard !ideal.isEmpty else { return [] }
        let usable = max(0, available - spacing * CGFloat(ideal.count - 1))
        let total = ideal.reduce(0, +)
        guard total > 0 else { return ideal.map { _ in usable / CGFloat(ideal.count) } }
        if total <= usable {
            let extra = (usable - total) / CGFloat(ideal.count)
            return ideal.map { $0 + extra }
        }
        let scale = usable / total
        return ideal.map { $0 * scale }
    }
}
