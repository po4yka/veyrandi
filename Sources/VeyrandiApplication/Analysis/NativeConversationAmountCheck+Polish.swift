extension NativeConversationAmountCheck {
    static let polishWords = NativeAmountWords(
        exact: [
            "zł", "złoty", "złote", "złotych", "złotego", "złotym", "złotymi", "złotówka", "złotówki", "złotówek",
            "złotówkę", "grosz", "grosze", "groszy", "grosza", "tys", "bln", "dolary", "dolarów", "funt", "funty",
            "funtów", "franki", "franków", "korona", "korony", "koron", "rubel", "hrywna", "hrywny", "hrywien", "setki",
            "setek", "dziesiątki", "dziesiątek",
            "jenów",
        ],
        parts: ["tysiąc", "tysięc", "milion"],
        numbers: [
            "dwa", "dwie", "dwóch", "dwoma", "dwom", "trzy", "trzech", "trzem", "trzema", "cztery", "czterech",
            "czterem", "czterema", "pięć", "pięciu", "pięcioma", "sześć", "sześciu", "siedem", "siedmiu", "osiem",
            "ośmiu", "dziewięć", "dziewięciu", "dziesięć", "dziesięciu", "sto", "stu", "dwieście", "dwustu",
            "trzysta", "trzystu", "czterysta", "czterystu", "pięćset", "pięciuset", "sześćset", "sześciuset",
            "siedemset", "siedmiuset", "osiemset", "ośmiuset", "dziewięćset", "dziewięciuset", "tuzin", "tuzina",
            "półtora", "półtorej",
        ],
        numberStarts: [
            "jedenaś", "dwanaś", "trzynaś", "czternaś", "piętnaś", "szesnaś", "siedemnaś", "osiemnaś", "dziewiętnaś",
            "kilkanaś", "kilkadziesiąt", "kilkaset", "kilkuset", "jedenast", "dwanast", "trzynast", "czternast",
            "piętnast", "szesnast", "siedemnast", "osiemnast",
            "dziewiętnast", "dwadzie", "dwudziest", "trzydzie", "czterdzie", "pięćdzie", "sześćdzie", "siedemdzie",
            "osiemdzie", "dziewięćdzie",
        ],
        counted: [
            "dzień": .day, "dnia": .day, "dni": .day, "dniach": .day, "tydzień": .week, "tygodnia": .week,
            "tygodnie": .week, "tygodni": .week, "tygodniach": .week, "miesiąc": .month, "miesiąca": .month,
            "miesiące": .month, "miesięcy": .month, "miesiącach": .month, "lata": .year, "lat": .year,
            "latach": .year, "godzina": .hour, "godziny": .hour, "godzin": .hour, "godzinach": .hour,
            "transakcja": .record, "transakcję": .record, "transakcje": .record, "transakcji": .record,
            "transakcjach": .record, "wpis": .record, "wpisy": .record, "wpisów": .record, "wpisach": .record,
            "płatność": .record, "płatności": .record, "płatnościach": .record, "zakup": .record,
            "zakupy": .record, "zakupów": .record, "zakupach": .record, "opłata": .record, "opłaty": .record,
            "opłat": .record, "opłatach": .record, "raz": .record, "razy": .record, "kategoria": .category,
            "kategorię": .category, "kategorie": .category, "kategorii": .category, "kategoriach": .category,
            "konto": .account, "konta": .account, "kont": .account, "kontach": .account,
            "subskrypcja": .subscription, "subskrypcję": .subscription, "subskrypcje": .subscription,
            "subskrypcji": .subscription, "subskrypcjach": .subscription, "budżet": .budget, "budżetu": .budget,
            "budżety": .budget, "budżetów": .budget, "budżetach": .budget, "plan": .plan, "plany": .plan,
            "planów": .plan, "planach": .plan,
        ])
}
