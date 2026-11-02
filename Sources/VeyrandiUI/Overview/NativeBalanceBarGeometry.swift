/// Renderer-only widths of the capital balance bar (DESIGN.md section 5, track and strip language). The two
/// segments share the width of the bar less one gap, in proportion to their weights. A segment shorter than its
/// round cap stays hidden, and the other segment then takes the whole bar.
enum NativeBalanceBarGeometry {
    static func widths(
        netWeight: Double, liabilitiesWeight: Double, width: Double, gap: Double, cap: Double
    ) -> (net: Double, liabilities: Double) {
        guard width.isFinite, width > 0 else { return (0, 0) }
        var net = netWeight.isFinite ? max(0, netWeight) : 0
        var liabilities = liabilitiesWeight.isFinite ? max(0, liabilitiesWeight) : 0
        // A hidden segment frees its share, so at most two rounds are needed.
        for _ in 0..<2 {
            let total = net + liabilities
            guard total > 0 else { return (0, 0) }
            let available = max(0, width - (net > 0 && liabilities > 0 ? gap : 0))
            let netWidth = available * net / total
            let liabilitiesWidth = available * liabilities / total
            if net > 0, netWidth < cap {
                net = 0
            } else if liabilities > 0, liabilitiesWidth < cap {
                liabilities = 0
            } else {
                return (netWidth, liabilitiesWidth)
            }
        }
        return (0, 0)
    }
}
