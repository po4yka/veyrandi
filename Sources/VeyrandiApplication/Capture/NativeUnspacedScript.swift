extension Character {
    var isUnspacedScript: Bool {
        guard let scalar = unicodeScalars.first else { return false }
        return scalar.properties.isIdeographic || (0x3040...0x30FF).contains(scalar.value)
    }

    var isSpacedLetter: Bool { isLetter && !isUnspacedScript }
}
