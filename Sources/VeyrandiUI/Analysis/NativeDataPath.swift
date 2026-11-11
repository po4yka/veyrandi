/// Where the data of an AI request goes. A data-path line carries the glyph of its route, not an AI glyph.
enum NativeDataPath: Hashable, CaseIterable {
    /// The device route sends nothing.
    case device
    /// A cloud route sends to a named recipient.
    case cloud

    init(cloud: Bool) { self = cloud ? .cloud : .device }

    var symbol: String {
        switch self {
        case .device: "lock"
        case .cloud: "arrow.up.right"
        }
    }
}
