function utc = gpsnsToUtc(t)
%GPSNSTOUTC  UTC datetimes of int64 GPS nanoseconds, leap seconds counted, whole seconds exact.
%
%   SYNTAX
%     utc = timeSeriesPreparation.gpsnsToUtc(t)
%
%   DESCRIPTION
%     The one conversion from the toolbox's absolute time (int64 GPS
%     nanoseconds past 2000-01-01 12:00:00 GPS, CONCEPT 5.1) to UTC
%     datetimes, used by run, report, exportNetcdf and readNetcdf. GPS was
%     13 s ahead of UTC at that origin, so the origin is 11:59:47 UTC;
%     counting in the time zone "UTCLeapSeconds" adds every leap second
%     since, so the result is GPS minus the leap seconds of each date (18 s
%     from 2017 on). utcToGpsns is the inverse.
%
%     t is split in int64 arithmetic into whole seconds and the nanoseconds
%     of the second, and each part is added to the origin on its own. The
%     whole seconds are exact; no int64 epoch passes through a double of
%     about 6e17, which would round it to 128 ns.
%
%   INPUTS
%     t  (:,:) int64   ns   GPS nanoseconds past 2000-01-01 12:00:00 GPS;
%                           any size.
%
%   OUTPUTS
%     utc  (size t) datetime   -   The epochs in UTC, TimeZone "UTC".
%
%   ACCURACY
%     Whole seconds are exact. The nanoseconds of the second enter as one
%     double, ns / 1e6 milliseconds, rounded once (below 1e-15 s), so
%     utcToGpsns(gpsnsToUtc(t)) returns t exactly (TestReadabilityRoot).
%     For whole-second epochs the result equals the conversion before
%     2.3.0 wherever that one was exact; the earlier conversion,
%     seconds(double(t) * 1e-9), was off by up to about 1e-7 s.
%
%   ERRORS
%     Input:
%       A t that is not int64 is refused by the arguments block with a
%       MATLAB: identifier.
%
%   EXAMPLE
%     % 2020-01-02 00:00:00 UTC is 00:00:18 GPS that day (18 leap seconds).
%     t = int64(7306 * 86400 - 43200 + 18) * int64(1e9) + int64([0; 500000001]);
%     utc = timeSeriesPreparation.gpsnsToUtc(t);
%     utc.Format = "yyyy-MM-dd HH:mm:ss.SSSSSSSSS";
%
%   LIMITATIONS
%     The leap seconds are MATLAB's table of the "UTCLeapSeconds" time
%     zone; a leap second announced after the MATLAB release is missing.
%     An epoch inside a leap second (23:59:60) is shown as the "UTC" time
%     zone shows it, as before 2.3.0.
%
%   REFERENCES
%     docs/CONCEPT.md sections 5.1 and 5.2 (time); MATLAB datetime,
%     time zone "UTCLeapSeconds".
%
%   See also timeSeriesPreparation.utcToGpsns, timeSeriesPreparation.Arc, timeSeriesPreparation.run.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v2.3.1 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    arguments
        t {mustBeA(t, "int64")}
    end
    origin = datetime(2000, 1, 1, 11, 59, 47, "TimeZone", "UTCLeapSeconds");  % 12:00:00 GPS
    wholeSeconds = idivide(t, int64(1e9), "floor");
    subSecondNs = t - wholeSeconds * int64(1e9);                % 0 .. 999999999
    utc = origin + seconds(double(wholeSeconds)) + milliseconds(double(subSecondNs) / 1e6);
    utc.TimeZone = "UTC";
end
