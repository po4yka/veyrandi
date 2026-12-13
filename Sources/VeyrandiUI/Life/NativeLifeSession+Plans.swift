#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    extension NativeLifeSession {
        func updatePlan(_ id: UUID, at now: Date, _ edit: (inout NativePlan) throws -> Void) async -> Bool {
            await update { book in
                guard let index = book.plans.firstIndex(where: { $0.id == id }) else {
                    throw DomainValidationError.missingReference("plan")
                }
                try edit(&book.plans[index])
                book.plans[index].updatedAt = max(now, book.plans[index].createdAt)
            }
        }
    }
#endif
