"""Swift driver evidence keeps linker forwarding separate from Swift inputs."""
import pathlib
import shlex
import sys
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / 'tools'))
from analysis_compiler import expand, invocations


class CompilerArgumentTests(unittest.TestCase):
    def test_observed_host_linker_runtime_paths_are_not_response_files(self):
        # Exact operand pattern from the successful Xcode 27 host-build.log.
        arguments = ['-target', 'arm64-apple-macos26.0', '-Xlinker', '-rpath',
                     '-Xlinker', '@loader_path', '-Xlinker', '-rpath',
                     '-Xlinker', '@loader_path/../../..', '-Xlinker', '-rpath',
                     '-Xlinker', '@loader_path/Frameworks', '-Xlinker', '-rpath',
                     '-Xlinker', '@loader_path/../Frameworks']
        with tempfile.TemporaryDirectory() as directory:
            self.assertEqual(expand(arguments, pathlib.Path(directory)), arguments)

    def test_observed_clang_linker_install_name_is_not_a_response_file(self):
        # Exact operand pattern from the VeyrandiStoreKit scheme build of a package framework.
        arguments = ['-emit-library', '-Xclang-linker', '-install_name',
                     '-Xclang-linker', '@rpath/VeyrandiCore.framework/VeyrandiCore']
        with tempfile.TemporaryDirectory() as directory:
            self.assertEqual(expand(arguments, pathlib.Path(directory)), arguments)

    def test_forwarded_linker_filelist_does_not_replace_actual_swift_response(self):
        with tempfile.TemporaryDirectory() as directory:
            root = pathlib.Path(directory).resolve()
            response = root / 'swift.rsp'
            response.write_text('Sources/Actual.swift')
            arguments = ['@swift.rsp', '-Xlinker', '-filelist', '-Xlinker', 'linker-inputs']
            self.assertEqual(expand(arguments, root),
                             ['Sources/Actual.swift', '-Xlinker', '-filelist', '-Xlinker', 'linker-inputs'])

    def test_missing_actual_swift_response_still_fails_after_linker_argument(self):
        with tempfile.TemporaryDirectory() as directory:
            with self.assertRaises(FileNotFoundError):
                expand(['-Xlinker', '@loader_path', '@missing-swift.rsp'], pathlib.Path(directory))

    def test_linker_operand_cannot_claim_swift_source_coverage(self):
        with tempfile.TemporaryDirectory() as directory:
            root = pathlib.Path(directory).resolve()
            line = shlex.join(['/toolchain/usr/bin/swiftc', 'Sources/Actual.swift',
                               '-Xlinker', 'NotASwiftInput.swift'])
            _, sources = next(invocations(line, root))
            self.assertEqual(sources, {root / 'Sources/Actual.swift'})

    def test_missing_forwarded_operand_fails_instead_of_silently_dropping_it(self):
        with tempfile.TemporaryDirectory() as directory:
            with self.assertRaises(ValueError):
                expand(['-Xlinker'], pathlib.Path(directory))
