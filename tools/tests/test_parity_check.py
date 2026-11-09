"""Parity check: tree normalization, the row diff, deviations, and the pipe framing, on fixture JSON."""
import json
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
import parity_check as parity  # noqa: E402

# A CDP Accessibility.getFullAXTree result: a page with a status bar outside the dialog scope (backend 10).
WEB = json.loads("""[
 {"nodeId": "1", "role": {"value": "RootWebArea"}, "name": {"value": "Root screens"}, "childIds": ["2", "3"]},
 {"nodeId": "2", "parentId": "1", "role": {"value": "StaticText"}, "name": {"value": "9:41"}},
 {"nodeId": "3", "parentId": "1", "backendDOMNodeId": 10, "role": {"value": "dialog"}, "name": {"value": ""},
  "childIds": ["4", "6", "7", "8", "9", "10"]},
 {"nodeId": "4", "parentId": "3", "role": {"value": "heading"}, "name": {"value": "Settings"}, "childIds": ["5"]},
 {"nodeId": "5", "parentId": "4", "role": {"value": "StaticText"}, "name": {"value": "Settings"}},
 {"nodeId": "6", "parentId": "3", "role": {"value": "button"}, "name": {"value": "Trash\\u00a0 0 records"}},
 {"nodeId": "7", "parentId": "3", "role": {"value": "switch"}, "name": {"value": "Hide amounts"},
  "properties": [{"name": "checked", "value": {"type": "tristate", "value": "true"}}]},
 {"nodeId": "8", "parentId": "3", "role": {"value": "generic"}, "name": {"value": ""}, "childIds": ["11"]},
 {"nodeId": "9", "parentId": "3", "ignored": true, "role": {"value": "button"}, "name": {"value": "Hidden"}},
 {"nodeId": "10", "parentId": "3", "role": {"value": "LineBreak"}, "name": {"value": "Layout only"}},
 {"nodeId": "11", "parentId": "8", "role": {"value": "StaticText"}, "name": {"value": "\\u2212\\u20ac5.00"}}
]""")
# The UITests/ParityTreeExport.swift dump of the matching native state.
NATIVE = json.loads("""{"state": "settings", "root": {"type": "application", "label": "Veyrandi", "children": [
 {"type": "navigationBar", "label": "", "children": [{"type": "staticText", "label": "Settings"}]},
 {"type": "cell", "label": "", "children": [
  {"type": "button", "label": "Trash 0 records", "children": [{"type": "staticText", "label": "Trash"}]}]},
 {"type": "switch", "label": "Hide amounts", "value": "1"},
 {"type": "staticText", "label": "-€5.00"},
 {"type": "staticText", "label": ""}
]}}""")


class NormalizationTests(unittest.TestCase):
    def test_minus_space_kinds_and_composition_compare_equal(self):
        self.assertEqual(parity.normalize("\u2212\u00a0\u20ac1\u202f234\u2009 x\n"), "- €1 234 x")
        self.assertEqual(parity.normalize("Cafe\u0301"), "Café")
        self.assertEqual(parity.normalize(None), "")

    def test_web_rows_read_the_scope_with_one_row_per_named_element(self):
        self.assertEqual(parity.web_rows(WEB, root_backend=10), [
            ("text", "Settings", ""), ("button", "Trash 0 records", ""), ("switch", "Hide amounts", "1"),
            ("text", "-€5.00", "")])

    def test_web_rows_without_a_scope_read_the_whole_page(self):
        self.assertEqual(parity.web_rows(WEB)[0], ("text", "9:41", ""), "the status bar is outside the dialog")

    def test_native_rows_map_types_and_skip_children_of_a_named_element(self):
        self.assertEqual(parity.native_rows(NATIVE), [
            ("text", "Settings", ""), ("button", "Trash 0 records", ""), ("switch", "Hide amounts", "1"),
            ("text", "-€5.00", "")])


class DiffTests(unittest.TestCase):
    def test_equal_trees_have_no_finding(self):
        found = parity.diff(parity.web_rows(WEB, 10), parity.native_rows(NATIVE))
        self.assertEqual(found, {"missing": [], "extra": [], "moved": [], "changed": []})

    def test_missing_extra_moved_and_changed_rows(self):
        web = [("text", "Settings", ""), ("button", "Trash", ""), ("switch", "Hide amounts", "1"),
               ("button", "Help", "")]
        native = [("switch", "Hide amounts", "0"), ("text", "Settings", ""), ("button", "About", "")]
        found = parity.diff(web, native)
        self.assertEqual(found["missing"], [("button", "Trash", ""), ("button", "Help", "")])
        self.assertEqual(found["extra"], [("button", "About", "")])
        self.assertEqual(found["moved"], [("switch", "Hide amounts", "1")])
        self.assertEqual(found["changed"], [(("switch", "Hide amounts", "1"), "0")])

    def test_recorded_deviations_leave_the_findings(self):
        with tempfile.TemporaryDirectory() as folder:
            design = Path(folder) / "design.md"
            design.write_text("# Design\n\n`Trash`\n\n## Deviations\n\n- `Help`: the system Help page.\n")
            recorded = parity.deviations(design)
        self.assertEqual(recorded, {"Help"})
        found = parity.diff([("button", "Trash", ""), ("button", "Help", "")], [])
        text = parity.report("settings", found, recorded, (2, 0))
        self.assertIn("## In the mockup only (1)\n\n- button \"Trash\"\n", text)
        self.assertIn("## Recorded deviations\n\n- `Help`\n", text)
        self.assertEqual(parity.deviations(None), set())


class CommandTests(unittest.TestCase):
    def test_report_from_saved_trees_exits_zero(self):
        with tempfile.TemporaryDirectory() as folder:
            web, native, out = Path(folder) / "web.json", Path(folder) / "native.json", Path(folder) / "out"
            web.write_text(json.dumps({"scope": 10, "nodes": WEB}))
            native.write_text(json.dumps({"root": {"type": "other", "children": []}}))
            code = parity.main(["--web", str(web), "--native", str(native), "--out", str(out)])
            text = (out / "report.md").read_text()
        self.assertEqual(code, 0, "the report is never a gate")
        self.assertIn("## In the mockup only (4)", text)

    def test_unreadable_input_exits_two(self):
        with tempfile.TemporaryDirectory() as folder:
            code = parity.main(["--native", str(Path(folder) / "absent.json"), "--web", str(Path(folder) / "x")])
        self.assertEqual(code, 2)

    def test_pipe_frames_messages_and_skips_events(self):
        # A stand-in for the browser: read one command on fd 3, write an event and the answer on fd 4.
        child = ("import json,os\nraw=b''\nwhile not raw.endswith(b'\\0'): raw+=os.read(3,1)\n"
                 "m=json.loads(raw[:-1])\nos.write(4,json.dumps({'method':'Event'}).encode()+b'\\0'"
                 "+json.dumps({'id':m['id'],'result':{'echo':m['method'],'s':m.get('sessionId')}}).encode()+b'\\0')\n")
        pipe = parity.Pipe([sys.executable, "-I", "-c", child], timeout=20)
        try:
            answer = pipe.call("Target.getTargets", "session-1")
            self.assertEqual(answer, {"echo": "Target.getTargets", "s": "session-1"})
        finally:
            pipe.close()
        self.assertIsNotNone(pipe.process.returncode)

    def test_close_accepts_a_group_that_already_exited(self):
        # macOS refuses killpg with EPERM when the group's processes have exited before close.
        pipe = parity.Pipe([sys.executable, "-I", "-c", "pass"], timeout=20)
        pipe.process.wait()
        real = parity.os.killpg

        def refuse(pid, sig):
            raise PermissionError(1, "Operation not permitted")
        parity.os.killpg = refuse
        try:
            pipe.close()
        finally:
            parity.os.killpg = real
        self.assertIsNotNone(pipe.process.returncode)


if __name__ == "__main__":
    unittest.main()
