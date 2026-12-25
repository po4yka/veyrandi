struct NativeLifeLineScale: Hashable {
    let age: Double
    let low: Double
    let median: Double
    let high: Double
    let free: Double?

    init(age: Int, low: Int, median: Int, high: Int, independence years: Double?) {
        let end = max(1, Double(age + high))
        self.age = Double(age) / end
        self.low = Double(age + low) / end
        self.median = Double(age + median) / end
        self.high = 1
        free = years.flatMap { $0.isFinite && $0 >= 0 && Double(age) + $0 <= end ? (Double(age) + $0) / end : nil }
    }
}
