#!/usr/bin/env python3
"""Convert single-age life tables from approved sources to the compact bundled table.

Usage: tools/life_tables.py wpp --female F.xlsx --male M.xlsx --combined B.xlsx --metadata WPP2024_F02_Metadata.xlsx
           [--projections DIR] --terms-read YYYY-MM-DD [--year 2023] --output LifeTables.json
       tools/life_tables.py ons --workbook nltuk198020223.xlsx [--sheet 2022-2024] --terms-read YYYY-MM-DD
           --output LifeTablesONS.json
       tools/life_tables.py nchs --female Table03.xlsx --male Table02.xlsx --combined Table01.xlsx
           --terms-read YYYY-MM-DD --output LifeTablesNCHS.json

The source workbooks stay outside the repository (each is about 290 MB). The tool reads only the sheet that holds
the year, keeps the rows of type Country/Area, and writes the probability of death by single age as parts per
100 million (the eight decimal places of the source), with the death rate of the open age class and the terms record. It stops when a workbook has no Creative
Commons notice, and it leaves out a table that has no single ages or no usable open-class death rate.

The metadata workbook (File 0-2, sheet Overall_Mortality) gives the mark "model estimate". A country has no mark
only when a row with the data process VR (vital registration) has registered deaths in use, no row has a
model-based age pattern, and no row has registered adult deaths that were adjusted with death distribution
methods. A country with no row has the mark.

With --projections, the directory holds the WPP medium-variant CSV files
WPP2024_Life_Table_Complete_Medium_{Female,Male,Both}_2024-2100.csv.gz. Each table then also gets the projected
probabilities and open-class rates at the anchor years. The tool leaves out a projection whose 10th, 50th, or 90th
percentile of remaining years from the check ages differs from the result with all projected years by more than
one year.

The ONS workbook gives males and females side by side, ages 0 to 100; the row of age 100 gives the open-class rate
mx. The NCHS tables give ages 0 to 99 and the open class "100 and over"; its rate is lx / Lx.
"""
import argparse
import csv
import gzip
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
ANCHORS = (2024, 2035, 2050, 2075, 2100)
CHECK_AGES = (0, 20, 40, 60, 80)
CHECK_START = 2026
THRESHOLDS = (0.9, 0.5, 0.1)
PROJECTION_TOLERANCE = 1
PROJECTION_FILES = {'female': 'Female', 'male': 'Male', 'combined': 'Both'}
ONS = {
    'source': 'Office for National Statistics, National life tables: UK, 2022 to 2024 (released 10 December 2025).',
    'sourceURL': ('https://www.ons.gov.uk/peoplepopulationandcommunity/birthsdeathsandmarriages/lifeexpectancies/'
                  'datasets/nationallifetablesunitedkingdomreferencetables'),
    'terms': 'Open Government Licence v3.0',
    'termsURL': 'https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/',
    'termsNotice': 'All content is available under the Open Government Licence v3.0, except where otherwise stated',
}
NCHS = {
    'source': ('Arias E, Xu J, Tejada-Vera B. United States Life Tables, 2024. National Vital Statistics Reports, '
               'vol. 75 no. 5. National Center for Health Statistics, 2026.'),
    'sourceURL': 'https://www.cdc.gov/nchs/products/life_tables.htm',
    'terms': 'Public domain',
    'termsURL': 'https://www.cdc.gov/nchs/data/nvsr/nvsr75/nvsr75-05.pdf',
    'termsNotice': ('All material appearing in this report is in the public domain and may be reproduced or copied '
                    'without permission; citation as to source, however, is appreciated.'),
}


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
        'id': 'un', 'version': f'WPP2024-{year}', 'scale': SCALE, 'source': SOURCE, 'sourceURL': SOURCE_URL, 'referenceYear': year,
        'terms': terms.group(0).strip(), 'termsURL': terms_url.group(0), 'termsNotice': notice,
        'termsRead': terms_read, 'countries': dict(sorted(countries.items())),
    }
    return document, skipped


def read_projection(path):
    """{country: {year: (q by single age, open-class rate)}} for the Country/Area rows of one WPP projection file."""
    rows = {}
    with gzip.open(path, 'rt', encoding='utf-8-sig', newline='') as file:
        reader = csv.reader(file)
        header = next(reader)
        try:
            column = {name: header.index(name) for name in
                      ('ISO2_code', 'LocTypeName', 'Time', 'AgeGrpStart', 'AgeGrpSpan', 'mx', 'qx')}
        except ValueError as error:
            raise SourceError(f'{path}: {error}') from None
        for row in reader:
            country = row[column['ISO2_code']]
            if row[column['LocTypeName']] != 'Country/Area' or not re.fullmatch(r'[A-Z]{2}', country):
                continue
            rows.setdefault(country, {}).setdefault(int(row[column['Time']]), []).append({
                'age': row[column['AgeGrpStart']], 'interval': row[column['AgeGrpSpan']],
                'q': row[column['qx']], 'rate': row[column['mx']], 'expectation': ''})
    return rows


def cohort_years(years, age, start, anchors=None):
    """Whole years from `age` in `start` until survival crosses each threshold, with projected mortality.

    `years` maps a calendar year to (q, rate). With `anchors`, years between anchors use log-linear interpolation.
    """
    first, last = min(years), max(years)

    def probability(calendar, current):
        calendar = min(max(calendar, first), last)
        if anchors is None or calendar in anchors:
            q, rate = years[calendar]
            return q[current] if current < len(q) else open_probability(rate)
        low = max(year for year in anchors if year <= calendar)
        high = min(year for year in anchors if year >= calendar)
        share = (calendar - low) / (high - low)
        (low_q, low_rate), (high_q, high_rate) = years[low], years[high]
        if current < len(low_q):
            return math.exp((1 - share) * math.log(low_q[current]) + share * math.log(high_q[current]))
        return open_probability(math.exp((1 - share) * math.log(low_rate) + share * math.log(high_rate)))

    alive, found, years_on = 1.0, [], 0
    while len(found) < len(THRESHOLDS):
        alive *= 1 - probability(start + years_on, age + years_on)
        years_on += 1
        while len(found) < len(THRESHOLDS) and alive <= THRESHOLDS[len(found)]:
            found.append(years_on)
    return found


def projection(rows_by_year):
    """The anchor-year projection of one table, or a SourceError with the reason."""
    years = {}
    for year, rows in rows_by_year.items():
        table = compact(rows)
        years[year] = ([value / SCALE for value in table['q']], table['rate'])
    missing = [year for year in ANCHORS if year not in years]
    if missing or set(range(ANCHORS[0], ANCHORS[-1] + 1)) - set(years):
        raise SourceError(f'projection years missing: {missing}')
    if len({len(q) for q, _ in years.values()}) != 1:
        raise SourceError('projection years have different open ages')
    for age in CHECK_AGES:
        exact = cohort_years(years, age, CHECK_START)
        anchored = cohort_years(years, age, CHECK_START, ANCHORS)
        if max(abs(a - b) for a, b in zip(exact, anchored, strict=True)) > PROJECTION_TOLERANCE:
            raise SourceError(f'anchor years differ from all years at age {age}: {anchored} against {exact}')
    return {'years': list(ANCHORS), 'q': [[round(value * SCALE) for value in years[year][0]] for year in ANCHORS],
            'rates': [years[year][1] for year in ANCHORS]}


def add_projections(document, directory, skipped):
    for choice, name in PROJECTION_FILES.items():
        path = directory / f'WPP2024_Life_Table_Complete_Medium_{name}_2024-2100.csv.gz'
        projected = read_projection(path)
        for country, tables in document['countries'].items():
            if choice not in tables:
                continue
            try:
                if country not in projected:
                    raise SourceError('no projection')
                tables[choice]['projection'] = projection(projected[country])
            except SourceError as error:
                skipped.append(f'{country} {choice} projection: {error}')


def workbook_rows(path, sheet):
    with zipfile.ZipFile(path) as archive:
        found = sheet_path(archive, lambda name: name == sheet)
        if found is None:
            raise SourceError(f'{path}: no sheet {sheet}')
        return list(cell_rows(archive, found, shared_strings(archive)))


def ons_tables(path, sheet):
    """{choice: compact table} from the ONS National Life Tables workbook; males and females only."""
    rows = workbook_rows(path, sheet)
    header = next((row for row in rows if list(row.values()).count('age') == 2 and 'qx' in row.values()), None)
    if header is None:
        raise SourceError(f'{path}: no header row with two age columns')
    starts = sorted(column for column, text in header.items() if text == 'age')
    titles = next(row for row in rows if 'Males' in row.values() or 'Females' in row.values())
    blocks = {}
    for start in starts:
        choice = {'Males': 'male', 'Females': 'female'}.get(titles.get(start, ''))
        if choice is None:
            raise SourceError(f'{path}: no Males or Females title above column {start}')
        names = {}
        for column, text in sorted(header.items()):
            if len(column) == len(start) and column >= start and text in ('age', 'mx', 'qx', 'ex') and text not in names:
                names[text] = column
        blocks[choice] = names
    tables = {}
    for choice, names in blocks.items():
        values = [row for row in rows[rows.index(header) + 1:] if re.fullmatch(r'\d+', row.get(names['age'], ''))]
        source = [{'age': row[names['age']], 'interval': '1', 'q': row[names['qx']], 'rate': row[names['mx']],
                   'expectation': row[names['ex']]} for row in values]
        if not source:
            raise SourceError(f'{path}: no rows for {choice}')
        source[-1]['interval'] = '-1'
        tables[choice] = compact(source)
    return tables


def nchs_table(path, choice):
    """One compact table from an NCHS life table workbook, and its data year."""
    rows = workbook_rows(path, sheet_path_name(path))
    title = next(iter(rows[0].values()), '')
    wanted = {'combined': 'total population', 'male': 'males', 'female': 'females'}[choice]
    year = re.search(rf'Life table for (?:the )?{wanted}: United States, (\d{{4}})', title)
    if year is None:
        raise SourceError(f'{path}: the title "{title}" is not the {choice} table')
    header = next((row for row in rows if 'qx' in row.values() and 'Lx' in row.values()), None)
    if header is None:
        raise SourceError(f'{path}: no header row with qx and Lx')
    names = {text: column for column, text in header.items() if text in ('qx', 'lx', 'Lx', 'ex')}
    source = []
    for row in rows[rows.index(header) + 1:]:
        label = row.get('A', '')
        closed = re.fullmatch(r'(\d+)\s*[-–]\s*(\d+)', label)
        if closed and int(closed.group(2)) == int(closed.group(1)) + 1:
            source.append({'age': closed.group(1), 'interval': '1', 'q': row[names['qx']], 'rate': '',
                           'expectation': row[names['ex']]})
            continue
        opened = re.fullmatch(r'(\d+) and (?:over|older)', label)
        if opened:
            survivors, years = number(row[names['lx']]), number(row[names['Lx']])
            rate = survivors / years if survivors and years else None
            source.append({'age': opened.group(1), 'interval': '-1', 'q': '1', 'rate': str(rate),
                           'expectation': row[names['ex']]})
            break
    return compact(source), int(year.group(1))


def sheet_path_name(path):
    with zipfile.ZipFile(path) as archive:
        return re.search(r'<sheet name="([^"]+)"', archive.read('xl/workbook.xml').decode()).group(1)


def national(identifier, version, year, record, terms_read, country, tables):
    return {
        'id': identifier, 'version': version, 'scale': SCALE, 'source': record['source'],
        'sourceURL': record['sourceURL'], 'referenceYear': year, 'terms': record['terms'],
        'termsURL': record['termsURL'], 'termsNotice': record['termsNotice'], 'termsRead': terms_read,
        'countries': {country: {'modelEstimate': False, **tables}},
    }


def write(path, document):
    path.write_text(json.dumps(document, separators=(',', ':'), ensure_ascii=False) + '\n')


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    commands = parser.add_subparsers(dest='command', required=True)
    wpp = commands.add_parser('wpp')
    for choice in ('female', 'male', 'combined'):
        wpp.add_argument(f'--{choice}', type=pathlib.Path, required=True)
    wpp.add_argument('--year', type=int, default=2023)
    wpp.add_argument('--metadata', type=pathlib.Path, required=True,
                     help='WPP metadata workbook (File 0-2) with the sheet Overall_Mortality')
    wpp.add_argument('--projections', type=pathlib.Path, help='directory with the WPP medium-variant CSV files')
    ons = commands.add_parser('ons')
    ons.add_argument('--workbook', type=pathlib.Path, required=True)
    ons.add_argument('--sheet', default='2022-2024')
    nchs = commands.add_parser('nchs')
    for choice in ('female', 'male', 'combined'):
        nchs.add_argument(f'--{choice}', type=pathlib.Path, required=True)
    for command in (wpp, ons, nchs):
        command.add_argument('--terms-read', required=True, help='date when the terms were read, YYYY-MM-DD')
        command.add_argument('--output', type=pathlib.Path, required=True)
    arguments = parser.parse_args()
    if not re.fullmatch(r'\d{4}-\d{2}-\d{2}', arguments.terms_read):
        parser.error('--terms-read needs a date as YYYY-MM-DD')
    skipped = []
    try:
        if arguments.command == 'wpp':
            document, skipped = convert(
                {choice: getattr(arguments, choice) for choice in ('female', 'male', 'combined')},
                arguments.year, arguments.terms_read, complete_registration(arguments.metadata))
            if arguments.projections:
                add_projections(document, arguments.projections, skipped)
        elif arguments.command == 'ons':
            span = re.fullmatch(r'(\d{4})-(\d{4})', arguments.sheet)
            if span is None:
                parser.error('--sheet needs a period as YYYY-YYYY')
            middle = (int(span.group(1)) + int(span.group(2))) // 2
            document = national('ons', f'ONS-{arguments.sheet}', middle, ONS, arguments.terms_read, 'GB',
                                ons_tables(arguments.workbook, arguments.sheet))
        else:
            tables, years = {}, set()
            for choice in ('female', 'male', 'combined'):
                tables[choice], year = nchs_table(getattr(arguments, choice), choice)
                years.add(year)
            if len(years) != 1:
                raise SourceError(f'the NCHS tables have different years: {sorted(years)}')
            year = years.pop()
            document = national('nchs', f'NCHS-{year}', year, NCHS, arguments.terms_read, 'US', tables)
    except SourceError as error:
        sys.exit(f'life_tables: {error}')
    write(arguments.output, document)
    marked = sum(country['modelEstimate'] for country in document['countries'].values())
    tables = [table for country in document['countries'].values() for table in country.values()
              if isinstance(table, dict)]
    rates = [table['rate'] for table in tables]
    projected = sum('projection' in table for table in tables)
    sys.stdout.write(
        f"{len(document['countries'])} countries, {len(rates)} tables, {projected} projections, "
        f"{marked} model estimates, {document['terms']}; open-class probability "
        f'{open_probability(min(rates)):.4f} to {open_probability(max(rates)):.4f}\n')
    for line in skipped:
        sys.stdout.write(f'left out: {line}\n')


if __name__ == '__main__':
    main()
