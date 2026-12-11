classdef TestRequirePackage < matlab.unittest.TestCase
%TESTREQUIREPACKAGE  The optional-dependency resolution of CONCEPT 3.1.
%
%   DESCRIPTION
%     timeSeriesPreparation.internal.requirePackage must pass silently when a
%     namespace resolves and raise timeSeriesPreparation:<caller>:depMissing
%     when it does not. The missing case uses a namespace that cannot exist,
%     so it does not depend on what the runner has installed; the present case
%     for gracefoReading is an assumption, incomplete where CI provides no
%     checkout.
%
%   COVERAGE
%     contract    - present namespace passes; the identifier carries the
%                   caller; the message for gracefoReading names the
%                   repository and its setup (3.0.0: the setup no longer
%                   adds a dependency to the path).
%     robustness  - missing namespace and invalid caller are refused.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v3.0.0 | 2026-12-11 21:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Opus 5.5 (Anthropic)

    methods (Test, TestTags = {'contract'})
        function presentNamespacePasses(testCase)
            testCase.verifyWarningFree(@() ...
                timeSeriesPreparation.internal.requirePackage("timeSeriesPreparation", "x"));
        end

        function gracefoReadingResolvesWhenCheckedOut(testCase)
            testCase.assumeNotEmpty(meta.package.fromName('gracefoReading'), ...
                "gracefoReading is not on the path (no deps/ checkout on this runner).");
            testCase.verifyWarningFree(@() ...
                timeSeriesPreparation.internal.requirePackage("gracefoReading", "x"));
        end

        function identifierCarriesCaller(testCase)
            testCase.verifyError(@() ...
                timeSeriesPreparation.internal.requirePackage("noSuchNamespaceTsp", "qualFlagMask"), ...
                "timeSeriesPreparation:qualFlagMask:depMissing");
        end

        function missingReaderNamesItsSetup(testCase)
            % The instruction, not a path option: clone and run its setup.
            testCase.assumeEmpty(meta.package.fromName('gracefoReading'), ...
                "gracefoReading is on the path; its absence cannot be shown here.");
            try
                timeSeriesPreparation.internal.requirePackage("gracefoReading", "x");
                testCase.verifyFail("requirePackage passed without gracefoReading.");
            catch err
                testCase.verifyEqual(string(err.identifier), "timeSeriesPreparation:x:depMissing");
                testCase.verifySubstring(err.message, "setup_gracefoReading");
            end
        end
    end

    methods (Test, TestTags = {'robustness'})
        function missingNamespaceRefused(testCase)
            testCase.verifyError(@() ...
                timeSeriesPreparation.internal.requirePackage("noSuchNamespaceTsp", "x"), ...
                "timeSeriesPreparation:x:depMissing");
        end

        function invalidCallerRefused(testCase)
            testCase.verifyError(@() ...
                timeSeriesPreparation.internal.requirePackage("timeSeriesPreparation", "not valid"), ...
                "MATLAB:validators:mustBeValidVariableName");
        end
    end
end
