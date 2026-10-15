"""Public render and content regressions for the five findings of 2026-10-13."""
import subprocess
import tempfile
import unittest
from unittest import mock

from test_mockup_design_audit_p1 import chrome_page as shared_chrome_page
from test_root_mockup_annotations import evaluate


def chrome_page(name, fragment, measure):
    """Use a fresh profile so layout checks cannot attach to a personal browser."""
    run = subprocess.run
    with tempfile.TemporaryDirectory() as profile:
        def isolated_run(args, **kwargs):
            return run([args[0], f"--user-data-dir={profile}", *args[1:]], **kwargs)
        with mock.patch("test_mockup_design_audit_p1.subprocess.run", isolated_run):
            return shared_chrome_page(name, fragment, measure)


class WidgetScopeTests(unittest.TestCase):
    def test_medium_two_column_scope_stays_visible_at_larger_text(self):
        # WC-14: the header spans the widget, so the scope sits in the header above the two columns.
        measure = """return [...document.querySelectorAll('.home .w-m')].filter(w => w.querySelector('.cols2')).map(w => {
          const scope = w.querySelector('.wh small'), b = scope.getBoundingClientRect(), name = w.querySelector('.wh .nm');
          return {label: w.getAttribute('aria-label'), text: scope.textContent,
            nameFits: name.scrollWidth <= name.clientWidth + 1, visible: getComputedStyle(scope).display !== 'none' && b.width > 0 && b.height > 0};
        });"""
        for lang in ('en', 'ru'):
            with self.subTest(lang=lang):
                rows = chrome_page('widgets.html', f'lang={lang}&size=xxL', measure)
                self.assertEqual(len(rows), 4)
                for row in rows:
                    self.assertTrue(row['visible'], row['label'])
                    self.assertTrue(row['nameFits'], row['label'])
                    self.assertIn('Personal' if lang == 'en' else 'Личное', row['text'])


class WidgetTitleTests(unittest.TestCase):
    def test_small_russian_cash_flow_title_is_complete_at_larger_text(self):
        measure = """const w = document.querySelector('.home .w-s'), t = w.querySelector('.nm');
        const end = w.getBoundingClientRect().bottom - 16;
        return {title: t.textContent, width: t.clientWidth, contentWidth: t.scrollWidth,
          bottom: w.querySelector('.wc').getBoundingClientRect().bottom, end};"""
        data = chrome_page('widgets.html', 'lang=ru&size=xxL', measure)
        self.assertEqual(data['title'], 'Движение денег')  # WC-17: one Russian name per block, the root name
        self.assertLessEqual(data['contentWidth'], data['width'] + 1, 'full block name fits')
        self.assertLessEqual(data['bottom'], data['end'] + 0.5, 'caption stays inside')


class AiReviewLayerTests(unittest.TestCase):
    def test_default_route_states_keep_review_copy_outside_the_app(self):
        states = evaluate("""
const out=[];
for(const lang of ['en','ru']) for(const route of ['off','openai']){
 app.run(`S.lang='${lang}'; ST.ai.route='${route}'; ACTION_HANDLERS.ai()`);
 const scroll=app.document.getElementById('scroll');
 out.push({lang,route,text:scroll.textContent,examples:scroll.querySelectorAll('.aisug').length,
  composer:!!scroll.querySelector('#ai-query'),settings:!!scroll.querySelector('[data-action="st-page:ai"]')});
}
console.log(JSON.stringify(out));
""")
        for state in states:
            with self.subTest(lang=state['lang'], route=state['route']):
                self.assertNotRegex(state['text'], r'(?i)prototype|fixture|preview|пример диалога|прототип|данные примера')
                self.assertTrue(state['settings'])
                self.assertEqual(state['examples'], 0 if state['route'] == 'off' else 2)
                self.assertEqual(state['composer'], state['route'] != 'off')


class ReviewPanelTests(unittest.TestCase):
    def test_panel_contains_no_undefined_after_navigation_or_selection(self):
        values = evaluate("""
const out=[];
for(const setup of ['S.screen="overview"','S.screen="transactions"','REC.sel.on=true']){
 app.run(setup+'; render()');out.push(app.document.getElementById('panel').textContent);
}
console.log(JSON.stringify(out));
""")
        for text in values:
            self.assertNotIn('undefined', text)


class ReviewDecisionTests(unittest.TestCase):
    def test_accepted_decisions_keep_dates_and_unsettled_details_stay_proposals(self):
        notes = evaluate("""
app.run('renderNotes()');
console.log(JSON.stringify(Object.fromEntries([...app.document.querySelectorAll('[data-proposal]')]
 .map(e=>[e.dataset.proposal,{status:e.dataset.status,text:e.textContent}]))));
""")
        for key, date in [('hero-size', '2026-10-07'), ('space-avatar', '2026-10-08')]:
            self.assertEqual(notes[key]['status'], 'accepted')
            self.assertIn('Accepted ' + date, notes[key]['text'])
            self.assertNotIn('pending', notes[key]['text'])
        self.assertEqual(notes['ink']['status'], 'proposed')
        self.assertEqual(notes['space-monogram']['status'], 'proposed')


if __name__ == '__main__':
    unittest.main()
