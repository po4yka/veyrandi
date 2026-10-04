extension CalculationGap {
    var stableDescription: String {
        let key = reference.calculationOrder
        switch self {
        case .missingRecord: return "missing record: \(key)"
        case .missingField(let field, let reason): return "missing field: \(key).\(field.name): \(reason)"
        case .missingDate(_, let basis): return "missing date: \(key): \(basis.rawValue)"
        case .outsideDates: return "outside dates: \(key)"
        case .missingDependency(_, let dependency): return "missing dependency: \(key): \(dependency.calculationOrder)"
        }
    }
}
