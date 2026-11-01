"""Selector plans reuse syntax while every match reads the current minimal DOM."""
import json
import pathlib
import subprocess
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
RUNTIME = ROOT / 'tools/tests/mockup_runtime.cjs'


class MockupRuntimeSelectorTests(unittest.TestCase):
    def probe(self, script):
        with tempfile.TemporaryDirectory() as temporary:
            source = pathlib.Path(temporary) / 'minimal.html'
            source.write_text('<script>const fixture = true;</script>')
            prelude = (f'const {{loadMockup}} = require({json.dumps(str(RUNTIME))}); '
                       f'const page = loadMockup({json.dumps(str(source))}); '
                       'const document = page.document; ')
            result = subprocess.run(['node', '-e', prelude + script], cwd=ROOT,
                                    capture_output=True, text=True, timeout=10)
            self.assertEqual(result.returncode, 0, result.stderr + result.stdout)
            return json.loads(result.stdout)

    def test_repeated_matching_parses_once_across_nodes_and_documents(self):
        data = self.probe(r'''
document.innerHTML = '<i id="one" class="row" data-kind="keep"></i><i id="two" class="row" data-kind="keep"></i>';
const selector = '.row[data-kind="keep"]', original = String.prototype.matchAll;
let parses = 0;
String.prototype.matchAll = function (...args) { if (String(this) === selector) parses++; return original.apply(this, args); };
const first = document.querySelectorAll(selector).map(n => n.id), cold = parses;
const second = document.querySelectorAll(selector).map(n => n.id), warm = parses;
const other = new document.constructor('document'); other.innerHTML = '<i id="other" class="row" data-kind="keep"></i>';
const third = other.querySelectorAll(selector).map(n => n.id);
console.log(JSON.stringify({first, second, third, cold, warm, final: parses}));
''')
        self.assertEqual((data['first'], data['second'], data['third']), (['one', 'two'], ['one', 'two'], ['other']))
        self.assertEqual(data['cold'], 1)
        self.assertEqual(data['warm'], data['cold'])
        self.assertEqual(data['final'], data['cold'])

    def test_mutations_are_read_after_a_plan_was_reused(self):
        data = self.probe(r'''
document.innerHTML = '<section class="scope"><input id="one" class="row hot" data-kind="keep" checked disabled></section><section id="outside"></section>';
const node = document.querySelector('#one'), owner = node.parentNode;
const selector = '.scope input.row.hot[data-kind="keep"]:checked:disabled:not(.blocked)';
const states = [node.matches(selector)];
node.classList.remove('hot'); states.push(node.matches(selector)); node.classList.add('hot');
node.setAttribute('data-kind', 'other'); states.push(node.matches(selector)); node.setAttribute('data-kind', 'keep');
node.checked = false; states.push(node.matches(selector)); node.checked = true;
node.removeAttribute('disabled'); states.push(node.matches(selector)); node.setAttribute('disabled', '');
node.classList.add('blocked'); states.push(node.matches(selector)); node.classList.remove('blocked');
node.parentNode = document.querySelector('#outside'); states.push(node.matches(selector)); node.parentNode = owner;
states.push(node.matches(selector));
document.innerHTML = '<section class="scope"><input id="new" class="row hot" data-kind="keep" checked disabled></section>';
console.log(JSON.stringify({states, replacement: document.querySelectorAll(selector).map(n => n.id)}));
''')
        self.assertEqual(data['states'], [True, False, False, False, False, False, False, True])
        self.assertEqual(data['replacement'], ['new'])

    def test_existing_selector_behavior_and_document_order(self):
        data = self.probe(r'''
document.innerHTML = '<section class="scope"><button id="a" class="row hot" data-kind="keep first"></button><div><button id="b" class="row" data-kind="keep second" disabled></button></div></section>';
const selectors = ['button', '#b', '.row.hot', '.scope button.row', '[data-kind^="keep"]',
  '[data-kind="keep first"]', 'button:not(.hot)', 'button:disabled', '#b, #a', 'button:first-child', '[data-kind*="absent"]'];
const results = selectors.map(s => document.querySelectorAll(s).map(n => n.id));
console.log(JSON.stringify({results, first: document.querySelector('#b, #a').id, closest: document.querySelector('#b').closest('.scope').tagName}));
''')
        self.assertEqual(data['results'], [['a', 'b'], ['b'], ['a'], ['a', 'b'], ['a', 'b'],
                                           ['a'], ['b'], ['b'], ['a', 'b'], ['a', 'b'], ['a', 'b']])
        self.assertEqual((data['first'], data['closest']), ('a', 'SECTION'))

    def test_malformed_not_stays_lazy_and_query_errors_stay_the_same(self):
        data = self.probe(r'''
document.innerHTML = '<input id="a" data-kind="other"><div id="b"></div>';
const node = document.querySelector('#a');
const attempt = f => { try { return {value: f()}; } catch (e) { return {error: e.name}; } };
const before = attempt(() => node.matches('[data-kind="keep"]:not('));
node.setAttribute('data-kind', 'keep');
const reached = attempt(() => node.matches('[data-kind="keep"]:not('));
const shortList = attempt(() => node.matches('input,:not('));
const shortDescendant = attempt(() => node.matches(':not( .missing'));
const first = attempt(() => document.querySelector('input,:not(').id);
const all = attempt(() => document.querySelectorAll('input,:not(').length);
document.innerHTML = '';
const empty = attempt(() => document.querySelector(':not('));
console.log(JSON.stringify({before, reached, shortList, shortDescendant, first, all, empty}));
''')
        self.assertEqual(data, {'before': {'value': False}, 'reached': {'error': 'TypeError'},
                                'shortList': {'value': True}, 'shortDescendant': {'value': False},
                                'first': {'value': 'a'}, 'all': {'error': 'TypeError'}, 'empty': {'value': None}})

    def test_bounded_eviction_repeats_only_parsing_and_preserves_current_results(self):
        data = self.probe(r'''
document.innerHTML = '<i id="one" class="row" data-kind="keep"></i>';
const node = document.querySelector('#one'), selector = '.row[data-kind="keep"]', original = String.prototype.matchAll;
let parses = 0;
String.prototype.matchAll = function (...args) { if (String(this) === selector) parses++; return original.apply(this, args); };
const first = node.matches(selector), cold = parses;
node.matches(selector); const warm = parses;
for (let i = 0; i < 300; i++) node.matches('[data-unique="' + i + '"]');
node.setAttribute('data-kind', 'changed'); const changed = node.matches(selector), evicted = parses;
node.setAttribute('data-kind', 'keep'); const restored = node.matches(selector);
console.log(JSON.stringify({first, cold, warm, changed, evicted, restored, final: parses}));
''')
        self.assertEqual((data['first'], data['changed'], data['restored']), (True, False, True))
        self.assertEqual((data['cold'], data['warm'], data['evicted'], data['final']), (1, 1, 2, 2))


if __name__ == '__main__':
    unittest.main()
