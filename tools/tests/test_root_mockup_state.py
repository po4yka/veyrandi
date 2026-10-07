"""Root navigation and review changes preserve independent scroll positions.

The Node VM exercises dispatched controls and hash handlers, not browser layout.
"""
import json
import os
import pathlib
import subprocess
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = pathlib.Path(os.environ.get('MOCKUP_PATH', ROOT / 'docs/design/mockups/root-screens-v2.html'))
RUNTIME = ROOT / 'tools/tests/mockup_runtime.cjs'


def navigate(script):
    source = f"const {{loadMockup}}=require({json.dumps(str(RUNTIME))}); const page=loadMockup({json.dumps(str(MOCKUP))}); page.run('render()'); {script}"
    result = subprocess.run(['node', '-e', source], capture_output=True, text=True, timeout=20)
    if result.returncode:
        raise AssertionError(result.stderr + result.stdout)
    return json.loads(result.stdout)


class RootMockupStateTests(unittest.TestCase):
    def test_root_destinations_restore_independent_scroll(self):
        result = navigate("""
page.document.querySelector('[data-go="transactions"]').click();
page.document.getElementById('scroll').scrollTop=320;
page.document.querySelector('[data-go="planning"]').click();
const initialPlanning=page.document.getElementById('scroll').scrollTop;
page.document.getElementById('scroll').scrollTop=610;
page.document.querySelector('[data-go="transactions"]').click();
const transactions=page.document.getElementById('scroll').scrollTop;
page.document.querySelector('[data-act="screen:planning"]').click();
console.log(JSON.stringify({initialPlanning, transactions, planning:page.document.getElementById('scroll').scrollTop}));
""")
        self.assertEqual(result, {'initialPlanning': 0, 'transactions': 320, 'planning': 610})

    def test_review_variants_keep_the_current_scroll(self):
        result = navigate("""
page.document.getElementById('scroll').scrollTop=240;
const positions=[];
for(const action of ['mode:dark','pal:lagoon','size:xxL','lead:ink','lang:ru','chips:flat']) {
  page.document.querySelector('[data-act="'+action+'"]').click();
  positions.push(page.document.getElementById('scroll').scrollTop);
}
console.log(JSON.stringify(positions));
""")
        self.assertEqual(result, [240] * 6)

    def test_record_detail_open_and_close_keep_scroll(self):
        result = navigate("""
page.document.querySelector('[data-go="transactions"]').click();
page.document.getElementById('scroll').scrollTop=480;
page.document.querySelector('[data-action^="record:"]').click();
const opened=page.document.getElementById('scroll').scrollTop;
const page_=page.run('UI.page');
page.document.querySelector('[data-action="page-back"]').click();
console.log(JSON.stringify({opened, page:page_, closed:page.document.getElementById('scroll').scrollTop}));
""")
        self.assertEqual(result, {'opened': 0, 'page': 'record:supermarket', 'closed': 480})

    def test_ai_page_keeps_its_scroll_separate_from_analytics_root(self):
        result = navigate("""
page.document.querySelector('[data-go="analytics"]').click();
page.document.getElementById('scroll').scrollTop=320;
page.document.querySelector('[data-action="ai"]').click();
const initialAI=page.document.getElementById('scroll').scrollTop;
page.document.getElementById('scroll').scrollTop=75;
page.document.querySelector('[data-action="ai-back"]').click();
const analytics=page.document.getElementById('scroll').scrollTop;
page.document.querySelector('[data-action="ai"]').click();
console.log(JSON.stringify({initialAI, analytics, ai:page.document.getElementById('scroll').scrollTop}));
""")
        self.assertEqual(result, {'initialAI': 0, 'analytics': 320, 'ai': 75})

    def test_hash_navigation_keeps_root_and_variant_scroll(self):
        result = navigate("""
page.run('window.addEventListener = (type, listener) => { window[type] = listener; }');
const script=page.source.match(/<script>([\\s\\S]*?)<\\/script>/)[1];
page.run(script.slice(script.lastIndexOf('\\nreadHash();')));
page.document.getElementById('scroll').scrollTop=175;
page.location.hash='#screen=capital&mode=dark';
page.run('window.hashchange()');
const initialCapital=page.document.getElementById('scroll').scrollTop;
page.document.getElementById('scroll').scrollTop=430;
page.location.hash='#screen=overview&pal=copper';
page.run('window.hashchange()');
const overview=page.document.getElementById('scroll').scrollTop;
page.location.hash='#screen=capital&size=xxL';
page.run('window.hashchange()');
console.log(JSON.stringify({initialCapital, overview, capital:page.document.getElementById('scroll').scrollTop}));
""")
        self.assertEqual(result, {'initialCapital': 0, 'overview': 175, 'capital': 430})

    def test_restored_scroll_updates_chrome_without_a_new_scroll_event(self):
        result = navigate("""
page.document.querySelector('[data-go="transactions"]').click();
page.document.getElementById('scroll').scrollTop=650;
page.document.querySelector('[data-go="planning"]').click();
const fresh=page.document.getElementById('scroll').parentElement;
const initial={scrolled:fresh.classList.contains('scrolled'), pastTitle:fresh.classList.contains('past-title'), inLead:fresh.classList.contains('in-lead'), pastLead:fresh.classList.contains('past-lead')};
page.document.querySelector('[data-go="transactions"]').click();
const app=page.document.getElementById('scroll').parentElement;
console.log(JSON.stringify({initial, restored:{scrolled:app.classList.contains('scrolled'), pastTitle:app.classList.contains('past-title'), inLead:app.classList.contains('in-lead'), pastLead:app.classList.contains('past-lead')}}));
""")
        self.assertEqual(result['initial'], {'scrolled': False, 'pastTitle': False, 'inLead': True, 'pastLead': False})
        self.assertEqual(result['restored'], {'scrolled': True, 'pastTitle': True, 'inLead': False, 'pastLead': True})


if __name__ == '__main__':
    unittest.main()
