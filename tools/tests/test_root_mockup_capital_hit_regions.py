"""Capital SVG controls keep independent targets without changing financial marks."""
from datetime import date
from itertools import combinations
import math
import unittest

from test_root_mockup_records import browser

DATES = ['2026-03-31', '2026-04-30', '2026-05-31', '2026-06-30', '2026-07-31', '2026-08-31', '2026-09-24']
VALUES = [6950, 7480, 7990, 8420, 8760, 8983.22, 11059]


class CapitalHitRegionTests(unittest.TestCase):
    def test_snapshot_circles_are_disjoint_and_contain_the_original_financial_marks(self):
        for lang in ('en', 'ru'):
            states = browser("""
const states=[];
for(const profile of ['compact','large','ipad13p']) for(const size of ['L','xxL']) for(const mode of ['light','dark']) for(const range of ['all','recent']) {
 run(`S.screen='capital';S.profile=${JSON.stringify(profile)};S.size=${JSON.stringify(size)};S.dark=${mode==='dark'};UI.capitalRange=${JSON.stringify(range)};render()`);
 const points=qa('svg.line g.pt').map(node=>{
  const hit=node.querySelector('circle.hit'),mark=node.querySelector('[data-snapshot-date]'),focus=node.querySelector('circle.focus-disc');
  const n=(element,key)=>Number(element.getAttribute(key));
  return {date:mark.dataset.snapshotDate,action:node.dataset.action,role:node.getAttribute('role'),tabindex:node.getAttribute('tabindex'),
   hit:{x:n(hit,'cx'),y:n(hit,'cy'),r:n(hit,'r')},mark:{x:n(mark,'cx'),y:n(mark,'cy'),r:n(mark,'r'),stroke:n(mark,'stroke-width')},
   focus:{x:n(focus,'cx'),y:n(focus,'cy'),r:n(focus,'r'),pointer:focus.getAttribute('pointer-events'),hidden:focus.getAttribute('aria-hidden')}};
 });
 states.push({profile,size,mode,range,points});
}
console.log(JSON.stringify(states));
""", lang)
            for state in states:
                points = state['points']
                expected_dates = DATES if state['range'] == 'all' else DATES[3:]
                with self.subTest(lang=lang, profile=state['profile'], size=state['size'], mode=state['mode'], range=state['range']):
                    self.assertEqual([point['date'] for point in points], expected_dates)
                    for point in points:
                        hit, mark = point['hit'], point['mark']
                        self.assertGreaterEqual(hit['r'] * 2, 44)
                        self.assertLessEqual(math.hypot(hit['x'] - mark['x'], hit['y'] - mark['y']) + mark['r'] + mark['stroke'] / 2, hit['r'])
                        self.assertEqual(point['focus'], {'x': mark['x'], 'y': mark['y'], 'r': hit['r'], 'pointer': 'none', 'hidden': 'true'})
                        self.assertEqual(point['action'], 'capital-pick:' + point['date'])
                        self.assertEqual((point['role'], point['tabindex']), ('button', '0'))
                    for left, right in combinations(points, 2):
                        with self.subTest(pair=(left['date'], right['date'])):
                            a, b = left['hit'], right['hit']
                            self.assertGreaterEqual(math.hypot(a['x'] - b['x'], a['y'] - b['y']), a['r'] + b['r'])
                    first, last = points[0]['mark'], points[-1]['mark']
                    indices = [DATES.index(point['date']) for point in points]
                    first_day, last_day = date.fromisoformat(expected_dates[0]), date.fromisoformat(expected_dates[-1])
                    for point, index in zip(points, indices):
                        fraction = (date.fromisoformat(point['date']) - first_day).days / (last_day - first_day).days
                        self.assertAlmostEqual((point['mark']['x'] - first['x']) / (last['x'] - first['x']), fraction, delta=.001)
                        value_fraction = (VALUES[index] - VALUES[indices[0]]) / (VALUES[indices[-1]] - VALUES[indices[0]])
                        self.assertAlmostEqual((point['mark']['y'] - first['y']) / (last['y'] - first['y']), value_fraction, delta=.002)

    def test_decorative_axis_dates_stay_accessible_without_intercepting_snapshot_input(self):
        expected = {
            'en': {
                ('compact', 'all'): ['31 Mar', '31 May', '31 Jul', '24 Sep'],
                ('compact', 'recent'): ['30 Jun', '31 Jul', '24 Sep'],
                ('ipad13p', 'all'): ['31 Mar', '30 Apr', '31 May', '30 Jun', '31 Jul', '31 Aug', '24 Sep'],
                ('ipad13p', 'recent'): ['30 Jun', '31 Jul', '31 Aug', '24 Sep'],
            },
            'ru': {
                ('compact', 'all'): ['31 мар.', '31 мая', '24 сент.'],
                ('compact', 'recent'): ['30 июн.', '31 июл.', '24 сент.'],
                ('ipad13p', 'all'): ['31 мар.', '30 апр.', '31 мая', '30 июн.', '31 июл.', '31 авг.', '24 сент.'],
                ('ipad13p', 'recent'): ['30 июн.', '31 июл.', '31 авг.', '24 сент.'],
            },
        }
        for lang in ('en', 'ru'):
            states = browser("""
const states=[];
for(const profile of ['compact','ipad13p'])for(const range of ['all','recent']){
 run(`S.screen='capital';S.profile=${JSON.stringify(profile)};S.size='L';UI.capitalRange=${JSON.stringify(range)};render()`);
 const svg=q('svg.line'),baseline=Number(svg.getAttribute('viewBox').split(' ')[3])-3;
 const dates=qa('svg.line text.lbl').filter(node=>Number(node.getAttribute('y'))===baseline).map(node=>({
  text:node.textContent,pointer:node.getAttribute('pointer-events'),hidden:node.getAttribute('aria-hidden'),
  display:node.getAttribute('display'),visibility:node.getAttribute('visibility')}));
 states.push({profile,range,dates});
}
console.log(JSON.stringify(states));
""", lang)
            for state in states:
                with self.subTest(lang=lang, profile=state['profile'], range=state['range']):
                    dates = state['dates']
                    self.assertEqual([node['text'] for node in dates], expected[lang][(state['profile'], state['range'])])
                    for node in dates:
                        self.assertEqual(node['pointer'], 'none', 'Decorative dates must not take pointer input from a snapshot.')
                        self.assertNotEqual(node['hidden'], 'true')
                        self.assertNotEqual(node['display'], 'none')
                        self.assertNotEqual(node['visibility'], 'hidden')

    def test_exact_snapshots_keep_pointer_and_enter_space_routes(self):
        for lang in ('en', 'ru'):
            rows = browser("""
run("S.screen='capital';S.profile='compact';UI.capitalRange='all';render()");
const dates=qa('svg.line g.pt').map(node=>node.dataset.action.slice(13)),rows=[];
for(const date of dates) for(const key of [null,'Enter',' ']) {
 const node=q(`[data-action="capital-pick:${date}"]`),label=node.getAttribute('aria-label');
 if(key===null)node.querySelector('circle.hit').click();else node.dispatchEvent({type:'keydown',key});
 rows.push({date,key,label,detail:dialog(),selected:run('UI.capitalPick')});
 run('closeSheet()');
}
console.log(JSON.stringify(rows));
""", lang)
            self.assertEqual(len(rows), 21)
            for item in rows:
                with self.subTest(lang=lang, date=item['date'], key=item['key']):
                    self.assertEqual(item['selected'], item['date'])
                    value = VALUES[DATES.index(item['date'])]
                    amount = f'€{value:,.2f}' if lang == 'en' else f'{value:,.2f}'.replace(',', ' ').replace('.', ',') + ' €'
                    self.assertIn(amount, ' '.join(item['label'].split()))
                    self.assertIn(amount, ' '.join(item['detail'].split()))
            run_hidden = browser("""
run("S.screen='capital';hiddenAmounts=true;render()");
console.log(JSON.stringify({targets:qa('svg.line g.pt').length,marks:qa('svg.line [data-snapshot-date]').length}));
""", lang)
            self.assertEqual(run_hidden, {'targets': 0, 'marks': 0})


if __name__ == '__main__':
    unittest.main()
