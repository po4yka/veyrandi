"""The time-use tool keeps one wave per country and sex, adds the US entry, and adds the estimate entry."""
import importlib.util
import itertools
import json
import pathlib
import subprocess
import sys
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
SPEC = importlib.util.spec_from_file_location("time_use", ROOT / "tools/time_use.py")
time_use = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(time_use)

AGES_2020 = [age for age, _ in time_use.BANDS_2020]
AGES_2010 = [age for age, _ in time_use.BANDS_2010]


def json_stat(dimensions, values):
    ids = list(dimensions)
    sizes = [len(dimensions[key]) for key in ids]
    document = {'id': ids, 'size': sizes, 'value': {},
                'dimension': {key: {'category': {'index': {code: index for index, code in enumerate(codes)}}}
                              for key, codes in dimensions.items()}}
    for flat, combination in enumerate(itertools.product(*dimensions.values())):
        value = values(dict(zip(ids, combination, strict=True)))
        if value is not None:
            document['value'][str(flat)] = value
    return document


def wave_2020(countries, leisure=None, missing=()):
    def value(cell):
        if (cell['geo'], cell['sex'], cell['age']) in missing:
            return None
        if cell['acl18'] == 'AC01':
            return '8:00'
        return (leisure or {}).get((cell['geo'], cell['sex'], cell['age']), '5:00')
    return json_stat({'freq': ['A'], 'sex': ['T', 'M', 'F'], 'age': AGES_2020, 'acl18': ['AC01', 'AC4-8_998_X_713'],
                      'unit': ['TIME_SP'], 'geo': countries, 'time': ['2020']}, value)


def wave_2010(countries):
    def value(cell):
        return '8:30' if cell['acl00'] == 'AC01' else ('4:10' if cell['time'] == '2010' else '3:00')
    return json_stat({'freq': ['A'], 'unit': ['TIME_SP'], 'sex': ['T', 'M', 'F'], 'age': AGES_2010,
                      'acl00': ['AC01', 'AC4-8'], 'geo': countries, 'time': ['2000', '2010']}, value)


ATUS = {'year': 2025, 'bands': [15, 20, 25, 35, 45, 55, 65, 75],
        'sleep': {'combined': 9.03, 'male': 8.93, 'female': 9.0},
        'leisure': {choice: [5.0, 4.5, 4.5, 4.0, 4.25, 5.0, 7.0, 7.5] for choice in ('combined', 'male', 'female')}}


def entry(document, country, sex):
    return next(item for item in document['entries'] if item['country'] == country and item['sex'] == sex)


class TimeUseTests(unittest.TestCase):
    def test_complete_2020_bands_use_wave_2020(self):
        document = time_use.build(wave_2020(['DE']), wave_2010(['DE']), ATUS, '2026-12-05')
        german = entry(document, 'DE', 'male')
        self.assertEqual((german['wave'], german['dataset'], german['source']), (2020, 'tus_20age', 'Eurostat'))
        self.assertEqual([band['from'] for band in german['bands']], [15, 25, 35, 45, 55, 65, 75])
        self.assertEqual(german['bands'][3], {'from': 45, 'sleepMinutes': 480, 'leisureMinutes': 300})

    def test_empty_2020_band_uses_wave_2010(self):
        tus20 = wave_2020(['FI'], missing={('FI', 'F', 'Y_GE75')})
        document = time_use.build(tus20, wave_2010(['FI']), ATUS, '2026-12-05')
        self.assertEqual(entry(document, 'FI', 'male')['wave'], 2020)
        finnish = entry(document, 'FI', 'female')
        self.assertEqual((finnish['wave'], finnish['dataset']), (2010, 'tus_00age'))
        self.assertEqual([band['from'] for band in finnish['bands']], [15, 20, 25, 45, 65])
        self.assertEqual(finnish['bands'][0], {'from': 15, 'sleepMinutes': 510, 'leisureMinutes': 250})

    def test_incomplete_waves_give_no_entry(self):
        tus20 = wave_2020(['AT'], missing={('AT', 'M', 'Y15-24')})
        document = time_use.build(tus20, wave_2010([]), ATUS, '2026-12-05')
        self.assertFalse(any(item['country'] == 'AT' and item['sex'] == 'male' for item in document['entries']))

    def test_country_codes_and_excluded_countries(self):
        document = time_use.build(wave_2020(['NO']), wave_2010(['EL', 'UK']), ATUS, '2026-12-05')
        countries = {item['country'] for item in document['entries']}
        self.assertIn('GR', countries)
        self.assertNotIn('UK', countries)
        self.assertNotIn('GB', countries)

    def test_us_entry_uses_sleep_of_the_sex_for_every_band(self):
        document = time_use.build(wave_2020([]), wave_2010([]), ATUS, '2026-12-05')
        american = entry(document, 'US', 'female')
        self.assertEqual((american['wave'], american['dataset'], american['source']), (2025, 'ATUS', 'BLS'))
        self.assertEqual({band['sleepMinutes'] for band in american['bands']}, {540})
        self.assertEqual([band['leisureMinutes'] for band in american['bands']], [300, 270, 270, 240, 255, 300, 420, 450])

    def test_estimate_entry_is_the_median_of_the_2020_entries(self):
        leisure = {('AT', 'F', 'Y25-34'): '4:00', ('BG', 'F', 'Y25-34'): '5:00', ('DE', 'F', 'Y25-34'): '6:00'}
        document = time_use.build(wave_2020(['AT', 'BG', 'DE'], leisure), wave_2010(['FR']), ATUS, '2026-12-05')
        estimate = entry(document, 'estimate', 'female')
        self.assertEqual(estimate['count'], 3)
        self.assertEqual(estimate['bands'][1], {'from': 25, 'sleepMinutes': 480, 'leisureMinutes': 300})

    def test_command_writes_the_file(self):
        with tempfile.TemporaryDirectory() as name:
            folder = pathlib.Path(name)
            for file, content in (('20.json', wave_2020(['DE'])), ('00.json', wave_2010(['FR'])), ('atus.json', ATUS)):
                (folder / file).write_text(json.dumps(content))
            subprocess.run([sys.executable, str(ROOT / 'tools/time_use.py'), '--tus20', str(folder / '20.json'),
                            '--tus00', str(folder / '00.json'), '--atus', str(folder / 'atus.json'),
                            '--terms-read', '2026-12-05', '--output', str(folder / 'out.json')],
                           check=True, capture_output=True)
            document = json.loads((folder / 'out.json').read_text())
            self.assertEqual(document['termsRead'], '2026-12-05')
            self.assertEqual(entry(document, 'FR', 'combined')['wave'], 2010)


if __name__ == '__main__':
    unittest.main()
