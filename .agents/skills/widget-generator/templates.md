# Widget Code Templates

Production-ready Swift templates for WidgetKit widgets. All code targets iOS 17+ and uses modern Swift concurrency with App Intents.

## Widget Definition (StaticConfiguration)

Use this for widgets that do not require user configuration.

```swift
import SwiftUI
import WidgetKit

struct MyWidget: Widget {
    let kind = "MyWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(
            kind: kind,
            provider: MyTimelineProvider()
        ) { entry in
            MyWidgetEntryView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("My Widget")
        .description("Shows important information at a glance.")
        .supportedFamilies([
            .systemSmall,
            .systemMedium,
            .systemLarge,
            .accessoryCircular,
            .accessoryRectangular,
            .accessoryInline
        ])
        .contentMarginsDisabled()
    }
}
```

## Widget Definition (AppIntentConfiguration)

Use this for configurable and interactive widgets (iOS 17+). The user can long-press the widget and choose what it displays.

```swift
import SwiftUI
import WidgetKit

struct MyWidget: Widget {
    let kind = "MyWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: kind,
            intent: MyWidgetConfigurationIntent.self,
            provider: MyAppIntentTimelineProvider()
        ) { entry in
            MyWidgetEntryView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("My Widget")
        .description("Shows information you choose.")
        .supportedFamilies([
            .systemSmall,
            .systemMedium,
            .systemLarge,
            .accessoryCircular,
            .accessoryRectangular,
            .accessoryInline
        ])
    }
}
```

## Portrait Extra-Large Family (iOS 27+)

iOS 27 and macOS 27 add `.systemExtraLargePortrait`, an extra-large widget in a portrait orientation. Building with the iOS 27 SDK and an earlier deployment target, add the family behind an availability check and pass the result to `.supportedFamilies(supportedFamilies)`:

```swift
import WidgetKit

extension MyWidget {
    var supportedFamilies: [WidgetFamily] {
        var families: [WidgetFamily] = [
            .systemSmall,
            .systemMedium,
            .systemLarge,
            .accessoryCircular,
            .accessoryRectangular,
            .accessoryInline
        ]
        if #available(iOS 27, macOS 27, *) {
            families.append(.systemExtraLargePortrait)
        }
        return families
    }
}
```

The entry view router can match `case .systemExtraLargePortrait:` without an availability check. Give it a layout designed for the tall space instead of a scaled-up large layout.

## Timeline Entry

The data model that the timeline provider produces and the views consume.

```swift
import WidgetKit
import Foundation

struct MyWidgetEntry: TimelineEntry {
    let date: Date

    let title: String
    let value: String
    let subtitle: String?
    let progress: Double?
    let iconName: String

    let itemID: String

    let isPlaceholder: Bool

    static var placeholder: MyWidgetEntry {
        MyWidgetEntry(
            date: .now,
            title: "Widget Title",
            value: "42",
            subtitle: "Subtitle text",
            progress: 0.65,
            iconName: "star.fill",
            itemID: "placeholder",
            isPlaceholder: true
        )
    }

    static var snapshot: MyWidgetEntry {
        MyWidgetEntry(
            date: .now,
            title: "Today's Progress",
            value: "1,234",
            subtitle: "Steps today",
            progress: 0.65,
            iconName: "figure.walk",
            itemID: "steps",
            isPlaceholder: false
        )
    }
}
```

## Timeline Provider (Static)

For `StaticConfiguration` widgets with no user configuration. The system calls `placeholder` at once for the redacted gallery preview, `getSnapshot` for the gallery and transitions, and `getTimeline` when the widget needs new data. The placeholder returns representative data at once. The timeline has a reload policy, so the system knows when to ask for new data. For known future states, return one entry for each state with the policy `.atEnd`.

```swift
import WidgetKit
import Foundation

struct MyTimelineProvider: TimelineProvider {
    typealias Entry = MyWidgetEntry

    func placeholder(in context: Context) -> MyWidgetEntry {
        .placeholder
    }

    func getSnapshot(in context: Context, completion: @escaping (MyWidgetEntry) -> Void) {
        if context.isPreview {
            completion(.snapshot)
            return
        }

        Task {
            let entry = await fetchCurrentEntry()
            completion(entry)
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<MyWidgetEntry>) -> Void) {
        Task {
            let currentEntry = await fetchCurrentEntry()

            let nextUpdate = Calendar.current.date(byAdding: .hour, value: 1, to: .now)!
            let timeline = Timeline(entries: [currentEntry], policy: .after(nextUpdate))

            completion(timeline)
        }
    }

    private func fetchCurrentEntry() async -> MyWidgetEntry {
        let sharedDefaults = UserDefaults(suiteName: "group.com.yourcompany.yourapp")
        let title = sharedDefaults?.string(forKey: "widgetTitle") ?? "No Data"
        let value = sharedDefaults?.string(forKey: "widgetValue") ?? "--"
        let itemID = sharedDefaults?.string(forKey: "widgetItemID") ?? ""

        return MyWidgetEntry(
            date: .now,
            title: title,
            value: value,
            subtitle: nil,
            progress: nil,
            iconName: "star.fill",
            itemID: itemID,
            isPlaceholder: false
        )
    }
}
```

## Timeline Provider (AppIntentConfiguration)

For `AppIntentConfiguration` widgets where the user can choose what to display.

```swift
import WidgetKit
import AppIntents
import Foundation

struct MyAppIntentTimelineProvider: AppIntentTimelineProvider {
    typealias Entry = MyWidgetEntry
    typealias Intent = MyWidgetConfigurationIntent

    func placeholder(in context: Context) -> MyWidgetEntry {
        .placeholder
    }

    func snapshot(for configuration: MyWidgetConfigurationIntent, in context: Context) async -> MyWidgetEntry {
        if context.isPreview {
            return .snapshot
        }
        return await fetchEntry(for: configuration)
    }

    func timeline(for configuration: MyWidgetConfigurationIntent, in context: Context) async -> Timeline<MyWidgetEntry> {
        let entry = await fetchEntry(for: configuration)
        let nextUpdate = Calendar.current.date(byAdding: .hour, value: 1, to: .now)!
        return Timeline(entries: [entry], policy: .after(nextUpdate))
    }

    private func fetchEntry(for configuration: MyWidgetConfigurationIntent) async -> MyWidgetEntry {
        let category = configuration.category

        return MyWidgetEntry(
            date: .now,
            title: category.displayName,
            value: "42",
            subtitle: nil,
            progress: 0.65,
            iconName: category.iconName,
            itemID: category.rawValue,
            isPlaceholder: false
        )
    }
}
```

## Widget Views (All Families)

Each widget family gets its own view struct to keep the type checker fast and layouts clean.

```swift
import SwiftUI
import WidgetKit

struct MyWidgetEntryView: View {
    let entry: MyWidgetEntry

    @Environment(\.widgetFamily) var family

    var body: some View {
        switch family {
        case .systemSmall:
            SmallWidgetView(entry: entry)
        case .systemMedium:
            MediumWidgetView(entry: entry)
        case .systemLarge:
            LargeWidgetView(entry: entry)
        case .accessoryCircular:
            AccessoryCircularView(entry: entry)
        case .accessoryRectangular:
            AccessoryRectangularView(entry: entry)
        case .accessoryInline:
            AccessoryInlineView(entry: entry)
        default:
            SmallWidgetView(entry: entry)
        }
    }
}

struct SmallWidgetView: View {
    let entry: MyWidgetEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: entry.iconName)
                .font(.title2)
                .foregroundStyle(.blue)

            Spacer()

            Text(entry.value)
                .font(.title.bold())
                .minimumScaleFactor(0.6)

            Text(entry.title)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
    }
}

struct MediumWidgetView: View {
    let entry: MyWidgetEntry

    var body: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Image(systemName: entry.iconName)
                    .font(.title2)
                    .foregroundStyle(.blue)

                Spacer()

                Text(entry.value)
                    .font(.title.bold())

                Text(entry.title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Divider()

            VStack(alignment: .leading, spacing: 8) {
                if let subtitle = entry.subtitle {
                    Text(subtitle)
                        .font(.subheadline)
                }

                if let progress = entry.progress {
                    ProgressView(value: progress)
                        .tint(.blue)

                    Text("\(Int(progress * 100))% complete")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                Spacer()
            }
        }
        .padding()
    }
}

struct LargeWidgetView: View {
    let entry: MyWidgetEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: entry.iconName)
                    .font(.title2)
                    .foregroundStyle(.blue)

                VStack(alignment: .leading) {
                    Text(entry.title)
                        .font(.headline)
                    if let subtitle = entry.subtitle {
                        Text(subtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                Text(entry.value)
                    .font(.title.bold())
            }

            Divider()

            if let progress = entry.progress {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Progress")
                        .font(.subheadline.weight(.medium))

                    ProgressView(value: progress)
                        .tint(.blue)

                    Text("\(Int(progress * 100))% of daily goal")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding()
    }
}

struct AccessoryCircularView: View {
    let entry: MyWidgetEntry

    var body: some View {
        if let progress = entry.progress {
            Gauge(value: progress) {
                Image(systemName: entry.iconName)
            } currentValueLabel: {
                Text(entry.value)
                    .font(.system(.caption2, design: .rounded).bold())
            }
            .gaugeStyle(.accessoryCircularCapacity)
        } else {
            ZStack {
                AccessoryWidgetBackground()

                VStack(spacing: 2) {
                    Image(systemName: entry.iconName)
                        .font(.title3)
                    Text(entry.value)
                        .font(.system(.caption2, design: .rounded).bold())
                }
            }
        }
    }
}

struct AccessoryRectangularView: View {
    let entry: MyWidgetEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Image(systemName: entry.iconName)
                Text(entry.title)
                    .font(.headline)
                    .lineLimit(1)
            }
            .widgetAccentable()

            Text(entry.value)
                .font(.system(.title3, design: .rounded).bold())

            if let progress = entry.progress {
                ProgressView(value: progress)
            }
        }
    }
}

struct AccessoryInlineView: View {
    let entry: MyWidgetEntry

    var body: some View {
        Label {
            Text("\(entry.title): \(entry.value)")
        } icon: {
            Image(systemName: entry.iconName)
        }
    }
}

#Preview("Small", as: .systemSmall) {
    MyWidget()
} timeline: {
    MyWidgetEntry.snapshot
}

#Preview("Medium", as: .systemMedium) {
    MyWidget()
} timeline: {
    MyWidgetEntry.snapshot
}

#Preview("Large", as: .systemLarge) {
    MyWidget()
} timeline: {
    MyWidgetEntry.snapshot
}

#Preview("Circular", as: .accessoryCircular) {
    MyWidget()
} timeline: {
    MyWidgetEntry.snapshot
}

#Preview("Rectangular", as: .accessoryRectangular) {
    MyWidget()
} timeline: {
    MyWidgetEntry.snapshot
}

#Preview("Inline", as: .accessoryInline) {
    MyWidget()
} timeline: {
    MyWidgetEntry.snapshot
}
```

## Interactive Widget with AppIntent (iOS 17+)

Buttons and toggles that execute actions directly on the widget without opening the app.

### Interactive Button

```swift
import SwiftUI
import AppIntents
import WidgetKit

struct ToggleTaskIntent: AppIntent {
    static let title: LocalizedStringResource = "Toggle Task"
    static let description: IntentDescription = "Marks a task as complete or incomplete."

    @Parameter(title: "Task ID")
    var taskID: String

    init() {}

    init(taskID: String) {
        self.taskID = taskID
    }

    func perform() async throws -> some IntentResult {
        let sharedDefaults = UserDefaults(suiteName: "group.com.yourcompany.yourapp")
        var completedTasks = sharedDefaults?.stringArray(forKey: "completedTasks") ?? []

        if completedTasks.contains(taskID) {
            completedTasks.removeAll { $0 == taskID }
        } else {
            completedTasks.append(taskID)
        }

        sharedDefaults?.set(completedTasks, forKey: "completedTasks")

        WidgetCenter.shared.reloadTimelines(ofKind: "MyTaskWidget")

        return .result()
    }
}

struct InteractiveTaskWidgetView: View {
    let entry: TaskWidgetEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Tasks")
                .font(.headline)

            ForEach(entry.tasks) { task in
                Button(intent: ToggleTaskIntent(taskID: task.id)) {
                    HStack(spacing: 8) {
                        Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(task.isCompleted ? .green : .secondary)

                        Text(task.title)
                            .strikethrough(task.isCompleted)
                            .foregroundStyle(task.isCompleted ? .secondary : .primary)

                        Spacer()
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .padding()
    }
}
```

### Interactive Toggle

```swift
import SwiftUI
import AppIntents
import WidgetKit

struct ToggleFeatureIntent: AppIntent {
    static let title: LocalizedStringResource = "Toggle Feature"
    static let description: IntentDescription = "Turns a feature on or off."

    @Parameter(title: "Enabled")
    var isEnabled: Bool

    init() {}

    init(isEnabled: Bool) {
        self.isEnabled = isEnabled
    }

    func perform() async throws -> some IntentResult {
        let sharedDefaults = UserDefaults(suiteName: "group.com.yourcompany.yourapp")
        sharedDefaults?.set(isEnabled, forKey: "featureEnabled")

        WidgetCenter.shared.reloadTimelines(ofKind: "MyToggleWidget")

        return .result()
    }
}

struct ToggleWidgetView: View {
    let entry: ToggleWidgetEntry

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: entry.isEnabled ? "bolt.fill" : "bolt.slash")
                .font(.largeTitle)
                .foregroundStyle(entry.isEnabled ? .yellow : .secondary)

            Toggle(isOn: entry.isEnabled, intent: ToggleFeatureIntent(isEnabled: !entry.isEnabled)) {
                Text(entry.isEnabled ? "Enabled" : "Disabled")
                    .font(.caption)
            }
            .toggleStyle(.switch)
            .tint(.blue)
        }
        .padding()
    }
}
```

## Widget Configuration Intent (iOS 17+)

Allows the user to choose what the widget displays via the long-press edit interface.

```swift
import AppIntents
import Foundation

struct MyWidgetConfigurationIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Configure Widget"
    static let description: IntentDescription = "Choose what information the widget shows."

    @Parameter(title: "Category", default: .general)
    var category: WidgetCategory

    @Parameter(title: "Show Details", default: true)
    var showDetails: Bool
}

enum WidgetCategory: String, AppEnum {
    case general
    case fitness
    case productivity
    case finance

    static var typeDisplayRepresentation: TypeDisplayRepresentation {
        "Category"
    }

    static var caseDisplayRepresentations: [WidgetCategory: DisplayRepresentation] {
        [
            .general: "General",
            .fitness: DisplayRepresentation(title: "Fitness", image: .init(systemName: "figure.walk")),
            .productivity: DisplayRepresentation(title: "Productivity", image: .init(systemName: "checkmark.circle")),
            .finance: DisplayRepresentation(title: "Finance", image: .init(systemName: "dollarsign.circle"))
        ]
    }

    var iconName: String {
        switch self {
        case .general: return "star.fill"
        case .fitness: return "figure.walk"
        case .productivity: return "checkmark.circle.fill"
        case .finance: return "dollarsign.circle.fill"
        }
    }

    var displayName: String {
        switch self {
        case .general: return "General"
        case .fitness: return "Fitness"
        case .productivity: return "Productivity"
        case .finance: return "Finance"
        }
    }
}
```

### Dynamic Options (Query-Based)

For configuration parameters that load options dynamically (e.g., from a database):

```swift
import AppIntents
import Foundation

struct SelectableItem: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Item"
    static let defaultQuery = SelectableItemQuery()

    var id: String
    var name: String
    var iconName: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(
            title: LocalizedStringResource(stringLiteral: name),
            image: .init(systemName: iconName)
        )
    }
}

struct SelectableItemQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [SelectableItem] {
        let allItems = loadItems()
        return allItems.filter { identifiers.contains($0.id) }
    }

    func suggestedEntities() async throws -> [SelectableItem] {
        loadItems()
    }

    func defaultResult() async -> SelectableItem? {
        loadItems().first
    }

    private func loadItems() -> [SelectableItem] {
        return [
            SelectableItem(id: "1", name: "Item One", iconName: "1.circle"),
            SelectableItem(id: "2", name: "Item Two", iconName: "2.circle"),
        ]
    }
}
```

## WidgetBundle Registration

Register multiple widgets in a single widget extension. A widget extension has only one `@main` entry point, so add all widgets and Live Activities to the bundle.

```swift
import SwiftUI
import WidgetKit

@main
struct MyAppWidgets: WidgetBundle {
    var body: some Widget {
        MyWidget()
        MySecondWidget()
    }
}
```

If the widget extension contains only a single widget, the `@main` attribute can go directly on the `Widget` struct instead of using a `WidgetBundle`:

```swift
import SwiftUI
import WidgetKit

@main
struct MyWidget: Widget {
    let kind = "MyWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: MyTimelineProvider()) { entry in
            MyWidgetEntryView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("My Widget")
        .description("Shows important information.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
```

## App Group Shared Data Access Pattern

Read and write data shared between the main app and the widget extension using App Groups.

### Writing from the Main App

```swift
import Foundation
import WidgetKit

final class WidgetDataWriter {
    private let suiteName: String
    private let sharedDefaults: UserDefaults?

    init(suiteName: String = "group.com.yourcompany.yourapp") {
        self.suiteName = suiteName
        self.sharedDefaults = UserDefaults(suiteName: suiteName)
    }

    func write<T: Encodable>(_ data: T, forKey key: String, widgetKind: String? = nil) {
        guard let encoded = try? JSONEncoder().encode(data) else { return }
        sharedDefaults?.set(encoded, forKey: key)

        if let widgetKind {
            WidgetCenter.shared.reloadTimelines(ofKind: widgetKind)
        } else {
            WidgetCenter.shared.reloadAllTimelines()
        }
    }
}
```

### Reading from the Widget Extension

```swift
import Foundation

struct WidgetDataReader {
    private let sharedDefaults: UserDefaults?

    init(suiteName: String = "group.com.yourcompany.yourapp") {
        self.sharedDefaults = UserDefaults(suiteName: suiteName)
    }

    func read<T: Decodable>(_ type: T.Type, forKey key: String) -> T? {
        guard let data = sharedDefaults?.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
}
```

### Using Shared File Container

For larger data (images, databases), use the shared container directory:

```swift
import Foundation

struct SharedContainer {
    static let appGroupID = "group.com.yourcompany.yourapp"

    static var containerURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID)
    }

    static func writeImage(_ imageData: Data, named filename: String) {
        guard let containerURL else { return }
        let fileURL = containerURL.appendingPathComponent(filename)
        try? imageData.write(to: fileURL)
    }

    static func readImageData(named filename: String) -> Data? {
        guard let containerURL else { return nil }
        let fileURL = containerURL.appendingPathComponent(filename)
        return try? Data(contentsOf: fileURL)
    }
}
```

## containerBackground Usage (iOS 17+)

All widget views must apply a `containerBackground` so the system can remove or replace the background in StandBy mode, Lock Screen, and other contexts. The examples show, in this order, the standard fill, a gradient, a color, and a custom view.

```swift
MyWidgetEntryView(entry: entry)
    .containerBackground(.fill.tertiary, for: .widget)

MyWidgetEntryView(entry: entry)
    .containerBackground(for: .widget) {
        LinearGradient(
            colors: [.blue.opacity(0.3), .purple.opacity(0.3)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

MyWidgetEntryView(entry: entry)
    .containerBackground(.blue.gradient, for: .widget)

MyWidgetEntryView(entry: entry)
    .containerBackground(for: .widget) {
        Color.clear
    }
```

Note: For lock screen accessory widgets, the system ignores `containerBackground` and renders in its own style. You do not need to conditionally apply it.

## Accented Rendering Mode (Tinted and Clear Home Screen)

When the user picks a tinted or clear Home Screen appearance, the system renders home screen widgets in the `.accented` rendering mode: it removes the background, tints primary and accent content white on iOS and macOS, and tints opaque images with one color. Read `widgetRenderingMode` to show full-color content only in `.fullColor` mode, mark the accent group with `widgetAccentable()`, and set how images render with `widgetAccentedRenderingMode(_:)` (iOS 18+).

```swift
import SwiftUI
import WidgetKit

struct AccentedHeaderView: View {
    let entry: MyWidgetEntry

    @Environment(\.widgetRenderingMode) private var renderingMode

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: entry.iconName)
                .widgetAccentable()

            Text(entry.title)
                .font(.headline)

            Spacer()

            if renderingMode == .fullColor {
                Circle()
                    .fill(.blue.gradient)
                    .frame(width: 12, height: 12)
            }
        }
    }
}

struct CoverArtView: View {
    let cover: Image

    var body: some View {
        cover
            .resizable()
            .widgetAccentedRenderingMode(.fullColor)
            .scaledToFit()
    }
}
```

Use `.desaturated`, `.accentedDesaturated`, or `.accented` for other images so the widget matches the Home Screen; reserve `.fullColor` for media content such as album artwork or a book cover.

## Widget URL / Deep Linking

Open the main app to a specific view when the user taps the widget. A small widget has one tap target, so it uses `widgetURL`. Medium and large widgets can use `Link` for more tap targets.

```swift
import SwiftUI
import WidgetKit

struct SmallWidgetView: View {
    let entry: MyWidgetEntry

    var body: some View {
        VStack {
            Text(entry.title)
            Text(entry.value)
        }
        .widgetURL(URL(string: "myapp://widget/\(entry.itemID)"))
    }
}

struct MediumWidgetView: View {
    let entry: MyWidgetEntry

    var body: some View {
        HStack {
            Link(destination: URL(string: "myapp://item/1")!) {
                Text("Item 1")
            }
            Link(destination: URL(string: "myapp://item/2")!) {
                Text("Item 2")
            }
        }
    }
}

@main
struct MyApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .onOpenURL { url in
                    handleWidgetURL(url)
                }
        }
    }

    private func handleWidgetURL(_ url: URL) {
        guard url.scheme == "myapp" else { return }
    }
}
```

## Patterns: Good and Bad

### containerBackground

**Good:** Always provide containerBackground for iOS 17+

```swift
MyWidgetEntryView(entry: entry)
    .containerBackground(.fill.tertiary, for: .widget)
```

**Bad:** No containerBackground -- widget shows default placeholder background

```swift
MyWidgetEntryView(entry: entry)
```

### Timeline Entries

**Good:** Return meaningful placeholder data instantly

```swift
func placeholder(in context: Context) -> MyEntry {
    MyEntry(date: .now, title: "Steps", value: "1,234", iconName: "figure.walk", isPlaceholder: true)
}
```

**Bad:** Fetching data in placeholder (this must return synchronously)

```swift
func placeholder(in context: Context) -> MyEntry {
    let data = fetchDataSynchronously()
    return MyEntry(date: .now, data: data)
}
```

### View Complexity

**Good:** Separate view struct for each family

```swift
struct MyWidgetEntryView: View {
    @Environment(\.widgetFamily) var family
    let entry: MyEntry

    var body: some View {
        switch family {
        case .systemSmall: SmallView(entry: entry)
        case .systemMedium: MediumView(entry: entry)
        default: SmallView(entry: entry)
        }
    }
}
```

**Bad:** one large `body` that holds the layout of each family in inline `if family ==` branches.

### Data Access

**Good:** Use App Groups for shared data

```swift
let sharedDefaults = UserDefaults(suiteName: "group.com.yourcompany.yourapp")
let value = sharedDefaults?.string(forKey: "widgetData")
```

**Bad:** Use standard UserDefaults (widget cannot access main app's container)

```swift
let value = UserDefaults.standard.string(forKey: "widgetData")
```

### Interactive Widgets

**Good:** Use Button with AppIntent for interactivity (iOS 17+)

```swift
Button(intent: ToggleIntent(itemID: item.id)) {
    Label("Complete", systemImage: "checkmark.circle")
}
```

**Bad:** Try to use onTapGesture (not supported in widgets)

```swift
Text("Tap me")
    .onTapGesture { toggle(item) }
```

### Memory Usage

**Good:** Load small, optimized thumbnails

```swift
if let imageData = SharedContainer.readImageData(named: "widget-thumb-small.jpg") {
    Image(uiImage: UIImage(data: imageData)!)
        .resizable()
}
```

**Bad:** Load full-resolution images (risks exceeding the memory limit)

```swift
if let imageData = SharedContainer.readImageData(named: "original-photo-12MB.heic") {
    Image(uiImage: UIImage(data: imageData)!)
}
```
