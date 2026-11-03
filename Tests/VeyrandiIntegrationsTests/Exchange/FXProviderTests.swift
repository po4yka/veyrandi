import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations

struct FXFixtureTransport: SecureHTTPTransport {
    let payload: String
    let status: Int
    init(_ payload: String, status: Int = 200) { self.payload = payload; self.status = status }
    func send(_ request: SecureHTTPRequest) async throws -> SecureHTTPResponse {
        SecureHTTPResponse(status: status, data: Data(payload.utf8))
    }
}
struct FXFixtureCredential: FXCredentialStore {
    func credential(for source: FXSource) async throws -> String? { "synthetic-token" }
}

struct FXProviderTests {
    static let payloads: [FXSource: String] = [
        .nbg: #"""
        [
          {
            "date": "2026-10-03T00:00:00.000Z",
            "currencies": [
              {
                "code": "USD",
                "quantity": 1,
                "rate": 2.6,
                "validFromDate": "2026-10-03T00:00:00.000Z"
              },
              {
                "code": "EUR",
                "quantity": 1,
                "rate": 2.86,
                "validFromDate": "2026-10-03T00:00:00.000Z"
              }
            ]
          }
        ]
        """#,
        .cbr: #"""
        <ValCurs Date="03.10.2026">
          <Valute>
            <CharCode>USD</CharCode>
            <Nominal>1</Nominal>
            <Value>80,00</Value>
          </Valute>
          <Valute>
            <CharCode>EUR</CharCode>
            <Nominal>1</Nominal>
            <Value>88,00</Value>
          </Valute>
        </ValCurs>
        """#,
        .ecb: #"""
        <Envelope>
          <Cube>
            <Cube time="2026-10-03">
              <Cube currency="USD" rate="1.10" />
            </Cube>
          </Cube>
        </Envelope>
        """#,
        .frankfurter: #"""
        [
          {
            "date": "2026-10-03",
            "base": "USD",
            "quote": "EUR",
            "rate": 0.9,
            "providers": [
              {
                "key": "ECB",
                "date": "2026-10-02",
                "rate": 0.91
              }
            ]
          }
        ]
        """#,
        .exchangeRateOpen: #"""
        {
          "result": "success",
          "base_code": "USD",
          "time_last_update_unix": 1790985600,
          "time_next_update_unix": 1791072000,
          "rates": {
            "USD": 1,
            "EUR": 0.9
          }
        }
        """#,
        .exchangeRatePaid: #"""
        {
          "result": "success",
          "base_code": "USD",
          "time_last_update_unix": 1790985600,
          "conversion_rates": {
            "USD": 1,
            "EUR": 0.9
          }
        }
        """#,
        .openExchangeRates: #"""
        {
          "timestamp": 1790985600,
          "base": "USD",
          "rates": {
            "USD": 1,
            "EUR": 0.9
          }
        }
        """#,
        .currencyAPI: #"""
        {
          "meta": {
            "last_updated_at": "2026-10-03T00:00:00Z"
          },
          "data": {
            "USD": {
              "code": "USD",
              "value": 1
            },
            "EUR": {
              "code": "EUR",
              "value": 0.9
            }
          }
        }
        """#,
        .exchangeRateHost: #"""
        {
          "success": true,
          "timestamp": 1790985600,
          "source": "USD",
          "quotes": {
            "USDEUR": 0.9
          }
        }
        """#,
        // Shaped like the live Data Download Program file: quoted cells and the label `Unique Identifier: ` with a
        // trailing space. `RXI$US` is dollars per euro and `RXI` is Canadian dollars per US dollar.
        .federalReserve: """
        "Series Description","Euro area / U.S. dollar","Canadian dollar / U.S. dollar"
        "Unit:","Currency:_Per_EUR","Currency:_Per_USD"
        "Multiplier:","1","1"
        "Currency:","EUR","CAD"
        "Unique Identifier: ","H10/H10/RXI$US_N.B.EU","H10/H10/RXI_N.B.CA"
        "Time Period","RXI$US_N.B.EU","RXI_N.B.CA"
        2026-10-02,1.1367,1.4169
        """,
        .treasury: #"""
        {
          "data": [
            {
              "record_date": "2026-09-30",
              "country_currency_desc": "Euro Zone-Euro",
              "exchange_rate": "0.9",
              "effective_date": "2026-09-30"
            }
          ],
          "meta": {
            "total-count": 1,
            "total-pages": 1
          },
          "links": {}
        }
        """#,
        .tbc: #"""
        {
          "commercialRatesList": [
            {
              "currency": "USD",
              "buy": 2.6,
              "sell": 2.7
            },
            {
              "currency": "EUR",
              "buy": 2.86,
              "sell": 2.97
            }
          ]
        }
        """#,
    ]

    static func payload(_ source: FXSource) -> String { payloads[source] ?? "" }

    @Test(arguments: FXSource.allCases) func allSourceReads(_ source: FXSource) async throws {
        let client = FXProviderClient(
            source: source,
            dependencies: FXDependencies(
                transport: FXFixtureTransport(Self.payload(source)),
                credentials: FXFixtureCredential(), now: { Date(timeIntervalSince1970: 1_791_072_000) }),
            options: try FXProviderOptions())
        let table = try await client.fetch(FXQuery(source: source, currencies: ["USD", "EUR"]))
        #expect(table.source == source)
        #expect(!table.observations.isEmpty)
        #expect(table.observations.allSatisfy { $0.quote.value.isPositive })
    }
}
