import SwiftUI

// Native glass chrome for comparison with the HTML mockups: a tab bar, a toolbar menu,
// a large-title list that scrolls under the toolbar, medium and large sheets, and
// hard-edged stripes behind the tab bar that show the lensing at the glass edges.
// The tabs are the Veyrandi tab set, so the mockup tab bar compares one to one.
@main
struct ChromeProbeApp: App {
    var body: some Scene { WindowGroup { RootView() } }
}

struct RootView: View {
    var body: some View {
        TabView {
            Tab("Overview", systemImage: "square.grid.2x2") { ListPage() }
            Tab("Transactions", systemImage: "list.bullet.rectangle") { StripesPage() }
            Tab("Planning", systemImage: "calendar.badge.clock") { Text("Planning") }
            Tab("Capital", systemImage: "building.columns") { Text("Capital") }
            Tab("Analytics", systemImage: "chart.bar.xaxis") { Text("Analytics") }
        }
    }
}

struct ListPage: View {
    @State private var medium = false
    @State private var large = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button("Medium sheet") { medium = true }
                    Button("Large sheet") { large = true }
                }
                ForEach(0..<60, id: \.self) { index in
                    Text("Row \(index)")
                }
            }
            .navigationTitle("Overview")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button("Hide amounts", systemImage: "eye") {}
                        Button("Edit order", systemImage: "arrow.up.arrow.down") {}
                        Button("Settings", systemImage: "gear") {}
                        Button("Delete", systemImage: "trash", role: .destructive) {}
                    } label: {
                        Image(systemName: "ellipsis")
                    }
                    .accessibilityLabel("More")
                }
            }
            .sheet(isPresented: $medium) {
                NavigationStack {
                    List { Text("Medium") }
                        .navigationTitle("Sheet")
                        .navigationBarTitleDisplayMode(.inline)
                }
                .presentationDetents([.medium])
            }
            .sheet(isPresented: $large) {
                NavigationStack {
                    List { Text("Large") }
                        .navigationTitle("Sheet")
                        .navigationBarTitleDisplayMode(.inline)
                }
            }
        }
    }
}

struct StripesPage: View {
    private let colors: [Color] = [.black, .white, .red, .white, .blue, .white]

    var body: some View {
        GeometryReader { proxy in
            VStack(spacing: 0) {
                ForEach(0..<48, id: \.self) { index in
                    colors[index % colors.count]
                        .frame(height: proxy.size.height / 48)
                }
            }
        }
        .ignoresSafeArea()
    }
}
