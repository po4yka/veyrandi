#if DEBUG
    import Foundation

    enum LumenLabThread {
        static let count = LumenHeroThreads.count
        static let lit = 0.7
        static let out = 0.22

        static func speed(pace: Double) -> Double {
            min(max(pace, 0.5), 2)
        }
    }
#endif
