"""The life table tool converts a source workbook to the compact bundled table."""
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
            [str(ROOT / "tools/life_tables.py"), "--female", str(sources["female"]), "--male", str(sources["male"]),
             "--combined", str(sources["combined"]), "--metadata", str(metadata), "--terms-read", "2026-12-01",
             "--output", str(output)],
            capture_output=True, text=True, check=True, timeout=30)
        self.assertIn("1 countries, 3 tables, 0 model estimates, CC BY 3.0 IGO; open-class probability 0.2592 to 0.2592", result.stdout)
        self.assertEqual(json.loads(output.read_text())["countries"]["AA"]["male"]["open"], 100)


if __name__ == "__main__":
    unittest.main()
