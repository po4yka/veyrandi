"""The life table tool converts a source workbook to the compact bundled table."""
import csv
import gzip
import importlib.util
import json
import pathlib
import subprocess
import tempfile
import unittest
import zipfile

ROOT = pathlib.Path(__file__).resolve().parents[2]
SPEC = importlib.util.spec_from_file_location("life_tables", ROOT / "tools/life_tables.py")
life_tables = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(life_tables)

NOTICE = "© July 2024 by United Nations, made available under a Creative Commons license CC BY 3.0 IGO: http://creativecommons.org/licenses/by/3.0/igo/"
HEADER = ["Index", "ISO2 Alpha-code", "Type", "Year", "Age (x)", "Age interval (n)", "Central death rate m(x,n)",
          "Probability of dying q(x,n)", "Expectation of life e(x)"]


def single_ages(country, year=2023, rate="0.30", ages=100, kind="Country/Area"):
    rows = [["1", country, kind, str(year), str(age), "1", "0.01", "0.01", ""] for age in range(ages)]
    return rows + [["1", country, kind, str(year), str(ages), "-1", rate, "1", ""]]


MARKS = ["ISO2_Code", "DataProcess", "Registered_Deaths", "Registered_Deaths_adjusted_Adult_DDM",
         "Age_Specific_Type_of_Pattern"]


def workbook(path, rows, notice=NOTICE, sheet="Estimates 2016-2023", header=HEADER):
    def cells(values, line):
        return "".join(
            f'<c r="{chr(65 + column)}{line}" t="inlineStr"><is><t>{value}</t></is></c>'
            for column, value in enumerate(values))
    lines = [[notice]] if notice else []
    body = "".join(f'<row r="{line}">{cells(values, line)}</row>'
                   for line, values in enumerate(lines + [header] + rows, start=1))
    main = 'xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"'
    with zipfile.ZipFile(path, "w") as archive:
        archive.writestr("xl/workbook.xml", (
            f'<workbook {main} xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
            f'<sheets><sheet name="{sheet}" sheetId="1" r:id="rId1"></sheet></sheets></workbook>'))
        archive.writestr("xl/_rels/workbook.xml.rels", (
            '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
            '<Relationship Id="rId1" Type="worksheet" Target="worksheets/sheet1.xml" /></Relationships>'))
        archive.writestr("xl/worksheets/sheet1.xml", f"<worksheet {main}><sheetData>{body}</sheetData></worksheet>")
    return path


class LifeTableTests(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.directory = pathlib.Path(directory.name)

    def sources(self, rows, **options):
        return {choice: workbook(self.directory / f"{choice}.xlsx", rows, **options)
                for choice in ("female", "male", "combined")}

    def test_open_class_rate_gives_the_extension_probability(self):
        self.assertEqual(round(life_tables.open_probability(0.30), 4), 0.2592)

    def test_synthetic_source_converts_to_the_compact_table(self):
        rows = single_ages("AA") + single_ages("AA", year=2022) + single_ages("ZZ", kind="Region")
        document, skipped = life_tables.convert(self.sources(rows), 2023, "2026-12-01", set())
        self.assertEqual(skipped, [])
        self.assertEqual(list(document["countries"]), ["AA"])
        table = document["countries"]["AA"]
        self.assertEqual(table["combined"], {"open": 100, "rate": 0.30, "q": [1_000_000] * 100})
        self.assertEqual(round(life_tables.open_probability(table["female"]["rate"]), 4), 0.2592)
        self.assertTrue(table["modelEstimate"])
        self.assertEqual(
            {key: document[key] for key in ("version", "referenceYear", "terms", "termsURL", "termsRead")},
            {"version": "WPP2024-2023", "referenceYear": 2023, "terms": "CC BY 3.0 IGO",
             "termsURL": "http://creativecommons.org/licenses/by/3.0/igo/", "termsRead": "2026-12-01"})
        self.assertEqual(document["termsNotice"], NOTICE)
        self.assertEqual(document["id"], "un")
        self.assertEqual(document["scale"], 100_000_000)

    def test_probability_below_the_kept_precision_leaves_the_table_out(self):
        rows = single_ages("AA")
        rows[5][7] = "0.000000001"
        document, skipped = life_tables.convert(self.sources(rows), 2023, "2026-12-01", set())
        self.assertEqual(document["countries"], {})
        self.assertIn("a probability is not between 0 and 1", skipped[0])

    def test_unusable_open_class_rate_leaves_the_table_out(self):
        for rate in ("", "nan", "inf", "0", "-0.2"):
            with self.subTest(rate=rate):
                document, skipped = life_tables.convert(
                    self.sources(single_ages("AA", rate=rate)), 2023, "2026-12-01", set())
                self.assertEqual(document["countries"], {})
                self.assertEqual(len(skipped), 3)
                self.assertIn("no usable open-class death rate", skipped[0])

    def test_five_year_groups_leave_the_table_out(self):
        rows = [["1", "AA", "Country/Area", "2023", str(age), "5", "0.01", "0.05", ""] for age in range(0, 100, 5)]
        rows.append(["1", "AA", "Country/Area", "2023", "100", "-1", "0.30", "1", ""])
        document, skipped = life_tables.convert(self.sources(rows), 2023, "2026-12-01", set())
        self.assertEqual(document["countries"], {})
        self.assertIn("no single ages", skipped[0])

    def test_life_expectancy_that_differs_from_the_source_leaves_the_table_out(self):
        rows = single_ages("AA")
        rows[0][8] = "20"
        document, skipped = life_tables.convert(self.sources(rows), 2023, "2026-12-01", set())
        self.assertEqual(document["countries"], {})
        self.assertIn("differs from the source value", skipped[0])

    def test_workbook_without_a_licence_notice_stops_the_tool(self):
        with self.assertRaisesRegex(life_tables.SourceError, "terms record is not complete"):
            life_tables.convert(self.sources(single_ages("AA"), notice=None), 2023, "2026-12-01", set())

    def test_workbook_without_the_year_stops_the_tool(self):
        with self.assertRaisesRegex(life_tables.SourceError, "no sheet holds the year 2023"):
            life_tables.convert(self.sources(single_ages("AA"), sheet="Estimates 1950-1965"), 2023, "2026-12-01", set())

    def metadata(self, rows):
        return workbook(self.directory / "metadata.xlsx", rows, notice=None, sheet="Overall_Mortality", header=MARKS)

    def test_only_complete_death_registration_has_no_model_estimate_mark(self):
        path = self.metadata([
            ["AA", "VR", "Used", "", "Empirical"], ["AA", "Estimate", "", "", "Empirical"],
            ["BB", "SRS", "Used", "", "Empirical"],
            ["CC", "VR", "Used", "Used", "Empirical"],
            ["DD", "VR", "Used", "", "Model-based"],
            ["EE", "VR", "Considered", "", "Empirical"],
        ])
        registered = life_tables.complete_registration(path)
        self.assertEqual(registered, {"AA"})
        rows = [row for country in ("AA", "BB", "FF") for row in single_ages(country)]
        document, _ = life_tables.convert(self.sources(rows), 2023, "2026-12-01", registered)
        self.assertEqual({country: table["modelEstimate"] for country, table in document["countries"].items()},
                         {"AA": False, "BB": True, "FF": True})

    def test_documented_command_writes_the_bundled_file(self):
        sources = self.sources(single_ages("AA"))
        metadata = self.metadata([["AA", "VR", "Used", "", "Empirical"]])
        output = self.directory / "LifeTables.json"
        result = subprocess.run(
            [str(ROOT / "tools/life_tables.py"), "wpp", "--female", str(sources["female"]), "--male", str(sources["male"]),
             "--combined", str(sources["combined"]), "--metadata", str(metadata), "--terms-read", "2026-12-01",
             "--output", str(output)],
            capture_output=True, text=True, check=True, timeout=30)
        self.assertIn("1 countries, 3 tables, 0 projections, 0 model estimates, CC BY 3.0 IGO; open-class probability 0.2592 to 0.2592", result.stdout)
        self.assertEqual(json.loads(output.read_text())["countries"]["AA"]["male"]["open"], 100)

    def projection_file(self, name, rates):
        """A WPP projection CSV whose probability at every age in `year` is `rates(year)`."""
        path = self.directory / f"WPP2024_Life_Table_Complete_Medium_{name}_2024-2100.csv.gz"
        with gzip.open(path, "wt", encoding="utf-8-sig", newline="") as file:
            writer = csv.writer(file)
            writer.writerow(["ISO2_code", "LocTypeName", "Time", "AgeGrpStart", "AgeGrpSpan", "mx", "qx"])
            for year in range(2024, 2101):
                q = rates(year)
                for age in range(100):
                    writer.writerow(["AA", "Country/Area", year, age, 1, q, q])
                writer.writerow(["AA", "Country/Area", year, 100, -1, 0.30, 1])
                writer.writerow(["ZZ", "Region", year, 0, 1, q, q])
        return path

    def test_projection_keeps_the_anchor_years(self):
        for name in ("Female", "Male", "Both"):
            self.projection_file(name, lambda year: 0.02 * 0.99 ** (year - 2024))
        document, skipped = life_tables.convert(self.sources(single_ages("AA")), 2023, "2026-12-01", set())
        life_tables.add_projections(document, self.directory, skipped)
        self.assertEqual(skipped, [])
        projection = document["countries"]["AA"]["female"]["projection"]
        self.assertEqual(projection["years"], [2024, 2035, 2050, 2075, 2100])
        self.assertEqual(projection["q"][0][:2], [2_000_000, 2_000_000])
        self.assertEqual(projection["q"][4][0], round(0.02 * 0.99 ** 76 * 100_000_000))
        self.assertEqual(projection["rates"], [0.30] * 5)

    def test_projection_that_anchors_cannot_follow_is_left_out(self):
        for name in ("Female", "Male", "Both"):
            self.projection_file(name, lambda year: 0.30 if 2036 <= year <= 2049 else 0.01)
        document, skipped = life_tables.convert(self.sources(single_ages("AA")), 2023, "2026-12-01", set())
        life_tables.add_projections(document, self.directory, skipped)
        self.assertNotIn("projection", document["countries"]["AA"]["female"])
        self.assertIn("anchor years differ from all years", skipped[0])

    def test_interpolation_between_anchors_is_log_linear(self):
        years = {year: ([0.04 if year <= 2035 else 0.01], 0.30) for year in range(2024, 2101)}
        years[2055] = ([0.5], 0.30)
        self.assertEqual(life_tables.cohort_years(years, 0, 2055, (2024, 2035, 2075, 2100))[:1],
                         life_tables.cohort_years({2055: ([0.02], 0.30)}, 0, 2055)[:1])

    def test_ons_workbook_gives_female_and_male_with_the_age_100_rate(self):
        header = ["age", "mx", "qx", "lx", "dx", "ex", "", "age", "mx", "qx", "lx", "dx", "ex"]
        rows = [["Males", "", "", "", "", "", "", "Females"], header]
        for age in range(101):
            rate = "0.30" if age == 100 else "0.01"
            rows.append([str(age), rate, "0.01", "", "", "", "", str(age), rate, "0.01", "", "", ""])
        path = workbook(self.directory / "ons.xlsx", rows, notice=None, sheet="2022-2024", header=["title"])
        tables = life_tables.ons_tables(path, "2022-2024")
        self.assertEqual(sorted(tables), ["female", "male"])
        self.assertEqual(tables["male"], {"open": 100, "rate": 0.30, "q": [1_000_000] * 100})

    def nchs(self, title, label="100 and over"):
        rows = [[str(age) + "\u2013" + str(age + 1), "0.01", "", "", "", "", ""] for age in range(100)]
        rows.append([label, "1", "36.6", "36.6", "110", "110", "3"])
        header = ["", "qx", "lx", "dx", "Lx", "Tx", "ex"]
        return workbook(self.directory / "nchs.xlsx", rows, notice=title, sheet="Table 1", header=header)

    def test_nchs_open_class_rate_is_survivors_over_person_years(self):
        path = self.nchs("Table 1. Life table for the total population: United States, 2024")
        table, year = life_tables.nchs_table(path, "combined")
        self.assertEqual(year, 2024)
        self.assertEqual(len(table["q"]), 100)
        self.assertAlmostEqual(table["rate"], 36.6 / 110)

    def test_nchs_table_for_another_group_stops_the_tool(self):
        path = self.nchs("Table 2. Life table for males: United States, 2024")
        with self.assertRaisesRegex(life_tables.SourceError, "is not the female table"):
            life_tables.nchs_table(path, "female")


if __name__ == "__main__":
    unittest.main()
