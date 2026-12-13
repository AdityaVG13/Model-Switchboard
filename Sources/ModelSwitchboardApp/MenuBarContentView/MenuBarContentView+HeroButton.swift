import SwiftUI

extension MenuBarContentView {
    var reopenButton: some View {
        HeroActionButton(
            title: "Reopen Last Active", theme: theme,
            disabled: store.pendingGlobalActions.contains(.reopenLastActive)
                || store.pendingGlobalActions.contains(.stopAll)
        ) {
            Task { await store.reopenLastActive() }
        }
    }
}
