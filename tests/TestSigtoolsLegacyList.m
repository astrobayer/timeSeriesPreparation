classdef TestSigtoolsLegacyList < matlab.unittest.TestCase
%TESTSIGTOOLSLEGACYLIST  The legacy runner and TestSigtoolsLegacy name the same 29 cases.
%
%   DESCRIPTION
%     tests/sigtools/runAllTests.m is sigtools' legacy function-based suite.
%     TestSigtoolsLegacy runs it in the deep tier and turns each of its
%     cases into one counted test, from a list of names it carries itself.
%     This class holds, in the fast tier and WITHOUT running the runner,
%     that the two lists are the same: it reads the source of runAllTests.m,
%     takes the function handles of its case table and the local functions
%     it defines, and compares both with the Case parameter of
%     TestSigtoolsLegacy.
%
%     It is the fast representative of TestSigtoolsLegacy's count (CI_GUIDE
%     D-27, rule 5) since 3.0.2. Until 3.0.1 that was
%     TestSigtoolsImport/archiveIsCoveredCompletely, which compared the
%     repository with the archive docs/dev/inputs/sigtools_v1.3.1.zip; the
%     archive and the two suites that unzipped it were removed in 3.0.2
%     (the owner, 2026-12-14). What this class cannot see is whether a case
%     RAN and passed: that needs the run and stays with TestSigtoolsLegacy.
%
%   COVERAGE
%     contract   - the runner's case table holds 29 distinct names, every
%                  one defined as a local function of the runner, and they
%                  are the names of TestSigtoolsLegacy's Case parameter.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.0.0 | 2026-12-14 20:10 (CET, UTC+01:00) | Matthias Weigelt with the help of Anthropic Claude Fable 5.2

    methods (Test, TestTags = {'contract'})
        function runnerNamesTheCasesOfTheList(testCase)
            % The runner's source: the handles of its case table and the
            % local functions it defines.
            file = fullfile(fileparts(mfilename("fullpath")), "sigtools", "runAllTests.m");
            testCase.assertTrue(isfile(file), "Runner missing: " + file);
            source = string(fileread(file));
            tokens = regexp(source, "@(test_\w+)", "tokens");
            inTable = [tokens{:}];
            tokens = regexp(source, "^function\s+(test_\w+)\s*\(", "tokens", "lineanchors");
            defined = [tokens{:}];

            % The list TestSigtoolsLegacy parameterises over, read from the
            % class itself, so that an edit of either side is seen.
            legacy = ?TestSigtoolsLegacy;
            property = legacy.PropertyList(string({legacy.PropertyList.Name}) == "Case");
            testCase.assertNumElements(property, 1, ...
                "TestSigtoolsLegacy no longer has one Case parameter.");
            listed = string(property.DefaultValue);

            testCase.verifyNumElements(inTable, 29, ...
                "The case table of runAllTests.m no longer holds 29 handles.");
            testCase.verifyNumElements(unique(inTable), numel(inTable), ...
                "The case table of runAllTests.m names a case twice.");
            testCase.verifyEmpty(setdiff(inTable, defined), ...
                "The case table names a function that runAllTests.m does not define.");
            testCase.verifyEmpty(setdiff(defined, inTable), ...
                "runAllTests.m defines a test_ function that its case table does not run.");
            testCase.verifyEqual(sort(inTable(:)), sort(listed(:)), ...
                "TestSigtoolsLegacy's Case list and the runner's case table differ.");
        end
    end
end
