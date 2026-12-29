import Charts
import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence
import VeyrandiPresentation

@MainActor @Observable
final class MacTimeDisplay {
    fileprivate private(set) var session: NativeLongevitySession?
    private(set) var failed = false
    private var loading = false

    var available: Bool {
        session?.model.storage == .loaded && session?.model.count != nil
    }

    func load(root: URL?) async {
        guard !loading, session == nil, let root else { return }
        loading = true
        defer { loading = false }
        do {
            let model = try await Self.read(root: root)
            let loaded = NativeLongevitySession(model: model, now: Date.init)
            if model.storage == .loaded { await loaded.refresh(now: Date()) }
            session = loaded
            failed = false
        } catch { failed = true }
    }

    @concurrent private static func read(root: URL) async throws -> NativeLongevityModel {
        let store = NativeLongevityStore(
            url: root.appending(path: "Longevity/profile.json"), documents: NativeProtectedDocuments(),
            decode: NativeEurostatMortality.release)
        let tables = try NativeLifeTables.bundled(decoding: NativeEurostatMortality.release)
        return try NativeLongevityModel(
            store: store, tables: tables, healthy: NativeHealthyYears.bundled(), timeUse: NativeTimeUse.bundled())
    }

    func refresh(root: URL?) async {
        await load(root: root)
        if session?.model.storage == .loaded { await session?.refresh(now: Date()) }
    }

    fileprivate func offer(_ show: () async -> Bool) async {
        guard let session, available, !session.model.record.overviewOffered else { return }
        if await show() { await session.markOverviewOffered() }
    }

    @ViewBuilder var range: some View {
        if let session, available { MacLifeRange(session: session) }
    }

    @ViewBuilder func share(hours: ExactRational, day: FinancialDate) -> some View {
        if let session, available { MacLifeShare(session: session, hours: hours, day: day) }
    }
}

private struct MacLifeRange: View {
    @Environment(\.locale) private var locale
    let session: NativeLongevitySession

    var body: some View {
        if let count = session.model.count, session.model.storage == .loaded {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .firstTextBaseline) {
                    let low = count.lowYears.formatted(.number.locale(locale))
                    let high = count.highYears.formatted(.number.locale(locale))
                    LabeledContent("Years", value: "\(low)–\(high)").fixedSize().monospacedDigit()
                    Spacer()
                    if session.model.record.showsCount, let days = session.model.remainingDays(now: Date()) {
                        LabeledContent(
                            "Days", value: days.formatted(.number.locale(locale))
                        ).fixedSize().monospacedDigit()
                    }
                }
                Chart {
                    RuleMark(xStart: .value("Low", count.lowYears), xEnd: .value("High", count.highYears))
                        .lineStyle(.init(lineWidth: 6, lineCap: .round)).foregroundStyle(.secondary)
                    RuleMark(x: .value("Median", count.medianYears))
                        .lineStyle(.init(lineWidth: 3, lineCap: .round))
                }
                .chartXScale(domain: 0...max(1, count.highYears + 1))
                .chartXAxis(.hidden).chartYAxis(.hidden).frame(height: 16).accessibilityHidden(true)
                LabeledContent("Median years remaining", value: count.medianYears.formatted(.number.locale(locale)))
                HStack {
                    Text("Calculated")
                    Spacer()
                    MacFinancialDateText(day: count.calculated)
                }
                if let profile = session.model.profile {
                    HStack {
                        Text(verbatim: locale.localizedString(forRegionCode: profile.country) ?? profile.country)
                        Spacer()
                        switch profile.choice {
                        case .combined: Text("Combined")
                        case .female: Text("Female")
                        case .male: Text("Male")
                        }
                    }
                }
                Text("The range describes a population. Individual lifetimes vary.")
                    .font(Font.allo(.footnote)).foregroundStyle(.secondary)
            }
        }
    }
}

struct MacTimeSettings: View {
    @Environment(MacTimeDisplay.self) private var display
    let root: URL?
    let show: () async -> Bool
    let close: () -> Void
    @Environment(\.amountsHidden) private var hidden

    var body: some View {
        VStack(alignment: .leading) {
            Button("Settings", systemImage: "chevron.backward", action: close).padding()
            if hidden {
                Text("Show amounts to view the estimate.").padding()
            } else if let session = display.session {
                if session.model.storage == .unavailable {
                    Button("Retry") { Task { await session.reload() } }.padding()
                } else {
                    MacLifeTableForm(session: session, show: show)
                }
            } else if display.failed {
                Button("Retry") { Task { await display.load(root: root) } }.padding()
            } else {
                ProgressView()
            }
            Spacer(minLength: 0)
        }.task { await display.load(root: root) }
    }
}

private struct MacLifeTableForm: View {
    let session: NativeLongevitySession
    @Environment(MacTimeDisplay.self) private var display
    let show: () async -> Bool
    @Environment(\.locale) private var locale
    @State private var country = ""
    @State private var year = ""
    @State private var choice = LifeTableChoice.combined
    @State private var source = LifeTableSource.unitedNations
    @State private var basis = LifeTableBasis.period
    @State private var invalid: NativeLongevityInvalid?
    @State private var deleting = false
    @State private var saving = false

    private var model: NativeLongevityModel { session.model }
    private var choices: [LifeTableChoice] { model.choices(for: country, source: source) }
    private var bases: [LifeTableBasis] { model.bases(for: country, source: source, choice: choice) }
    private var countries: [(code: String, name: String)] {
        model.tables.countries.map { ($0, locale.localizedString(forRegionCode: $0) ?? $0) }
            .sorted { $0.1.localizedStandardCompare($1.1) == .orderedAscending }
    }

    var body: some View {
        Form {
            Section("Life-time estimate") {
                Text("The profile stays on this Mac. You can remove it at any time.")
                fields
                if let invalid {
                    switch invalid {
                    case .country: Text("Select a country.")
                    case .birthYear: Text("Enter a birth year that gives an age from 0 to 110.")
                    case .choice: Text("Select a life table of this country.")
                    }
                }
                if model.saveFailed { Text("The profile was not saved.") }
                Button("Save") { Task { await save() } }.keyboardShortcut(.defaultAction)
                    .accessibilityIdentifier("saveLifeProfile")
            }
            results
        }.formStyle(.grouped).disabled(saving)
            .onAppear { restore() }
            .onChange(of: country) { follow() }
            .onChange(of: source) { follow() }
            .onChange(of: choice) { follow() }
    }

    @ViewBuilder private var results: some View {
        if model.profile != nil {
            Section {
                MacLifeRange(session: session)
                if let estimate = session.estimate(on: MacFinancialDateText.localDay(Date())) {
                    attribution(estimate.table)
                }
                Toggle(
                    "Show day count",
                    isOn: Binding(
                        get: { model.record.showsCount },
                        set: { value in Task { await session.setShowsCount(value) } }))
                Picker(
                    "Time base",
                    selection: Binding(
                        get: { model.base }, set: { value in Task { await session.setBase(value) } })
                ) {
                    Text("All hours").tag(LifeTimeBase.allHours)
                    Text("Waking hours").tag(LifeTimeBase.wakingHours)
                    Text("Free hours").tag(LifeTimeBase.freeHours)
                }
                Button("Delete profile", role: .destructive) { deleting = true }
                    .confirmationDialog("Delete the life-time profile?", isPresented: $deleting) {
                        Button("Delete profile", role: .destructive) {
                            Task {
                                await session.delete()
                                if !model.saveFailed { restore() }
                            }
                        }
                    }
            }
        }
    }

    @ViewBuilder private var fields: some View {
        Picker("Country of residence", selection: $country) {
            Text("Choose").tag("")
            ForEach(countries, id: \.code) { Text(verbatim: $0.name).tag($0.code) }
        }
        TextField("Birth year", text: $year).accessibilityIdentifier("lifeBirthYear")
        if !country.isEmpty {
            Picker("Source", selection: $source) {
                ForEach(model.sources(for: country), id: \.self) { option in
                    switch option {
                    case .unitedNations: Text("United Nations").tag(option)
                    case .eurostat: Text(verbatim: "Eurostat").tag(option)
                    case .ons: Text(verbatim: "ONS").tag(option)
                    case .nchs: Text(verbatim: "NCHS").tag(option)
                    }
                }
            }
            Picker("Life table", selection: $choice) {
                ForEach(choices, id: \.self) { option in
                    switch option {
                    case .female: Text("Female").tag(option)
                    case .male: Text("Male").tag(option)
                    case .combined: Text("Combined").tag(option)
                    }
                }
            }
            if bases.count > 1 {
                Picker("Mortality", selection: $basis) {
                    Text("Period").tag(LifeTableBasis.period)
                    Text("Cohort").tag(LifeTableBasis.cohort)
                }
            }
        }
    }

    private func attribution(_ table: LifeTable) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(verbatim: table.version)
            LabeledContent("Reference year", value: table.referenceYear, format: .number.grouping(.never))
            Text("The life table gives the 10th, 50th and 90th percentiles for people of the same age.")
            Text("This group estimate gives no medical advice or personal forecast.")
            if table.isModelEstimate { Text("Model estimate") }
            if let url = URL(string: table.terms.sourceURL), url.scheme == "https" {
                Link(table.terms.source, destination: url)
            }
            if let url = URL(string: table.terms.termsURL), url.scheme == "https" {
                Link(table.terms.terms, destination: url)
            }
        }.font(Font.allo(.footnote))
    }

    private func follow() {
        let sources = model.sources(for: country)
        if let first = sources.first, !sources.contains(source) { source = first }
        if let last = choices.last, !choices.contains(choice) { choice = last }
        if let first = bases.first, !bases.contains(basis) { basis = first }
    }

    private func restore() {
        invalid = nil
        let profile = model.profile
        country =
            profile?.country ?? (locale.region?.identifier).flatMap { model.tables.countries.contains($0) ? $0 : nil }
            ?? ""
        year = profile.map { String($0.birthYear) } ?? ""
        choice = profile?.choice ?? .combined
        source = profile?.source ?? .unitedNations
        basis = profile?.basis ?? .period
        follow()
    }

    private func save() async {
        guard let birth = Int(year) else { invalid = .birthYear; return }
        saving = true
        defer { saving = false }
        invalid = await session.save(
            LongevityProfile(country: country, birthYear: birth, choice: choice, source: source, basis: basis),
            now: Date())
        if invalid == nil, !model.saveFailed { await display.offer(show) }
    }
}
private struct MacLifeShare: View {
    let session: NativeLongevitySession
    let hours: ExactRational
    let day: FinancialDate
    @Environment(\.locale) private var locale

    var body: some View {
        if let span = session.share(ofHours: hours, on: day)?.percent {
            LabeledContent {
                Text(verbatim: percentage(span.lowerBound) + "–" + percentage(span.upperBound)).monospacedDigit()
            } label: {
                switch session.shareBase(on: day).base {
                case .allHours: Text("Share of remaining life time")
                case .freeHours: Text("Share of remaining free time")
                case .wakingHours: Text("Share of remaining waking time")
                }
            }
        }
        if let share = session.healthyShare(ofHours: hours, on: day)?.percent {
            LabeledContent("Share of remaining healthy years", value: "≈\u{00A0}" + percentage(share.lowerBound))
        }
    }

    private func percentage(_ value: ExactDecimal) -> String {
        let digits = value.canonicalString.split(separator: ".").dropFirst().first?.count ?? 0
        return (value.decimalValue / 100).formatted(.percent.locale(locale).precision(.fractionLength(digits)))
    }
}
