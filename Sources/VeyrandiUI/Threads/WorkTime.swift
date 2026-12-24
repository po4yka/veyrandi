#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    struct WorkTime {
        let text: (shown: String, spoken: String)
        let phrase: FigureWords
    }

    extension FigureWords {
        func mapped(_ sentence: (String) -> String) -> FigureWords {
            .init(shown: sentence(shown), spoken: sentence(spoken))
        }
    }

    extension FigureRenderer {
        func workTime(_ hours: ExactRational?, estimated: Bool = false, inWorkDays: Bool = false) -> WorkTime? {
            guard let hours else { return nil }
            var entry = FigureEntry(
                hours: hours, money: FigureEntry.sign(of: [hours]), as: .level, estimated: estimated)
            entry.inWorkDays = inWorkDays
            guard !hours.isZero, NativeLifeTime.isUnderOneMinute(hours) else {
                return lifeTimes([entry])?.first.map { .init(text: $0.text, phrase: $0.phrase) }
            }
            guard inTime.showsTime else { return nil }
            let least = FigureWords(shown: localizer("< 1 min"), spoken: localizer("Less than 1 minute"))
            return .init(text: (least.shown, least.spoken), phrase: least)
        }

        func workTime(ofDay day: Int, _ time: NativeOwnedItemTime) -> (shown: String, spoken: String)? {
            workTime(time.hours(onDay: day), estimated: time.isEstimate)?.text
        }

        func line(of days: Double, aMonth: Bool = false) -> String? {
            workTime(ExactRational(ExactDecimal(integer: Int64(min(days, 1e9) * 8))), inWorkDays: true).map {
                aMonth
                    ? localizer("One line: \($0.phrase.shown) a month") : localizer("One line: \($0.phrase.shown)")
            }
        }
    }
#endif
