function h = fnv1a32(text)
%FNV1A32  32-bit FNV-1a hash of a text's UTF-8 bytes, exact.
%
%   SYNTAX
%     h = timeSeriesPreparation.internal.fnv1a32(text)
%
%   DESCRIPTION
%     The one FNV-1a loop of the toolbox: start at the offset basis
%     2166136261, then per UTF-8 byte xor the byte in and multiply by the
%     prime 16777619 modulo 2^32. The arithmetic is uint64, so every step
%     is exact. internal.stageSeed adds the caller's seed to it (the RNG
%     seed of a stage); internal.provenance prints it as the option hash
%     of a qc record. Moved out of stageSeed in 2.3.0 with the loop
%     unchanged, so both give the numbers they gave before.
%
%   INPUTS
%     text  (1,1) string   -   Text to hash; its UTF-8 bytes are hashed.
%
%   OUTPUTS
%     h  (1,1) uint64   -   Hash value, integer in [0, 2^32).
%
%   ACCURACY
%     Exact: integer arithmetic. FNV-1a of "a" is 0xE40C292C and of
%     "foobar" 0xBF9CF968, computed from the definition in Python
%     (2026-09-23); TestBootstrap pins both through stageSeed.
%
%   ERRORS
%     (none)
%
%   EXAMPLE
%     % The hash of "a", as eight hexadecimal digits.
%     h = timeSeriesPreparation.internal.fnv1a32("a");
%     hex = lower(dec2hex(h, 8));
%
%   LIMITATIONS
%     A hash, not an injection: two texts can share a value (probability
%     2^-32 per pair). Not a cryptographic hash.
%
%   REFERENCES
%     Fowler, G., Noll, L. C., Vo, K.-P., Eastlake, D. The FNV
%     Non-Cryptographic Hash Algorithm. IETF Internet-Draft
%     draft-eastlake-fnv (FNV-1a, 32 bit: offset basis 2166136261, prime
%     16777619).
%
%   See also timeSeriesPreparation.internal.stageSeed, timeSeriesPreparation.internal.provenance.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.0.1 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    arguments
        text (1,1) string
    end

    h = uint64(2166136261);
    for byte = unicode2native(char(text), "UTF-8")
        h = bitxor(h, uint64(byte));
        h = mod(h * uint64(16777619), uint64(2)^32);
    end
end
