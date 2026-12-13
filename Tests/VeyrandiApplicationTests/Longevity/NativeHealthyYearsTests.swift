import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations

@Suite("Healthy years source")
struct NativeHealthyYearsTests {
    @Test("Each bundled table has eight bands from 16, complete terms, and a life table of the same choice")
    func bundled() throws {
        let healthy = try NativeHealthyYears.bundled()
        let lives = try NativeLifeTables.bundled(decoding: NativeEurostatMortality.release)
        #expect(healthy.year == 2024)
        #expect(healthy.tables.count == 84)
        #expect(Set(healthy.tables.map(\.country)).count == 28)
        #expect(healthy.terms.termsRead == "2026-12-02")
        for table in healthy.tables {
            #expect(table.bandStarts == [16, 25, 35, 45, 55, 65, 75, 85])
            #expect(lives.tables.contains { $0.country == table.country && $0.choice == table.choice })
        }
    }

    @Test("Calibration gate: the Sullivan result is within one year of the published Eurostat values at 50 and 65")
    func calibration() throws {
        let healthy = try NativeHealthyYears.bundled()
        let lives = try NativeLifeTables.bundled(decoding: NativeEurostatMortality.release)
        for table in healthy.tables {
            let life = try #require(lives.tables.first { $0.country == table.country && $0.choice == table.choice })
            let published = try #require(healthy.published[table])
            for age in [50, 65] {
                let derived = HealthyYearsEngine.sullivan(life: life, healthy: table, age: age)
                let expected = try #require(published[age])
                #expect(abs(derived - expected) <= 1, "\(table.country) \(table.choice) at \(age)")
            }
        }
    }
}
