classdef TestTagPolicy < matlab.unittest.TestCase
%TESTTAGPOLICY  Every test carries a tag, and only tags of CONCEPT 9.
%
%   DESCRIPTION
%     CONCEPT 9 names seven test categories: contract, reference, precision,
%     speed, robustness, vectorisation, metamorphic. They are the only tags
%     allowed, so the per-tag counts of runTest_timeSeriesPreparation mean
%     what the concept says. A test without a tag is invisible to every
%     category count; a misspelt tag ("vectorization") is a category nobody
%     counts. Both are findings. Two SCOPE tags may stand beside the
%     categories, never alone: 'extended' marks a test the pull-request
%     gate does not run (one-time verifications and slow studies; it runs
%     in the deep tier, runTest_timeSeriesPreparation("deep"), 3.0.0);
%     'realdata' marks a test that reads the full data in the user's pool
%     (deep tier too). A test tagged with scope tags alone is a
%     finding too.
%     The check is fault-injected: planted classes
%     in a temporary folder must fire it, a healthy one must not.
%     No folder is exempt. tests/qc/ was exempt from X-05 to X-05b: the
%     ported NonGravForces suites spelled "vectorization", and X-05b
%     changed the spelling. Until X-02, tests/sigtools/ was exempt in the
%     same way. The exemption mechanism itself stays tested, so a future
%     import can use it.
%
%   COVERAGE
%     contract    - the repository's own tests/ has no finding.
%     robustness  - an untagged test, a misspelt tag, an unknown tag and a
%                   scope tag ('extended' or 'realdata') without a category
%                   each fire; a correctly
%                   tagged class, with or without the scope tag, stays
%                   silent; an untagged test in an exempt folder stays silent.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.2.0 | 2026-11-29 13:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    properties (Constant)
        Allowed = ["contract" "reference" "precision" "speed" ...
                   "robustness" "vectorisation" "metamorphic"]
        % Tags that state WHERE a test runs, never WHAT it checks.
        Scope = ["extended" "realdata"]
        % Folders exempt from the policy, relative to tests/ (none since X-05b).
        Exempt = strings(1, 0)
    end

    methods (Test, TestTags = {'contract'})
        function repositoryTestsFollowPolicy(testCase)
            folder = fileparts(mfilename("fullpath"));
            suite = matlab.unittest.TestSuite.fromFolder(folder, "IncludingSubfolders", true);
            % 4.0.0: the two classes of the options standard are carried word for word
            % from ci-admin and carry no tag; every runner runs them whole (R7)
            carried = ["tOptionsEngine/" "tOptionsConformance/" "tLogbook/"];   % 4.1.0: + tLogbook
            suite = suite(~startsWith(string({suite.Name}), carried));
            testCase.verifyNotEmpty(suite);
            testCase.verifyEmpty(tagFindings(suite, testCase.Allowed, ...
                string(folder) + filesep + testCase.Exempt, testCase.Scope), ...
                "Tests in tests/ violate the tag policy of CONCEPT 9.");
        end
    end

    methods (Test, TestTags = {'robustness'})
        function untaggedTestFires(testCase)
            suite = plantedSuite(testCase, "TspPlantedUntagged", "");
            testCase.verifyEqual(numel(tagFindings(suite, testCase.Allowed, strings(0, 1), testCase.Scope)), 1);
        end

        function misspeltTagFires(testCase)
            suite = plantedSuite(testCase, "TspPlantedMisspelt", "'vectorization'");
            testCase.verifyEqual(numel(tagFindings(suite, testCase.Allowed, strings(0, 1), testCase.Scope)), 1);
        end

        function unknownTagBesideValidOneFires(testCase)
            suite = plantedSuite(testCase, "TspPlantedUnknown", "'contract','smoke'");
            testCase.verifyEqual(numel(tagFindings(suite, testCase.Allowed, strings(0, 1), testCase.Scope)), 1);
        end

        function exemptFolderIsSilent(testCase)
            suite = plantedSuite(testCase, "TspPlantedExempt", "");
            folder = string(suite(1).BaseFolder);
            testCase.verifyEmpty(tagFindings(suite, testCase.Allowed, folder, testCase.Scope));
        end

        function scopeTagAloneFires(testCase)
            suite = plantedSuite(testCase, "TspPlantedScopeOnly", "'extended'");
            testCase.verifyEqual(numel(tagFindings(suite, testCase.Allowed, ...
                strings(0, 1), testCase.Scope)), 1);
        end

        function realdataTagAloneFires(testCase)
            suite = plantedSuite(testCase, "TspPlantedRealdataOnly", "'realdata'");
            testCase.verifyEqual(numel(tagFindings(suite, testCase.Allowed, ...
                strings(0, 1), testCase.Scope)), 1);
        end

        function scopeTagBesideCategoryIsSilent(testCase)
            suite = plantedSuite(testCase, "TspPlantedScoped", "'reference','extended','realdata'");
            testCase.verifyEmpty(tagFindings(suite, testCase.Allowed, ...
                strings(0, 1), testCase.Scope));
        end

        function healthyClassIsSilent(testCase)
            suite = plantedSuite(testCase, "TspPlantedHealthy", "'contract','metamorphic'");
            testCase.verifyEmpty(tagFindings(suite, testCase.Allowed, strings(0, 1), testCase.Scope));
        end
    end
end

function findings = tagFindings(suite, allowed, exempt, scope)
% One string per test that has no category tag or a tag outside the allowed
% categories and SCOPE tags, skipping tests whose folder is one of EXEMPT.
    findings = strings(0, 1);
    for k = 1:numel(suite)
        if any(strcmpi(string(suite(k).BaseFolder), string(exempt)))
            continue
        end
        tags = string(suite(k).Tags);
        if isempty(tags)
            findings(end+1, 1) = suite(k).Name + ": no tag"; %#ok<AGROW>
        elseif ~all(ismember(tags, [allowed, scope]))
            findings(end+1, 1) = suite(k).Name + ": unknown tag " + ...
                strjoin(tags(~ismember(tags, [allowed, scope])), ", "); %#ok<AGROW>
        elseif ~any(ismember(tags, allowed))
            findings(end+1, 1) = suite(k).Name + ": scope tag without a category"; %#ok<AGROW>
        end
    end
end

function suite = plantedSuite(testCase, className, tags)
% A one-test class in a temporary folder; tags "" means no TestTags at all.
    folder = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
    if tags == ""
        attr = "methods (Test)";
    else
        attr = "methods (Test, TestTags = {" + tags + "})";
    end
    src = ["classdef " + className + " < matlab.unittest.TestCase"
           "    " + attr
           "        function planted(testCase)"
           "            testCase.verifyTrue(true);"
           "        end"
           "    end"
           "end"];
    writelines(src, fullfile(folder, className + ".m"));
    suite = matlab.unittest.TestSuite.fromFolder(folder);
end
