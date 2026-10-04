enum CalculationGraph {
    static func ordered(_ program: CalculationProgram) throws -> [CalculationInstruction] {
        let map = Dictionary(uniqueKeysWithValues: program.instructions.map { ($0.id, $0) })
        try requireReachable(program, map: map)
        var pending = map
        var ordered: [CalculationInstruction] = []
        var done: Set<CalculationStepID> = []
        for operand in program.instructions.flatMap({ $0.operation.operands }) + [program.output] {
            if case .step(let id) = operand, map[id] == nil {
                throw DomainValidationError.missingReference("calculation step \(id.rawValue)")
            }
        }
        while !pending.isEmpty {
            let ready = pending.values.filter { instruction in
                instruction.operation.operands.allSatisfy { operand in
                    if case .step(let id) = operand { return done.contains(id) }
                    return true
                }
            }.sorted { $0.id < $1.id }
            guard !ready.isEmpty else { throw DomainValidationError.invalidState("cyclic calculation") }
            for instruction in ready {
                ordered.append(instruction)
                done.insert(instruction.id)
                pending.removeValue(forKey: instruction.id)
            }
        }
        return ordered
    }
    private static func requireReachable(
        _ program: CalculationProgram, map: [CalculationStepID: CalculationInstruction]
    ) throws {
        var pending = [program.output]
        var reachable: Set<CalculationStepID> = []
        while let operand = pending.popLast() {
            if case .step(let id) = operand, reachable.insert(id).inserted, let instruction = map[id] {
                pending.append(contentsOf: instruction.operation.operands)
            }
        }
        guard reachable.count == map.count else {
            throw DomainValidationError.invalidValue("unreachable calculation step")
        }
    }
}
