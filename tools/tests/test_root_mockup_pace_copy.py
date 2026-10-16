"""Short and spoken pace copy names monetary differences above/below uniform pace."""
from decimal import Decimal
import json
import unittest

from test_root_mockup_records import browser

FIXTURE = "const paceCase = (amount) => {\n  const input = scenarioInput('normal');\n  if (amount !== null) {\n    const categories = new Set(input.envelopes.map((envelope) => envelope.c));\n    input.ledger = input.ledger.filter((record) => !categories.has(record.category) || actualMinor(record.amount) >= 0);\n    input.ledger.push({id:'reviewed-pace-expense',date:'2026-09-24',category:'groceries',title:'Reviewed groceries',account:'Everyday',amount:'-' + amount});\n  }\n  D = deriveFixture(input);\n};\n"


class PlanningPaceCopyTests(unittest.TestCase):
    def read_cases(self, lang):
        return browser("run(" + json.dumps(FIXTURE) + ");" + """
const values=[];
for (const [kind,amount] of [['above','350.00'],['below','200.00'],['on','320.00'],['over',null]]) {
 for (const size of ['L','xxL']) {
  run(`paceCase(${JSON.stringify(amount)});S.screen='planning';S.size=${JSON.stringify(size)};render()`);
  values.push({kind,size,caption:q('svg.pace text.delta')?.textContent,spoken:q('svg.pace')?.getAttribute('aria-label'),
   figures:JSON.parse(run('JSON.stringify({spent:D.budget.spent,limit:D.budget.limit,paceAmount:D.budget.paceAmount,ahead:D.budget.ahead})'))});
 }
}
console.log(JSON.stringify(values));
""", lang)

    def test_short_copy_and_exact_derived_monetary_relations(self):
        captions = {'en': {'above':'€30.00 ahead','below':'€120.00 behind','on':'On pace','over':'€187.72 ahead'},
                    'ru': {'above':'30,00\u00a0€ сверх темпа','below':'120,00\u00a0€ ниже темпа','on':'В темпе','over':'187,72\u00a0€ сверх темпа'}}
        spent = {'above':'350.00','below':'200.00','on':'320.00','over':'507.72'}
        for lang in ('en','ru'):
            for item in self.read_cases(lang):
                with self.subTest(lang=lang, kind=item['kind'], size=item['size']):
                    self.assertEqual(item['caption'], captions[lang][item['kind']])
                    expected = Decimal(spent[item['kind']]) - Decimal('400.00') * Decimal(24) / Decimal(30)
                    self.assertEqual(Decimal(str(item['figures']['ahead'])), expected)
                    self.assertEqual(item['figures']['limit'],400)
                    self.assertEqual(item['figures']['paceAmount'],320)
                    self.assertEqual(Decimal(str(item['figures']['spent'])), Decimal(spent[item['kind']]))

    def test_spoken_over_limit_keeps_both_distinct_monetary_differences(self):
        for lang in ('en','ru'):
            for item in self.read_cases(lang):
                if item['kind'] != 'over':
                    continue
                with self.subTest(lang=lang,size=item['size']):
                    self.assertNotIn('быстрее',item['spoken'])
                    self.assertIn('107,72\u00a0€' if lang=='ru' else '€107.72',item['spoken'])
                    self.assertIn('187,72\u00a0€ сверх равномерного темпа' if lang=='ru' else '€187.72 ahead of even pace',item['spoken'])


if __name__ == '__main__':
    unittest.main()
