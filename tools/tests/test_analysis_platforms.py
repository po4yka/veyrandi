"""Actual compiler-log platform routing without invoking a compiler or SourceKit."""
import pathlib
import shlex
import shutil
import subprocess
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
PLAN = ROOT / 'tools/analysis_platforms.py'


class AnalysisPlatformTests(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory(prefix='analysis contexts ')
        self.root = pathlib.Path(self.temporary.name).resolve()
        self.files = [self.root / name for name in ['App/App.swift', 'Sources/Core/Value.swift',
                                                    'Tests/Shared.swift', 'Tests/Host.swift']]
        for file in self.files:
            file.parent.mkdir(parents=True, exist_ok=True)
            file.write_text('struct Value {}\n')
        self.files[-1].write_text('import Testing\n#if os(macOS)\nstruct Host {}\n#endif\n')
        self.scope = self.root / 'scope'; self.scope.mkdir()
        self.select(self.files)
        self.ios = self.root / 'ios.log'; self.host = self.root / 'host.log'
        self.ios.write_text(self.command(self.files, 'ios'))
        self.host.write_text(self.command(self.files[1:], 'host'))

    def tearDown(self):
        self.temporary.cleanup()

    def select(self, paths):
        text = ''.join(f'{path}\n' for path in paths)
        (self.scope / 'expected.txt').write_text(text)
        (self.scope / 'group-0.txt').write_text(text)

    @staticmethod
    def command(paths, platform):
        target, sdk = ('arm64-apple-macosx26.0', '/SDKs/MacOSX27.sdk') if platform == 'host' else \
            ('arm64-apple-ios26.0-simulator', '/SDKs/iPhoneSimulator27.2.sdk')
        return shlex.join(['/toolchain/usr/bin/swiftc', '-target', target, '-sdk', sdk,
                           '-module-name', 'Fixture', *map(str, paths)]) + '\n'

    def run_plan(self, *arguments):
        return subprocess.run(['python3', str(PLAN), str(self.scope), str(self.ios), str(self.host),
                               '--root', str(self.root), *arguments], capture_output=True, text=True)

    def chosen(self, platform):
        folder = self.root / platform / 'scope'
        return [pathlib.Path(line) for group in sorted(folder.glob('group-*.txt'))
                for line in group.read_text().splitlines()]

    def test_mac_source_uses_host_and_union_covers_exact_original_selection(self):
        result = self.run_plan()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.chosen('host'), self.files[-1:])
        self.assertEqual(set(self.chosen('ios')), set(self.files[:-1]))
        self.assertEqual(sorted(self.chosen('host') + self.chosen('ios')), sorted(self.files))

    def test_independent_jobs_verify_the_same_disjoint_file_sets(self):
        self.host.rename(self.root / 'saved-host.log')
        ios = self.run_plan('--platform', 'ios')
        self.assertEqual(ios.returncode, 0, ios.stderr)
        self.assertFalse((self.root / 'host').exists())
        self.ios.unlink()
        (self.root / 'saved-host.log').rename(self.host)
        host = self.run_plan('--platform', 'host')
        self.assertEqual(host.returncode, 0, host.stderr)
        self.assertEqual(self.chosen('host'), self.files[-1:])
        self.assertCountEqual(self.chosen('ios') + self.chosen('host'), self.files)

    def test_the_parts_of_a_platform_are_disjoint_and_cover_each_file_once(self):
        parts = []
        for index in (1, 2):
            result = self.run_plan('--platform', 'ios', '--shard', f'{index}/2')
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertIn(f'analyzer part {index} of 2', result.stdout)
            expected = (self.root / 'ios/scope/expected.txt').read_text().splitlines()
            self.assertEqual(sorted(map(str, self.chosen('ios'))), expected)
            parts.append(self.chosen('ios'))
            shutil.rmtree(self.root / 'ios')
        self.assertEqual([len(part) for part in parts], [2, 1])
        self.assertCountEqual(parts[0] + parts[1], self.files[:-1])

    def test_a_part_beyond_the_file_count_is_empty_and_valid(self):
        result = self.run_plan('--platform', 'ios', '--shard', '4/4')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual((self.root / 'ios/scope/expected.txt').read_text(), '')
        self.assertEqual(self.chosen('ios'), [])

    def test_a_part_still_needs_the_compiler_evidence_of_the_whole_platform(self):
        self.ios.write_text(self.command(self.files[:1], 'ios'))
        result = self.run_plan('--platform', 'ios', '--shard', '1/2')
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('Missing iOS compiler context', result.stderr)

    def test_an_invalid_part_is_refused(self):
        for arguments in (['--platform', 'ios', '--shard', '3/2'], ['--platform', 'ios', '--shard', '0/2'],
                          ['--platform', 'ios', '--shard', '1/17'], ['--shard', '1/2']):
            with self.subTest(arguments=arguments):
                result = self.run_plan(*arguments)
                self.assertEqual(result.returncode, 2, result.stderr)
                self.assertFalse((self.root / 'ios').exists())

    def test_host_evidence_is_required_even_if_only_ios_source_changed(self):
        self.select(self.files[:1]); self.host.write_text('')
        result = self.run_plan()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('Missing macOS compiler context', result.stderr)
        self.assertIn('Host.swift', result.stderr)

    def test_ios_invocation_cannot_stand_in_for_host(self):
        self.host.write_text(self.command(self.files, 'ios'))
        result = self.run_plan()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('Missing macOS compiler context', result.stderr)

    def test_observed_macos_target_spelling_uses_verified_macos_sdk(self):
        self.host.write_text(self.command(self.files[1:], 'host').replace('apple-macosx26.0', 'apple-macos26.0'))
        result = self.run_plan()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.chosen('host'), self.files[-1:])

    def test_target_and_sdk_must_both_identify_the_host(self):
        self.host.write_text(self.command(self.files, 'host').replace('MacOSX27.sdk', 'iPhoneSimulator27.sdk'))
        result = self.run_plan()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('macOS compiler context', result.stderr)

    def test_host_target_cannot_replace_full_ios_compiler_coverage(self):
        self.ios.write_text(self.command(self.files, 'host'))
        result = self.run_plan()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('Missing iOS compiler context', result.stderr)

    def test_actual_nested_relative_response_and_file_lists_are_expanded(self):
        response = self.root / 'host.rsp'; filelist = self.root / 'host files.txt'
        filelist.write_text(shlex.join([str(path.relative_to(self.root)) for path in self.files[1:]]))
        response.write_text(shlex.join(['-filelist', filelist.name]))
        self.host.write_text(self.command(['@host.rsp'], 'host'))
        result = self.run_plan()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.chosen('host'), self.files[-1:])

    def test_missing_response_file_does_not_fall_back_to_ios(self):
        self.host.write_text(self.command(['@missing.rsp'], 'host'))
        result = self.run_plan()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('missing.rsp', result.stderr)

    def test_response_cycle_fails_without_recursing_forever(self):
        (self.root / 'cycle.rsp').write_text('@cycle.rsp')
        self.host.write_text(self.command(['@cycle.rsp'], 'host'))
        result = self.run_plan()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('Cyclic', result.stderr)

    def test_host_compiler_warning_or_error_fails_before_analysis(self):
        for severity in ['warning', 'error']:
            with self.subTest(severity=severity):
                self.host.write_text(self.command(self.files[1:], 'host')
                                     + f'{self.files[-1]}:2:1: {severity}: finding\n')
                result = self.run_plan()
                self.assertNotEqual(result.returncode, 0)
                self.assertIn('First-party compiler diagnostic', result.stderr)

    def test_else_if_host_branch_is_covered_but_comment_does_not_change_platform(self):
        self.files[2].write_text('// #if os(macOS) in documentation\nstruct Shared {}\n')
        self.files[-1].write_text('#if os(iOS)\n#elseif os(macOS)\nstruct Host {}\n#endif\n')
        result = self.run_plan()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.chosen('host'), self.files[-1:])

    def test_host_only_target_is_analyzed_with_host_evidence_only(self):
        tool = self.root / 'Tests/VeyrandiCLITests/ToolTests.swift'
        tool.parent.mkdir(parents=True)
        tool.write_text('struct ToolTests {}\n')
        self.select([*self.files, tool])
        self.host.write_text(self.command([*self.files[1:], tool], 'host'))
        result = self.run_plan()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(set(self.chosen('host')), {self.files[-1], tool})
        self.assertNotIn(tool, self.chosen('ios'))
        self.host.write_text(self.command(self.files[1:], 'host'))
        for platform in ('host', 'ios'):
            shutil.rmtree(self.root / platform, ignore_errors=True)
        missing = self.run_plan()
        self.assertNotEqual(missing.returncode, 0)
        self.assertIn('Missing macOS compiler context', missing.stderr)
        self.assertIn('ToolTests.swift', missing.stderr)

    def test_mac_only_composition_in_app_requires_mac_compiler_evidence(self):
        composition = self.root / 'App/NativeMacLifeTimeComposition.swift'
        composition.write_text('struct MacTimeDisplay {}\n')
        self.select([*self.files, composition])
        ios = subprocess.run(['python3', str(PLAN.with_name('verify-analysis.py')), str(self.ios),
                              '--root', str(self.root)], capture_output=True, text=True)
        self.assertEqual(ios.returncode, 0, ios.stderr)
        missing = self.run_plan('--platform', 'host')
        self.assertNotEqual(missing.returncode, 0)
        self.assertIn('Missing macOS compiler context', missing.stderr)
        self.assertIn(str(composition), missing.stderr)
        self.host.write_text(self.command([*self.files[1:], composition], 'host'))
        result = self.run_plan()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertCountEqual(self.chosen('host'), [self.files[-1], composition])
        self.assertCountEqual(self.chosen('ios'), self.files[:-1])

    def test_changed_scope_is_not_expanded_or_omitted(self):
        self.select(self.files[2:])
        result = self.run_plan()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.chosen('host'), self.files[-1:])
        self.assertEqual(self.chosen('ios'), self.files[2:3])

    def test_no_selected_sources_keeps_empty_analysis_without_losing_compiler_checks(self):
        self.select([])
        result = self.run_plan()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.chosen('host') + self.chosen('ios'), [])


class CompositeConditionTests(unittest.TestCase):
    def test_composite_and_nested_os_predicates_choose_actual_host_branches(self):
        import sys
        sys.path.insert(0, str(ROOT / 'tools'))
        from analysis_platforms import needs_host
        for condition in ['canImport(Vision) && os(macOS)', 'os(iOS) || os(macOS)',
                          '!canImport(UIKit) && os(macOS)', '!(os(iOS)) && os(macOS)',
                          'DEBUG && (os(macOS) || os(watchOS))']:
            with self.subTest(condition=condition):
                self.assertTrue(needs_host('#if ' + condition + '\n#endif\n'))
        for condition in ['!os(macOS)', '!(os(macOS))', 'os(iOS) && os(macOS)']:
            with self.subTest(condition=condition):
                self.assertFalse(needs_host('#if ' + condition + '\n#endif\n'))
        self.assertFalse(needs_host('// #if os(macOS)\nstruct Shared {}\n'))
