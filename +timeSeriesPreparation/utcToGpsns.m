function t = utcToGpsns(utc)
%UTCTOGPSNS  int64 GPS nanoseconds of UTC datetimes, leap seconds counted, exact to the nanosecond.
%
%   SYNTAX
%     t = timeSeriesPreparation.utcToGpsns(utc)
%
%   DESCRIPTION
%     The inverse of gpsnsToUtc: UTC datetimes (for instance tStart and
%     tEnd of a qc.eventTable) as int64 GPS nanoseconds past 2000-01-01
%     12:00:00 GPS, the toolbox's absolute time (CONCEPT 5.1). The leap
%     seconds are counted in the time zone "UTCLeapSeconds".
%
%     The whole seconds are found first, from a double that may be off by
%     one; the nanoseconds are then the short difference to that whole
%     second, which a double holds to far below 1 ns. Their int64 sum is
%     exact whichever whole second the first step chose.
%
%   INPUTS
%     utc  (:,:) datetime   -   Epochs, TimeZone "UTC" (a datetime without
%                               a time zone is read as UTC); any size.
%
%   OUTPUTS
%     t  (size utc) int64   ns   GPS nanoseconds past 2000-01-01 12:00:00
%                                GPS; 0 for NaT.
%
%   ACCURACY
%     Exact to the nanosecond: utcToGpsns(gpsnsToUtc(t)) equals t. Before
%     2.3.0 the conversion (exportNetcdf) rounded through milliseconds of
%     about 6e11 and was exact to about 1 microsecond only.
%
%   ERRORS
%     Input:
%       A utc that is not a datetime is refused by the arguments block
%       with a MATLAB: identifier.
%
%   EXAMPLE
%     % Back from UTC: 2020-01-02 00:00:00 UTC is 7306 days and 18 s of GPS.
%     t = int64(7306 * 86400 - 43200 + 18) * int64(1e9);
%     back = timeSeriesPreparation.utcToGpsns(timeSeriesPreparation.gpsnsToUtc(t));
%     isequal(back, t)
%
%   LIMITATIONS
%     The leap seconds are MATLAB's table of the "UTCLeapSeconds" time
%     zone, as in gpsnsToUtc. A NaT gives 0, as before 2.3.0.
%
%   REFERENCES
%     docs/CONCEPT.md sections 5.1 and 5.2 (time); MATLAB datetime,
%     time zone "UTCLeapSeconds".
%
%   See also timeSeriesPreparation.gpsnsToUtc, timeSeriesPreparation.exportNetcdf, timeSeriesPreparation.mask.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v2.3.2 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    arguments
        utc datetime
    end
    origin = datetime(2000, 1, 1, 11, 59, 47, "TimeZone", "UTCLeapSeconds");  % 12:00:00 GPS
    utc.TimeZone = "UTCLeapSeconds";
    wholeSeconds = floor(seconds(utc - origin));      % may be one off near a whole second
    anchor = origin + seconds(wholeSeconds);           % exact: a whole number of seconds
    subSecondNs = round(milliseconds(utc - anchor) * 1e6);
    t = int64(wholeSeconds) * int64(1e9) + int64(subSecondNs);
end
