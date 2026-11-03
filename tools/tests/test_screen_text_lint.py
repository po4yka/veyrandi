"""Screen text lint: layout captions and generated copy fail, content passes (DESIGN.md section 1, taste review C)."""
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
import screen_text_lint as lint  # noqa: E402

# Strings that the 2026-11-03 caption sweep removed from the mockups.
LAYOUT = {
    "A radial plot needs at least three subscriptions. The rows below show each cost.": "layout-pointer",
    "Show amounts with the eye button in the toolbar to see the record.": "control-pointer",
    "Change books with the space picker.": "control-pointer",
    "Select rows to see the new balance.": "purpose-clause",
    "This guide shows how to add a Veyrandi widget.": "tagline",
    "Solid: recorded. Dashed: planned.": "key-sentence",
    "A dot is a charge; a large dot is a charge above €20.": "key-sentence",
    "Tap to start": "gesture-instruction",
}
# Content: values, names, states, choices, actions, and consequences.
CONTENT = (
    "Amounts are hidden", "Enter an amount above zero.", "Possible match", "Estimate", "No records yet.",
    "Show sidebar", "Balance on 24 Sep 2026, {cur}", "Optional · not counted", "Paid with",
    "Nothing was changed.",
    "A card debt is a negative number.", "Next 12 months, planned: {amount}",
)


class RuleTests(unittest.TestCase):
    def test_each_removed_layout_caption_breaks_its_rule(self):
        for text, rule in LAYOUT.items():
            with self.subTest(text=text):
                self.assertIn(rule, [name for name, _ in lint.check_text(text)])

    def test_content_text_passes(self):
        for text in CONTENT:
            with self.subTest(text=text):
                self.assertEqual(lint.check_text(text), [])


# Generated copy in EN and RU, and the content twin that each rule must pass.
COPY = {
    "Effortless budgeting for you": "slop-phrase",
    "Search anything…": "slop-phrase",
    "Paid by John Doe": "slop-phrase",
    "Бесшовный импорт выписок": "slop-phrase",
    "Бесшовную синхронизацию счетов": "slop-phrase",
    "Синхронизация с бесшовной интеграцией": "slop-phrase",
    "Революционным способом": "slop-phrase",
    "Elevate your budget": "slop-phrase",
    "Отличная работа, бюджет в норме": "slop-phrase",
    "Good morning, Anna": "greeting",
    "Hi Anna": "greeting",
    "Доброе утро, Анна": "greeting",
    "Привет! Вот ваш месяц": "greeting",
    "Expense +12%": "delta-no-comparator",
    "Расходы \u221212 % за неделю": "delta-no-comparator",
}
COPY_CONTENT = (
    "Unlock with Face ID", "Unlock and make protected changes", "Backed up just now", "Search", "Hide amounts",
    "Быстрее темпа", "Простой бюджет", "Highlights", "Hint", "Expense +12% vs August", "Spent 4% less than last week",
    "+12 % к прошлой неделе", "На 8 % больше, чем к этому дню прошлой недели", "\u221212% с 1 сентября",
    "\u2212\u20ac40.00", "+\u20ac1,250.00 income", "2-3% fee", "Seamstress", "Пятница, добрый вечер",
    "Elevated risk", "Elevated spending this week", "Просто", "Быстрый ввод", "Бесшовка",
    "По сравнению с прошлым месяцем: +12 %", "vs August +12%", "+12 % относительно августа", "+4% over last month",
)


class CopyRuleTests(unittest.TestCase):
    def test_each_generated_phrase_breaks_its_rule(self):
        for text, rule in COPY.items():
            with self.subTest(text=text):
                self.assertIn(rule, [name for name, _ in lint.check_text(text)])

    def test_content_and_command_words_pass(self):
        for text in COPY_CONTENT:
            with self.subTest(text=text):
                self.assertEqual(lint.check_text(text), [])

    def test_an_english_phrase_takes_its_endings_and_a_russian_phrase_matches_whole_words(self):
        self.assertTrue(lint.check_text("Streamlined budgets"))
        self.assertTrue(lint.check_text("Skyrocketing savings"))
        self.assertEqual(lint.check_text("Supercharger, Oslo"), [])
        self.assertEqual(lint.check_text("Небесшовный шов"), [])
        self.assertEqual(lint.check_text("Упсала"), [])

    def test_a_second_label_for_one_command_names_the_first_label(self):
        self.assertEqual(lint.check_text("Try again"),
                         [("label-synonym", "is a second label for one command; use \"Retry\" (taste review B2)")])
        self.assertIn("\"Повторить\"", lint.check_text("Попробовать ещё раз")[0][1])
        for text in ("Retry", "Повторить", "Could not import. Try again."):
            with self.subTest(text=text):
                self.assertEqual(lint.check_text(text), [])


class ExtractionTests(unittest.TestCase):
    def test_mockup_copy_is_read_and_review_notes_are_not(self):
        page = (
            "<p class=\"help\">${esc(tr('Select rows to see the new balance.'))}</p>\n"
            "  emptyKey: ['Add a debt to see its payments.', 'Добавьте долг, чтобы видеть платежи.'],\n"
            "  'Toolbar': 'Панель', 'Change books with the space picker.': 'Меняйте книги.',\n"
            "<li>Review note: the rows below show each cost.</li>\n"
        )
        found = {(f.text, f.line) for f in lint.lint_source("docs/design/mockups/x.html", page, allow=set())}
        self.assertEqual(found, {("Select rows to see the new balance.", 1), ("Add a debt to see its payments.", 2),
                                 ("Change books with the space picker.", 3)})

    def test_the_russian_side_of_a_pair_and_an_entry_is_read(self):
        page = (
            "  greet: ['Overview', 'Доброе утро, Анна'],\n"
            "  'Balance': 'Бесшовный баланс',\n"
            "  'Search': 'Поиск',\n"
        )
        found = {(f.text, f.line, f.rule) for f in lint.lint_source("docs/design/mockups/x.html", page, allow=set())}
        self.assertEqual(found, {("Доброе утро, Анна", 1, "greeting"), ("Бесшовный баланс", 2, "slop-phrase")})

    def test_string_catalog_reads_each_russian_string_unit(self):
        catalog = json.dumps({"sourceLanguage": "en", "strings": {
            "greeting": {"localizations": {
                "en": {"stringUnit": {"state": "translated", "value": "Overview"}},
                "ru": {"stringUnit": {"state": "translated", "value": "Привет, Анна"}}}},
            "records": {"localizations": {"ru": {"variations": {"plural": {
                "one": {"stringUnit": {"state": "translated", "value": "%lld запись"}},
                "other": {"stringUnit": {"state": "translated", "value": "Бесшовно: %lld записей"}}}}}}},
        }})
        found = lint.lint_source("App/Localizable.xcstrings", catalog, allow=set())
        self.assertEqual(sorted((f.text, f.rule) for f in found),
                         [("Бесшовно: %lld записей", "slop-phrase"), ("Привет, Анна", "greeting")])

    def test_a_bare_key_entry_and_the_russian_forms_of_a_plural_array_are_read(self):
        page = (
            "const RU = {\n  Budget: 'Бесшовный бюджет', Accounts: 'Счета',\n};\n"
            "const CHARGES = [['charge', 'charges'], ['списание', 'бесшовных списания', 'списаний']];\n"
        )
        found = {(f.text, f.line) for f in lint.lint_source("docs/design/mockups/x.html", page, allow=set())}
        self.assertEqual(found, {("Бесшовный бюджет", 2), ("бесшовных списания", 4)})

    def test_string_catalog_reads_each_english_variation(self):
        catalog = json.dumps({"sourceLanguage": "en", "strings": {"%lld rows": {"localizations": {"en": {"variations": {
            "plural": {"one": {"stringUnit": {"state": "translated", "value": "%lld row"}},
                       "other": {"stringUnit": {"state": "translated", "value": "%lld rows below"}}}}}}}}})
        found = lint.lint_source("App/Localizable.xcstrings", catalog, allow=set())
        self.assertEqual([(f.text, f.rule) for f in found], [("%lld rows below", "layout-pointer")])

    def test_string_catalog_reads_the_english_value(self):
        catalog = json.dumps({"sourceLanguage": "en", "strings": {
            "radial.note": {"localizations": {"en": {"stringUnit": {"state": "translated",
                                                                    "value": "The rows below show each cost."}}}},
            "Amounts are hidden": {},
        }})
        found = lint.lint_source("App/Localizable.xcstrings", catalog, allow=set())
        self.assertEqual([(f.text, f.rule) for f in found], [("The rows below show each cost.", "layout-pointer")])

    def test_allowed_text_passes_and_a_stale_entry_is_reported(self):
        with tempfile.TemporaryDirectory() as directory:
            allow = Path(directory) / "allow.json"
            allow.write_text(json.dumps({"allow": [
                {"text": "Open Veyrandi to see it.", "kind": "accepted", "reason": "test"},
                {"text": "Gone to see.", "kind": "debt", "reason": "test"}]}))
            page = Path(directory) / "page.html"
            page.write_text("tr('Open Veyrandi to see it.')\n")
            with patch.object(lint, "ALLOW_PATH", allow), patch.object(lint, "ROOT", Path(directory)):
                findings = lint.lint_paths([page], root=Path(directory), stale=True)
        self.assertEqual([(f.rule, f.text) for f in findings], [("stale-allow", "Gone to see.")])


class RepositoryTests(unittest.TestCase):
    def test_repository_screen_text_passes(self):
        result = subprocess.run([sys.executable, str(ROOT / "tools/screen_text_lint.py"), "--check"],
                                capture_output=True, text=True, cwd=ROOT, check=False)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)


if __name__ == "__main__":
    unittest.main()
