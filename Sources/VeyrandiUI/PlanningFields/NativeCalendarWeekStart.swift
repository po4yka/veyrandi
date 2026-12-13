#if os(iOS)
    import Foundation

    enum NativeCalendarWeekStart {
        static func firstWeekday(_ locale: Locale) -> Int { locale.calendar.firstWeekday }
    }
#endif
