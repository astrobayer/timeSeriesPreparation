classdef (TestTags = {'realdata'}) TestTemplatesRealData < matlab.unittest.TestCase
%TESTTEMPLATESREALDATA  DC-8 on the full day: template detections lie at THR1B firings (realdata).
%
%   DESCRIPTION
%     The full-day twin of TestTemplates/realThrusterDay (2.0.0), unchanged:
%     ACT1B and THR1B of GRACE-FO D on 2020-01-04 (727 THR1B records) from
%     the data pool; qc.detectTemplates with the firings as priors must put
%     more than half of its detections within 5 s of a THR1B firing. Tag
%     realdata, started by hand (timeSeriesPreparationCiGate(Suite =
%     "realdata")); the test is incomplete without a pool, the day or
%     gracefoReading. TestTemplates runs the same check on the committed
%     excerpt of 61200-64800 s on every pull request.
%
%   COVERAGE
%     reference      - DC-8's full day.
%     contract, precision, robustness, speed, vectorisation, metamorphic -
%                      in TestTemplates.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v2.3.3 | 2026-12-01 12:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    methods (Test, TestTags = {'reference'})
        function realThrusterDay(testCase)
            % Representative: TestTemplates/realThrusterDay
            [tt, ot, at] = readDay(testCase, "THR1B", "2020-01-04", "D");
            thr = timeSeriesPreparation.Arc(tt, ot, at);
            [t, obs, aux] = readDay(testCase, "ACT1B", "2020-01-04", "D");
            act = timeSeriesPreparation.Arc(t, obs, aux);
            lin = startsWith(act.names, "lin_accl_");
            testCase.assertEqual(nnz(lin), 3);
            on = startsWith(thr.names, "on_time_");
            fired = any(thr.obs(:, on) > 0, 2);
            n = nnz(fired);
            tf = utcOf(thr.t(fired));
            priors = timeSeriesPreparation.qc.eventTable(tf, tf, repmat("impulse", n, 1), ...
                repmat("all", n, 1), NaN(n, 1), NaN(n, 1), repmat("THR1B", n, 1), ones(n, 1));
            events = timeSeriesPreparation.qc.detectTemplates(act.obs(:, lin), Epoch = utcOf(act.t), ...
                Satellite = "D", Priors = priors);
            testCase.verifyGreaterThan(height(events), 0);
            testCase.verifyGreaterThan(mean(events.source == "THR1B"), 0.5, ...
                sprintf("%d of %d detections lie within 5 s of a THR1B firing.", ...
                nnz(events.source == "THR1B"), height(events)));
        end
    end
end

% ------------------------------------------------------------------------

function e = utcOf(t)
% As run: UTC of int64 GPS nanoseconds past 2000-01-01 12:00:00 GPS.
    t0 = datetime(2000, 1, 1, 11, 59, 47, "TimeZone", "UTCLeapSeconds");
    e = t0 + seconds(double(t) * 1e-9);
    e.TimeZone = "UTC";
end

function [t, obs, aux] = readDay(testCase, product, day, sat)
% The DATAPOOL day file, a member of the day's L1B archives (as
% TestDefectCatalogueRealData); incomplete without it.
    f = poolDayFile(testCase, "GRACEFO-L1B", day, product + "_" + day + "_" + sat + "_*.txt", "X-17");
    [t, obs, aux] = gracefoReading.readL1b(f, "TimeFormat", "gpsns");
end
