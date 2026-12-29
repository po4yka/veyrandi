"""The outlines of the service marks follow their drawings, and each service of the catalog names a drawn mark."""
import json
import pathlib
import sys
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
import service_marks  # noqa: E402

CATALOG = ROOT / "Sources/VeyrandiApplication/Resources/SubscriptionServices.json"


class ServiceMarksTests(unittest.TestCase):
    def test_each_mark_is_made_from_its_current_drawing(self):
        self.assertEqual(service_marks.problems(service_marks.drawings(), service_marks.stored()), [])

    def test_a_changed_or_missing_drawing_is_a_problem(self):
        marks = {"a": {"drawing": service_marks.digest("old")}, "b": {"drawing": ""}}
        self.assertEqual(
            service_marks.problems({"a": "new", "c": "new"}, marks),
            ["no mark for the drawing c", "no drawing for the mark b", "the drawing a changed"])

    def test_an_outline_holds_the_first_point_and_the_steps(self):
        self.assertEqual(service_marks.packed([[(1, 2), (1.5, 2), (1.5, 2.001), (1, 3)]]), "100 200 50 0 -50 100")

    def test_each_service_names_a_drawn_mark_and_each_mark_has_a_service(self):
        services = json.loads(CATALOG.read_text())
        marks = {row["mark"] for row in services if "mark" in row}
        self.assertEqual(marks | {"letter-frame"}, set(service_marks.drawings()))
        self.assertEqual(len({row["id"] for row in services}), len(services))


if __name__ == "__main__":
    unittest.main()
