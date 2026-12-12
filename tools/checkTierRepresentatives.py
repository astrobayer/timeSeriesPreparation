#!/usr/bin/env python3
"""Every deep correctness test names a fast representative (ci-admin CI_GUIDE D-27, rule 5).

WHAT IT CHECKS
  A deep correctness test is a test method whose tags (class and block
  together) include 'realdata' or 'extended' and not 'speed': it runs only
  when a tier is started by hand. Speed tests are measurements, not
  correctness tests, and name nothing.

  Each deep correctness test carries, in its body, a comment line

      % Representative: Class/method, Class/method, ...

  whose names may continue on the comment lines right after it. Every name
  must be a test method of tests/**/Class.m that runs in the fast tier (no
  tag 'realdata', 'extended' or 'speed'). The claim that a representative
  keeps the same code path at the same tolerance is a reviewer's to judge;
  this check keeps the claim written down and pointing at a test that runs
  on every pull request.

  "% Representative: none - <reason>" is allowed only for the tests in
  EXCEPTIONS, each decided by the owner.

USAGE
  python3 tools/checkTierRepresentatives.py            check tests/
  python3 tools/checkTierRepresentatives.py --selftest fault injection

  Exit 0 when clean, 1 with the findings listed. Standard library only.

  timeSeriesPreparation v2.3.3 | 2026-12-10 | Matthias Weigelt with the help
  of Claude Code (Anthropic), Claude Opus 5.5
"""

import os
import re
import sys
import tempfile

# The deep correctness tests without a fast representative, each the owner's
# decision of 2026-12-10 (HANDOVER, release 2.3.3).
EXCEPTIONS = {
    'TestCampaign/parallelEqualsSerial': 'needs a parallel pool',
    'TestIntegrationRealData/realDayAgainstItsg': 'ITSG data cannot be committed',
    'TestSigtoolsDemos/demoRuns': 'the demo scripts run only here',
}

DEEP = {'realdata', 'extended'}
NOT_FAST = {'realdata', 'extended', 'speed'}
CLASSDEF = re.compile(r'^\s*classdef\s*(?:\((.*?)\))?\s*(\w+)')
METHODS = re.compile(r'^\s*methods\s*\((.*)\)')
FUNCTION = re.compile(r'^(\s+)function\s+(?:[^=\n]*=\s*)?(\w+)\s*\(')
NAME = re.compile(r'\b(\w+)/(\w+)\b')


def tags_of(text):
    """The quoted words of a classdef or methods attribute list."""
    return {a or b for a, b in re.findall(r"'(\w+)'|\"(\w+)\"", text or '')}


def read_suite(root):
    """{class: {method: (tags, body lines)}} for every test class below root."""
    suite = {}
    for folder, dirs, files in os.walk(root):
        dirs[:] = [d for d in dirs if d not in ('data', '__pycache__')]
        for leaf in sorted(files):
            if not leaf.endswith('.m'):
                continue
            lines = open(os.path.join(folder, leaf), encoding='utf-8',
                         errors='replace').read().split('\n')
            head = next((CLASSDEF.match(l) for l in lines if CLASSDEF.match(l)), None)
            if not head:
                continue
            cls_tags = tags_of(head.group(1))
            methods = {}
            block = None
            current = None
            for line in lines:
                m = METHODS.match(line)
                if m:
                    current = None
                    inside = m.group(1)
                    block = tags_of(inside) if re.match(r'\s*Test\b', inside) else None
                    continue
                f = FUNCTION.match(line)
                if f:
                    current = None
                    if block is not None and len(f.group(1)) >= 4:
                        current = f.group(2)
                        methods[current] = (cls_tags | block, [])
                    continue
                if current is not None:
                    methods[current][1].append(line)
            suite[leaf[:-2]] = methods
    return suite


def representatives(body):
    """(is_none, [(class, method)]) from the body's Representative comment."""
    for i, line in enumerate(body):
        m = re.match(r'\s*%\s*Representative\b[^:]*:\s*(.*)', line)
        if not m:
            continue
        if m.group(1).lower().startswith('none'):
            return True, []
        names = NAME.findall(m.group(1))
        for more in body[i + 1:]:
            if not more.strip().startswith('%'):
                break
            names += NAME.findall(more)
        return False, names
    return None, []


def check(root, exceptions=None):
    exceptions = EXCEPTIONS if exceptions is None else exceptions
    suite = read_suite(root)
    findings = []
    for cls, methods in sorted(suite.items()):
        for name, (tags, body) in sorted(methods.items()):
            if not (tags & DEEP) or 'speed' in tags:
                continue
            key = cls + '/' + name
            is_none, names = representatives(body)
            if is_none is None:
                findings.append('%s is deep and names no representative' % key)
                continue
            if is_none:
                if key not in exceptions:
                    findings.append('%s says "none" but is not an owner exception' % key)
                continue
            known = [(c, m) for c, m in names if c in suite]
            if not known:
                findings.append('%s names no test class of this suite' % key)
            for c, m in known:
                if m not in suite[c]:
                    findings.append('%s names %s/%s, which is no test method' % (key, c, m))
                elif suite[c][m][0] & NOT_FAST:
                    findings.append('%s names %s/%s, which is not in the fast tier' % (key, c, m))
    stale = [k for k in exceptions
             if k.split('/')[0] not in suite or k.split('/')[1] not in suite[k.split('/')[0]]]
    findings += ['exception %s names no test method' % k for k in stale]
    return findings


def selftest():
    fast = ("classdef TestA < matlab.unittest.TestCase\n"
            "    methods (Test, TestTags = {'contract'})\n"
            "        function quick(testCase)\n        end\n    end\n"
            "    methods (Test, TestTags = {'speed'})\n"
            "        function bench(testCase)\n        end\n    end\n"
            "    methods (Test, TestTags = {'reference', 'realdata'})\n"
            "        function deep(testCase)\n"
            "            %% Representative: TestA/%s, and/or prose\n"
            "            x = 1;\n        end\n    end\nend\n")
    with tempfile.TemporaryDirectory() as root:
        path = os.path.join(root, 'TestA.m')
        cases = [('quick', 0), ('bench', 1), ('deep', 1), ('absent', 1)]
        for target, expected in cases:
            open(path, 'w').write(fast % target)
            found = check(root, {})
            assert len(found) == expected, (target, found)
        open(path, 'w').write((fast % 'quick').replace('Representative', 'Note'))
        assert len(check(root, {})) == 1, 'a missing line must be found'
        open(path, 'w').write((fast % 'quick').replace('TestA/quick, and/or prose', 'none - why'))
        assert len(check(root, {})) == 1, '"none" outside the exceptions must be found'
        assert check(root, {'TestA/deep': 'self-test'}) == [], 'an owner exception must be silent'
        assert len(check(root, {'TestA/gone': 'x'})) == 2, 'a stale exception must be found'
        open(path, 'w').write((fast % 'quick').replace("'reference', 'realdata'", "'speed', 'extended'"))
        text = open(path).read().replace('            % Representative: TestA/quick, and/or prose\n', '')
        open(path, 'w').write(text)
        assert check(root, {}) == [], 'a speed test names nothing'
    print('tier representative check self-test: silent on a healthy suite, fired on 6 defects')


def main():
    if '--selftest' in sys.argv:
        selftest()
        return 0
    # tests/ of this repository, never the whole tree: CI checks the dependencies
    # out into deps/, and their tests are not this suite.
    root = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'tests')
    findings = check(root)
    for line in findings:
        print('tier: ' + line)
    print('tier representatives: %d finding(s)' % len(findings))
    return 1 if findings else 0


if __name__ == '__main__':
    sys.exit(main())
