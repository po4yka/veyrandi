enum NativeDataPath: Hashable, CaseIterable {
    case device
    case cloud

    init(cloud: Bool) { self = cloud ? .cloud : .device }

    var symbol: String {
        switch self {
        case .device: "lock"
        case .cloud: "arrow.up.right"
        }
    }
}
