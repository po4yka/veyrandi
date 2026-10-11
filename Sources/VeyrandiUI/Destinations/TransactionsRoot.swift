#if os(iOS)
    import SwiftUI

    /// The Transactions root. It shows the empty state until the Transactions feature exists. Its Search item
    /// presents the native search field. The system supplies Close in compact chrome and on iPhone;
    /// RootChrome supplies it in regular iPad chrome.
    ///
    /// While the search is presented, the root states that there are no transactions to search yet. So the system
    /// search placeholder, which is not in the package catalog, never shows. This state is `refusal-only`: it
    /// provides no result.
    ///
    /// The field is not minimized into the toolbar (`searchToolbarBehavior(.minimize)`). The close control of the
    /// minimized field leaves `isSearching`, the `isPresented` binding, and the focus state true. Then the root
    /// cannot return to its empty state.
    struct TransactionsRoot: View {
        @State private var query = ""
        @State private var isSearchPresented = false

        var body: some View {
            content
                .rootChrome(for: .transactions, search: $isSearchPresented)
                .searchable(
                    text: $query,
                    isPresented: $isSearchPresented,
                    placement: .navigationBarDrawer(displayMode: .automatic),
                    prompt: Text.shell("Search")
                )
                .searchPresentationToolbarBehavior(.avoidHidingContent)
        }

        @ViewBuilder private var content: some View {
            if isSearchPresented {
                ContentUnavailableView {
                    Label {
                        Text.shell("No transactions to search yet")
                            .accessibilityIdentifier("shell.search.empty")
                    } icon: {
                        Image(systemName: "magnifyingglass")
                    }
                }
            } else {
                RootEmptyState(destination: .transactions)
            }
        }
    }
#endif
