#!/usr/bin/env python3
"""Convert the OECD average annual wages and the Geostat average monthly earnings to the bundled file.

Usage: tools/average_pay.py --oecd wages.csv --geostat wages.json --read YYYY-MM-DD --output AveragePay.json

Download the OECD table as CSV:
  https://sdmx.oecd.org/public/rest/data/OECD.ELS.SAE,DSD_EARNINGS@AV_AN_WAGE,/all?lastNObservations=1
      &dimensionAtObservation=AllDimensions&format=csvfile
Send this body with POST to the Geostat table
https://pc-axis.geostat.ge/PXweb/api/v1/en/Database/Social%20Statistics/Labour/Wages_Nace2.px :
  {"query": [{"code": "Sex, Sectors", "selection": {"filter": "item", "values": ["0"]}},
             {"code": "Economic Activity", "selection": {"filter": "item", "values": ["0"]}},
             {"code": "Years", "selection": {"filter": "all", "values": ["*"]}},
             {"code": "Quarters", "selection": {"filter": "item", "values": ["4"]}}],
   "response": {"format": "json-stat"}}
The tool keeps the newest value of each country in national currency and current prices, rounded half-even to a whole
unit. An OECD country that COUNTRY does not name stops the run.
"""
import argparse
import csv
import json
import pathlib
from decimal import ROUND_HALF_EVEN, Decimal

COUNTRY = {
    'AUS': 'AU', 'AUT': 'AT', 'BEL': 'BE', 'BGR': 'BG', 'CAN': 'CA', 'CHE': 'CH', 'CHL': 'CL', 'COL': 'CO', 'CRI': 'CR',
    'CZE': 'CZ', 'DEU': 'DE', 'DNK': 'DK', 'ESP': 'ES', 'EST': 'EE', 'FIN': 'FI', 'FRA': 'FR', 'GBR': 'GB', 'GRC': 'GR',
    'HRV': 'HR', 'HUN': 'HU', 'IRL': 'IE', 'ISL': 'IS', 'ISR': 'IL', 'ITA': 'IT', 'JPN': 'JP', 'KOR': 'KR', 'LTU': 'LT',
    'LUX': 'LU', 'LVA': 'LV', 'MEX': 'MX', 'NLD': 'NL', 'NOR': 'NO', 'NZL': 'NZ', 'POL': 'PL', 'PRT': 'PT', 'ROU': 'RO',
    'SVK': 'SK', 'SVN': 'SI', 'SWE': 'SE', 'TUR': 'TR', 'USA': 'US',
}


def whole(value):
    return int(Decimal(value).quantize(Decimal(1), rounding=ROUND_HALF_EVEN))


def oecd(text):
    countries = {}
    for row in csv.DictReader(text.splitlines()):
        if row['PRICE_BASE'] != 'V' or row['REF_AREA'] == 'OECD':
            continue
        code, year = COUNTRY[row['REF_AREA']], int(row['TIME_PERIOD'])
        if row['UNIT_MULT'] not in ('', '0') or row['PAY_PERIOD'] != 'A' or code in countries:
            raise SystemExit(f"Unexpected OECD row for {row['REF_AREA']}.")
        countries[code] = {
            'amount': whole(row['OBS_VALUE']), 'currency': row['UNIT_MEASURE'], 'year': year, 'source': 'oecd'}
    return countries


def geostat(text):
    table = json.loads(text, parse_float=str)['dataset']
    years = table['dimension']['Years']['category']
    if table['dimension']['size'] != [1, 1, len(years['label']), 1]:
        raise SystemExit('Unexpected Geostat table.')
    values = {int(years['label'][key]): table['value'][index] for key, index in years['index'].items()}
    year = max(year for year, value in values.items() if value is not None)
    return {'GE': {'amount': whole(values[year]), 'currency': 'GEL', 'year': year, 'source': 'geostat'}}


def main():
    parser = argparse.ArgumentParser()
    for name in ('oecd', 'geostat', 'read', 'output'):
        parser.add_argument('--' + name, required=True)
    arguments = parser.parse_args()
    countries = oecd(pathlib.Path(arguments.oecd).read_text(encoding='utf-8-sig'))
    countries |= geostat(pathlib.Path(arguments.geostat).read_text())
    read = dict(zip(('year', 'month', 'day'), map(int, arguments.read.split('-')), strict=True))
    document = {'read': read, 'countries': countries}
    pathlib.Path(arguments.output).write_text(json.dumps(document, separators=(',', ':'), sort_keys=True) + '\n')
    print(f'{len(countries)} countries')


if __name__ == '__main__':
    main()
