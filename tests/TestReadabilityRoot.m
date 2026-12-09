classdef TestReadabilityRoot < matlab.unittest.TestCase
%TESTREADABILITYROOT  Regression tests for the readability review of 2.2.1 in run, mask, Config and the NetCDF pair.
%
%   DESCRIPTION
%     The readability review of release 2.2.1 (2026-12-05) found, besides
%     names and help text, four suspected defects in the root functions.
%     Each is tested here so that the test fails on the code of 2.2.1:
%     the GPS-ns to UTC conversion through a double of about 6e17
%     (run, report, exportNetcdf and readNetcdf; now gpsnsToUtc and
%     utcToGpsns), mask's margins taken from Config(arc) instead of the
%     caller's cfg.crn.preset, the "GRACE-FO" keyword of a classic GRACE
%     NetCDF file, and the undefined rows.line of a TN-01 table without a
%     line column. The other tests pin behaviour the review documented
%     rather than changed: Events of mask/run are int64 GPS ns, not a
%     qc.eventTable; run's configHash is the 32-bit stageSeed of the
%     settings; Config's schema is the fields of its default sections. No
%     option of these functions was renamed, so there is no alias test.
%
%   COVERAGE
%     contract    - gpsnsToUtc at 2020-01-02 and around the leap second of
%                   2016-12-31; utcToGpsns of the same epochs; Config's
%                   schema equals the default fields and set refuses others;
%                   run's configHash is stageSeed of the settings; run
%                   refuses a Statistic that is not a function handle
%                   (run:inputHandle); mask Events take int64 GPS ns and
%                   refuse a qc.eventTable until utcToGpsns converts it.
%     precision   - utcToGpsns(gpsnsToUtc(t)) equals t for sub-second
%                   epochs (suspect: old conversion about 1e-7 s off);
%                   the nanoseconds of the second survive the conversion;
%                   NetCDF event epochs come back to the nanosecond.
%     reference   - whole-second epochs equal the conversion of 2.2.1
%                   wherever that one was exact (numbers unchanged).
%     robustness  - suspects: mask margins follow cfg.crn.preset through
%                   run and CrnPreset through mask (default numbers
%                   unchanged, "" refuses with marginMissing); a GRACE arc
%                   exports the keyword GRACE, not GRACE-FO; a TN-01 table
%                   without a line column refuses with mask:badEvents.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v2.3.2 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    methods (Test, TestTags = {'contract'})

        function gpsnsToUtcKnownEpochs(tc)
            % 2020-01-02 00:00:00 UTC = 00:00:18 GPS (18 leap seconds);
            % 2017-01-01 00:00:00 UTC is 6210 days after the origin day,
            % and 2 s of GPS earlier is 23:59:59 UTC: the leap second
            % 2016-12-31 23:59:60 lies between.
            utc = timeSeriesPreparation.gpsnsToUtc([gps2020(); gps2017(); gps2017() - int64(2e9)]);
            expected = datetime([2020 1 2 0 0 0; 2017 1 1 0 0 0; 2016 12 31 23 59 59], ...
                "TimeZone", "UTC");
            tc.verifyEqual(utc.TimeZone, 'UTC');
            tc.verifyLessThan(abs(seconds(utc - expected)), 1e-9);
        end

        function utcToGpsnsKnownEpochs(tc)
            utc = datetime([2020 1 2 0 0 0; 2017 1 1 0 0 0; 2016 12 31 23 59 59], ...
                "TimeZone", "UTC");
            t = timeSeriesPreparation.utcToGpsns(utc);
            tc.verifyClass(t, "int64");
            tc.verifyEqual(t, [gps2020(); gps2017(); gps2017() - int64(2e9)]);
        end

        function configSchemaIsTheDefaultFields(tc)
            % Every field of every default section is accepted by set, and
            % a field outside them is refused (the schema is declared once).
            cfg = timeSeriesPreparation.Config();
            for section = cfg.Sections
                for field = string(fieldnames(cfg.(section)))'
                    changed = set(cfg, section, field, cfg.(section).(field));
                    tc.verifyEqual(changed.(section), cfg.(section));
                end
                tc.verifyError(@() set(cfg, section, "noSuchField", 1), ...
                    "timeSeriesPreparation:Config:unknownField");
            end
        end

        function runConfigHashIsStageSeed(tc)
            % configHash is the 32-bit stageSeed of the settings' JSON, as
            % 8 hex digits; it is not the SHA-256 of a campaign manifest.
            [arc, ref] = pair(120);
            res = timeSeriesPreparation.run(arc, Reference = ref);
            expected = string(lower(dec2hex(timeSeriesPreparation.internal.stageSeed( ...
                string(jsonencode(res.config)), 0), 8)));
            tc.verifyEqual(res.provenance(end).detail.configHash, expected);
        end

        function runRefusesNonHandleStatistic(tc)
            arc = actArc(epochs(20, 1e9), zeros(20, 1));
            tc.verifyError(@() timeSeriesPreparation.run(arc, Statistic = 5), ...
                "timeSeriesPreparation:run:inputHandle");
            tc.verifyError(@() timeSeriesPreparation.run(arc, Loss = "mean"), ...
                "timeSeriesPreparation:run:inputHandle");
        end

        function maskEventsAreGpsNs(tc)
            % A qc.eventTable (UTC datetimes) is refused; the same window in
            % int64 GPS ns (utcToGpsns) masks its samples.
            t = epochs(20, 1e9);
            arc = actArc(t, zeros(20, 1));
            utc = timeSeriesPreparation.gpsnsToUtc(t([5 8]));
            qcEvents = timeSeriesPreparation.qc.eventTable(utc(1), utc(2), "jump", "x", ...
                NaN, NaN, "unassigned", 1);
            tc.verifyError(@() timeSeriesPreparation.mask(arc, Events = qcEvents), ...
                "timeSeriesPreparation:mask:badEvents");
            windows = table(timeSeriesPreparation.utcToGpsns(qcEvents.tStart), ...
                timeSeriesPreparation.utcToGpsns(qcEvents.tEnd), "caller", "window", ...
                'VariableNames', ["tStart" "tEnd" "source" "text"]);
            masked = timeSeriesPreparation.mask(arc, Events = windows);
            tc.verifyEqual(find(masked.layers.events)', 5:8);
        end
    end

    methods (Test, TestTags = {'precision'})

        function roundTripSubSecondExact(tc)
            % Suspect run.m utcOf (and its copies): double(t) * 1e-9 of
            % about 6e17 ns rounds to about 1e-7 s, and exportNetcdf's
            % inverse to about 1 microsecond. Now exact.
            s = RandStream("twister", "Seed", 7);
            t = int64(randi(s, [0 950000000], 2000, 1)) * int64(1e9) ...
                + int64(randi(s, [0 999999999], 2000, 1));
            back = timeSeriesPreparation.utcToGpsns(timeSeriesPreparation.gpsnsToUtc(t));
            tc.verifyEqual(back, t);
        end

        function subSecondNanosecondsKept(tc)
            base = gps2020();
            utc = timeSeriesPreparation.gpsnsToUtc([base; base + int64(123456789)]);
            ns = round(milliseconds(utc(2) - utc(1)) * 1e6);
            tc.verifyEqual(ns, 123456789);
        end

        function netcdfEventEpochsExact(tc)
            % Event epochs off the whole second go through exportNetcdf and
            % come back in the file to the nanosecond (2.2.1: about 1 us).
            folder = tempFolder(tc);
            t = epochs(10, 1e9);
            arc = actArc(t, zeros(10, 1));
            tStart = t(3) + int64(123456789);
            tEnd = t(6) + int64(987654321);
            events = timeSeriesPreparation.qc.eventTable( ...
                timeSeriesPreparation.gpsnsToUtc(tStart), ...
                timeSeriesPreparation.gpsnsToUtc(tEnd), ...
                "jump", "x", 1e-9, 1e-10, "unassigned", 0.9);
            f = fullfile(folder, "events.nc");
            timeSeriesPreparation.exportNetcdf(f, arc, Events = events, ...
                Metadata = struct("creator", "A. Author"));
            tc.verifyEqual(ncread(f, "event_start"), tStart);
            tc.verifyEqual(ncread(f, "event_end"), tEnd);
            back = timeSeriesPreparation.readNetcdf(f);
            tc.verifyEqual(timeSeriesPreparation.utcToGpsns(back.events.tStart), tStart);
        end
    end

    methods (Test, TestTags = {'reference'})

        function wholeSecondsEqualOldWhereExact(tc)
            % For whole-second epochs whose double(t) * 1e-9 was the exact
            % second count, the 2.2.1 conversion was exact; the new one
            % gives the same datetimes bit for bit.
            k = (630000000:630002000)';
            t = int64(k) * int64(1e9);
            exact = double(t) * 1e-9 == k;
            tc.assertGreaterThan(nnz(exact), 1000);
            tc.verifyEqual(timeSeriesPreparation.gpsnsToUtc(t(exact)), oldUtcOf(t(exact)));
        end
    end

    methods (Test, TestTags = {'robustness'})

        function marginFollowsCallerCrnPreset(tc)
            % Suspect mask.m resolveMargin: it read Config(arc).crn.preset,
            % so run with cfg.crn.preset = "KBR" still used ACC's 70.35 s.
            t = epochs(600, 1e9);
            arc = actArc(t, zeros(600, 1));
            thr = thrArc(t, 300);
            res = timeSeriesPreparation.run(arc, Thrusters = thr);
            accHalf = timeSeriesPreparation.crnKernel("ACC").Tf / 2;
            kbrHalf = timeSeriesPreparation.crnKernel("KBR").Tf / 2;
            tc.verifyEqual(res.diagnostics.mask.thrusters.margin, accHalf);   % default unchanged
            cfg = set(timeSeriesPreparation.Config(arc), "crn", "preset", "KBR");
            res = timeSeriesPreparation.run(arc, Thrusters = thr, Config = cfg);
            tc.verifyEqual(res.diagnostics.mask.thrusters.margin, kbrHalf);
            [~, info] = timeSeriesPreparation.mask(arc, Thrusters = thr, CrnPreset = "KBR");
            tc.verifyEqual(info.thrusters.margin, kbrHalf);
            tc.verifyError(@() timeSeriesPreparation.mask(arc, Thrusters = thr, CrnPreset = ""), ...
                "timeSeriesPreparation:mask:marginMissing");
            [~, info] = timeSeriesPreparation.mask(arc, Thrusters = thr, CrnPreset = "", ...
                ThrMargin = 2);
            tc.verifyEqual(info.thrusters.margin, 2);
        end

        function graceKeywordForClassicArc(tc)
            % Suspect exportNetcdf keywords: "GRACE-FO" was written for
            % every arc, also for classic GRACE (mission "GRACE").
            folder = tempFolder(tc);
            meta = struct("creator", "A. Author");
            classic = oneColumnArc("ACC1B_2005-01-02_A_02.txt", "ACC1B");
            tc.assertEqual(classic.mission, "GRACE");
            f = fullfile(folder, "classic.nc");
            timeSeriesPreparation.exportNetcdf(f, classic, Metadata = meta);
            words = strtrim(split(string(ncreadatt(f, "/", "keywords")), ","));
            tc.verifyEqual(words(1:2)', ["GRACE" "ACC1B"]);
            tc.verifyFalse(any(words == "GRACE-FO"));
            fo = oneColumnArc("ACT1B_2020-01-02_C_04.txt", "ACT1B");
            f = fullfile(folder, "fo.nc");
            timeSeriesPreparation.exportNetcdf(f, fo, Metadata = meta);
            words = strtrim(split(string(ncreadatt(f, "/", "keywords")), ","));
            tc.verifyEqual(words(1:2)', ["GRACE-FO" "ACT1B"]);
        end

        function soeWithoutLineColumn(tc)
            % Suspect mask.m soeWindows: the message read rows.line, which
            % the required columns do not include, so a TN-01 table without
            % it raised an undefined-variable error instead of badEvents.
            arc = actArc(epochs(20, 1e9), zeros(20, 1));
            soe = table([58850 43200], "GRACEC", "MANV", {zeros(1, 0)}, "maneuver", false, ...
                'VariableNames', ["time" "satellite" "key" "values" "text" "disabled"]);
            tc.verifyError(@() timeSeriesPreparation.mask(arc, Soe = soe), ...
                "timeSeriesPreparation:mask:badEvents");
            soe.line = 7;
            try
                timeSeriesPreparation.mask(arc, Soe = soe);
                tc.verifyFail("a MANV row without a duration must refuse");
            catch err
                tc.verifyEqual(string(err.identifier), "timeSeriesPreparation:mask:badEvents");
                tc.verifySubstring(err.message, "(line 7)");
            end
        end
    end
end

% ------------------------------------------------------------------------

function t = gps2020()
% 2020-01-02 00:00:00 UTC as GPS ns: 7306 days after 2000-01-01, the origin
% being 12:00:00 GPS that day, plus 18 leap seconds.
    t = int64(7306 * 86400 - 43200 + 18) * int64(1e9);
end

function t = gps2017()
% 2017-01-01 00:00:00 UTC as GPS ns: 6210 days, 18 leap seconds.
    t = int64(6210 * 86400 - 43200 + 18) * int64(1e9);
end

function t = epochs(n, stepNs)
% n epochs from 2020-01-02 00:00:00 UTC, stepNs apart.
    t = gps2020() + int64(0:n - 1)' * int64(stepNs);
end

function e = oldUtcOf(t)
% The conversion of 2.2.1 (run, report, exportNetcdf, readNetcdf utcOf).
    t0 = datetime(2000, 1, 1, 11, 59, 47, "TimeZone", "UTCLeapSeconds");
    e = t0 + seconds(double(t) * 1e-9);
    e.TimeZone = "UTC";
end

function arc = actArc(t, obs)
% An ACT1B arc of GRACE-FO C with 1 to 3 axes on epochs t.
    names = {'lin_accl_x', 'lin_accl_y', 'lin_accl_z'};
    names = names(1:size(obs, 2));
    units = struct('lin_accl_x', 'm/s2', 'lin_accl_y', 'm/s2', 'lin_accl_z', 'm/s2');
    aux = struct("obsNames", {names}, "variableNames", {names}, "variableFieldNames", {names}, ...
        "variableUnits", units, "fileName", "ACT1B_2020-01-02_C_04.txt", "product", "ACT1B");
    arc = timeSeriesPreparation.Arc(t, obs, aux);
end

function [arc, ref] = pair(n)
% A 1 Hz one-axis arc and its noise-free reference.
    t = epochs(n, 1e9);
    s = 1e-7 * sin(2 * pi * (0:n - 1)' / 60);
    arc = actArc(t, s + 1e-9 * randn(RandStream("twister", "Seed", 3), n, 1));
    ref = actArc(t, s);
end

function thr = thrArc(t, k)
% A THR1B arc on epochs t with one 100 ms firing at sample k.
    onTime = zeros(numel(t), 1);
    onTime(k) = 100;
    aux = struct("obsNames", {{'on_time_1'}}, "variableNames", {{'on_time_1'}}, ...
        "variableFieldNames", {{'on_time_1'}}, ...
        "variableUnits", struct('on_time_1', 'milliseconds'), ...
        "fileName", "THR1B_2020-01-02_C_04.txt", "product", "THR1B");
    thr = timeSeriesPreparation.Arc(t, onTime, aux);
end

function arc = oneColumnArc(fileName, product)
% A 5-sample one-column arc of the named file.
    aux = struct("obsNames", {{'lin_accl_x'}}, "variableNames", {{'lin_accl_x'}}, ...
        "variableFieldNames", {{'lin_accl_x'}}, "variableUnits", struct('lin_accl_x', 'm/s2'), ...
        "fileName", fileName, "product", product);
    arc = timeSeriesPreparation.Arc(epochs(5, 1e9), zeros(5, 1), aux);
end

function folder = tempFolder(tc)
    fx = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
    folder = string(fx.Folder);
end
