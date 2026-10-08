"""Review notes report the selected template without granting design acceptance."""
import json
import os
import pathlib
import subprocess
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = pathlib.Path(os.environ.get(
    "MOCKUP_PATH", ROOT / "docs/design/mockups/root-screens.html",
))


def evaluate(script):
    result = subprocess.run(
        ["node", "-e", "const {loadMockup}=require(process.argv[1]);"
         "const app=loadMockup(process.argv[2]);" + script,
         str(ROOT / "tools/tests/mockup_runtime.cjs"), str(MOCKUP)],
        capture_output=True, text=True, timeout=20, check=False,
    )
    if result.returncode:
        raise AssertionError(result.stderr + result.stdout)
    return json.loads(result.stdout)


class RootMockupAnnotationTests(unittest.TestCase):
    def test_proposal_selection_follows_effective_template_settings(self):
        result = evaluate("""
const cases=[
  {pal:'harbor',lead:'ink',dark:false,chips:'sticker'},
  {pal:'lagoon',lead:'ink',dark:true,chips:'flat'},
  {pal:'copper',lead:'paper',dark:false,chips:'sticker'},
];
const states=cases.map(settings=>{
  app.run('Object.assign(S,'+JSON.stringify(settings)+'); renderNotes()');
  return Object.fromEntries([...app.document.querySelectorAll('[data-proposal]')]
    .map(el=>[el.dataset.proposal,{shown:el.dataset.shown,status:el.dataset.status}]));
});
console.log(JSON.stringify(states));
""")
        expected = [
            {"harbor": True, "ink": True, "stickers": True},
            {"harbor": False, "ink": False, "stickers": False},
            {"harbor": False, "ink": False, "stickers": True},
        ]
        for state, active in zip(result, expected):
            for proposal, shown in active.items():
                self.assertEqual(state[proposal]["shown"], str(shown).lower())
                self.assertEqual(state[proposal]["status"], "proposed" if proposal == "ink" else "accepted")

    def test_overview_notes_follow_customization_and_hidden_state(self):
        result = evaluate("""
const states=[];
for(const change of ["UI.dashboard=['accounts','cashflow']", "UI.hiddenBlocks=['accounts']", "hiddenAmounts=true"]){
  app.run(change+'; renderNotes()');
  states.push(app.document.querySelector('[data-shown-lead]').dataset.shownLead);
}
console.log(JSON.stringify(states));
""")
        self.assertEqual(result, ["accounts", "cashflow", "hidden"])


if __name__ == "__main__":
    unittest.main()
