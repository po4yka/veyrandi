#!/usr/bin/env python3
"""Convert the UN World Population Prospects single-age life table workbooks to the compact bundled table.

Usage: tools/life_tables.py --female F.xlsx --male M.xlsx --combined B.xlsx --metadata WPP2024_F02_Metadata.xlsx
           --terms-read YYYY-MM-DD [--year 2023] --output LifeTables.json

The source workbooks stay outside the repository (each is about 290 MB). The tool reads only the sheet that holds
the year, keeps the rows of type Country/Area, and writes the probability of death by single age as parts per
100 million (the eight decimal places of the source), with the death rate of the open age class and the terms record. It stops when a workbook has no Creative
Commons notice, and it leaves out a table that has no single ages or no usable open-class death rate.

The metadata workbook (File 0-2, sheet Overall_Mortality) gives the mark "model estimate". A country has no mark
only when a row with the data process VR (vital registration) has registered deaths in use, no row has a
model-based age pattern, and no row has registered adult deaths that were adjusted with death distribution
methods. A country with no row has the mark.
"""
import argparse
import json
import math
import pathlib
import re
import sys
import zipfile
from xml.etree.ElementTree import iterparse

MAIN = '{http://schemas.openxmlformats.org/spreadsheetml/2006/main}'
RELATION = '{http://schemas.openxmlformats.org/officeDocument/2006/relationships}id'
COLUMNS = {
    'ISO2 Alpha-code': 'country', 'Type': 'type', 'Year': 'year', 'Age (x)': 'age', 'Age interval (n)': 'interval',
    'Central death rate m(x,n)': 'rate', 'Probability of dying q(x,n)': 'q', 'Expectation of life e(x)': 'expectation',
}
SOURCE = ('United Nations, Department of Economic and Social Affairs, Population Division (2024). '
          'World Population Prospects 2024, Online Edition.')
SOURCE_URL = 'https://population.un.org/wpp/'
# The largest difference between the source life expectancy at age 0 and the value from the compact table.
EXPECTATION_TOLERANCE = 0.2
# The source gives eight decimal places; the compact table keeps them as whole numbers.
SCALE = 100_000_000


class SourceError(Exception):
    pass


def open_probability(rate):
    """Annual probability of death in the open age class with the constant death rate `rate`."""
    return 1 - math.exp(-rate)


def expectation(q, rate):
    """Life expectancy at age 0 from single-age probabilities and the open-class rate, deaths at mid-year."""
    alive, years = 1.0, 0.0
    for value in q:
        years += alive * (1 - value / 2)
        alive *= 1 - value
    return years + alive / rate


def shared_strings(archive):
    if 'xl/sharedStrings.xml' not in archive.namelist():
        return []
    strings = []
    with archive.open('xl/sharedStrings.xml') as file:
        for _, element in iterparse(file):
            if element.tag == MAIN + 'si':
                strings.append(''.join(text.text or '' for text in element.iter(MAIN + 't')))
                element.clear()
    return strings


def year_sheet(year):
    def holds(name):
        span = re.search(r'(\d{4})\s*-\s*(\d{4})', name)
        return bool(span) and int(span.group(1)) <= year <= int(span.group(2))
    return holds


def sheet_path(archive, wanted):
    """Path of the first sheet whose name passes `wanted`."""
    book = archive.read('xl/workbook.xml').decode()
    relations = dict(re.findall(r'<Relationship Id="([^"]+)"[^>]*Target="([^"]+)"',
                                archive.read('xl/_rels/workbook.xml.rels').decode()))
    for name, relation in re.findall(r'<sheet name="([^"]+)"[^>]*r:id="([^"]+)"', book):
        if wanted(name):
            return 'xl/' + relations[relation].lstrip('/').removeprefix('xl/')
    return None


def cell_rows(archive, path, strings):
    with archive.open(path) as file:
        for _, element in iterparse(file):
            if element.tag != MAIN + 'row':
                continue
            row = {}
            for cell in element.iter(MAIN + 'c'):
                value = cell.find(MAIN + 'v')
                if value is not None and value.text is not None:
                    text = strings[int(value.text)] if cell.get('t') == 's' else value.text
                else:
                    text = ''.join(part.text or '' for part in cell.iter(MAIN + 't'))
                row[re.match(r'[A-Z]+', cell.get('r')).group(0)] = text
            element.clear()
            yield row


def read_source(path, year):
    """Return (notice, {country: [row, ...]}) for the Country/Area rows of `year` in one workbook."""
    with zipfile.ZipFile(path) as archive:
        strings = shared_strings(archive)
        notice, header, tables = None, None, {}
        sheet = sheet_path(archive, year_sheet(year))
        if sheet is None:
            raise SourceError(f'no sheet holds the year {year}')
        for row in cell_rows(archive, sheet, strings):
            if header is None:
                for text in row.values():
                    if 'Creative Commons' in text:
                        notice = text.strip()
                names = {COLUMNS[text]: column for column, text in row.items() if text in COLUMNS}
                if len(names) == len(COLUMNS):
                    header = names
                continue
            if row.get(header['type']) != 'Country/Area' or row.get(header['year']) != str(year):
                continue
            country = row.get(header['country'], '')
            if not re.fullmatch(r'[A-Z]{2}', country):
                continue
            tables.setdefault(country, []).append({name: row.get(column, '') for name, column in header.items()})
    if header is None:
        raise SourceError(f'{path}: no header row with the life table columns')
    if notice is None:
        raise SourceError(f'{path}: no Creative Commons notice; the terms record is not complete')
    return notice, tables


MARK_COLUMNS = {
    'ISO2_Code': 'country', 'DataProcess': 'process', 'Registered_Deaths': 'registered',
    'Registered_Deaths_adjusted_Adult_DDM': 'adjusted', 'Age_Specific_Type_of_Pattern': 'pattern',
}


def complete_registration(path):
    """ISO2 codes whose mortality rows in the metadata workbook show complete death registration."""
    with zipfile.ZipFile(path) as archive:
        sheet = sheet_path(archive, lambda name: name == 'Overall_Mortality')
        if sheet is None:
            raise SourceError(f'{path}: no sheet Overall_Mortality')
        header, registered, estimated = None, set(), set()
        for row in cell_rows(archive, sheet, shared_strings(archive)):
            if header is None:
                names = {MARK_COLUMNS[text]: column for column, text in row.items() if text in MARK_COLUMNS}
                header = names if len(names) == len(MARK_COLUMNS) else None
                continue
            country = row.get(header['country'], '')
            if row.get(header['pattern']) == 'Model-based' or row.get(header['adjusted']) == 'Used':
                estimated.add(country)
            if row.get(header['process']) == 'VR' and row.get(header['registered']) == 'Used':
                registered.add(country)
    if header is None:
        raise SourceError(f'{path}: no header row with the mortality data columns')
    return registered - estimated


def number(text):
    try:
        value = float(text)
    except ValueError:
        return None
    return value if math.isfinite(value) else None


def compact(rows):
    """One compact table from the rows of one country, or a SourceError with the reason."""
    rows = sorted(rows, key=lambda row: number(row['age']) if number(row['age']) is not None else math.inf)
    if not rows or rows[-1]['interval'] != '-1':
        raise SourceError('no open age class')
    closed, last = rows[:-1], rows[-1]
    if [row['age'] for row in closed] != [str(age) for age in range(len(closed))] or last['age'] != str(len(closed)):
        raise SourceError('no single ages')
    if any(row['interval'] != '1' for row in closed):
        raise SourceError('no single ages')
    q = [number(row['q']) for row in closed]
    if not closed or any(value is None or not 0 < value < 1 for value in q):
        raise SourceError('a probability is not between 0 and 1')
    rate = number(last['rate'])
    if rate is None or rate <= 0:
        raise SourceError('no usable open-class death rate')
    table = {'open': len(closed), 'rate': rate, 'q': [round(value * SCALE) for value in q]}
    if min(table['q']) <= 0 or max(table['q']) >= SCALE:
        raise SourceError('a probability is not between 0 and 1')
    published = number(rows[0]['expectation'])
    if published is not None:
        derived = expectation([value / SCALE for value in table['q']], rate)
        if abs(derived - published) > EXPECTATION_TOLERANCE:
            raise SourceError(f'life expectancy {derived:.2f} differs from the source value {published:.2f}')
    return table


def convert(sources, year, terms_read, registered):
    """Build the bundled document from {choice: workbook path} and the codes with complete death registration.

    Returns (document, [left-out reasons]).
    """
    countries, skipped, notices = {}, [], set()
    for choice, path in sources.items():
        notice, tables = read_source(path, year)
        notices.add(notice)
        for country, rows in tables.items():
            try:
                countries.setdefault(country, {})[choice] = compact(rows)
            except SourceError as error:
                skipped.append(f'{country} {choice}: {error}')
    if len(notices) != 1:
        raise SourceError(f'the workbooks have different notices: {sorted(notices)}')
    notice = notices.pop()
    terms = re.search(r'CC BY[\w .-]*?(?=:|$)', notice)
    terms_url = re.search(r'https?://\S+', notice)
    if not terms or not terms_url:
        raise SourceError(f'the notice names no licence and address: {notice}')
    for country in sorted(countries):
        countries[country]['modelEstimate'] = country not in registered
    document = {
        'version': f'WPP2024-{year}', 'scale': SCALE, 'source': SOURCE, 'sourceURL': SOURCE_URL, 'referenceYear': year,
        'terms': terms.group(0).strip(), 'termsURL': terms_url.group(0), 'termsNotice': notice,
        'termsRead': terms_read, 'countries': dict(sorted(countries.items())),
    }
    return document, skipped


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    for choice in ('female', 'male', 'combined'):
        parser.add_argument(f'--{choice}', type=pathlib.Path, required=True)
    parser.add_argument('--year', type=int, default=2023)
    parser.add_argument('--terms-read', required=True, help='date when the licence notice was read, YYYY-MM-DD')
    parser.add_argument('--metadata', type=pathlib.Path, required=True,
                        help='WPP metadata workbook (File 0-2) with the sheet Overall_Mortality')
    parser.add_argument('--output', type=pathlib.Path, required=True)
    arguments = parser.parse_args()
    if not re.fullmatch(r'\d{4}-\d{2}-\d{2}', arguments.terms_read):
        parser.error('--terms-read needs a date as YYYY-MM-DD')
    try:
        document, skipped = convert(
            {choice: getattr(arguments, choice) for choice in ('female', 'male', 'combined')},
            arguments.year, arguments.terms_read, complete_registration(arguments.metadata))
    except SourceError as error:
        sys.exit(f'life_tables: {error}')
    arguments.output.write_text(json.dumps(document, separators=(',', ':'), ensure_ascii=False) + '\n')
    marked = sum(country['modelEstimate'] for country in document['countries'].values())
    rates = [table['rate'] for country in document['countries'].values()
             for table in country.values() if isinstance(table, dict)]
    sys.stdout.write(
        f"{len(document['countries'])} countries, {len(rates)} tables, {marked} model estimates, "
        f"{document['terms']}; open-class probability "
        f'{open_probability(min(rates)):.4f} to {open_probability(max(rates)):.4f}\n')
    for line in skipped:
        sys.stdout.write(f'left out: {line}\n')


if __name__ == '__main__':
    main()
