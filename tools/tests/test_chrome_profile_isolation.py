"""Chrome launch command contract; actual geometry remains in the browser suites."""
import html
import json
import pathlib
import subprocess
import unittest
from unittest import mock

import test_root_mockup_signature as signature


class ChromeProfileIsolationTests(unittest.TestCase):
    def test_each_batch_uses_a_unique_owned_profile_and_skips_first_run(self):
        launches = []

        def capture(command, **options):
            host = pathlib.Path(command[-1].removeprefix('file://'))
            self.assertTrue(host.is_file())
            count = len(list(host.parent.glob('case-*.html')))
            profiles = [value.removeprefix('--user-data-dir=') for value in command
                        if value.startswith('--user-data-dir=')]
            launches.append((command, profiles, host.parent, options))
            payload = html.escape(json.dumps([json.dumps({'case': i}) for i in range(count)]))
            return subprocess.CompletedProcess(command, 0, '<pre id="__out">' + payload + '</pre>', '')

        cases = [('screen=capital', '', 'return {case:0};')] * (signature.CHROME_BATCH + 1)
        with mock.patch.object(signature.subprocess, 'run', side_effect=capture):
            result = signature.chrome_cases(cases)
        self.assertEqual(len(result), len(cases))
        self.assertEqual(len(launches), 2)
        owned_profiles = []
        for command, profiles, folder, options in launches:
            self.assertEqual(len(profiles), 1, 'Every browser launch needs an owned profile.')
            profile = pathlib.Path(profiles[0])
            self.assertEqual(profile.parent, folder)
            self.assertEqual(profile.name, 'profile')
            owned_profiles.append(profile)
            self.assertIn('--no-first-run', command)
            self.assertIn('--no-default-browser-check', command)
            self.assertTrue(options['capture_output'])
            self.assertTrue(options['text'])
        self.assertNotEqual(*owned_profiles)
        self.assertEqual([entry[3]['timeout'] for entry in launches],
                         [90 + 30 * signature.CHROME_BATCH, 120])
        self.assertTrue(all(not profile.parent.exists() for profile in owned_profiles))
