"""The average pay tool keeps current prices in national currency, rounds half-even, and takes the newest Geostat year."""
import importlib.util
import json
import pathlib
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
SPEC = importlib.util.spec_from_file_location("average_pay", ROOT / "tools/average_pay.py")
average_pay = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(average_pay)

HEADER = 'REF_AREA,UNIT_MEASURE,PAY_PERIOD,PRICE_BASE,TIME_PERIOD,OBS_VALUE,UNIT_MULT\n'


def geostat(values, size=None):
    years = [str(2023 + index) for index in range(len(values))]
    labels = {str(index): year for index, year in enumerate(years)}
    return json.dumps({'dataset': {'value': values, 'dimension': {
        'size': size or [1, 1, len(values), 1],
        'Years': {'category': {'index': {key: int(key) for key in labels}, 'label': labels}}}}})


class AveragePayTests(unittest.TestCase):
    def test_oecd_keeps_current_prices_and_rounds_half_even(self):
        rows = ('GBR,GBP,A,V,2025,46510.5,0\nGBR,GBP,A,Q,2025,1,0\nISL,ISK,A,V,2024,12558957.5,\n'
                'OECD,USD_PPP,A,V,2025,1,0\n')
        self.assertEqual(average_pay.oecd(HEADER + rows), {
            'GB': {'amount': 46510, 'currency': 'GBP', 'year': 2025, 'source': 'oecd'},
            'IS': {'amount': 12558958, 'currency': 'ISK', 'year': 2024, 'source': 'oecd'}})

    def test_oecd_stops_on_a_row_that_it_does_not_know(self):
        with self.assertRaises(KeyError):
            average_pay.oecd(HEADER + 'BRA,BRL,A,V,2025,1,0\n')
        for row in ('GBR,GBP,M,V,2025,1,0\n', 'GBR,GBP,A,V,2025,1,3\n', 'GBR,GBP,A,V,2025,1,0\n' * 2):
            with self.assertRaises(SystemExit):
                average_pay.oecd(HEADER + row)

    def test_geostat_takes_the_newest_year_with_a_value(self):
        self.assertEqual(average_pay.geostat(geostat([1970.8, 2165.2, None])), {
            'GE': {'amount': 2165, 'currency': 'GEL', 'year': 2024, 'source': 'geostat'}})
        with self.assertRaises(SystemExit):
            average_pay.geostat(geostat([1970.8, 2165.2], size=[2, 1, 2, 1]))


if __name__ == '__main__':
    unittest.main()
