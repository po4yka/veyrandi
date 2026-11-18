import Foundation

extension NativeEntryDraft {
    /// Use only after the original review is abandoned through the authoritative receipt boundary.
    public func startingFreshReview() throws -> Self {
        var fresh = try Self(
            id: id, spaceID: spaceID, kind: kind, inputLocaleIdentifier: inputLocaleIdentifier,
            amountText: amountText, receivedText: receivedText, feeText: feeText, rateText: rateText,
            source: source, destination: destination, category: category, date: date, note: note,
            operationID: UUID(), eventID: eventID, componentID: componentID, classificationID: classificationID,
            feeID: feeID, sourceMovementID: sourceMovementID, destinationMovementID: destinationMovementID,
            feeMovementID: feeMovementID, originalUnits: originalUnits, repeatedEvent: repeatedEvent,
            original: original,
            overviewTripID: overviewTripID, planPayment: planPayment, counterparty: counterparty, tags: tags,
            excludedFromReports: excludedFromReports, ruleChoiceConfirmed: ruleChoiceConfirmed,
            amountCurrency: amountCurrency, foreignCurrency: foreignCurrency, namedTemplate: namedTemplate,
            place: place)
        fresh.captureSource = captureSource
        return fresh
    }
}
