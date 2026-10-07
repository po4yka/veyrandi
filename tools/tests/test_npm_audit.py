"""Check the accepted-risk policy with a captured npm report and failure cases."""
import pathlib
import subprocess
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]


class NpmAuditPolicyTests(unittest.TestCase):
    def test_accepted_risk_does_not_hide_other_findings_or_errors(self):
        result = subprocess.run(
            ["node", "--input-type=module", "-e", r"""
                import assert from 'node:assert/strict';
                import fs from 'node:fs';
                import {evaluateReport} from './tools/audit-npm.mjs';
                const report = JSON.parse(fs.readFileSync('./tools/tests/fixtures/npm-audit-braces.json'));
                assert.deepEqual(evaluateReport(report).blocked, []);
                assert.equal(evaluateReport(report).accepted.length, 4);
                for (const severity of ['high','critical']) {
                  const other = structuredClone(report);
                  other.vulnerabilities.other = {name:'other',severity,via:[{
                    name:'other',severity,url:'https://github.com/advisories/GHSA-other',range:'*'
                  }]};
                  other.metadata.vulnerabilities[severity]++;
                  other.metadata.vulnerabilities.total++;
                  assert.deepEqual(evaluateReport(other).blocked, ['other']);
                }
                const mixed = structuredClone(report);
                mixed.vulnerabilities.braces.via.push({
                  name:'braces',severity:'high',url:'https://github.com/advisories/GHSA-other',range:'*'
                });
                assert.equal(evaluateReport(mixed).blocked.length,4);
                const wrongRange = structuredClone(report);
                wrongRange.vulnerabilities.braces.via[0].range = '*';
                assert.equal(evaluateReport(wrongRange).blocked.length,4);
                const escalated = structuredClone(report);
                escalated.vulnerabilities.braces.severity = 'critical';
                escalated.metadata.vulnerabilities.high--;
                escalated.metadata.vulnerabilities.critical++;
                assert.equal(evaluateReport(escalated).blocked.length,4);
                const missing = structuredClone(report);
                delete missing.vulnerabilities.braces;
                assert.throws(() => evaluateReport(missing));
                const cycle = structuredClone(report);
                cycle.vulnerabilities.braces.via = ['micromatch'];
                assert.throws(() => evaluateReport(cycle));
                for (const invalid of [{},null,{...report,error:{code:'E503'}},
                  {...report,vulnerabilities:[]}, {...report,metadata:undefined}]) {
                  assert.throws(() => evaluateReport(invalid));
                }
                const wrongCounts = structuredClone(report);
                wrongCounts.metadata.vulnerabilities.high++;
                assert.throws(() => evaluateReport(wrongCounts));
                const emptyVia = structuredClone(report);
                emptyVia.vulnerabilities.braces.via = [];
                assert.throws(() => evaluateReport(emptyVia));
                assert.deepEqual(evaluateReport({auditReportVersion:2,vulnerabilities:{},
                  metadata:{vulnerabilities:{high:0,critical:0,total:0}}}), {accepted:[],blocked:[]});
                const low = structuredClone(report);
                low.vulnerabilities.other = {name:'other',severity:'moderate',via:[{
                  name:'other',severity:'moderate',url:'https://github.com/advisories/GHSA-other',range:'*'
                }]};
                low.metadata.vulnerabilities.moderate++;
                low.metadata.vulnerabilities.total++;
                assert.deepEqual(evaluateReport(low).blocked, []);
            """], cwd=ROOT, capture_output=True, text=True, check=False, timeout=15,
        )
        self.assertEqual(result.returncode, 0, result.stderr)


if __name__ == "__main__":
    unittest.main()
