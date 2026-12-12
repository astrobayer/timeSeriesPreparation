function p = provenance(unit, args)
%PROVENANCE  Metadata record that travels with every result of the qc units (not Arc.provenance).
%
%   SYNTAX
%     p = timeSeriesPreparation.internal.provenance(unit)
%     p = timeSeriesPreparation.internal.provenance(unit, Options=s, Files=f, Warnings=w, Note=txt)
%
%   DESCRIPTION
%     The port of NonGravForces.provenance (0.12.0, 3cc0123) for the units
%     of +qc (X-05). It keeps the original's fields: which unit, which
%     toolbox version, which dependencies, which option hash, which files,
%     which warnings, a note and when. Two things differ, each for a reason:
%       - dependencies is empty: the qc units call no other toolbox, and
%         timeSeriesPreparation has no dependency report to ask;
%       - optionHash is the exact 32-bit FNV-1a of jsonencode(Options)
%         (internal.fnv1a32). The original multiplies in double, which
%         is inexact above 2^53, so the two hashes can differ.
%     Two records share the name "provenance" and differ in schema. This
%     one is the qc record, info.provenance of every qc unit (fields
%     unit, toolboxVersion, optionHash, created, ...). Arc.provenance is
%     the stage list of an arc (fields stage, version, time, detail),
%     which internal.provJsonLd exports; the two are not interchangeable.
%
%   INPUTS
%     unit  (1,1) string   -   Producing unit, e.g. "qc.hampel".
%
%   OPTIONS
%     Files     (1,:) string   [none]       Data files consumed.
%     Options   (1,1) struct   [struct()]   Resolved options of the unit,
%                                           hashed into optionHash.
%     Warnings  (1,:) string   [none]       Warning identifiers issued.
%     Note      (1,1) string   [""]         Free text.
%
%   OUTPUTS
%     p  (1,1) struct   -   unit, toolboxVersion, dependencies (0x0 struct
%                           with name and version), optionHash (8 hex
%                           digits, "00000000" for no options), files,
%                           warnings, note, created (datetime, UTC).
%
%   ACCURACY
%     Exact: the hash is integer arithmetic on the UTF-8 bytes of the JSON
%     text.
%
%   ERRORS
%     (none)
%
%   EXAMPLE
%     % The record of a hampel call with its window.
%     p = timeSeriesPreparation.internal.provenance("qc.hampel", Options=struct("Window", 61));
%
%   LIMITATIONS
%     The hash follows jsonencode's text, so two structs with the same
%     values in another field order hash differently.
%
%   REFERENCES
%     NonGravForces provenance.m at 3cc0123 (0.12.0); HANDOVER X-05 PR-A.
%
%   See also timeSeriesPreparation.internal.fnv1a32, timeSeriesPreparation.internal.toolboxVersion, timeSeriesPreparation.internal.provJsonLd.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v3.0.1 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    arguments
        unit (1,1) string
        args.Files (1,:) string = string.empty(1, 0)
        args.Options struct = struct()
        args.Warnings (1,:) string = string.empty(1, 0)
        args.Note (1,1) string = ""
    end

    p.unit = unit;
    p.toolboxVersion = timeSeriesPreparation.internal.toolboxVersion();
    p.dependencies = struct("name", {}, "version", {});
    if isempty(fieldnames(args.Options))
        p.optionHash = "00000000";
    else
        h = timeSeriesPreparation.internal.fnv1a32(string(jsonencode(args.Options)));
        p.optionHash = string(lower(dec2hex(double(h), 8)));
    end
    p.files = args.Files;
    p.warnings = args.Warnings;
    p.note = args.Note;
    p.created = datetime("now", "TimeZone", "UTC");
end
