"""Exercise project quality policy through the actual SwiftLint command."""
import json
import pathlib
import shutil
import shlex
import subprocess
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]


def lint_file(source, path):
    """Run the real SwiftLint on one source file at a fixture path; return the result and the violations."""
    with tempfile.TemporaryDirectory(prefix="swift-quality-") as temporary:
        fixture = pathlib.Path(temporary).resolve()
        shutil.copy2(ROOT / ".swiftlint.yml", fixture / ".swiftlint.yml")
        for name in ("Tests", "UITests", "E2ETests", "SnapshotTests"):
            configuration = ROOT / name / ".swiftlint.yml"
            if configuration.exists():
                (fixture / name).mkdir(exist_ok=True)
                shutil.copy2(configuration, fixture / name / ".swiftlint.yml")
        shared = ROOT / "config/swiftlint-tests.yml"
        if shared.exists():
            (fixture / "config").mkdir()
            shutil.copy2(shared, fixture / "config/swiftlint-tests.yml")
        target = fixture / path
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(source)
        result = subprocess.run(
            ["swiftlint", "lint", "--strict", "--quiet", "--no-cache", "--reporter", "json"],
            cwd=fixture, capture_output=True, text=True, check=False,
        )
        return result, json.loads(result.stdout)


class SwiftQualityTests(unittest.TestCase):
    def lint_source(self, source, directory="Sources"):
        result, violations = lint_file(source, f"{directory}/QualityCase.swift")
        return result, {violation["rule_id"] for violation in violations}

    def test_production_type_above_200_code_lines_fails(self):
        properties = "\n".join(f"    let property{index} = {index}" for index in range(210))
        result, rules = self.lint_source(f"struct QualityCase {{\n{properties}\n}}\n")
        self.assertIn("type_body_length", rules)
        self.assertNotEqual(result.returncode, 0)

    def test_type_at_200_code_lines_passes(self):
        properties = "\n".join(f"    let property{index} = {index}" for index in range(200))
        result, rules = self.lint_source(f"struct QualityCase {{\n{properties}\n}}\n")
        self.assertEqual(result.returncode, 0, rules)

    def test_all_test_layers_inherit_fixture_budget_and_safety(self):
        properties = "\n".join(f"    let property{index} = {index}" for index in range(210))
        for directory in ("Tests", "UITests", "E2ETests", "SnapshotTests"):
            with self.subTest(directory=directory):
                result, rules = self.lint_source(f"struct QualityCase {{\n{properties}\n}}\n", directory)
                self.assertEqual(result.returncode, 0, rules)
                result, rules = self.lint_source("let optional: Int? = 1\nlet value = optional!\n", directory)
                self.assertIn("force_unwrapping", rules)
                self.assertNotEqual(result.returncode, 0)

    def test_production_files_stop_at_350_lines_and_tests_do_not(self):
        def lines(count):
            return "".join(f"let value{index} = {index}\n" for index in range(count))
        cases = (
            ("Sources/VeyrandiUI", 350, True), ("Sources/VeyrandiUI", 351, False),
            ("Sources/VeyrandiCore", 350, True), ("Sources/VeyrandiCore", 351, False),
            ("App", 350, True), ("App", 351, False),
            ("Tests", 351, True),
        )
        for directory, count, passes in cases:
            with self.subTest(directory=directory, count=count):
                result, rules = self.lint_source(lines(count), directory)
                if passes:
                    self.assertEqual(result.returncode, 0, rules)
                else:
                    self.assertIn("file_length", rules)
                    self.assertNotEqual(result.returncode, 0)

    def test_extension_budget_is_not_excluded(self):
        properties = "\n".join(f"    var property{index}: Int {{ {index} }}" for index in range(210))
        _, rules = self.lint_source(f"extension QualityCase {{\n{properties}\n}}\n")
        self.assertIn("type_body_length", rules)

    def test_nested_functions_above_two_levels_fail(self):
        source = ("func outer() {\n    func inner() {\n        func deeper() {\n"
                  "            func deepest() {}\n        }\n    }\n}\n")
        result, rules = self.lint_source(source)
        self.assertIn("nesting", rules)
        self.assertNotEqual(result.returncode, 0)

    def test_metrics_fail_through_real_linter(self):
        statements = "\n".join('    print("value")' for _ in range(51))
        closure = "\n".join('    print("value")' for _ in range(41))
        branches = "\n".join(f"    if value == {index} {{ return {index} }}" for index in range(11))
        cases = {
            "file_length": "\n".join(f"let property{index} = {index}" for index in range(401)) + "\n",
            "function_body_length": f"func computeTotal() {{\n{statements}\n}}\n",
            "closure_body_length": f"let action = {{\n{closure}\n}}\n",
            "function_parameter_count": (
                "func computeTotal(first: Int, second: Int, third: Int, fourth: Int,\n"
                "    fifth: Int = 0, sixth: Int = 0) {}\n"
            ),
            "cyclomatic_complexity": f"func computeTotal(value: Int) -> Int {{\n{branches}\n    return -1\n}}\n",
            "nesting": "struct Outer {\n    struct Inner {\n        struct TooDeep {}\n    }\n}\n",
            "large_tuple": "let value: (Int, Int, Int, Int) = (1, 2, 3, 4)\n",
        }
        for rule, source in cases.items():
            with self.subTest(rule=rule):
                result, rules = self.lint_source(source)
                self.assertIn(rule, rules)
                self.assertNotEqual(result.returncode, 0)


class NativeDesignRuleTests(unittest.TestCase):
    """The native design gate in .swiftlint.yml (docs/code-quality.md, Native design rules)."""

    HITS = {
        "native_fixed_text_size": [
            "let caption = Text(name).font(.system(size: 15))",
            "let cover = Image(systemName: \"calendar\").font( .system(size: 64, weight: .bold))",
        ],
        "native_system_red": [
            "let error = Text(name).foregroundStyle(.red)",
            "let error = Text(name).foregroundColor(Color.red)",
            "let error = Text(name).tint( .red )",
        ],
        "native_gradient": [
            "let fill = LinearGradient(colors: [.red, .blue], startPoint: .top, endPoint: .bottom)",
            "let fill = Rectangle().fill(.linearGradient(colors: [.red, .blue], startPoint: .top, endPoint: .bottom))",
            "let fill = MeshGradient(width: 2, height: 2, points: points, colors: colors)",
            "let fill = Rectangle().fill(.blue.gradient)",
            "let fill = Rectangle().fill(.conicGradient(colors: [.red, .blue], center: .center))",
        ],
        "native_date_calendar": [
            "let day = date.formatted(.dateTime.locale(locale).day().month())",
            "let day = date.formatted(.dateTime.day().month(.wide).locale(locale))",
            "let day = date.formatted(Date.FormatStyle(date: .abbreviated, time: .omitted).locale(locale))",
            "let days = (from..<until).formatted(.interval.day().locale(locale))",
            "let day = date.formatted(.dateTime.day().month())" + " " * 200,
            "let axis = AxisValueLabel(format: .dateTime.day().month())" + " " * 200,
        ],
        "native_color_literal": [
            "let ink = Color(red: 0.1, green: 0.2, blue: 0.3)",
            "let ink = Color(.sRGB, red: 0.1, green: 0.2, blue: 0.3)",
            "let ink = UIColor(red: 0.1, green: 0.2, blue: 0.3, alpha: 1)",
            "let ink = #colorLiteral(red: 0.1, green: 0.2, blue: 0.3, alpha: 1)",
        ],
        "native_shadow": ["let card = Rectangle().shadow(radius: 4)"],
        "native_surface_material": [
            "let bar = Text(name).background(.regularMaterial, in: .capsule)",
            "let chip = Text(name).glassEffect()",
            "let fill = Material.thin",
            "let footer = Text(name).background(.bar)",
            "let strip = Text(name).background(.background)",
            "let card = Rectangle().fill(.background.secondary)",
            "let page = Text(name).background { Color(uiColor: .systemGroupedBackground) }",
            "let row = Text(name).listRowBackground(Color(.secondarySystemGroupedBackground))",
            "let sheet = Text(name).presentationBackground(.background)",
            "let page = Text(name).background(Color(UIColor.systemBackground))",
            "let plain = Text(name).background()",
            "let chip = Text(name).background(in: .capsule)",
            "func paint(_ view: UIView) { view.backgroundColor = .systemBackground }",
            "let save = Button(name) { }.buttonStyle(.glassProminent)",
            "let style = GlassProminentButtonStyle()",
        ],
        "native_repeat_forever": ["let pulse = Motion.short.repeatForever(autoreverses: true)"],
        "native_spacing_scale": [
            "let row = Text(name).padding(6)",
            "let row = Text(name).padding(.horizontal, 14)",
            "let row = Text(name).padding( .vertical , 10 )",
        ],
        "native_bare_scale_transition": [
            "let row = Text(name).transition(.scale)",
            "let row = Text(name).transition(.scale.combined(with: .opacity))",
            "let row = Text(name).transition(.opacity.combined(with: .scale))",
            "let row = Text(name).transition(.scale(0.5))",
            "let row = Text(name).transition(.asymmetric(insertion: .scale, removal: .opacity))",
            "let row = Text(name).transition(reduceMotion ? .opacity : .scale)",
            "let row = Text(name).transition(isOn(.top) ? .scale : .opacity)",
            "let pop: AnyTransition = .scale",
            "let pop = AnyTransition.scale",
            "let pop = ScaleTransition(0.5)",
        ],
        "native_ease_in": ["let move = withAnimation(.easeIn) { offset = 1 }"],
        "native_animation_without_value": [
            "let row = Text(name).animation(reduceMotion ? nil : Motion.fade)",
            "let row = Text(name).transition(.opacity).animation(Motion.fade)",
            "let row = Text(name).animation(nil)",
            "let row = Text(name).animation(Motion.settle(Motion.fast))",
            "let row = Group { Text(name) }.animation(Motion.fade)",
        ],
        "native_motion_literal": [
            "let move = Text(name).animation(.easeOut(duration: 0.3), value: name)",
            "let move = Text(name).animation(.spring(duration: Motion.seconds(Motion.medium)), value: name)",
            "let fade = UIViewPropertyAnimator(duration: 0.2, curve: .linear) { view.alpha = 0 }",
            "let move = Motion.settle().delay(0.1)",
            "let move = withAnimation(.snappy) { offset = 1 }",
            "let move = withAnimation(flag ? .easeOut : .linear) { offset = 1 }",
            "let move = withAnimation(.default) { offset = 1 }",
            "let move = Text(name).animation(.default, value: name)",
            "let move = Text(name).animation(reduceMotion ? nil : .default, value: name)",
            "let move = Text(name).animation(.default) { $0.opacity(1) }",
            "let move = Animation.default",
            "let move = withAnimation { offset = 1 }",
            "let move = UIView.animate(withDuration: 0.3) { view.alpha = 0 }",
        ],
    }
    CLEAN = [
        "let day = date.formatted(.dateTime.day().month().shown(in: locale))",
        "let sum = value.formatted(.number.precision(.fractionLength(2)).locale(locale))",
        "let mask = Color.clear.mask { LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom) }",
        "let mask = Color.clear.mask {\n    LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom)\n}",
        "let ink = Color(uiColor: .systemBackground)",
        "let label = Text(name).foregroundStyle(selected ? Color(uiColor: .systemBackground) : .primary)",
        "let row = Text(name).listRowBackground(Color.clear)",
        "let save = Button(name) { }.lumenPrimaryAction()",
        "let chip = Button(name) { }.buttonStyle(.glass)",
        "let bubble = Text(name).background(Color(.tertiarySystemFill), in: .capsule)",
        "let row = Text(name).padding(4).padding(.horizontal, 12).padding(.vertical, 8)",
        "let row = Text(name).padding(16).padding(.bottom, 24).padding(.top, 32)",
        "let row = Text(name).transition(.scale(Motion.menuFrom).combined(with: .opacity))",
        "let row = Text(name).transition(.opacity)",
        "let move = Text(name).animation(reduceMotion ? nil : Motion.settle(Motion.fast), value: name)",
        "let move = Text(name).animation(\n    Motion.settle(),\n    value: name)",
        "let move = Text(name).animation(Motion.fade) { $0.opacity(1) }",
        "let move = Text(name).animation(Motion.fade, body: { $0.opacity(1) })",
        "let clock = TimelineView(.animation(paused: reduceMotion)) { _ in Text(name) }",
        "let fade = withAnimation(Motion.fade) { offset = 1 }",
        "let line = LineMark(x: .value(\"Day\", day), y: .value(\"Sum\", sum)).interpolationMethod(.linear)",
        "let bar = ProgressView(value: 0.5).progressViewStyle(.linear)",
        "let line = LineMark(x: .value(\"Day\", day), y: .value(\"Sum\", sum)).interpolationMethod( .linear)",
        "let chart = Chart { }.chartXScale(type: .linear)",
        "let chart = Chart { }.chartYScale(domain: 0...1, type: .linear)",
        "let chart = Chart { }.chartYScale(type: useLog ? .log : .linear)",
        "let scale: ScaleType = .linear",
        "let scale = ScaleType.linear",
        "let line = LineMark(x: .value(\"Day\", day), y: .value(\"Sum\", sum)).interpolationMethod(useStep ? .stepCenter : .linear)",
        "let row = Text(name).transition(\n    .opacity.animation(Motion.fade)\n)",
        "extension AnyTransition { static var rowFade: AnyTransition { .opacity.animation(Motion.fade) } }",
        "extension AnyTransition {\n    static var rowFade: AnyTransition {\n        .opacity.animation(Motion.fade)\n    }\n}",
        "let toggle = Toggle(\"Show\", isOn: isOn.animation(Motion.settle()))",
        "let toggle = Toggle(\"Show\", isOn: _isOn.projectedValue.animation(Motion.settle()))",
        "let toggle = Toggle(\"Show\", isOn: $flag.animation(Motion.settle()))",
        "let row = Text(name).transition(.opacity.animation(Motion.fade))",
        "let row = Text(name).transition(.move(edge: .top).animation(Motion.settle()))",
        "let row = Text(name).transition(.scale(Motion.menuFrom).combined(with: .opacity).animation(Motion.fade))",
        "let pop = AnyTransition.opacity.animation(Motion.fade)",
        "let row = Text(name).transition(reduceMotion ? .opacity : .scale(Motion.menuFrom).combined(with: .opacity))",
        "let pop: AnyTransition = .scale(Motion.menuFrom)",
        "let pop = ScaleTransition(Motion.menuFrom)",
        "let move = UIView.animate(withDuration: Motion.seconds(Motion.short)) { view.alpha = 0 }",
        "let style = Font.default",
        "let caption = Text(name).font(.system(size: coverSize))",
        "let caption = Text(name).font(.subheadline)",
        "let error = Text(name).foregroundStyle(Color(\"OverviewNegative\", bundle: .module))",
        "let swatches: [ColorRole] = [.red, .blue]",
        "let run = ShaderRun(trigger: hidden, duration: NativeShaderPlan.frostDuration)",
        "// .shadow(radius: 4) LinearGradient Color(red: 1) .transition(.scale) .easeIn .animation(nil) .easeOut .repeatForever(",
        "/// .spring(duration: 0.4) and #colorLiteral",
        "let note = \".shadow(radius: 4) LinearGradient .transition(.scale) .easeIn .animation(nil) .easeOut\"",
    ]

    def native_hits(self, lines, path):
        _, violations = lint_file("\n".join(lines) + "\n", path)
        return {(item["rule_id"], item["line"]) for item in violations if item["rule_id"].startswith("native_")}

    def test_each_rule_hits_view_code(self):
        for directory in ("Sources/VeyrandiUI", "App", "Mac", "Share", "Widgets"):
            lines, expected = [], set()
            for rule, cases in self.HITS.items():
                if directory == "Mac" and rule == "native_surface_material":
                    continue
                for case in cases:
                    lines.append(case)
                    expected.add((rule, len(lines)))
            with self.subTest(directory=directory):
                self.assertEqual(self.native_hits(lines, f"{directory}/QualityCase.swift"), expected)

    def test_an_animation_modifier_on_its_own_line_hits(self):
        lines = ["let row = Text(name)", "    .padding()", "    .animation(Motion.fade)"]
        self.assertEqual(self.native_hits(lines, "Sources/VeyrandiUI/QualityCase.swift"), {("native_animation_without_value", 3)})

    def test_tokens_masks_comments_and_strings_do_not_hit(self):
        self.assertEqual(self.native_hits(self.CLEAN, "Sources/VeyrandiUI/QualityCase.swift"), set())

    def test_excluded_paths_do_not_hit(self):
        every_hit = [case for cases in self.HITS.values() for case in cases]
        for path in ("Sources/VeyrandiCore/QualityCase.swift", "Tests/VeyrandiShellTests/QualityCase.swift"):
            with self.subTest(path=path):
                self.assertEqual(self.native_hits(every_hit, path), set())
        motion = self.native_hits(self.HITS["native_motion_literal"], "Sources/VeyrandiUI/Motion/Motion.swift")
        self.assertEqual(motion, set())
        previews = self.native_hits(self.HITS["native_color_literal"], "Sources/VeyrandiUI/Card+Previews.swift")
        self.assertEqual(previews, set())
        surfaces = self.HITS["native_surface_material"]
        for path in (
            "Sources/VeyrandiUI/DesignSystem/LumenSurface.swift",
            "Sources/VeyrandiUI/Privacy/PrivacyCover.swift",
            "Sources/VeyrandiUI/Privacy/NativeLockView.swift",
            "Widgets/SurfaceChrome.swift",
        ):
            with self.subTest(path=path):
                self.assertEqual(self.native_hits(surfaces, path), set())
        self.assertEqual(self.native_hits(surfaces, "Mac/QualityCase.swift"), set())
        other = self.native_hits(surfaces, "Sources/VeyrandiUI/Privacy/PrivacySettings.swift")
        self.assertEqual(len(other), len(surfaces))


class SemanticQualityTests(unittest.TestCase):
    def test_missing_compiler_input_fails_before_analysis(self):
        with tempfile.TemporaryDirectory(prefix="analysis evidence ") as temporary:
            fixture = pathlib.Path(temporary).resolve()
            (fixture / "Sources").mkdir()
            first = fixture / "Sources/First.swift"
            second = fixture / "Sources/Second.swift"
            first.write_text("struct First {}\n")
            second.write_text("struct Second {}\n")
            response = fixture / "sources.rsp"
            response.write_text(shlex.quote(str(first)))
            log = fixture / "compiler.log"
            log.write_text("/toolchain/usr/bin/swiftc -c " + shlex.quote("@" + str(response)) + "\n")
            command = ["python3", str(ROOT / "tools/verify-analysis.py"), str(log), "--root", str(fixture)]
            missing = subprocess.run(command, capture_output=True, text=True, check=False)
            self.assertNotEqual(missing.returncode, 0)
            self.assertIn("Missing compiler invocation: Sources/Second.swift", missing.stderr)
            response.write_text(shlex.join([str(first), str(second)]))
            complete = subprocess.run(command, capture_output=True, text=True, check=False)
            self.assertEqual(complete.returncode, 0, complete.stderr)
            self.assertIn("all 2 first-party Swift files", complete.stdout)
            analyzer = fixture / "analyzer.log"
            analyzer.write_text("Done analyzing! Found 0 violations, 0 serious in 0 files.\n")
            empty = subprocess.run(command + ["--analyzer-log", str(analyzer)],
                                   capture_output=True, text=True, check=False)
            self.assertNotEqual(empty.returncode, 0)
            self.assertIn("did not cover", empty.stderr)
            analyzer.write_text("Done analyzing! Found 0 violations, 0 serious in 2 files.\n")
            covered = subprocess.run(command + ["--analyzer-log", str(analyzer)],
                                     capture_output=True, text=True, check=False)
            self.assertEqual(covered.returncode, 0, covered.stderr)
            log.write_text(log.read_text() + str(second) + ":3:1: warning: unused variable\n")
            warning = subprocess.run(command, capture_output=True, text=True, check=False)
            self.assertNotEqual(warning.returncode, 0)
            self.assertIn("First-party compiler warning", warning.stderr)

    def test_unknown_analysis_argument_stops_before_tools(self):
        result = subprocess.run(
            ["bash", str(ROOT / "tools/analyze.sh"), "--unknown"],
            capture_output=True, text=True, check=False,
        )
        self.assertEqual(result.returncode, 2)
        self.assertIn("Usage: ./tools/analyze.sh", result.stderr)
        self.assertEqual(result.stdout, "")

    def test_unused_import_fails_actual_semantic_analyzer(self):
        with tempfile.TemporaryDirectory(prefix="semantic-quality-") as temporary:
            fixture = pathlib.Path(temporary).resolve()
            shutil.copy2(ROOT / ".swiftlint.yml", fixture / ".swiftlint.yml")
            (fixture / "Sources").mkdir()
            source = fixture / "Sources/QualityCase.swift"
            source.write_text("import Foundation\nlet value = 1\n")
            compiler = subprocess.check_output(["xcrun", "--find", "swiftc"], text=True).strip()
            sdk = subprocess.check_output(["xcrun", "--sdk", "macosx", "--show-sdk-path"], text=True).strip()
            arguments = [compiler, "-module-name", "QualityFixture", "-c", "-sdk", sdk, str(source), "-o", str(fixture / "quality.o")]
            subprocess.run(arguments, capture_output=True, text=True, check=True)
            log = fixture / "compiler.log"
            log.write_text(shlex.join(arguments) + "\n")
            command = ["swiftlint", "analyze", "--strict", "--reporter", "json", "--compiler-log-path", str(log)]
            unused = subprocess.run(command, cwd=fixture, capture_output=True, text=True, check=False)
            self.assertNotEqual(unused.returncode, 0, unused.stderr)
            self.assertIn("unused_import", {item["rule_id"] for item in json.loads(unused.stdout)})
            source.write_text("import Foundation\nlet value = Date().timeIntervalSince1970\n")
            subprocess.run(arguments, capture_output=True, text=True, check=True)
            used = subprocess.run(command, cwd=fixture, capture_output=True, text=True, check=False)
            self.assertEqual(used.returncode, 0, used.stderr)
            self.assertEqual(json.loads(used.stdout), [])


if __name__ == "__main__":
    unittest.main()
