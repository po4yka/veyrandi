#!/usr/bin/env python3
"""Convert the Eurostat time-use tables and the ATUS values to the bundled time-use file.

Usage: tools/time_use.py --tus20 tus_20age.json --tus00 tus_00age.json --atus tools/time_use_atus.json
           --terms-read YYYY-MM-DD --output TimeUse.json

Download the two JSON-stat files from the Eurostat dissemination API:
  .../statistics/1.0/data/tus_20age?lang=en&format=JSON&unit=TIME_SP
  .../statistics/1.0/data/tus_00age?lang=en&format=JSON&unit=TIME_SP
`tools/time_use_atus.json` holds the BLS ATUS values: sleep by sex from table 1 and leisure and sports by sex and age
from table 3. For each country and sex the tool keeps wave 2020 when each band has sleep and leisure, else wave 2010
under the same rule, else no entry. The estimate entry holds, for each sex and 2020 band, the median of the 2020 entries.
"""
import argparse
import json
import math
import pathlib
import statistics

BANDS_2020 = [('Y15-24', 15), ('Y25-34', 25), ('Y35-44', 35), ('Y45-54', 45), ('Y55-64', 55), ('Y65-74', 65),
              ('Y_GE75', 75)]
BANDS_2010 = [('Y15-20', 15), ('Y20-24', 20), ('Y25-44', 25), ('Y45-64', 45), ('Y_GE65', 65)]
WAVES = [('tus_20age', '2020', 'acl18', 'AC4-8_998_X_713', BANDS_2020), ('tus_00age', '2010', 'acl00', 'AC4-8', BANDS_2010)]
SEXES = {'F': 'female', 'M': 'male', 'T': 'combined'}
COUNTRY = {'EL': 'GR'}
EXCLUDED = {'UK'}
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


def minutes(value):
    hours, rest = str(value).split(':')
    return int(hours) * 60 + int(rest)


def eurostat_entries(document, dataset, wave, activity_key, leisure, bands):
    values = {}
    for cell, value in cells(document):
        if cell['time'] == wave and cell[activity_key] in ('AC01', leisure) and value is not None:
            values[(cell['geo'], cell['sex'], cell['age'], cell[activity_key])] = minutes(value)
    entries = {}
    for geo in sorted({key[0] for key in values}):
        if len(geo) != 2 or geo in EXCLUDED:
            continue
        for sex, choice in SEXES.items():
            rows = [(start, values.get((geo, sex, age, 'AC01')), values.get((geo, sex, age, leisure)))
                    for age, start in bands]
            if any(sleep is None or free is None for _, sleep, free in rows):
                continue
            entries[(COUNTRY.get(geo, geo), choice)] = {
                'country': COUNTRY.get(geo, geo), 'sex': choice, 'source': 'Eurostat', 'wave': int(wave),
                'dataset': dataset,
                'bands': [{'from': start, 'sleepMinutes': sleep, 'leisureMinutes': free} for start, sleep, free in rows]}
    return entries


def atus_entries(atus):
    return [{
        'country': 'US', 'sex': choice, 'source': 'BLS', 'wave': atus['year'], 'dataset': 'ATUS',
        'bands': [{'from': start, 'sleepMinutes': round(atus['sleep'][choice] * 60),
                   'leisureMinutes': round(hours * 60)}
                  for start, hours in zip(atus['bands'], atus['leisure'][choice], strict=True)]}
        for choice in SEXES.values()]


def estimate_entries(entries):
    result = []
    for choice in SEXES.values():
        recent = [entry for entry in entries if entry['sex'] == choice and entry['wave'] == 2020]
        if not recent:
            continue
        bands = []
        for index, (_, start) in enumerate(BANDS_2020):
            sleep = statistics.median(entry['bands'][index]['sleepMinutes'] for entry in recent)
            free = statistics.median(entry['bands'][index]['leisureMinutes'] for entry in recent)
            bands.append({'from': start, 'sleepMinutes': math.floor(sleep + 0.5),
                          'leisureMinutes': math.floor(free + 0.5)})
        result.append({'country': 'estimate', 'sex': choice, 'source': 'Eurostat', 'wave': 2020,
                       'dataset': 'tus_20age', 'count': len(recent), 'bands': bands})
    return result


def build(tus20, tus00, atus, terms_read):
    chosen = {}
    for (dataset, wave, key, leisure, bands), document in zip(WAVES, (tus20, tus00), strict=True):
        for pair, entry in eurostat_entries(document, dataset, wave, key, leisure, bands).items():
            chosen.setdefault(pair, entry)
    entries = [chosen[pair] for pair in sorted(chosen)]
    return {
        'source': 'Eurostat (tus_20age, tus_00age), time spent, mean over all persons; '
                  'US BLS ATUS ' + str(atus['year']) + ', tables 1 and 3. Values derived by the app.',
        'sourceURL': BASE + 'tus_20age',
        'terms': 'Eurostat copyright notice: reuse authorised provided the source is acknowledged; BLS: public domain',
        'termsURL': 'https://ec.europa.eu/eurostat/web/main/help/copyright-notice',
        'termsRead': terms_read,
        'entries': entries + atus_entries(atus) + estimate_entries(entries),
    }


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--tus20', required=True)
    parser.add_argument('--tus00', required=True)
    parser.add_argument('--atus', required=True)
    parser.add_argument('--terms-read', required=True)
    parser.add_argument('--output', required=True)
    arguments = parser.parse_args()
    tus20, tus00, atus = (json.loads(pathlib.Path(path).read_text())
                          for path in (arguments.tus20, arguments.tus00, arguments.atus))
    document = build(tus20, tus00, atus, arguments.terms_read)
    pathlib.Path(arguments.output).write_text(json.dumps(document, separators=(',', ':'), sort_keys=True) + '\n')
    for entry in document['entries']:
        print(entry['country'], entry['sex'], entry['wave'], entry['dataset'], entry.get('count', ''))


if __name__ == '__main__':
    main()
