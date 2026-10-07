import {spawnSync} from 'node:child_process';
import {fileURLToPath} from 'node:url';
import path from 'node:path';

const severe = new Set(['high', 'critical']);
const severities = new Set(['info', 'low', 'moderate', 'high', 'critical']);
const isObject = value => value !== null && typeof value === 'object' && !Array.isArray(value);

export function evaluateReport(report) {
  if (!isObject(report) || report.error || report.auditReportVersion !== 2
      || !isObject(report.vulnerabilities) || !isObject(report.metadata?.vulnerabilities)) {
    throw new Error('Invalid or failed npm audit report.');
  }
  for (const key of ['high', 'critical', 'total']) {
    if (!Number.isInteger(report.metadata.vulnerabilities[key]) || report.metadata.vulnerabilities[key] < 0) {
      throw new Error('Missing npm audit severity counts.');
    }
  }
  const entries = report.vulnerabilities;
  const memo = new Map();
  function acceptedOnly(name, ancestors = new Set()) {
    if (memo.has(name)) return memo.get(name);
    const entry = entries[name];
    if (!isObject(entry) || entry.name !== name || !severities.has(entry.severity)
        || !Array.isArray(entry.via) || entry.via.length === 0 || ancestors.has(name)) {
      throw new Error(`Invalid npm advisory references for ${name}.`);
    }
    const next = new Set([...ancestors, name]);
    // Visit all references so an accepted leaf cannot hide malformed siblings.
    const accepted = entry.via.map(via => {
      if (typeof via === 'string') return acceptedOnly(via, next);
      if (!isObject(via) || typeof via.name !== 'string' || typeof via.url !== 'string'
          || !severities.has(via.severity) || typeof via.range !== 'string') {
        throw new Error(`Invalid npm advisory for ${name}.`);
      }
      return name === 'braces' && via.name === 'braces' && via.severity === 'high'
        && via.url === 'https://github.com/advisories/GHSA-vfj7-8cjw-p6xm'
        && via.range === '<=3.0.3';
    }).every(Boolean) && entry.severity === 'high';
    memo.set(name, accepted);
    return accepted;
  }
  const accepted = [];
  const blocked = [];
  for (const [name, entry] of Object.entries(entries)) {
    const allowed = acceptedOnly(name);
    if (severe.has(entry.severity)) (allowed ? accepted : blocked).push(name);
  }
  for (const severity of ['high', 'critical']) {
    const count = Object.values(entries).filter(entry => entry.severity === severity).length;
    if (count !== report.metadata.vulnerabilities[severity]) {
      throw new Error('npm audit severity counts do not match its entries.');
    }
  }
  if (Object.keys(entries).length !== report.metadata.vulnerabilities.total) {
    throw new Error('npm audit total does not match its entries.');
  }
  return {accepted: accepted.sort(), blocked: blocked.sort()};
}

function main() {
  const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
  const result = spawnSync('npm', ['audit', '--package-lock-only', '--ignore-scripts',
    '--audit-level=high', '--json'], {cwd: root, encoding: 'utf8', timeout: 120000});
  if (result.error || ![0, 1].includes(result.status)) {
    throw new Error('npm audit could not complete.');
  }
  const report = JSON.parse(result.stdout);
  const policy = evaluateReport(report);
  // Keep the original findings visible even when the owner accepts their risk.
  console.log(JSON.stringify({audit: report, policy}, null, 2));
  if (policy.accepted.length) {
    console.warn(`Accepted risk GHSA-vfj7-8cjw-p6xm (owner decision 2026-10-07): ${policy.accepted.join(', ')}. Await an upstream fix.`);
  }
  if (policy.blocked.length) {
    console.error(`Blocking High/Critical npm findings: ${policy.blocked.join(', ')}.`);
    process.exitCode = 1;
  } else {
    console.log('No unaccepted High/Critical npm findings.');
  }
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  try { main(); }
  catch (error) { console.error(`npm audit failed: ${error.message}`); process.exitCode = 1; }
}
