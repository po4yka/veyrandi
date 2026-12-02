#!/usr/bin/env python3
"""Convert the Eurostat activity-limitation prevalence and the published healthy life years to the bundled file.

Usage: tools/healthy_years.py --prevalence hlth_silc_12.json --published hlth_hlye.json --terms-read YYYY-MM-DD
           [--year 2024] --output HealthyYears.json

Download the two JSON-stat files from the Eurostat dissemination API:
  .../statistics/1.0/data/hlth_silc_12?lang=EN&unit=PC&quant_inc=TOTAL&lev_limit=SM_SEV&time=2024
      &age=Y16-24&age=Y25-34&age=Y35-44&age=Y45-54&age=Y55-64&age=Y65-74&age=Y75-84&age=Y_GE85
  .../statistics/1.0/data/hlth_hlye?lang=EN
The tool keeps each country and sex that has all eight prevalence bands and the published healthy life years at 50
and 65 of the same year. The Swift test HealthyYearsTests checks the Sullivan result against those published values.
"""
import argparse
import json
import pathlib

BANDS = [('Y16-24', 16), ('Y25-34', 25), ('Y35-44', 35), ('Y45-54', 45), ('Y55-64', 55), ('Y65-74', 65),
         ('Y75-84', 75), ('Y_GE85', 85)]
SEXES = {'T': 'combined', 'F': 'female', 'M': 'male'}
COUNTRY = {'EL': 'GR', 'UK': 'GB'}
BASE = 'https://ec.europa.eu/eurostat/api/dissemination/statistics/1.0/data/'


def cells(document):
    ids, sizes = document['id'], document['size']
    names = {key: {index: code for code, index in document['dimension'][key]['category']['index'].items()}
             for key in ids}
    for flat, value in document['value'].items():
        position, coordinates = int(flat), []
        for size in reversed(sizes):
            coordinates.append(position % size)
            position //= size
        coordinates.reverse()
        yield {key: names[key][coordinates[index]] for index, key in enumerate(ids)}, value


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--prevalence', required=True)
    parser.add_argument('--published', required=True)
    parser.add_argument('--terms-read', required=True)
    parser.add_argument('--year', default='2024')
    parser.add_argument('--output', required=True)
    arguments = parser.parse_args()
    prevalence, published = {}, {}
    for cell, value in cells(json.loads(pathlib.Path(arguments.prevalence).read_text())):
        if cell['time'] == arguments.year:
            prevalence[(cell['geo'], cell['sex'], cell['age'])] = value
    for cell, value in cells(json.loads(pathlib.Path(arguments.published).read_text())):
        if cell['time'] == arguments.year and cell['unit'] == 'YR':
            published[(cell['geo'], cell['sex'], cell['hlth_hle'])] = value
    countries = {}
    for geo in sorted({key[0] for key in prevalence}):
        if len(geo) != 2:
            continue
        for sex, choice in SEXES.items():
            bands = [prevalence.get((geo, sex, band)) for band, _ in BANDS]
            at50, at65 = published.get((geo, sex, 'HLY_Y50')), published.get((geo, sex, 'HLY_Y65'))
            if None in bands or at50 is None or at65 is None:
                continue
            countries.setdefault(COUNTRY.get(geo, geo), {})[choice] = {
                'prevalence': bands, 'published': {'50': at50, '65': at65}}
    document = {
        'version': 'Eurostat ' + arguments.year,
        'year': int(arguments.year),
        'source': 'Eurostat (' + arguments.year + '). hlth_silc_12, Level of disability (activity limitation); '
                  'hlth_hlye, Healthy life years.',
        'sourceURL': BASE + 'hlth_silc_12',
        'terms': 'Eurostat copyright notice: reuse authorised provided the source is acknowledged',
        'termsURL': 'https://ec.europa.eu/eurostat/web/main/help/copyright-notice',
        'termsRead': arguments.terms_read,
        'bands': [start for _, start in BANDS],
        'countries': countries,
    }
    pathlib.Path(arguments.output).write_text(json.dumps(document, separators=(',', ':'), sort_keys=True) + '\n')
    print(f'{len(countries)} countries, {sum(len(value) for value in countries.values())} tables')


if __name__ == '__main__':
    main()
