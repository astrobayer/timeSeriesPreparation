classdef NumericsReviewProbes < matlab.unittest.TestCase
%NUMERICSREVIEWPROBES  Probes of the numerics review (not product code, not for merge).
%   One method per finding or accuracy claim. A probe for a defect fails now
%   and passes once the defect is fixed; a claim probe passes if the claim
%   holds. Every probe prints its measured numbers as "PROBE <id> | ...".
%   Groups: A Arc/CRN/align/fill/mask, B qc, C spectral, D tsmodels,
%   E statistics/correlation/noise.

    methods (Test)
        % ---- group A
        function probe_A_crnKernelIndependent(tc)
        % ORACLE (independent computation): mpmath, 40 digits, of ATBD App. B as
        % written in crnKernel help/CONCEPT 8 (power on each term). FNorm from the
        % closed-form Dirichlet sum, dcGain = Nf*H_0/FNorm (exact identity: the DFT of
        % F at bin 0), taps as H_0 + 2*sum_{k>=1} H_k cos(2 pi k n/Nf). Not a
        % transcription of the MATLAB algorithm. Script: A_work/crn_indep.py.
        % Tolerance: help ACCURACY, taps to 1e-12 of the largest tap; FNorm RelTol 1e-12.
            ref.ACC = struct("FNorm", 6.6714665299732604096e19, "dcm1", 1.11515988954892e-7, ...
                "n", [0 100 500], "F", [0.0078178672803183089 0.0016709974059892902 -6.5258665136076183e-7], ...
                "dF100", -0.000731921866382, "ddF0", -0.000186277588395);
            ref.KBR = struct("FNorm", 2.7116845294357566908e17, "dcm1", 1.10108497851956e-11, ...
                "n", [0 100 200], "F", [0.021215867746454438 0.0005582732657099462 4.1741880082938762e-5], ...
                "dF100", 0.000783829743759, "ddF0", -0.00345432899112);
            for p = ["ACC" "KBR"]
                k = timeSeriesPreparation.crnKernel(p);
                r = ref.(p);
                Fmax = max(abs(k.F));
                tapErr = max(abs(k.F(r.n + k.Nh + 1)' - r.F)) / Fmax;
                dErr = abs(k.dF(100 + k.Nh + 1) - r.dF100) / max(abs(k.dF));
                ddErr = abs(k.ddF(k.Nh + 1) - r.ddF0) / max(abs(k.ddF));
                fnErr = abs(k.FNorm - r.FNorm) / r.FNorm;
                dcErr = abs((k.dcGain - 1) - r.dcm1);
                fprintf('PROBE %s | %s\n', 'A_crnKernelIndependent', sprintf( ...
                    '%s tapErr/max=%.3g dFErr/max=%.3g ddFErr/max=%.3g (12-digit refs) FNormRel=%.3g dcGainAbsErr=%.3g (%.1f eps)', ...
                    p, tapErr, dErr, ddErr, fnErr, dcErr, dcErr / eps));
                tc.verifyLessThan(tapErr, 1e-12, p + " taps");
                tc.verifyLessThan(dErr, 1e-11, p + " dF (ref has 12 digits)");
                tc.verifyLessThan(ddErr, 1e-11, p + " ddF (ref has 12 digits)");
                tc.verifyLessThan(fnErr, 1e-12, p + " FNorm");
                tc.verifyLessThan(dcErr, 1e-13, p + " dcGain");
            end
        end

        function probe_A_ddFLowFrequency(tc)
        % CLAIM (crnKernel ACCURACY): "In the passband the derivative kernels
        % reproduce i*2*pi*f and (i*2*pi*f)^2 times the filter response to 1e-12."
        % ORACLE (exact identity): with exact taps the ratio is 1 to 3e-15 at 1e-5,
        % 1/rev and f0 (mpmath, A_work/ddf_exact.py). TestCrnKernel only checks
        % 1e-3 and 1e-2 Hz. NumPy with the oracle's double taps gives 1.5e-12 (ACC)
        % and 1.7e-11 (KBR) at 1/rev: sum(ddF) is ~1e-17 instead of 0. Expected to
        % FAIL now for KBR (and maybe ACC); passes if the claim is qualified/fixed
        % (e.g. ddF taps corrected so that sum(ddF) = 0 exactly).
            worst = 0;
            for p = ["ACC" "KBR"]
                k = timeSeriesPreparation.crnKernel(p);
                t = k.lags / k.fs;
                for f = [1 / 5640, 2 / 5640, 1e-4]
                    e = exp(-2i * pi * f * t);
                    G = sum(k.F .* e);
                    r1 = abs(sum(k.dF .* e) / (2i * pi * f * G) - 1);
                    r2 = abs(sum(k.ddF .* e) / ((2i * pi * f)^2 * G) - 1);
                    worst = max(worst, max(r1, r2));
                    fprintf('PROBE %s | %s\n', 'A_ddFLowFrequency', sprintf( ...
                        '%s f=%.4g Hz |dF ratio-1|=%.3g |ddF ratio-1|=%.3g sum(ddF)=%.3g', p, f, r1, r2, sum(k.ddF)));
                end
            end
            tc.verifyLessThan(worst, 1e-12, "derivative-kernel relation at low passband frequencies");
        end

        function probe_A_crnApplyDerivativeOffset(tc)
        % CLAIM (crnApply ACCURACY): each output rounds like an Nf-term dot
        % product, "a few hundred eps of the largest term". ORACLE (invariant):
        % derivative kernels annihilate constants exactly in exact arithmetic, so
        % Derivative=2 of (c + s) must equal Derivative=2 of s; the difference is
        % pure rounding. Bound = 300 eps * max|ddF| * c (the claim). Prints the size
        % for a KBR-like biased range of 2.2e5 m (informative: absolute m/s^2).
            k = timeSeriesPreparation.crnKernel("KBR");
            N = 3000;
            t = int64(0:N - 1)' * int64(1e8);
            ts = double(0:N - 1)' / 10;
            s = 1e3 * sin(2 * pi * ts / 5640);
            c = 2.2e5;
            a = timeSeriesPreparation.crnApply(tc.A_arc(t, c + s, "KBR1A", "m"), k, Derivative = 2);
            b = timeSeriesPreparation.crnApply(tc.A_arc(t, s, "KBR1A", "m"), k, Derivative = 2);
            in = ~isnan(a.obs);
            d = max(abs(a.obs(in) - b.obs(in)));
            bound = 300 * eps * max(abs(k.ddF)) * c;
            fprintf('PROBE %s | %s\n', 'A_crnApplyDerivativeOffset', sprintf( ...
                'max|dd(c+s)-dd(s)| = %.3g m/s^2 (c=%.3g m); c*sum(ddF)=%.3g; claim bound %.3g; signal %.3g', ...
                d, c, c * sum(k.ddF), bound, max(abs(b.obs(in)))));
            tc.verifyLessThan(d, bound);
        end

        function probe_A_fillRefillTwoAxes(tc)
        % DEFECT (derived): fill.m treats every row of arc.filled as missing on
        % EVERY axis (missing = isnan | weights==0 | arc.filled, filled is N x 1).
        % A second fill call on a two-axis arc therefore overwrites REAL samples of
        % axis 2 in rows filled on axis 1 (and vice versa) with predictions.
        % ORACLE (exact): real samples must be returned bit for bit. FAILS now.
            s = RandStream("mt19937ar", "Seed", 1);
            phi = [0.6 0.3];
            X = zeros(300, 2);
            for j = 1:2
                x = filter(1, [1 -phi(j)], randn(s, 800, 1));
                X(:, j) = x(501:end);
            end
            X0 = X;
            X(40:44, 1) = NaN;
            X(250:255, 2) = NaN;
            L = 30;
            model = struct("acv", [phi(1).^(0:L)' / (1 - phi(1)^2), phi(2).^(0:L)' / (1 - phi(2)^2)], ...
                "dt", 1, "mu", [0 0]);
            arc = tc.A_arc(int64(0:299)' * int64(1e9), X, "ACT1B", "m/s2");
            once = timeSeriesPreparation.fill(arc, Method = "collocation", Model = model, MaxGap = 10);
            twice = timeSeriesPreparation.fill(once, Method = "collocation", Model = model, MaxGap = 10);
            [~, infoNone] = timeSeriesPreparation.fill(once);
            d2 = max(abs(twice.obs(40:44, 2) - X0(40:44, 2)));
            d1 = max(abs(twice.obs(250:255, 1) - X0(250:255, 1)));
            fprintf('PROBE %s | %s\n', 'A_fillRefillTwoAxes', sprintf( ...
                'real samples changed by refill: axis2 rows40-44 max %.3g, axis1 rows250-255 max %.3g; gaps reported by Method none after one fill: %d (true remaining gaps 0)', ...
                d2, d1, numel(infoNone.gaps.first)));
            tc.verifyEqual(twice.obs(40:44, 2), X0(40:44, 2), "axis 2 real samples overwritten");
            tc.verifyEqual(twice.obs(250:255, 1), X0(250:255, 1), "axis 1 real samples overwritten");
        end

        function probe_A_fillBandLimitedModel(tc)
        % DEFECT (derived in NumPy/LAPACK, A_work/fillcond.py): the exact ACV of
        % CRN(ACC)-filtered white noise sampled at 1 Hz (an ACT1B-like process) is
        % a valid autocovariance, but its Toeplitz matrix has cond ~1e18, so chol
        % fails and fill throws notPositiveDefinite with the message "Model.acv is
        % not an autocovariance" - misleading. ORACLE: the model is an ACV by
        % construction (autocorrelation of the taps). Probe FAILS now; it passes if
        % fill either fills or refuses with a distinct identifier (ill-conditioned).
            k = timeSeriesPreparation.crnKernel("ACC");
            F = k.F;
            acf = conv(F, flipud(F));
            Nf = numel(F);
            L = 100;
            acv = acf(Nf + 10 * (0:L)');
            acv = acv / acv(1);
            N = 600;
            s = RandStream("mt19937ar", "Seed", 2);
            w = randn(s, 10 * N + Nf - 1, 1);
            y = conv(w, F, 'valid');
            x = y(1:10:end) / sqrt(sum(F .^ 2));
            x = x(1:N);
            x(300:304) = NaN;
            model = struct("acv", acv, "dt", 1, "mu", 0);
            arc = tc.A_arc(int64(0:N - 1)' * int64(1e9), x, "ACT1B", "m/s2");
            id = "";
            try
                out = timeSeriesPreparation.fill(arc, Method = "collocation", Model = model, MaxGap = 10);
                outcome = sprintf('filled, finite=%d', all(isfinite(out.obs(300:304))));
            catch me
                id = string(me.identifier);
                outcome = sprintf('error %s: %s', me.identifier, me.message);
            end
            fprintf('PROBE %s | %s\n', 'A_fillBandLimitedModel', sprintf( ...
                'cond(toeplitz(acv))=%.3g; %s', cond(toeplitz(acv)), outcome));
            tc.verifyNotEqual(id, "timeSeriesPreparation:fill:notPositiveDefinite", ...
                "a valid but ill-conditioned ACV is reported as not an autocovariance");
        end

        function probe_A_checkAlignmentColumnNaN(tc)
        % CLAIM (checkAlignment ACCURACY): "each column is summed on its own, so a
        % batched call equals the per-column calls bit for bit". DEFECT (derived):
        % validity is joint over columns (onGrid: all(isfinite(obs),2); va =
        % ~any(isnan(a),2)), so a NaN stretch in column 2 removes those rows from
        % column 1 too. ORACLE (vectorisation invariant). FAILS now.
            t = 0:7199;
            g = tc.A_signal(t');
            x2 = g;  % column 2 gets a hole
            gl = tc.A_signal(t' - 7);
            obsX = [gl gl];
            obsX(1000:1999, 2) = NaN;
            tn = int64(t') * int64(1e9);
            w = warning("off", "all");
            restore = onCleanup(@() warning(w));
            both = timeSeriesPreparation.checkAlignment(tc.A_arc(tn, obsX, "ACT1B", "m/s2"), ...
                tc.A_arc(tn, [g x2], "MOD1B", "m/s2"));
            one = timeSeriesPreparation.checkAlignment(tc.A_arc(tn, gl, "ACT1B", "m/s2"), ...
                tc.A_arc(tn, g, "MOD1B", "m/s2"));
            d = max(abs(both.corr(:, 1) - one.corr));
            fprintf('PROBE %s | %s\n', 'A_checkAlignmentColumnNaN', sprintf( ...
                'batched lag(1)=%.12g single lag=%.12g max|corr diff|=%.3g', both.lag(1), one.lag, d));
            tc.verifyTrue(isequal(both.corr(:, 1), one.corr) && isequal(both.lag(1), one.lag), ...
                "batched column 1 differs from single-column call");
        end

        function probe_A_checkAlignmentSubSample(tc)
        % CLAIM (checkAlignment ACCURACY): 7.3 s recovered to 1e-3 s on the test
        % signal (1/rev + 2/rev + 40 tones, one day at 1 s); TestCheckAlignment
        % holds 0.01 s (10x). ORACLE: the injected lag (exact). Tolerance 2e-3 s
        % (claim plus margin for summation order).
            t = 0:86399;
            tn = int64(t') * int64(1e9);
            w = warning("off", "all");
            restore = onCleanup(@() warning(w));
            rep = timeSeriesPreparation.checkAlignment(tc.A_arc(tn, tc.A_signal(t' - 7.3), "ACT1B", "m/s2"), ...
                tc.A_arc(tn, tc.A_signal(t'), "MOD1B", "m/s2"));
            fprintf('PROBE %s | %s\n', 'A_checkAlignmentSubSample', sprintf( ...
                'lag=%.9g s err=%.3g s peak=%.9g', rep.lag, rep.lag - 7.3, rep.peak));
            tc.verifyEqual(rep.lag, 7.3, "AbsTol", 2e-3);
        end

        function probe_A_alignPchipClaim(tc)
        % CLAIM (align ACCURACY): pchip, 5 s -> 1 s, 1/rev + 2/rev (amplitudes 1,
        % 0.5, orbit 5640 s): 3.8e-6. ORACLE (independent): the analytic signal.
        % SciPy PchipInterpolator (same Fritsch-Butland slopes and 3-point ends as
        % MATLAB pchip) gives 3.848e-6 at t = 0.5 + k s, 3.919e-6 at integer t.
        % Tolerance 3.9e-6 = claim rounded up at 2 digits; TestAlign holds 1e-5.
            T = 5640;
            f = @(t) sin(2 * pi * t / T) + 0.5 * cos(4 * pi * t / T + 0.3);
            tr = (0:5:86400)';
            to = 0.5 + (0:86399)';
            t0 = int64(631152000) * int64(1e9);
            obs = tc.A_arc(t0 + int64(round(to * 1e9)), zeros(numel(to), 1), "ACT1B", "m/s2");
            ref = tc.A_arc(t0 + int64(round(tr * 1e9)), f(tr), "MOD1B", "m/s2");
            out = timeSeriesPreparation.align(obs, ref);
            errP = max(abs(out.obs - f(to)));
            outL = timeSeriesPreparation.align(obs, ref, Method = "linear");
            errL = max(abs(outL.obs - f(to)));
            fprintf('PROBE %s | %s\n', 'A_alignPchipClaim', sprintf('pchip %.4g linear %.4g', errP, errL));
            tc.verifyLessThan(errP, 3.9e-6);
        end

        function probe_A_crnApplyFilledNotFlagged(tc)
        % DEFECT (derived): CONCEPT 5.2 "filled samples are flagged, never
        % disguised"; 6.5 "never re-enter an estimate". crnApply treats filled rows
        % as data (only weights==0 and NaN blank a window), and Arc.derive resets
        % filled, so a filtered value built from a predicted sample carries no flag.
        % ORACLE (exact): every output whose window contains the filled sample must
        % be flagged (weight 0 or filled). FAILS now. (run.m fills after crnApply,
        % so this concerns direct callers.)
            s = RandStream("mt19937ar", "Seed", 3);
            phi = 0.9;
            N = 3000;
            x = filter(1, [1 -phi], randn(s, N + 500, 1));
            x = x(501:end);
            x(1500) = NaN;
            model = struct("acv", phi .^ (0:50)' / (1 - phi^2), "dt", 0.1, "mu", 0);
            t = int64(0:N - 1)' * int64(1e8);
            filled = timeSeriesPreparation.fill(tc.A_arc(t, x, "ACT1A", "m/s2"), Method = "collocation", ...
                Model = model, MaxGap = 1);
            out = timeSeriesPreparation.crnApply(filled, timeSeriesPreparation.crnKernel("ACC"));
            rows = (1500 - 703):(1500 + 703);
            flagged = out.weights(rows) == 0 | out.filled(rows);
            fprintf('PROBE %s | %s\n', 'A_crnApplyFilledNotFlagged', sprintf( ...
                'input filled rows %d; outputs depending on it %d, flagged %d', nnz(filled.filled), numel(rows), nnz(flagged)));
            tc.verifyTrue(all(flagged), "filtered values built from filled samples are not flagged");
        end

        function probe_A_sweepRobustness(tc)
        % Robustness sweep, informative only (never fails): crnApply, fill,
        % checkAlignment, align, mask on edge inputs. One line per (function,input).
            w = warning("off", "all");
            restore = onCleanup(@() warning(w));
            k = timeSeriesPreparation.crnKernel("ACC");
            t10 = @(n) int64(0:n - 1)' * int64(1e8);
            t1 = @(n) int64(0:n - 1)' * int64(1e9);
            labels = ["empty" "scalar" "2 samples" "constant" "all NaN" "some NaN" "irregular"];
            model = struct("acv", 0.5 .^ (0:20)' / 0.75, "dt", 1, "mu", 0);
            for c = 1:numel(labels)
                label = labels(c);
                mk = @(tf) tc.A_case(label, tf);
                tc.A_report("crnApply", label, @() timeSeriesPreparation.crnApply(mk(t10), k));
                tc.A_report("fill", label, @() timeSeriesPreparation.fill(mk(t1), Method = "collocation", ...
                    Model = model, MaxGap = 20));
                tc.A_report("checkAlignment", label, @() timeSeriesPreparation.checkAlignment(mk(t1), mk(t1)));
                tc.A_report("align", label, @() timeSeriesPreparation.align(mk(t1), mk(t1)));
                tc.A_report("mask", label, @() timeSeriesPreparation.mask(mk(t1)));
            end
            % Inf and single are refused by the Arc constructor itself.
            tc.A_report("Arc", "Inf", @() tc.A_arc(t1(3), [1; Inf; 2], "ACT1B", "m/s2"));
            tc.A_report("Arc", "single", @() tc.A_arc(t1(3), single([1; 2; 3]), "ACT1B", "m/s2"));
            tc.verifyTrue(true);
        end

        % ---- group B
        function probe_B_hampelFalseAlarm(tc)
        % Claim (hampel.m:26-28): Threshold 4 gives a Gaussian false-alarm rate of 6e-5 per sample.
        % Oracle: the claim itself (2*(1-Phi(4)) = 6.334e-5). Independent Python Monte Carlo of the
        % Hampel definition (median and 1.4826 MAD over 61 samples, 1.2e7 interior samples) gives
        % 5.0e-4 +- 0.07e-4: the finite-window MAD scatter (~15 %) inflates the tail by 7.9x.
        % Tolerance: 2x the claim (the MC count here is ~150 events, rel. sd ~8 %). FAILS now.
        id = 'B-hampelFA';
        s = RandStream('mt19937ar', 'Seed', 1);
        x = randn(s, 100000, 3);
        try
            mask = timeSeriesPreparation.qc.hampel(x);
        catch me
            fprintf('PROBE %s | error %s: %s\n', id, me.identifier, me.message); rethrow(me);
        end
        inner = mask(31:end - 30, :);
        rate = nnz(inner) / numel(inner);
        edge = mask([1:30, end - 29:end], :);
        fprintf('PROBE %s | %s\n', id, sprintf('interior rate %.3e per sample (claim 6.334e-05, ratio %.2f; Python MC 5.0e-4); edge rate %.3e (%d flags in %d)', ...
            rate, rate / 6.334e-5, nnz(edge) / numel(edge), nnz(edge), numel(edge)));
        tc.verifyLessThan(rate, 2 * 6.334e-5, 'Hampel false-alarm rate exceeds twice the documented 6e-5 per sample');
        end

        function probe_B_hampelDefinition(tc)
        % Claim: med and sigma are the median and 1.4826*MAD over a centred window of W samples,
        % truncated at the edges, NaN omitted; mask = |x - med| > t*sigma.
        % Oracle: independent per-sample loop of the definition (exact: the same median of the
        % same set of numbers; tolerance 4 eps relative covers summation-free median arithmetic).
        id = 'B-hampelDef';
        s = RandStream('mt19937ar', 'Seed', 2);
        K = 400; W = 61; hW = 30;
        x = randn(s, K, 1); x(150) = 10; x(3) = -9; x(200:204) = NaN; x(390) = Inf;
        try
            [mask, info] = timeSeriesPreparation.qc.hampel(x);
        catch me
            fprintf('PROBE %s | error %s: %s\n', id, me.identifier, me.message); rethrow(me);
        end
        med = nan(K, 1); sig = nan(K, 1);
        xf = x; xf(~isfinite(xf)) = NaN;
        for i = 1:K
            w = xf(max(1, i - hW):min(K, i + hW)); w = w(~isnan(w));
            if numel(w) >= 3
                med(i) = median(w); sig(i) = 1.4826 * median(abs(w - med(i)));
            end
        end
        mo = abs(x - med) ./ sig > 4; mo(~isfinite(x)) = false; mo(isnan(sig)) = false;
        dm = max(abs(info.median - med), [], 'omitnan'); ds = max(abs(info.sigma - sig), [], 'omitnan');
        fprintf('PROBE %s | %s\n', id, sprintf('max|dmed| %.3e, max|dsig| %.3e, mask mismatches %d, flags at 3/150: %d/%d, W=%d', ...
            dm, ds, nnz(mask ~= mo), mask(3), mask(150), W));
        tc.verifyEqual(isnan(info.median), isnan(med)); tc.verifyEqual(isnan(info.sigma), isnan(sig));
        ok = ~isnan(med) & ~isnan(info.median); oks = ~isnan(sig) & ~isnan(info.sigma);
        tc.verifyEqual(info.median(ok), med(ok), 'AbsTol', 4 * eps);
        tc.verifyEqual(info.sigma(oks), sig(oks), 'AbsTol', 8 * eps);
        tc.verifyEqual(mask, mo);
        tc.verifyTrue(mask(150) && mask(3), 'planted outliers at known indices (one at the edge) must be flagged');
        end

        function probe_B_hampelQuantised(tc)
        % Defect: with MinSigma = 0 (default, and screen does not expose MinSigma), a window where
        % more than half the samples are equal has MAD = 0, so every other sample scores Inf and is
        % flagged. The MinSigma help says the floor exists "so that a flat window cannot flag
        % quantisation", but the default does not provide it. Oracle (derived): for round(0.3*z) the
        % value 0 has probability 0.905, so every window has MAD 0 and ~9.5 % of samples are flagged;
        % a Gaussian-consistent detector at 4 sigma flags essentially none of a bounded +-1 series.
        % Tolerance: 1 % flagged. FAILS now.
        id = 'B-hampelQuant';
        s = RandStream('mt19937ar', 'Seed', 3);
        x = round(0.3 * randn(s, 2000, 1));
        [mask, info] = timeSeriesPreparation.qc.hampel(x);
        frac = nnz(mask) / numel(mask);
        fprintf('PROBE %s | %s\n', id, sprintf('flagged fraction %.4f, nonzero fraction %.4f, windows with sigma==0: %d of %d', ...
            frac, nnz(x) / numel(x), nnz(info.sigma == 0), numel(x)));
        tc.verifyLessThan(frac, 0.01, 'quantised data: zero MAD flags every non-modal sample');
        end

        function probe_B_peltMinSeg2(tc)
        % Defect: PELT pruning (detectJumps.m:237) is applied immediately although, with a minimum
        % segment length, the pruning argument only holds for T >= t + MinSegment. Exact oracle by
        % hand: x = [1 -1 -2 2 -2 3 2 -3], beta = 4, MinSegment = 2. No change point: RSS about the
        % mean 0 is 36, objective 36. The code prunes tau = 0 at t = 7 (F(0)+C(1..7) = 25.71-4 = 21.71
        % > F(7) = 17.7) and at t = 8 (where tau = 7 is not admissible) returns a change at 6 with
        % objective 13.2 + 20.667 + 4 = 37.867. Help claims "equals the exhaustive optimum". FAILS now.
        id = 'B-peltMin2';
        x = [1 -1 -2 2 -2 3 2 -3]';
        t = tc.B_epochs(numel(x));
        [~, info] = timeSeriesPreparation.qc.detectJumps(x, 'Epoch', t, 'Penalty', 4, 'MinSegment', 2);
        Fex = tc.B_exhaustiveLevel(x, 4, 2);
        fprintf('PROBE %s | %s\n', id, sprintf('cost %.6f, exhaustive %.6f (hand: 36), changePoints [%s]', ...
            info.cost, Fex, num2str(info.changePoints{1})));
        tc.verifyEqual(info.cost, 36, 'AbsTol', 1e-12);
        tc.verifyEmpty(info.changePoints{1});
        end

        function probe_B_peltMinSeg3(tc)
        % Same defect, MinSegment = 3. Hand oracle: x = [0 -1 -3 0 -1 1 -3], beta = 1: one segment,
        % mean -1, RSS 14 = objective. Code: tau = 0 pruned at t = 6 (F(0)+C(1..6) = 8.333 > F(6) =
        % 7.667); at t = 7 tau = 6 is not admissible; returns change at 4, objective
        % 42/9 + 8.75 + 1 = 14.4167. FAILS now.
        id = 'B-peltMin3';
        x = [0 -1 -3 0 -1 1 -3]';
        t = tc.B_epochs(numel(x));
        [~, info] = timeSeriesPreparation.qc.detectJumps(x, 'Epoch', t, 'Penalty', 1, 'MinSegment', 3);
        fprintf('PROBE %s | %s\n', id, sprintf('cost %.6f (exhaustive 14), changePoints [%s]', info.cost, num2str(info.changePoints{1})));
        tc.verifyEqual(info.cost, 14, 'AbsTol', 1e-12);
        tc.verifyEmpty(info.changePoints{1});
        end

        function probe_B_peltRandomExhaustive(tc)
        % Rate of non-optimal PELT results against an independent exhaustive optimal partitioning
        % (O(n^3) loop of the definition, RSS from the segment mean). Python with the same
        % scheme of inputs: ~9 % of cases non-optimal; with deferred pruning 0 of 3699.
        % Tolerance: objective equal to 1e-9 relative (two summation orders). FAILS now.
        id = 'B-peltRand';
        s = RandStream('mt19937ar', 'Seed', 4);
        betas = [0.5 1 2 4 8];
        nBad = 0; nRun = 0; worst = 0;
        for k = 1:200
            n = randi(s, [8 40]); m = randi(s, [2 6]);
            if n < 2 * m, continue; end
            x = randi(s, [-3 3], n, 1) + rand(s) * randn(s, n, 1);
            beta = betas(randi(s, numel(betas)));
            [~, info] = timeSeriesPreparation.qc.detectJumps(x, 'Epoch', tc.B_epochs(n), 'Penalty', beta, 'MinSegment', m);
            Fex = tc.B_exhaustiveLevel(x, beta, m);
            nRun = nRun + 1;
            ex = (info.cost - Fex) / max(1, abs(Fex));
            if ex > 1e-9, nBad = nBad + 1; worst = max(worst, (info.cost - Fex) / beta); end
        end
        fprintf('PROBE %s | %s\n', id, sprintf('%d of %d non-optimal, worst excess %.3f beta', nBad, nRun, worst));
        tc.verifyEqual(nBad, 0);
        end

        function probe_B_slopeSigma(tc)
        % Defect: for Model "slope" the jump sigma is s*sqrt(1/n1+1/n2) (detectJumps.m:171), the
        % variance of a difference of two MEANS. The amplitude is a difference of two fitted lines
        % evaluated at the boundary (extrapolated end points): Var = s^2*(1/n1 + 3(n1+1)/(n1(n1-1))
        % + 1/n2 + 3(n2-1)/(n2(n2+1))) ~ 4 s^2 (1/n1+1/n2). Derived; Python MC (2e4 reps, n1=n2=200)
        % gives sd ratio 2.005. Oracle: empirical sd of the amplitude over replicates.
        % Tolerance: ratio in [0.8, 1.25] (200 reps: sd of sd ~5 %). FAILS now (expect ~2.0).
        id = 'B-slopeSigma';
        s = RandStream('mt19937ar', 'Seed', 5);
        n1 = 150; n2 = 150; K = n1 + n2; t = tc.B_epochs(K);
        am = []; sg = [];
        for k = 1:200
            x = randn(s, K, 1); x(n1 + 1:end) = x(n1 + 1:end) + 10;
            [ev, info] = timeSeriesPreparation.qc.detectJumps(x, 'Epoch', t, 'Model', "slope", 'Penalty', 60, 'MinSegment', 10);
            if isequal(info.changePoints{1}, n1 + 1)
                am(end + 1, 1) = ev.amplitude; sg(end + 1, 1) = ev.sigma; %#ok<AGROW>
            end
        end
        ratio = std(am) / mean(sg);
        exact = sqrt(1/n1 + 3*(n1+1)/(n1*(n1-1)) + 1/n2 + 3*(n2-1)/(n2*(n2+1))) / sqrt(1/n1 + 1/n2);
        fprintf('PROBE %s | %s\n', id, sprintf('%d reps with cp at %d: sd(amp) %.4f, mean reported sigma %.4f, ratio %.3f (derived %.3f)', ...
            numel(am), n1 + 1, std(am), mean(sg), ratio, exact));
        tc.assertGreaterThan(numel(am), 150);
        tc.verifyGreaterThan(ratio, 0.8); tc.verifyLessThan(ratio, 1.25);
        end

        function probe_B_jumpsZeroMAD(tc)
        % Defect: beta = (p+1)*max(s, realmin)^2*log(n) (detectJumps.m:152). realmin^2 = 4.9e-616
        % underflows to 0, so the guard is void: when more than half of the first differences are
        % equal (quantised or held data), s = 0 and beta = 0, i.e. no penalty: Python on this input
        % kind gives 50 change points in 400 samples of pure quantised noise. Oracle: the penalty
        % must be positive (invariant of a BIC penalty). FAILS now.
        id = 'B-jumpsMAD0';
        s = RandStream('mt19937ar', 'Seed', 6);
        x = round(0.3 * randn(s, 400, 1));
        [ev, info] = timeSeriesPreparation.qc.detectJumps(x, 'Epoch', tc.B_epochs(400));
        fprintf('PROBE %s | %s\n', id, sprintf('sigma %.3g, penalty %.3g, jumps %d (realmin^2 = %g)', info.sigma, info.penalty, height(ev), realmin^2));
        tc.verifyGreaterThan(info.penalty, 0);
        end

        function probe_B_jumpsInf(tc)
        % Defect: one Inf sample makes every segment that contains or follows it cost
        % max(Inf - Inf, 0) = max(NaN, 0) = 0 (detectJumps.m:230-232, max omits NaN), so the optimum
        % is one segment and a 10-sigma step after the Inf is not reported; no error is raised
        % (only NaN is removed, detectJumps.m:144). Oracle: either an error or the step at 201.
        % FAILS now (silent: 0 jumps).
        id = 'B-jumpsInf';
        s = RandStream('mt19937ar', 'Seed', 7);
        x = randn(s, 400, 1); x(201:end) = x(201:end) + 10; x(50) = Inf;
        errored = false; found = false; msg = '';
        try
            [ev, info] = timeSeriesPreparation.qc.detectJumps(x, 'Epoch', tc.B_epochs(400));
            found = any(info.changePoints{1} == 201);
            msg = sprintf('jumps %d, cps [%s]', height(ev), num2str(info.changePoints{1}));
        catch me
            errored = true; msg = sprintf('error %s', me.identifier);
        end
        fprintf('PROBE %s | %s\n', id, msg);
        tc.verifyTrue(errored || found, 'Inf sample silently hides a 10-sigma step');
        end

        function probe_B_impulsePlanted(tc)
        % Claim (detectImpulses ACCURACY): planted pulses recovered to +-1 sample, amplitude within
        % 3 sigma_a. Exact oracle for the position: the pulse a*h starts at sample p and c(t) is the
        % correlation with the template starting at t, so the peak is at p. Amplitude oracle a = 12.
        id = 'B-impulsePlanted';
        s = RandStream('mt19937ar', 'Seed', 8);
        K = 3000; h = sin(pi * (0:29)' / 30).^2; p = 1200; a = 12;
        x = randn(s, K, 1); x(p:p + 29) = x(p:p + 29) + a * h;
        t = tc.B_epochs(K);
        [ev, info] = timeSeriesPreparation.qc.detectImpulses(x, 'Epoch', t, 'Response', h);
        [dmin, q] = min(abs(seconds(ev.tStart - t(p))));
        fprintf('PROBE %s | %s\n', id, sprintf('%d events, nearest offset %g samples, amplitude %.4f (true %g), sigma_a %.4f, err %.2f sigma_a, sigmaCorr %.4f', ...
            height(ev), dmin, ev.amplitude(q), a, ev.sigma(q), abs(ev.amplitude(q) - a) / ev.sigma(q), info.sigmaCorr));
        tc.verifyLessThanOrEqual(dmin, 1);
        tc.verifyLessThanOrEqual(abs(ev.amplitude(q) - a), 3 * ev.sigma(q));
        end

        function probe_B_templateScore(tc)
        % Claim (detectTemplates ACCURACY): a planted median-size event in noise of 1.5e-10 m/s^2
        % "scores about 100". Oracle: matched filter with unit-norm template on white noise sigma
        % gives peak score ~ ||h||_F / sigma = 4.71e-8 / 1.5e-10 = 314 for D; independent Python
        % simulation with the 301-sample moving-median high-pass gives 288. Tolerance: the claim's
        % "about" read as +-50 %. FAILS now (expect ~290).
        id = 'B-tplScore';
        b = timeSeriesPreparation.qc.templateBank();
        s = RandStream('mt19937ar', 'Seed', 9);
        r = 1.5e-10 * randn(s, 3000, 3);
        r(1440:1560, :) = r(1440:1560, :) + b.thruster.D;
        t = datetime(2020, 1, 4, 'TimeZone', 'UTC') + seconds((0:2999)');
        [~, info] = timeSeriesPreparation.qc.detectTemplates(r, 'Epoch', t, 'Satellite', "D");
        sc = info.thruster.score(1500);
        fprintf('PROBE %s | %s\n', id, sprintf('score at 1500 %.1f, max %.1f, ||h||/sigma %.1f', sc, max(info.thruster.score), norm(b.thruster.D, 'fro') / 1.5e-10));
        tc.verifyLessThan(abs(sc - 100) / 100, 0.5);
        end

        function probe_B_impulseMadTail(tc)
        % Low: sigma_c (detectImpulses.m:137-138) is the MAD over c including the L-1 trailing
        % samples forced to 0 (line 136). Derived bias: fraction f = (L-1)/K of exact zeros moves
        % the MAD to Phi^-1(0.5 + (0.5-f)/(1-f)/2)/0.6745 of the true value: for L = 121, K = 1000,
        % f = 0.12, sigma_c is ~14 % low. Oracle: sigma_c over the evaluable samples only.
        id = 'B-impMadTail';
        s = RandStream('mt19937ar', 'Seed', 10);
        K = 1000; L = 121; h = sin(pi * (0:L - 1)' / L).^2;
        x = randn(s, K, 1);
        [~, info] = timeSeriesPreparation.qc.detectImpulses(x, 'Epoch', tc.B_epochs(K), 'Response', h);
        hz = h - mean(h); hn = hz / norm(hz);
        c = zeros(K - L + 1, 1);
        for k = 1:K - L + 1, c(k) = x(k:k + L - 1)' * hn; end
        sref = 1.4826 * median(abs(c - median(c)));
        fprintf('PROBE %s | %s\n', id, sprintf('sigmaCorr %.4f vs evaluable-only %.4f (rel %.3f)', info.sigmaCorr, sref, info.sigmaCorr / sref - 1));
        tc.verifyEqual(info.sigmaCorr, sref, 'RelTol', 0.02);
        end

        function probe_B_robustnessSweep(tc)
        % Edge-input sweep for hampel, detectJumps, detectImpulses, detectTemplates. Prints one line
        % per (function, input) with the outcome class; never fails.
        s = RandStream('mt19937ar', 'Seed', 11);
        base = randn(s, 300, 1);
        inputs = { ...
            'empty', zeros(0, 1); 'scalar', 1.5; 'allNaN', nan(300, 1); ...
            'oneInf', [base(1:149); Inf; base(151:end)]; 'constant', ones(300, 1); ...
            'twoSamples', [0.3; -0.2]; 'row', base'; 'single', single(base); ...
            'oneNaN', [base(1:149); NaN; base(151:end)]};
        h = sin(pi * (0:9)' / 10).^2;
        for k = 1:size(inputs, 1)
            nm = inputs{k, 1}; x = inputs{k, 2};
            K = size(x, 1);
            tc.B_report('hampel', nm, @() tc.B_runHampel(x));
            tc.B_report('detectJumps', nm, @() tc.B_runEvents(@() timeSeriesPreparation.qc.detectJumps(x, 'Epoch', tc.B_epochs(K))));
            tc.B_report('detectImpulses', nm, @() tc.B_runEvents(@() timeSeriesPreparation.qc.detectImpulses(x, 'Epoch', tc.B_epochs(K), 'Response', h)));
            if strcmp(nm, 'row')
                X3 = x;                                  % 1 x 300: expected inputShape refusal
            else
                X3 = repmat(double(x), 1, 3);
            end
            tc.B_report('detectTemplates', nm, @() tc.B_runEvents(@() timeSeriesPreparation.qc.detectTemplates(X3, 'Epoch', tc.B_epochs(size(X3, 1)), 'Satellite', "D")));
        end
        % Inf in the x column on C (template x column is exactly 0, so 0*Inf = NaN in conv) with a
        % planted event: suspected silent loss of every detection in the arc.
        b = timeSeriesPreparation.qc.templateBank();
        r = 1.5e-10 * randn(s, 3000, 3); r(1440:1560, :) = r(1440:1560, :) + b.thruster.C; r(500, 1) = Inf;
        tc.B_report('detectTemplates', 'InfInZeroColumnC+planted', @() tc.B_runEvents(@() timeSeriesPreparation.qc.detectTemplates(r, 'Epoch', tc.B_epochs(3000), 'Satellite', "C")));
        r(500, 1) = 0; r(500, 2) = Inf;
        tc.B_report('detectTemplates', 'InfInYColumnC+planted', @() tc.B_runEvents(@() timeSeriesPreparation.qc.detectTemplates(r, 'Epoch', tc.B_epochs(3000), 'Satellite', "C")));
        % detectImpulses with one Inf and a planted pulse
        xi = randn(s, 2000, 1); xi(1000:1009) = xi(1000:1009) + 20 * h; xi(300) = Inf;
        tc.B_report('detectImpulses', 'oneInf+planted', @() tc.B_runEvents(@() timeSeriesPreparation.qc.detectImpulses(xi, 'Epoch', tc.B_epochs(2000), 'Response', h)));
        tc.verifyTrue(true);
        end

        % ---- group C
        function probe_C_arma2acvLeadingMA(tc)
            % Oracle (exact, independent of the code): the ACV of x = filter(b,a,w).
            %  case 1: b = 2, a = [1 -0.5]  -> x = 2*AR(1): gamma(k) = 4*0.5^k/(1-0.25)
            %  case 2: b = [0.5 0.3], a = [1 -0.6] -> statsmodels arma_acovf:
            %          [0.8125 0.6375 0.3825] (Monte Carlo var 0.8105, 2e6 samples)
            %  case 3: b = 1, a = [2 -1] -> x = 0.5 x(-1) + 0.5 w: gamma(k) = 0.25*0.5^k/0.75
            % Tolerance: help claims "exact"; 1e-12 R(0) (Lyapunov), 1e-9 (psi, tail 1e-12 + rounding).
            id = 'C_arma2acvLeadingMA';
            cases = {2, [1 -0.5], 4*0.5.^(0:2)'/0.75; ...
                     [0.5 0.3], [1 -0.6], [0.8125; 0.6375; 0.3825]; ...
                     1, [2 -1], 0.25*0.5.^(0:2)'/0.75};
            meths = ["lyapunov" "psi"];
            tols = [1e-12 1e-9];
            for i = 1:size(cases, 1)
                ex = cases{i, 3};
                for j = 1:2
                    try
                        R = timeSeriesPreparation.spectral.arma2acv(cases{i, 1}, cases{i, 2}, 2, Method = meths(j));
                    catch me
                        fprintf('PROBE %s | error %s: %s\n', id, me.identifier, me.message);
                        rethrow(me);
                    end
                    err = max(abs(R(:) - ex)) / ex(1);
                    fprintf('PROBE %s | %s\n', id, sprintf('case %d %s: R(0) = %.10g, exact %.10g, max rel err %.3e (ratio R0/exact %.4f)', ...
                        i, meths(j), R(1), ex(1), err, R(1)/ex(1)));
                    tc.verifyLessThan(err, tols(j), sprintf('case %d %s', i, meths(j)));
                end
            end
        end

        function probe_C_synthArmaLeadingMA(tc)
            % Oracle (exact): var of filter(b,a,w), sigma_w^2 = 1:
            %  b = 2, a = [1 -0.5]: 4/(1-0.25) = 5.3333; b = 1, a = [2 -1]: 0.25/0.75 = 0.3333.
            % Tolerance: statistical. AR(1) phi = 0.5, N = 2^16: rel. std of the sample variance
            % ~ sqrt(2(1+phi^2)/((1-phi^2) N)) = 0.0071; RelTol 0.05 = 7 sigma.
            id = 'C_synthArmaLeadingMA';
            cases = {2, [1 -0.5], 4/0.75; 1, [2 -1], 0.25/0.75};
            for i = 1:size(cases, 1)
                try
                    [x, ~, info] = timeSeriesPreparation.spectral.synthTimeSeries("arma", cases{i, 1}, cases{i, 2}, 1, 2^16, Seed = 1);
                catch me
                    fprintf('PROBE %s | error %s: %s\n', id, me.identifier, me.message);
                    rethrow(me);
                end
                v = var(x);
                fprintf('PROBE %s | %s\n', id, sprintf('case %d: var(x) = %.5g, exact %.5g, info.targetVariance %.5g, ratio %.4f', ...
                    i, v, cases{i, 3}, info.targetVariance, v/cases{i, 3}));
                tc.verifyEqual(v, cases{i, 3}, 'RelTol', 0.05, sprintf('case %d', i));
            end
        end

        function probe_C_spec2acvRstdCalibration(tc)
            % Oracle (Monte Carlo of the help's own model): PSD bins S0 .* chi2_nu/nu,
            % independent. Rstd(1) must equal the true std of R(0) over realisations.
            % nu = 64 keeps the plug-in bias of Rstd (sqrt(1+2/nu)) at 1.6 %; 2000 reps give
            % ~1.6 % MC error on a std; RelTol 0.10. Configs: none (should pass),
            % boxcar 11 bins (g = 11, predicted ratio sqrt(11) = 3.3), InterpFactor 4 (predicted ~2).
            id = 'C_spec2acvRstdCalibration';
            sR = RandStream('mt19937ar', 'Seed', 1);
            df = 1; f = (0:df:512)'; S0 = 1 ./ (1 + (f/20).^4);
            nu = 64; nRep = 2000;
            cfgs = {"none", {}; ...
                    "boxcar", {"Smooth", "boxcar", "SmoothWidth", 10}; ...
                    "interp4", {"InterpFactor", 4}};
            for c = 1:size(cfgs, 1)
                R0 = zeros(nRep, 1); sd = zeros(nRep, 1);
                try
                    for r = 1:nRep
                        Sh = S0 .* sum(randn(sR, numel(f), nu).^2, 2) / nu;
                        [R, ~, nfo] = timeSeriesPreparation.spectral.spec2acv(f, Sh, "DOF", nu, cfgs{c, 2}{:});
                        R0(r) = R(1); sd(r) = nfo.Rstd(1);
                    end
                catch me
                    fprintf('PROBE %s | error %s: %s\n', id, me.identifier, me.message);
                    rethrow(me);
                end
                ratio = std(R0) / mean(sd);
                fprintf('PROBE %s | %s\n', id, sprintf('%s: MC std R(0) = %.5g, mean Rstd(1) = %.5g, ratio = %.4f', ...
                    cfgs{c, 1}, std(R0), mean(sd), ratio));
                tc.verifyEqual(ratio, 1, 'AbsTol', 0.10, char(cfgs{c, 1}));
            end
        end

        function probe_C_arma2psdTwoSidedVariance(tc)
            % Oracle (invariant, help): "info.variance is always the trapz of the one-sided PSD",
            % so it must not depend on Sided. Tolerance: identical arithmetic -> 1e-14.
            id = 'C_arma2psdTwoSidedVariance';
            [~, ~, i1] = timeSeriesPreparation.spectral.arma2psd([1 0.3], [1 -0.8], 400, Sided = "one");
            [~, ~, i2] = timeSeriesPreparation.spectral.arma2psd([1 0.3], [1 -0.8], 400, Sided = "two");
            fprintf('PROBE %s | %s\n', id, sprintf('one-sided variance %.10g, two-sided call variance %.10g, ratio %.6f', ...
                i1.variance, i2.variance, i2.variance/i1.variance));
            tc.verifyEqual(i2.variance, i1.variance, 'RelTol', 1e-14);
        end

        function probe_C_welchDofOverlap(tc)
            % Oracle (definition of EDOF): for white noise the Welch estimate is ~ S*chi2_nu/nu,
            % so nu_eff = 2 / var(P/S). True S = 2 sigma^2/fs = 2 (sigma = 1, fs = 1).
            % Welch (1967) EDOF predicts 2K/1.05 (Hann 50 %) and 2K/1.9 (Hann 75 %).
            % Samples: ~119 bins x 40 reps; var estimate error ~ 3-5 %; RelTol 0.15.
            id = 'C_welchDofOverlap';
            sW = RandStream('mt19937ar', 'Seed', 2);
            N = 8192; L = 256; nRep = 40;
            for ov = [0.5 0.75]
                vals = [];
                try
                    for r = 1:nRep
                        x = randn(sW, N, 1);
                        spec = timeSeriesPreparation.spectral.powerSpectrum(1, x, SegmentLength = L, Overlap = ov, Detrend = "none");
                        p = spec.power(5:end-5) / 2;
                        vals = [vals; p]; %#ok<AGROW>
                    end
                catch me
                    fprintf('PROBE %s | error %s: %s\n', id, me.identifier, me.message);
                    rethrow(me);
                end
                nuEff = 2 / var(vals);
                fprintf('PROBE %s | %s\n', id, sprintf('Hann overlap %.2f: nseg %d, spec.dof %g, measured nu_eff %.2f, dof/nu_eff %.3f, mean(P/S) %.4f', ...
                    ov, spec.nseg, spec.dof, nuEff, spec.dof/nuEff, mean(vals)));
                tc.verifyEqual(spec.dof, nuEff, 'RelTol', 0.15, sprintf('overlap %.2f', ov));
            end
        end

        function probe_C_welchParsevalExact(tc)
            % Oracle (exact identity): rect window, one segment, mean removed:
            % sum_k psd_k df = (1/N^2) sum_{k=1}^{N-1} |X_k|^2 = var(x,1), odd and even N
            % (Nyquist bin halved). Tolerance: rounding, 1e-12 relative (~4500 eps).
            id = 'C_welchParsevalExact';
            sP = RandStream('mt19937ar', 'Seed', 3);
            for N = [6001 6000]
                x = randn(sP, N, 1);
                spec = timeSeriesPreparation.spectral.powerSpectrum(100, x, Window = "rect", Detrend = "mean");
                df = spec.frequency(2) - spec.frequency(1);
                integ = sum(spec.power) * df;
                ref = var(x, 1);
                rel = abs(integ - ref) / ref;
                fprintf('PROBE %s | %s\n', id, sprintf('N = %d: sum(psd)*df = %.15g, var(x,1) = %.15g, rel err %.3e (%.1f eps)', ...
                    N, integ, ref, rel, rel/eps));
                tc.verifyLessThan(rel, 1e-12);
            end
        end

        function probe_C_synthPsdDcBin(tc)
            % Oracle (exact): white noise with sigma^2 = 1 at Fs = 1 has one-sided PSD 2;
            % var(mean of N samples) = 1/N, var(x) = 1. Code gives DC full power -> 2/N.
            % 20000 columns: MC rel error of a variance ~ sqrt(2/20000) = 1 %; RelTol 0.05.
            id = 'C_synthPsdDcBin';
            N = 64; C = 20000;
            try
                x = timeSeriesPreparation.spectral.synthTimeSeries("psd", [0; 0.5], [2; 2], 1, N, NColumns = C, Seed = 1);
            catch me
                fprintf('PROBE %s | error %s: %s\n', id, me.identifier, me.message);
                rethrow(me);
            end
            vm = var(mean(x, 1));
            vx = mean(var(x, 1, 1));
            fprintf('PROBE %s | %s\n', id, sprintf('N = %d: var(mean) = %.5g (exact %.5g, ratio %.3f); mean var(x,1) = %.5g (exact %.5g)', ...
                N, vm, 1/N, vm*N, vx, 1 - 1/N));
            tc.verifyEqual(vm, 1/N, 'RelTol', 0.05);
        end

        function probe_C_allanRampExact(tc)
            % Oracle (exact): x_k = c k (rate ramp), theta second difference = c m^2/fs,
            % AVAR = c^2 m^2/2 for fs = 1. Tolerance 1e-8 relative: cancellation in the
            % phase sums, |theta| ~ c N^2/2 = 5e3 vs d = c m^2 = 0.01 at m = 1 -> ~1e-10.
            id = 'C_allanRampExact';
            c = 0.01; N = 1000; m = [1 10 100 400]';
            x = c * (1:N)';
            [~, avar] = timeSeriesPreparation.spectral.allanVariance(x, 1, m);
            ex = c^2 * m.^2 / 2;
            rel = abs(avar - ex) ./ ex;
            fprintf('PROBE %s | %s\n', id, sprintf('max rel err %.3e (%.1f eps)', max(rel), max(rel)/eps));
            tc.verifyLessThan(max(rel), 1e-8);
        end

        function probe_C_allanRileyTermCount(tc)
            % Oracle (definition, Riley 2008 NIST SP 1065, overlapping AVAR from M frequency
            % points): sigma^2(m) = 1/(2 m^2 (M-2m+1)) sum_{j=1}^{M-2m+1}
            %   (sum_{i=j}^{j+m-1} (y_{i+m} - y_i))^2, defined for m <= M/2.
            % Tolerance: same sums, 1e-12 relative.
            id = 'C_allanRileyTermCount';
            sA = RandStream('mt19937ar', 'Seed', 4);
            M = 10; y = randn(sA, M, 1); m = (1:5)';
            [tau, avar] = timeSeriesPreparation.spectral.allanVariance(y, 1, m);
            ref = zeros(numel(m), 1);
            for k = 1:numel(m)
                mm = m(k); J = M - 2*mm + 1; s = 0;
                for j = 1:J
                    s = s + (sum(y(j+mm:j+2*mm-1)) - sum(y(j:j+mm-1)))^2;
                end
                ref(k) = s / (2 * mm^2 * J);
            end
            fprintf('PROBE %s | %s\n', id, sprintf('numel(tau) = %d (Riley: %d)', numel(tau), numel(m)));
            for k = 1:numel(tau)
                fprintf('PROBE %s | %s\n', id, sprintf('m = %d: code %.10g, Riley %.10g, rel diff %.3e', ...
                    round(tau(k)), avar(k), ref(k), abs(avar(k) - ref(k))/ref(k)));
            end
            tc.verifyEqual(numel(tau), numel(m));
            if numel(tau) == numel(m)
                tc.verifyEqual(avar, ref, 'RelTol', 1e-12);
            else
                tc.verifyEqual(avar, ref(1:numel(tau)), 'RelTol', 1e-12);
            end
        end

        function probe_C_allanNonDouble(tc)
            % Oracle (invariant): the AVAR of the same numbers must not depend on the input
            % class. single: tolerance 1e-3 (single storage error 6e-8 relative per sample,
            % allowed to grow ~1e4); int16: compare with double() of the same integers, 1e-12.
            id = 'C_allanNonDouble';
            sA = RandStream('mt19937ar', 'Seed', 5);
            x = 1 + 0.01 * randn(sA, 1e5, 1); m = [1 10 100]';
            [~, ad] = timeSeriesPreparation.spectral.allanVariance(x, 10, m);
            try
                [~, as] = timeSeriesPreparation.spectral.allanVariance(single(x), 10, m);
                relS = max(abs(double(as) - ad) ./ ad);
            catch me
                fprintf('PROBE %s | single: error %s: %s\n', id, me.identifier, me.message);
                relS = Inf;
            end
            xi = int16(round(1000 + 10 * randn(sA, 2000, 1)));
            [~, aid] = timeSeriesPreparation.spectral.allanVariance(double(xi), 1, [1 10]');
            try
                [~, ai] = timeSeriesPreparation.spectral.allanVariance(xi, 1, [1 10]');
                relI = max(abs(double(ai) - aid) ./ aid);
            catch me
                fprintf('PROBE %s | int16: error %s: %s\n', id, me.identifier, me.message);
                relI = Inf;
            end
            fprintf('PROBE %s | %s\n', id, sprintf('single vs double max rel diff %.3e; int16 vs double max rel diff %.3e', relS, relI));
            tc.verifyLessThan(relS, 1e-3, 'single');
            tc.verifyLessThan(relI, 1e-12, 'int16');
        end

        function probe_C_arma2acvSpec2acvClaim(tc)
            % Claim (spec2acv/arma2acv help): arma2acv = spec2acv(arma2psd(...)) at integer
            % lags to ~1e-15 on a fine grid. Oracle 1: arma2acv (exact Lyapunov, b(1) = 1).
            % Oracle 2 (independent closed form): AR(1) phi = 0.97, dt = 0.1:
            % r(k) = phi^k/(1-phi^2) (as TestLsqvceAgreement, without lsqvce).
            % numpy trapezoid on these grids: 3.7e-16 and 3.1e-16 of R(0). Tolerance 1e-13 R(0)
            % (100x rounding margin); default ifft path (lags k/Fs exactly on the grid).
            id = 'C_arma2acvSpec2acvClaim';
            Fs = 10; b = [1 -0.5]; a = [1 -1.2 0.6]; s2 = 2; L = 20;
            [S, f] = timeSeriesPreparation.spectral.arma2psd(b, a, Fs, NoiseVariance = s2, NFreq = 4096);
            [Rs, lags] = timeSeriesPreparation.spectral.spec2acv(f, S);
            Ra = timeSeriesPreparation.spectral.arma2acv(b, a, L, NoiseVariance = s2);
            err1 = max(abs(Rs(1:L+1) - Ra)) / Ra(1);
            lagErr = max(abs(lags(1:L+1) - (0:L)'/Fs));
            phi = 0.97; dt = 0.1; nf = 8193;
            f2 = linspace(0, 0.5/dt, nf)';
            S2 = 2 * dt * abs(1 ./ (1 - phi * exp(-2i * pi * f2 * dt))).^2;
            R2 = timeSeriesPreparation.spectral.spec2acv(f2, S2);
            ex2 = phi.^(0:49)' / (1 - phi^2);
            err2 = max(abs(R2(1:50) - ex2)) / ex2(1);
            fprintf('PROBE %s | %s\n', id, sprintf('ARMA(2,1): max|spec2acv - arma2acv|/R0 = %.3e (%.1f eps), lag err %.2e s; AR(1) 0.97: %.3e (%.1f eps)', ...
                err1, err1/eps, lagErr, err2, err2/eps));
            tc.verifyLessThan(lagErr, 1e-12);
            tc.verifyLessThan(err1, 1e-13);
            tc.verifyLessThan(err2, 1e-13);
        end

        function probe_C_flattopScalloping(tc)
            % Claim (powerSpectrum help): flattop scalloping loss < 0.01 dB. Oracle: unit
            % sinusoid swept over sub-bin offsets 0..0.5; numpy on the same periodic
            % window: worst 0.00975 dB. Tolerance = the claim, 0.01 dB.
            id = 'C_flattopScalloping';
            L = 4096; n = (0:L-1)'; worst = 0; worstLin = 0;
            for d = 0:0.05:0.5
                x = sin(2*pi*(100 + d)*n/L);
                sp = timeSeriesPreparation.spectral.powerSpectrum(1, x, Type = "amplitude", Window = "flattop", Detrend = "none");
                worst = max(worst, abs(20*log10(max(sp.amplitude))));
                spl = timeSeriesPreparation.spectral.powerSpectrum(1, x, Type = "amplitude", Window = "flattop");
                worstLin = max(worstLin, abs(20*log10(max(spl.amplitude))));
            end
            fprintf('PROBE %s | %s\n', id, sprintf('worst |amplitude error| %.5f dB (Detrend none), %.5f dB (default linear detrend)', worst, worstLin));
            tc.verifyLessThan(worst, 0.01);
        end

        function probe_C_sweepPowerSpectrum(tc)
            id = 'C_sweepPowerSpectrum';
            s = RandStream('mt19937ar', 'Seed', 6);
            r64 = randn(s, 64, 1);
            xn = r64; xn(5) = NaN;
            xi = r64; xi(5) = Inf;
            ps = @(t, x) getfield(timeSeriesPreparation.spectral.powerSpectrum(t, x), 'power'); %#ok<GFLD>
            tc.C_report(id, 'empty', @() ps(1, zeros(0, 1)));
            tc.C_report(id, 'scalar', @() ps(1, 5));
            tc.C_report(id, '2 samples', @() ps(1, [1; 2]));
            tc.C_report(id, 'NaN sample (gap)', @() ps(1, xn));
            tc.C_report(id, 'Inf sample', @() ps(1, xi));
            tc.C_report(id, 'all NaN', @() ps(1, NaN(64, 1)));
            tc.C_report(id, 'constant', @() ps(1, ones(64, 1)));
            tc.C_report(id, 'row vector', @() ps(1, r64'));
            tc.C_report(id, 'single', @() ps(1, single(r64)));
            tc.C_report(id, 'int16', @() ps(1, int16(100*r64)));
            tc.C_report(id, 'unsorted t', @() ps(flipud((0:63)'), r64));
            % duplicated time stamp: t = 0..62 with sample 10 repeated
            td = [(0:9)'; 9; (10:62)'];
            try
                sp = timeSeriesPreparation.spectral.powerSpectrum(td, r64);
                fprintf('PROBE %s | duplicated time | method %s, nseg %d, numel(f) %d, fmax %.4g\n', id, sp.method, sp.nseg, numel(sp.frequency), max(sp.frequency));
            catch me
                fprintf('PROBE %s | duplicated time | error %s\n', id, me.identifier);
            end
            % absolute numeric epoch (GPS-like seconds)
            tg = 1.4e9 + (0:999)';
            xg = 1e-3*(0:999)' + randn(s, 1000, 1);
            lastwarn('');
            try
                sg = timeSeriesPreparation.spectral.powerSpectrum(tg, xg);
                s0 = timeSeriesPreparation.spectral.powerSpectrum((0:999)', xg);
                [~, wid] = lastwarn;
                fprintf('PROBE %s | GPS epoch t | max rel diff vs t-t0 %.3e, warning "%s"\n', id, max(abs(sg.power - s0.power) ./ s0.power), wid);
            catch me
                fprintf('PROBE %s | GPS epoch t | error %s\n', id, me.identifier);
            end
            tc.verifyTrue(true);
        end

        function probe_C_sweepSpec2acv(tc)
            id = 'C_sweepSpec2acv';
            s2a = @(f, S) timeSeriesPreparation.spectral.spec2acv(f, S);
            f = (0:10)'; S = 1 ./ (1 + f.^2);
            Sn = S; Sn(4) = NaN;
            Si = S; Si(4) = Inf;
            tc.C_report(id, 'empty', @() s2a(zeros(0, 1), zeros(0, 1)));
            tc.C_report(id, 'scalar', @() s2a(0, 1));
            tc.C_report(id, '3 points', @() s2a([0; 1; 2], [1; 0.5; 0.1]));
            tc.C_report(id, 'all-equal f', @() s2a([1; 1; 1], [1; 2; 3]));
            tc.C_report(id, 'zero S', @() s2a(f, zeros(11, 1)));
            tc.C_report(id, 'NaN bin', @() s2a(f, Sn));
            tc.C_report(id, 'Inf bin', @() s2a(f, Si));
            tc.C_report(id, 'all NaN', @() s2a(f, NaN(11, 1)));
            tc.C_report(id, 'constant S (no decay)', @() s2a(f, ones(11, 1)));
            tc.C_report(id, 'row vectors', @() s2a(f', S'));
            tc.C_report(id, 'single', @() s2a(single(f), single(S)));
            tc.C_report(id, 'negative bin', @() s2a(f, S - 0.05));
            tc.C_report(id, 'offset grid f(1)>0', @() s2a(f + 3, S));
            tc.C_report(id, 'two-sided, only negative f', @() timeSeriesPreparation.spectral.spec2acv(-f(2:end), S(2:end), Sided = "two"));
            tc.C_report(id, 'acf of zero S', @() timeSeriesPreparation.spectral.spec2acv(f, zeros(11, 1), Output = "acf"));
            tc.verifyTrue(true);
        end

        function probe_C_sweepAllan(tc)
            id = 'C_sweepAllan';
            s = RandStream('mt19937ar', 'Seed', 7);
            r = randn(s, 100, 1);
            rn = r; rn(50) = NaN;
            ri = r; ri(50) = Inf;
            tc.C_report(id, 'empty', @() tc.C_avar(zeros(0, 1), 1));
            tc.C_report(id, 'scalar', @() tc.C_avar(1, 1));
            tc.C_report(id, '2 samples', @() tc.C_avar([1; 2], 1));
            tc.C_report(id, '3 samples', @() tc.C_avar([1; 2; 4], 1));
            tc.C_report(id, 'NaN sample', @() tc.C_avar(rn, 1));
            tc.C_report(id, 'Inf sample', @() tc.C_avar(ri, 1));
            tc.C_report(id, 'constant', @() tc.C_avar(ones(100, 1), 1));
            tc.C_report(id, 'row vector', @() tc.C_avar(r', 1));
            tc.C_report(id, 'single', @() tc.C_avar(single(r), 1));
            tc.C_report(id, 'int16', @() tc.C_avar(int16(1000 + 10*r), 1));
            tc.C_report(id, 'two columns', @() tc.C_avar([r, 2*r], 1));
            tc.C_report(id, 'non-integer m', @() tc.C_avarM(r, 1, [1.5; 2]));
            tc.verifyTrue(true);
        end

        function probe_C_sweepArmaSynth(tc)
            id = 'C_sweepArmaSynth';
            tc.C_report(id, 'arma2acv white (a = 1)', @() timeSeriesPreparation.spectral.arma2acv(1, 1, 3));
            tc.C_report(id, 'arma2acv maxLag 0', @() timeSeriesPreparation.spectral.arma2acv([1 0.5], [1 -0.5], 0));
            tc.C_report(id, 'arma2acv b = 0', @() timeSeriesPreparation.spectral.arma2acv(0, [1 -0.5], 3));
            tc.C_report(id, 'arma2acv a(1) = 0', @() timeSeriesPreparation.spectral.arma2acv(1, [0 1], 3));
            tc.C_report(id, 'arma2acv NaN coef', @() timeSeriesPreparation.spectral.arma2acv([1 NaN], [1 -0.5], 3));
            tc.C_report(id, 'arma2acv pole 0.999999', @() timeSeriesPreparation.spectral.arma2acv(1, [1 -0.999999], 3));
            tc.C_report(id, 'synth psd N = 1', @() timeSeriesPreparation.spectral.synthTimeSeries("psd", [0; 0.5], [1; 1], 1, 1, Seed = 1));
            tc.C_report(id, 'synth psd N = 2', @() timeSeriesPreparation.spectral.synthTimeSeries("psd", [0; 0.5], [1; 1], 1, 2, Seed = 1));
            tc.C_report(id, 'synth psd NaN S', @() timeSeriesPreparation.spectral.synthTimeSeries("psd", [0; 0.25; 0.5], [1; NaN; 1], 1, 16, Seed = 1));
            tc.C_report(id, 'synth arma N = 1', @() timeSeriesPreparation.spectral.synthTimeSeries("arma", 1, [1 -0.5], 1, 1, Seed = 1));
            tc.C_report(id, 'synth arma white', @() timeSeriesPreparation.spectral.synthTimeSeries("arma", 1, 1, 1, 8, Seed = 1));
            tc.verifyTrue(true);
        end

        % ---- group D
        function probe_D_ma2Region(tc)
            % DEFECT (expected to FAIL now). MA(2) with theta = [1.0 0.5] is invertible
            % (roots of 1 + z + 0.5 z^2 have modulus sqrt(2)), but the PACF map used for
            % the MA block yields only theta with 1 - theta1 z - theta2 z^2 stable,
            % i.e. theta1 + theta2 < 1. The true point is unreachable.
            % Oracle: statsmodels 0.15 SARIMAX(order=(0,0,2), trend='n') exact MLE on
            % the identical deterministic series (Park-Miller LCG, reproduced below):
            % llf = -1430.7852174539207, theta = [0.98125025, 0.50792084].
            % Tolerance: a reachable MLE must reach llf within fminsearch TolFun
            % (1e-8) -> 1e-3 allows ample slack.
            id = 'probe_D_ma2Region';
            e2 = tc.D_lcg(1002, 777);
            y = e2(3:end) + 1.0*e2(2:end-1) + 0.5*e2(1:end-2);
            fprintf('PROBE %s | data check sum(y) = %.15g (python -38.46232589776285)\n', id, sum(y));
            llfRef = -1430.7852174539207; thRef = [0.9812502520706003 0.5079208442723426];
            try
                m = timeSeriesPreparation.tsmodels.tsFitArima(y, 0, 0, 2, Constant = false);
            catch me
                fprintf('PROBE %s | error %s: %s\n', id, me.identifier, me.message); rethrow(me);
            end
            fprintf('PROBE %s | logL = %.10g (ref %.10g, gap %.4g) ma = [%.6f %.6f] (ref [%.6f %.6f])\n', ...
                id, m.logL, llfRef, llfRef - m.logL, m.ma(1), m.ma(2), thRef(1), thRef(2));
            tc.verifyGreaterThan(m.logL, llfRef - 1e-3);
            tc.verifyEqual(m.ma, thRef, 'AbsTol', 1e-3);
        end

        function probe_D_ar1Reference(tc)
            % CLAIM check (expected to PASS). Independent oracle: statsmodels 0.15
            % SARIMAX(order=(1,0,0), trend='c') exact MLE on the same deterministic
            % series x = filter(1,[1 -0.6],e) + 2, e = Park-Miller LCG (seed 12345,
            % n = 400) scaled to unit variance. mu = c/(1-phi); se(mu) by the delta
            % method (exact for the observed information at the MLE).
            % Tolerances: logL/aic/bic from fminsearch TolFun 1e-8 -> 1e-5;
            % coefficients 1e-4 (flat optimum, TolX 1e-8 in psi); SE 2 % (two
            % different numerical Hessians of the same observed information; help
            % claims SE ratio 1.000).
            id = 'probe_D_ar1Reference';
            e = tc.D_lcg(400, 12345);
            x = filter(1, [1 -0.6], e) + 2.0;
            fprintf('PROBE %s | data check sum(x) = %.15g (python 760.32940251578)\n', id, sum(x));
            try
                m = timeSeriesPreparation.tsmodels.tsFitArima(x, 1, 0, 0);
            catch me
                fprintf('PROBE %s | error %s: %s\n', id, me.identifier, me.message); rethrow(me);
            end
            ref.logL = -568.7384823426002; ref.ar = 0.5621126472777719; ref.mu = 1.894942659809235;
            ref.s2 = 1.0048623513133064; ref.aic = 1143.4769646852003; ref.bic = 1155.4513583265243;
            ref.seMu = 0.11410055828071029; ref.seAr = 0.04130890411216316;
            fprintf(['PROBE %s | dlogL=%.3g dar=%.3g dmu=%.3g s2rel=%.3g daic=%.3g dbic=%.3g ', ...
                'seMu ratio=%.5f seAr ratio=%.5f converged=%d\n'], id, m.logL-ref.logL, m.ar-ref.ar, ...
                m.mu-ref.mu, m.sigma2/ref.s2-1, m.aic-ref.aic, m.bic-ref.bic, ...
                m.stdErr(1)/ref.seMu, m.stdErr(2)/ref.seAr, m.converged);
            tc.verifyEqual(m.logL, ref.logL, 'AbsTol', 1e-5);
            tc.verifyEqual(m.ar, ref.ar, 'AbsTol', 1e-4);
            tc.verifyEqual(m.mu, ref.mu, 'AbsTol', 1e-3);
            tc.verifyEqual(m.sigma2, ref.s2, 'RelTol', 1e-4);
            tc.verifyEqual(m.aic, ref.aic, 'AbsTol', 1e-4);
            tc.verifyEqual(m.bic, ref.bic, 'AbsTol', 1e-4);
            tc.verifyEqual(m.stdErr, [ref.seMu ref.seAr], 'RelTol', 0.02);
        end

        function probe_D_acfPacfLB(tc)
            % CLAIM check (expected to PASS). Oracle: statsmodels 0.15 acf(adjusted=False),
            % pacf(method='ldb') and acorr_ljungbox on the same deterministic series.
            % Tolerance: exact arithmetic claimed -> 1e-12 (a few hundred eps for sums
            % of 400 terms).
            id = 'probe_D_acfPacfLB';
            e = tc.D_lcg(400, 12345);
            x = filter(1, [1 -0.6], e) + 2.0;
            rho = timeSeriesPreparation.tsmodels.tsAcf(x, 10);
            pac = timeSeriesPreparation.tsmodels.tsPacf(x, 5);
            acfRef  = [0.5616018592703858; 0.30321721144745795; 0.14622780559682258];
            pacfRef = [0.5616018592703858; -0.01779050140331919; -0.02498275236583958; 0.04091318428087027; -0.02113427755987812];
            [Q0, p0] = timeSeriesPreparation.tsmodels.tsLjungBox(e, 10, 0);
            [Q2, p2] = timeSeriesPreparation.tsmodels.tsLjungBox(e, 10, 2);
            [Qx, px] = timeSeriesPreparation.tsmodels.tsLjungBox(x, 10, 2);
            fprintf(['PROBE %s | acf maxerr=%.3g pacf maxerr=%.3g | LB Q rel=%.3g p0 err=%.3g p2 err=%.3g | ', ...
                'strong-corr case: Q rel=%.3g, p=%.3g (true upper tail 5.4815e-35)\n'], id, ...
                max(abs(rho(2:4)-acfRef)), max(abs(pac-pacfRef)), Q0/7.257984593482286-1, ...
                p0-0.7008857749771418, p2-0.5090711954020231, Qx/181.30336677859566-1, px);
            tc.verifyEqual(rho(2:4), acfRef, 'AbsTol', 1e-12);
            tc.verifyEqual(pac, pacfRef, 'AbsTol', 1e-12);
            tc.verifyEqual(Q0, 7.257984593482286, 'RelTol', 1e-12);
            tc.verifyEqual(Q2, Q0);   % nParam changes only df
            tc.verifyEqual(p0, 0.7008857749771418, 'AbsTol', 1e-12);
            tc.verifyEqual(p2, 0.5090711954020231, 'AbsTol', 1e-12);
            tc.verifyEqual(Qx, 181.30336677859566, 'RelTol', 1e-12);
        end

        function probe_D_seMuScale(tc)
            % DEFECT (expected to FAIL now). For white noise with a mean, the profile
            % nll is n/2*log(s2hat + (mu-muhat)^2) + const, so the exact observed-
            % information SE of mu is sqrt(s2hat/n) (oracle: exact). The Hessian step
            % h0 = 1e-3*max(|mu|,1) does not scale with the data: at sd 1e-4 (or at
            % an offset of 1e4 with sd 1) the step is ~10 sd and the SE is inflated
            % (derived in Python: factor 4.5). Tolerance 2 % (claim: ratio 1.000).
            id = 'probe_D_seMuScale';
            s = RandStream('mt19937ar', 'Seed', 1);
            z = randn(s, 500, 1);
            cases = {'unit', z; 'sd1e-4', 1e-4*z; 'offset1e4', 1e4 + z};
            ratio = nan(1, 3);
            for c = 1:3
                x = cases{c, 2};
                try
                    m = timeSeriesPreparation.tsmodels.tsFitArima(x, 0, 0, 0);
                catch me
                    fprintf('PROBE %s | %s error %s: %s\n', id, cases{c,1}, me.identifier, me.message); rethrow(me);
                end
                seOr = sqrt(m.sigma2/numel(x));
                ratio(c) = m.stdErr(1)/seOr;
                fprintf('PROBE %s | %s: stdErr(mu) = %.6g, exact %.6g, ratio %.6g\n', id, cases{c,1}, m.stdErr(1), seOr, ratio(c));
            end
            tc.verifyEqual(ratio, ones(1,3), 'RelTol', 0.02);
        end

        function probe_D_seNearUnitRoot(tc)
            % DEFECT (expected to FAIL now). Random walk, AR(1) without constant: the
            % exact MLE is phi >= 0.998 (Python: 95 % of seeds at n = 3000), so the
            % Hessian stencil phi +/- 2h (h = 1e-3) leaves the stationary region and
            % the penalty-free objective returns the 1e12 sentinel -> garbage SE.
            % Oracle (independent): closed-form exact AR(1) profile log-likelihood
            % l(f) = -n/2 log(((1-f^2) y1^2 + sum (y_t - f y_{t-1})^2)/n) + 1/2 log(1-f^2),
            % second derivative by central differences with step (1-phi)/20, which
            % stays inside (-1,1). Tolerance 20 % (claim ratio 1.000).
            id = 'probe_D_seNearUnitRoot';
            s = RandStream('mt19937ar', 'Seed', 2);
            y = cumsum(randn(s, 3000, 1));
            try
                m = timeSeriesPreparation.tsmodels.tsFitArima(y, 1, 0, 0, Constant = false);
            catch me
                fprintf('PROBE %s | error %s: %s\n', id, me.identifier, me.message); rethrow(me);
            end
            ph = m.ar; n = numel(y);
            prof = @(f) -n/2*log(((1-f^2)*y(1)^2 + sum((y(2:end) - f*y(1:end-1)).^2))/n) + 0.5*log(1-f^2);
            st = (1 - ph)/20;
            d2 = (prof(ph+st) - 2*prof(ph) + prof(ph-st))/st^2;
            seOr = 1/sqrt(-d2);
            fprintf('PROBE %s | phi = %.7f, stdErr = %.6g, oracle %.6g, ratio %.6g\n', id, ph, m.stdErr(1), seOr, m.stdErr(1)/seOr);
            tc.verifyEqual(m.stdErr(1), seOr, 'RelTol', 0.2);
        end

        function probe_D_d1Crash(tc)
            % DEFECT (expected to FAIL now). With d > 0 the objective receives the
            % mask obs of the undifferenced x (length N) while w has N-d samples; the
            % sentinel branches evaluate var(w(obs),1) -> index error. Reached by the
            % Hessian stencil when phi_hat >= 0.998 (I(2) data fitted with d = 1).
            % Oracle: invariant (a fit must return, with finite stdErr).
            id = 'probe_D_d1Crash';
            s = RandStream('mt19937ar', 'Seed', 3);
            x = cumsum(cumsum(randn(s, 3000, 1)));
            ok = true; msg = '';
            try
                m = timeSeriesPreparation.tsmodels.tsFitArima(x, 1, 1, 0, Constant = false);
                fprintf('PROBE %s | returned: phi = %.7f, stdErr = %.6g\n', id, m.ar, m.stdErr(1));
            catch me
                ok = false; msg = [me.identifier ': ' me.message];
                fprintf('PROBE %s | error %s: %s\n', id, me.identifier, me.message);
            end
            tc.verifyTrue(ok, msg);
            if ok, tc.verifyTrue(all(isfinite(m.stdErr))); end
        end

        function probe_D_cssAicScale(tc)
            % DEFECT (expected to FAIL now). CSS nll = nEff/2 (log 2pi + log s2 + 1),
            % nEff = n - max(p,q): rescaling the data by c adds nEff*log(c) to nll,
            % which differs between orders, so the AIC ranking depends on the unit.
            % Invariant oracle: the selected order must not change under x -> c x.
            id = 'probe_D_cssAicScale';
            s = RandStream('mt19937ar', 'Seed', 4);
            x = randn(s, 240, 1);
            sc = [1e-3 1 1e3]; pq = zeros(3, 2);
            for i = 1:3
                b = timeSeriesPreparation.tsmodels.tsAutoArima(sc(i)*x, 2, 2, 0, Method = "css");
                pq(i,:) = [b.p b.q];
                fprintf('PROBE %s | scale %g: best ARMA(%d,%d)\n', id, sc(i), b.p, b.q);
            end
            tc.verifyEqual(pq(1,:), pq(2,:));
            tc.verifyEqual(pq(3,:), pq(2,:));
        end

        function probe_D_autoSarimaCss(tc)
            % DEFECT (expected to FAIL now). Default CSS in tsAutoSarima: a seasonal
            % AR term conditions 12 more samples away, lowering 2*nll by ~12*(log(2pi)
            % + 1 + log s2). Python (own CSS, white noise n = 240): AIC(SAR(1)_12) is
            % 30.6 below AIC(AR(1)) at unit scale, but above it at scale 1e-3.
            % Invariant oracle: selection unchanged under x -> c x.
            id = 'probe_D_autoSarimaCss';
            s = RandStream('mt19937ar', 'Seed', 5);
            x = randn(s, 240, 1);
            b1 = timeSeriesPreparation.tsmodels.tsAutoSarima(x,      [1 0 0], [1 0 0], 12, NStart = 1);
            b2 = timeSeriesPreparation.tsmodels.tsAutoSarima(1e-3*x, [1 0 0], [1 0 0], 12, NStart = 1);
            fprintf('PROBE %s | white noise unit scale: p=%d P=%d ; scale 1e-3: p=%d P=%d\n', id, b1.p, b1.P, b2.p, b2.P);
            tc.verifyEqual([b1.p b1.P], [b2.p b2.P]);
        end

        function probe_D_bootCssZeros(tc)
            % DEFECT (expected to FAIL now). The bootstrap pool is model.resid with its
            % m CSS conditioning zeros (here m = 13 of n = 72). Population variance of
            % the pool is ~ (n-m)/n * sigma2, so the bootstrap half-width at a long
            % horizon is ~ sqrt(59/72) = 0.905 of the Gaussian one. Oracle: for Gaussian
            % innovations the h = 24 bootstrap half-width equals z*se up to Monte
            % Carlo and normal-approximation error (help: "about 1-3 %"); tolerance 5 %.
            id = 'probe_D_bootCssZeros';
            s = RandStream('mt19937ar', 'Seed', 6);
            a = conv([1 -0.5], [1 zeros(1,11) -0.4]);
            x = filter(1, a, randn(s, 272, 1)); x = x(201:end);
            m = timeSeriesPreparation.tsmodels.tsFitSarima(x, [1 0 0], [1 0 0], 12);
            [~, se, lo, hi] = timeSeriesPreparation.tsmodels.tsForecast(m, 24, 0.05, Bootstrap = true, NBoot = 20000, Seed = 1);
            r = m.resid(:);
            ratio = ((hi(24) - lo(24))/2) / (1.959963984540054*se(24));
            pred = sqrt(var(r, 1)/var(r(r ~= 0), 1));
            fprintf('PROBE %s | zeros in pool = %d of %d, hw ratio boot/gauss(h=24) = %.4f, predicted by zeros %.4f\n', ...
                id, sum(r == 0), numel(r), ratio, pred);
            tc.verifyEqual(ratio, 1, 'AbsTol', 0.05);
        end

        function probe_D_forecastVariance(tc)
            % CLAIM check (expected to PASS). Exact psi-weight variances:
            % ARIMA(0,1,0): se(h)^2 = h sigma2;  AR(1): se(h)^2 = sigma2 (1-phi^2h)/(1-phi^2).
            % Tolerance 1e-12 relative (closed-form sums of h <= 30 terms).
            id = 'probe_D_forecastVariance';
            s = RandStream('mt19937ar', 'Seed', 7);
            x = cumsum(randn(s, 300, 1));
            m = timeSeriesPreparation.tsmodels.tsFitArima(x, 0, 1, 0);
            [~, se] = timeSeriesPreparation.tsmodels.tsForecast(m, 30);
            h = (1:30)';
            e1 = max(abs(se.^2 ./ (h*m.sigma2) - 1));
            y = filter(1, [1 -0.7], randn(s, 300, 1));
            m2 = timeSeriesPreparation.tsmodels.tsFitArima(y, 1, 0, 0);
            [~, se2] = timeSeriesPreparation.tsmodels.tsForecast(m2, 30);
            ph = m2.ar;
            v2 = m2.sigma2*(1 - ph.^(2*h))/(1 - ph^2);
            e2 = max(abs(se2.^2 ./ v2 - 1));
            fprintf('PROBE %s | RW max rel err %.3g (%.1f eps); AR1 max rel err %.3g (%.1f eps)\n', id, e1, e1/eps, e2, e2/eps);
            tc.verifyLessThan(e1, 1e-12);
            tc.verifyLessThan(e2, 1e-12);
        end

        function probe_D_diffIntegrate(tc)
            % CLAIM check: tsIntegrate(tsDiff(x,d)) returns x "to rounding".
            % Exact for integer-valued data (all sums exact below 2^53); for real
            % data the error is printed (rounding accumulates through d cumsums).
            id = 'probe_D_diffIntegrate';
            s = RandStream('mt19937ar', 'Seed', 8);
            xi = cumsum(round(10*randn(s, 1000, 1)));
            xr = cumsum(randn(s, 1000, 1));
            for d = 1:3
                [y, x0] = timeSeriesPreparation.tsmodels.tsDiff(xi, d);
                ei = max(abs(timeSeriesPreparation.tsmodels.tsIntegrate(y, x0) - xi));
                [y, x0] = timeSeriesPreparation.tsmodels.tsDiff(xr, d);
                er = max(abs(timeSeriesPreparation.tsmodels.tsIntegrate(y, x0) - xr))/max(abs(xr));
                fprintf('PROBE %s | d=%d integer data abs err %.3g ; real data rel err %.3g (%.1f eps)\n', id, d, ei, er, er/eps);
                tc.verifyEqual(ei, 0);
                tc.verifyLessThan(er, 1e-6);   % loose: rounding grows through d cumsums
            end
        end

        function probe_D_intInput(tc)
            % DEFECT (expected to FAIL now). Integer-class x is not refused; MATLAB
            % integer arithmetic (int16 - double -> int16, saturating v*v) silently
            % corrupts the likelihood. Oracle: invariant - the same values as double.
            id = 'probe_D_intInput';
            s = RandStream('mt19937ar', 'Seed', 9);
            xi = int16(round(100*filter(1, [1 -0.6], randn(s, 300, 1))));
            m1 = timeSeriesPreparation.tsmodels.tsFitArima(double(xi), 1, 0, 0);
            ok = true;
            try
                m2 = timeSeriesPreparation.tsmodels.tsFitArima(xi, 1, 0, 0);
                fprintf('PROBE %s | double: ar=%.6f s2=%.6g ; int16: ar=%.6f s2=%.6g (class %s)\n', id, m1.ar, m1.sigma2, double(m2.ar), double(m2.sigma2), class(m2.sigma2));
            catch me
                ok = false;
                fprintf('PROBE %s | int16 error %s: %s\n', id, me.identifier, me.message);
            end
            if ok
                tc.verifyEqual(double(m2.ar), m1.ar, 'AbsTol', 1e-6);
                tc.verifyEqual(double(m2.sigma2), m1.sigma2, 'RelTol', 1e-6);
            else
                tc.verifyTrue(true); % an explicit refusal is acceptable behaviour
            end
        end

        function probe_D_maxLagZero(tc)
            % DEFECT (expected to FAIL now). maxLag = 0 is accepted by the help
            % ("rounded and capped"); tsAcf indexes nPairs(2), which does not exist.
            % Oracle: rho = 1 at lag 0.
            id = 'probe_D_maxLagZero';
            s = RandStream('mt19937ar', 'Seed', 10);
            x = randn(s, 20, 1);
            ok = true;
            try
                rho = timeSeriesPreparation.tsmodels.tsAcf(x, 0);
                fprintf('PROBE %s | tsAcf(x,0) returned rho = %g\n', id, rho);
            catch me
                ok = false;
                fprintf('PROBE %s | error %s: %s\n', id, me.identifier, me.message);
            end
            tc.verifyTrue(ok);
        end

        function probe_D_sweepAcfLB(tc)
            % ROBUSTNESS sweep (never fails): tsAcf, tsPacf, tsLjungBox on edge inputs.
            s = RandStream('mt19937ar', 'Seed', 11);
            in = tc.D_edgeInputs(s);
            tc.D_sweep(tc, 'tsAcf',      @(x) timeSeriesPreparation.tsmodels.tsAcf(x, 5), in);
            tc.D_sweep(tc, 'tsPacf',     @(x) timeSeriesPreparation.tsmodels.tsPacf(x, 5), in);
            tc.D_sweep(tc, 'tsLjungBox', @(x) timeSeriesPreparation.tsmodels.tsLjungBox(x, 5, 1), in);
            tc.verifyTrue(true);
        end

        function probe_D_sweepFitForecast(tc)
            % ROBUSTNESS sweep (never fails): tsFitArima (exact, css) and tsForecast.
            s = RandStream('mt19937ar', 'Seed', 12);
            in = tc.D_edgeInputs(s);
            tc.D_sweep(tc, 'tsFitArima-exact', @(x) timeSeriesPreparation.tsmodels.tsFitArima(x, 1, 0, 0), in);
            tc.D_sweep(tc, 'tsFitArima-css',   @(x) timeSeriesPreparation.tsmodels.tsFitArima(x, 1, 0, 0, Method = "css"), in);
            tc.D_sweep(tc, 'tsForecast',       @(x) timeSeriesPreparation.tsmodels.tsForecast( ...
                timeSeriesPreparation.tsmodels.tsFitArima(x, 1, 0, 0, Method = "css"), 5), in);
            tc.verifyTrue(true);
        end

        % ---- group E
        function probe_E_bootstrapAr1MeanSigma(tc)
            % Claim check (bootstrap help ACCURACY): sigma of the mean of an AR(1)
            % (phi 0.5, N 4000), automatic block, gives sigma/se in 0.85-1.16, mean 0.96.
            % Oracle: exact standard error of the mean of a stationary AR(1) with unit
            % innovation variance (closed form, independent of the code):
            %   var(mean) = (N + 2 sum_{k=1}^{N-1} (N-k) phi^k) / ((1-phi^2) N^2).
            % Python prototype of the documented algorithm (60 realisations, NBoot 300):
            % mean ratio 0.968, sd 0.060. With R = 40 the mean ratio has sd ~0.01;
            % band [0.92, 1.01] is ~3 sigma about the claimed 0.96.
            s = RandStream('mt19937ar', 'Seed', 1);
            phi = 0.5; N = 4000; R = 40; burn = 200;
            k = (1:N-1)';
            se = sqrt((N + 2 * sum((N - k) .* phi.^k)) / (1 - phi^2)) / N;
            ratio = zeros(R, 1);
            b = zeros(R, 1);
            for r = 1:R
                x = filter(1, [1 -phi], randn(s, N + burn, 1));
                x = x(burn+1:end);
                try
                    [~, info] = timeSeriesPreparation.bootstrap(x, @(z) mean(z, 1, 'omitnan'), NBoot = 300, Seed = r);
                catch me
                    fprintf('PROBE %s | error %s: %s\n', 'E_bootstrapAr1MeanSigma', me.identifier, me.message);
                    rethrow(me);
                end
                ratio(r) = info.sigma / se;
                b(r) = info.blockLength;
            end
            m = mean(ratio);
            sm = std(ratio) / sqrt(R);
            fprintf('PROBE %s | %s\n', 'E_bootstrapAr1MeanSigma', sprintf( ...
                'mean sigma/se = %.4f +- %.4f (min %.3f, max %.3f, R = %d, median block %g)', ...
                m, sm, min(ratio), max(ratio), R, median(b)));
            tc.verifyGreaterThan(m, 0.92);
            tc.verifyLessThan(m, 1.01);
        end

        function probe_E_regressDriversPersistentDriverSigma(tc)
            % Defect probe (finding: bootstrap slope sigma optimistic for a persistent
            % driver). Monte Carlo: unconditional scatter of the OLS slope over many
            % realisations (cheap closed-form slope, independent of the toolbox) vs
            % the mean bootstrap sigma returned by regressDrivers.
            % Setup: n = 600 rows, driver AR(1) phi 0.99 (beta'-like), errors AR(1)
            % phi 0.9 with unit variance, slope 0.3.
            % Python prototype of the documented algorithm: ratio 0.79 +- 0.05
            % (n 600), 0.86 (n 2000); fixed block 100 gives 0.93; white errors 0.88.
            % Uncertainty of the ratio here: sdTrue 1.6 % (2000 fits), mean sigma ~2 %
            % (40 calls) -> about 2.6 %. Passes once sigma is within 10 % of the truth.
            s = RandStream('mt19937ar', 'Seed', 2);
            n = 600; phiZ = 0.99; phiE = 0.9; burn = 1000;
            Rtrue = 2000; Rboot = 40;
            slope = zeros(Rtrue, 1);
            for r = 1:Rtrue
                [z, e] = tc.E_drawPair(s, n, phiZ, phiE, burn);
                y = 2 + 0.3 * z + e;
                zc = z - mean(z);
                slope(r) = (zc' * (y - mean(y))) / (zc' * zc);
            end
            sdTrue = std(slope);
            sig = zeros(Rboot, 1);
            bl = zeros(Rboot, 1);
            for r = 1:Rboot
                [z, e] = tc.E_drawPair(s, n, phiZ, phiE, burn);
                try
                    res = timeSeriesPreparation.regressDrivers(2 + 0.3 * z + e, z, NBoot = 200, Seed = r);
                catch me
                    fprintf('PROBE %s | error %s: %s\n', 'E_regressDriversPersistentDriverSigma', me.identifier, me.message);
                    rethrow(me);
                end
                sig(r) = res.sigma(2, 1);
                bl(r) = res.blockLength(1);
            end
            ratio = mean(sig) / sdTrue;
            u = ratio * sqrt((std(sig) / sqrt(Rboot) / mean(sig))^2 + 1 / (2 * (Rtrue - 1)));
            fprintf('PROBE %s | %s\n', 'E_regressDriversPersistentDriverSigma', sprintf( ...
                'mean boot sigma / true sd = %.4f +- %.4f (sdTrue %.5g, median block %g)', ...
                ratio, u, sdTrue, median(bl)));
            tc.verifyGreaterThan(ratio, 0.9);
        end

        function probe_E_regressDriversWhiteSigma(tc)
            % Claim check (regressDrivers help ACCURACY): white errors, white driver,
            % bootstrap slope sigma within 0.86-1.21 of the OLS sigma (100 NumPy
            % realisations of 600 rows). Oracle: unconditional scatter of the OLS slope
            % (2000 closed-form fits). Python prototype: ratio 0.98 +- 0.03.
            % Band [0.90, 1.08]: ~3 combined sigma about 0.98.
            s = RandStream('mt19937ar', 'Seed', 3);
            n = 600; Rtrue = 2000; Rboot = 40;
            slope = zeros(Rtrue, 1);
            for r = 1:Rtrue
                z = randn(s, n, 1); y = 2 + 0.3 * z + randn(s, n, 1);
                zc = z - mean(z);
                slope(r) = (zc' * (y - mean(y))) / (zc' * zc);
            end
            sdTrue = std(slope);
            sig = zeros(Rboot, 1);
            for r = 1:Rboot
                z = randn(s, n, 1); y = 2 + 0.3 * z + randn(s, n, 1);
                res = timeSeriesPreparation.regressDrivers(y, z, NBoot = 200, Seed = r);
                sig(r) = res.sigma(2, 1);
            end
            ratio = mean(sig) / sdTrue;
            fprintf('PROBE %s | %s\n', 'E_regressDriversWhiteSigma', sprintf( ...
                'mean boot sigma / true sd = %.4f (sdTrue %.5g, Rboot %d)', ratio, sdTrue, Rboot));
            tc.verifyGreaterThan(ratio, 0.90);
            tc.verifyLessThan(ratio, 1.08);
        end

        function probe_E_partialCorrelationSigma(tc)
            % Uncertainty probe: bootstrap sigma of a partial correlation vs the
            % Monte-Carlo scatter of r12.3 over 2000 iid realisations. The truth is
            % computed independently as the correlation of the residuals of columns
            % 1 and 2 each regressed (with constant) on column 3.
            % iid rows: block length ~1-2, so the MBB should be near unbiased
            % (expected ratio ~0.97-1.0). Band [0.90, 1.08].
            s = RandStream('mt19937ar', 'Seed', 4);
            n = 500; Rtrue = 2000; Rboot = 30;
            rt = zeros(Rtrue, 1);
            for r = 1:Rtrue
                X = tc.E_threeCols(s, n);
                A = [ones(n, 1), X(:, 3)];
                e1 = X(:, 1) - A * (A \ X(:, 1));
                e2 = X(:, 2) - A * (A \ X(:, 2));
                rt(r) = (e1' * e2) / sqrt((e1' * e1) * (e2' * e2));
            end
            sdTrue = std(rt);
            sig = zeros(Rboot, 1);
            for r = 1:Rboot
                X = tc.E_threeCols(s, n);
                res = timeSeriesPreparation.partialCorrelation(X, NBoot = 200, Seed = r);
                sig(r) = res.sigma(1, 2);
            end
            ratio = mean(sig) / sdTrue;
            fprintf('PROBE %s | %s\n', 'E_partialCorrelationSigma', sprintf( ...
                'mean boot sigma / true sd = %.4f (sdTrue %.5g, mean r %.4f)', ratio, sdTrue, mean(rt)));
            tc.verifyGreaterThan(ratio, 0.90);
            tc.verifyLessThan(ratio, 1.08);
        end

        function probe_E_correlateBootSigmaLag0(tc)
            % Claim check (correlate help ACCURACY): bootstrap sigma of a lag-0
            % correlation within 0.90-1.10 of (1 - r^2)/sqrt(n). Oracle: Monte-Carlo
            % scatter of corr over 2000 iid realisations (independent, plain formula).
            % White pairs, white model, n 1000, rho 0.3. Band [0.92, 1.06] for the
            % mean ratio over 25 calls.
            s = RandStream('mt19937ar', 'Seed', 5);
            n = 1000; rho = 0.3; Rtrue = 2000; Rboot = 25;
            rt = zeros(Rtrue, 1);
            for r = 1:Rtrue
                d = randn(s, n, 1); x = rho * d + sqrt(1 - rho^2) * randn(s, n, 1);
                c = corrcoef(x, d); rt(r) = c(1, 2);
            end
            sdTrue = std(rt);
            aux = struct("obsNames", {{'lin_accl_x'}}, "variableNames", {{'lin_accl_x'}}, ...
                "variableFieldNames", {{'lin_accl_x'}}, "variableUnits", struct("lin_accl_x", "m/s2"), ...
                "fileName", "ACT1B_2020-01-01_C_04.txt", "product", "ACT1B");
            t = int64(0:n-1)' * int64(1e9);
            white = struct("a", 1, "b", 1, "mu", 0);
            sig = zeros(Rboot, 1);
            for r = 1:Rboot
                d = randn(s, n, 1); x = rho * d + sqrt(1 - rho^2) * randn(s, n, 1);
                try
                    arc = timeSeriesPreparation.Arc(t, x, aux);
                    drv = timeSeriesPreparation.drivers(arc, struct("name", "d", "t", t, "value", d, "unit", "1"));
                    res = timeSeriesPreparation.correlate(arc, drv, white, 0, AcfLags = 0, BootLags = 0, NBoot = 200, Seed = r);
                catch me
                    fprintf('PROBE %s | error %s: %s\n', 'E_correlateBootSigmaLag0', me.identifier, me.message);
                    rethrow(me);
                end
                sig(r) = res.boot.sigma(1);
            end
            ratio = mean(sig) / sdTrue;
            fprintf('PROBE %s | %s\n', 'E_correlateBootSigmaLag0', sprintf( ...
                'mean boot sigma / true sd = %.4f (sdTrue %.5g, (1-rho^2)/sqrt(n) %.5g)', ...
                ratio, sdTrue, (1 - rho^2) / sqrt(n)));
            tc.verifyGreaterThan(ratio, 0.92);
            tc.verifyLessThan(ratio, 1.06);
        end

        function probe_E_shortSeriesUndocumentedRefusal(tc)
            % Defect probe: regressDrivers, partialCorrelation and correlate accept
            % few rows (K+2, V+2, 10 pairs) but their automatic block length needs
            % n >= 2 (ceil(sqrt n) + 6) (blockLength.m:83), e.g. 20 for n = 15.
            % One day of per-revolution parameters (~15 rows) then fails with
            % timeSeriesPreparation:blockLength:tooShort, an identifier none of the
            % three lists in its ERRORS. Passes once the call succeeds or refuses with
            % one of its own documented identifiers.
            s = RandStream('mt19937ar', 'Seed', 6);
            n = 15;
            Z = randn(s, n, 1); P = 1 + 0.5 * Z + 0.1 * randn(s, n, 1);
            id1 = tc.E_errorId(@() timeSeriesPreparation.regressDrivers(P, Z, NBoot = 50));
            id2 = tc.E_errorId(@() timeSeriesPreparation.partialCorrelation(randn(s, n, 3), NBoot = 50));
            fprintf('PROBE %s | %s\n', 'E_shortSeriesUndocumentedRefusal', sprintf( ...
                'n = %d: regressDrivers -> "%s"; partialCorrelation -> "%s"', n, id1, id2));
            okReg = id1 == "" || startsWith(id1, "timeSeriesPreparation:regressDrivers:");
            okPc = id2 == "" || startsWith(id2, "timeSeriesPreparation:partialCorrelation:");
            tc.verifyTrue(okReg);
            tc.verifyTrue(okPc);
        end

        function probe_E_dlyapResidual(tc)
            % Claim check (dlyap help ACCURACY: doubling matches Kronecker solve to
            % about 1e-15 relative). Oracle: the residual of the defining equation
            % P - T P T' - Q (invariant, exact check) and the Kronecker solve.
            % Non-normal stable T (upper triangular, eigenvalues 0.9 0.8 -0.7 0.5).
            % Tolerances: residual 1e-13 relative (a few hundred eps: sums of 4x4
            % products and ~10 doubling steps); doubling vs Kronecker 1e-12 relative
            % (Kronecker error ~ cond(I - kron(T,T)) eps, cond ~ 1e2-1e3 here).
            s = RandStream('mt19937ar', 'Seed', 7);
            T = [0.9 2 0 0; 0 0.8 1 0; 0 0 -0.7 0.5; 0 0 0 0.5];
            B = randn(s, 4, 4); Q = B * B';
            P = timeSeriesPreparation.internal.dlyap(T, Q, 1e-14, 60);
            res = norm(P - T * P * T' - Q, 'fro') / norm(P, 'fro');
            Pk = reshape((eye(16) - kron(T, T)) \ Q(:), 4, 4);
            dk = norm(P - Pk, 'fro') / norm(Pk, 'fro');
            % scalar AR(1) closed form 1/(1 - phi^2)
            p1 = timeSeriesPreparation.internal.dlyap(0.999, 1, 1e-14, 60);
            e1 = abs(p1 - 1 / (1 - 0.999^2)) * (1 - 0.999^2);
            fprintf('PROBE %s | %s\n', 'E_dlyapResidual', sprintf( ...
                'residual %.3g rel (%.1f eps); vs Kronecker %.3g rel; AR(1) 0.999 rel err %.3g (%.1f eps)', ...
                res, res / eps, dk, e1, e1 / eps));
            tc.verifyLessThan(res, 1e-13);
            tc.verifyLessThan(dk, 1e-12);
            tc.verifyLessThan(e1, 1e-12);
        end

        function probe_E_dlyapUnstableSilent(tc)
            % Defect probe (Low): an unstable T (|eig| > 1) diverges in the doubling,
            % falls back to the Kronecker solve and returns the formal solution
            % P = Q/(1 - T^2), here -4.76: a negative "stationary variance", no error
            % or warning (help ERRORS: none). Passes once it refuses.
            lastwarn('');
            threw = false;
            try
                P = timeSeriesPreparation.internal.dlyap(1.1, 1, 1e-14, 60);
            catch me
                threw = true;
                P = NaN;
                fprintf('PROBE %s | error %s\n', 'E_dlyapUnstableSilent', me.identifier);
            end
            [~, wid] = lastwarn;
            fprintf('PROBE %s | %s\n', 'E_dlyapUnstableSilent', sprintf('P = %.6g, threw %d, warning "%s"', P, threw, wid));
            tc.verifyTrue(threw || P >= 0);
        end

        function probe_E_stageSeedValues(tc)
            % Exact oracle: FNV-1a 32-bit computed from the definition in Python
            % (offset 2166136261, prime 16777619): "bootstrap" 364994777,
            % "correlate" 631604730, "noise" 2420381393; wrap: hash("a") = 0xE40C292C,
            % so seed0 = 2^32 - 0xE40C292C gives 0.
            f = @timeSeriesPreparation.internal.stageSeed;
            v = [f("bootstrap", 0), f("correlate", 0), f("noise", 0), f("a", 2^32 - hex2dec('E40C292C'))];
            fprintf('PROBE %s | %s\n', 'E_stageSeedValues', sprintf('%d ', v));
            tc.verifyEqual(v, [364994777, 631604730, 2420381393, 0]);
        end

        function probe_E_noisePsdGainBias(tc)
            % Claim check (noise help: "psd" sigma2 bias about -1/dof, dof about
            % 2 WelchAverages, i.e. about -1.6 % at 32 averages). AR(1) phi 0.5,
            % unit innovations, N 16384 at 1 Hz, 10 realisations.
            % Per-realisation scatter ~1.6 % (sample variance + log-periodogram
            % average), mean over 10 ~0.5 %. Band [0.95, 1.01] (generous: psd2arma
            % fit details add unknown small bias).
            s = RandStream('mt19937ar', 'Seed', 8);
            N = 16384; R = 10;
            aux = struct("obsNames", {{'lin_accl_x'}}, "variableNames", {{'lin_accl_x'}}, ...
                "variableFieldNames", {{'lin_accl_x'}}, "variableUnits", struct("lin_accl_x", "m/s2"), ...
                "fileName", "ACT1B_2020-01-01_C_04.txt", "product", "ACT1B");
            t = int64(0:N-1)' * int64(1e9);
            s2 = zeros(R, 1); ph = zeros(R, 1);
            for r = 1:R
                x = filter(1, [1 -0.5], randn(s, N + 200, 1)); x = x(201:end);
                try
                    nm = timeSeriesPreparation.noise(timeSeriesPreparation.Arc(t, x, aux), [1 0], ...
                        Method = "psd", WelchAverages = 32, MaxLag = 5);
                catch me
                    fprintf('PROBE %s | error %s: %s\n', 'E_noisePsdGainBias', me.identifier, me.message);
                    rethrow(me);
                end
                s2(r) = nm.sigma2; ph(r) = -nm.a(2);
            end
            fprintf('PROBE %s | %s\n', 'E_noisePsdGainBias', sprintf( ...
                'mean sigma2 = %.4f +- %.4f (claim ~%.4f); mean phi = %.4f', ...
                mean(s2), std(s2) / sqrt(R), 1 - 1/64, mean(ph)));
            tc.verifyGreaterThan(mean(s2), 0.95);
            tc.verifyLessThan(mean(s2), 1.01);
        end

        function probe_E_sweepResampling(tc)
            % Robustness sweep: bootstrap, internal.blockLength, crossval on edge
            % inputs. Prints the outcome class only; never fails.
            s = RandStream('mt19937ar', 'Seed', 9);
            cases = tc.E_edgeCases(s);
            for c = 1:size(cases, 1)
                lab = cases{c, 1}; x = cases{c, 2};
                tc.E_classify('bootstrap', lab, @() tc.E_bootOut(x));
                tc.E_classify('bootstrap(Block=1)', lab, @() tc.E_bootOut1(x));
                tc.E_classify('blockLength', lab, @() timeSeriesPreparation.internal.blockLength(x));
                tc.E_classify('crossval', lab, @() tc.E_cvOut(x));
                tc.E_classify('crossval(autoGap)', lab, @() tc.E_cvOutAuto(x));
            end
            tc.verifyTrue(true);
        end

        function probe_E_sweepRegression(tc)
            % Robustness sweep: regressDrivers, partialCorrelation, binnedMap, dlyap.
            s = RandStream('mt19937ar', 'Seed', 10);
            cases = tc.E_edgeCases(s);
            for c = 1:size(cases, 1)
                lab = cases{c, 1}; x = cases{c, 2};
                z = randn(s, size(x));
                tc.E_classify('regressDrivers', lab, @() tc.E_regOut(x, z));
                tc.E_classify('partialCorrelation', lab, @() tc.E_pcOut([x, z]));
                tc.E_classify('binnedMap', lab, @() tc.E_mapOut(x));
            end
            Ts = {'empty', zeros(0), zeros(0); 'zero', 0, 1; 'NaN', NaN, 1; 'Inf', Inf, 1; ...
                  'unitRoot', 1, 1; 'unstable', 1.1, 1; 'single', single(0.5), single(1); ...
                  'nearUnit', 1 - 1e-9, 1; 'QnotSym', [0.5 0; 0 0.3], [1 2; 0 1]};
            for c = 1:size(Ts, 1)
                T = Ts{c, 2}; Q = Ts{c, 3};
                tc.E_classify('dlyap', Ts{c, 1}, @() timeSeriesPreparation.internal.dlyap(T, Q, 1e-14, 60));
            end
            tc.verifyTrue(true);
        end
    end

    methods (Static, Access = private)
        % ---- group A
        function arc = A_arc(t, X, product, unit)
        % An arc of PRODUCT with columns c1..cM in UNIT on int64 GPS-ns epochs t.
            M = size(X, 2);
            names = cellstr("c" + (1:M));
            units = cell2struct(repmat({char(unit)}, M, 1), names, 1);
            aux = struct("obsNames", {names}, "variableNames", {names}, ...
                "variableFieldNames", {names}, "variableUnits", units, ...
                "fileName", product + "_2020-01-01_C_04.txt", "product", product);
            arc = timeSeriesPreparation.Arc(t, X, aux);
        end

        function y = A_signal(t)
        % TestCheckAlignment's signal: 1/rev + 2/rev (5640 s) + 40 tones 2..50 mHz.
            T = 5640;
            k = 1:40;
            fr = linspace(0.002, 0.05, 40);
            ph = mod(k * 2.399963, 2 * pi);
            am = 0.3 * (0.2 + 0.8 * mod(k * 0.618034, 1));
            y = sin(2 * pi * t / T) + 0.5 * cos(4 * pi * t / T + 0.3) ...
                + sin(2 * pi * t * fr + ph) * am';
        end

        function A_report(fname, label, fh)
        % Print the outcome class of fh() for the robustness sweep.
            try
                r = fh();
                if isa(r, "timeSeriesPreparation.Arc")
                    v = r.obs;
                elseif isstruct(r) && isfield(r, "lag")
                    v = r.lag;
                else
                    v = r;
                end
                if isempty(v)
                    cls = "result empty";
                elseif all(isfinite(v(:)))
                    cls = "result finite";
                else
                    cls = "result has NaN";
                end
            catch me
                cls = "error " + string(me.identifier);
            end
            fprintf('PROBE %s | %s | %s | %s\n', 'A_sweep', fname, label, cls);
        end
        function arc = A_case(label, tf)
        % Edge-input arcs for the sweep; tf(n) gives n epochs on the grid.
            switch label
                case "empty"
                    arc = NumericsReviewProbes.A_arc(tf(0), zeros(0, 1), "ACT1B", "m/s2");
                case "scalar"
                    arc = NumericsReviewProbes.A_arc(tf(1), 1, "ACT1B", "m/s2");
                case "2 samples"
                    arc = NumericsReviewProbes.A_arc(tf(2), [1; 2], "ACT1B", "m/s2");
                case "constant"
                    arc = NumericsReviewProbes.A_arc(tf(2000), 3 * ones(2000, 1), "ACT1B", "m/s2");
                case "all NaN"
                    arc = NumericsReviewProbes.A_arc(tf(2000), NaN(2000, 1), "ACT1B", "m/s2");
                case "some NaN"
                    arc = NumericsReviewProbes.A_arc(tf(2000), [ones(1000, 1); NaN(10, 1); ones(990, 1)], "ACT1B", "m/s2");
                otherwise  % "irregular": second half shifted by 30 ms, off any grid
                    tt = tf(2000);
                    tt(1001:end) = tt(1001:end) + int64(3e7);
                    arc = NumericsReviewProbes.A_arc(tt, ones(2000, 1), "ACT1B", "m/s2");
            end
        end

        % ---- group B
        function t = B_epochs(K)
        t = datetime(2020, 1, 1, 'TimeZone', 'UTC') + seconds((0:K - 1)');
        end

        function F = B_exhaustiveLevel(x, beta, m)
        % Exhaustive optimal partitioning (no pruning) of sum RSS + beta * (#change points),
        % segments of at least m samples; RSS about the segment mean computed directly.
        n = numel(x);
        Fv = inf(n + 1, 1); Fv(1) = -beta;
        for t = m:n
            best = inf;
            for tau = 0:t - m
                if isinf(Fv(tau + 1)), continue; end
                seg = x(tau + 1:t);
                v = Fv(tau + 1) + sum((seg - mean(seg)).^2) + beta;
                if v < best, best = v; end
            end
            Fv(t + 1) = best;
        end
        F = Fv(n + 1);
        end

        function [v, note] = B_runHampel(x)
        [mask, info] = timeSeriesPreparation.qc.hampel(x);
        v = info.sigma(isfinite(x(:)));
        note = sprintf('flagged %d of %d, sigma NaN %d, sigma zero %d', nnz(mask), numel(mask), nnz(isnan(info.sigma)), nnz(info.sigma == 0));
        end

        function [v, note] = B_runEvents(fh)
        ev = fh();
        v = [ev.amplitude; ev.sigma; ev.confidence];
        note = sprintf('%d events', height(ev));
        end

        function B_report(fn, nm, fh)
        try
            [v, note] = fh();
            if any(isnan(v(:)))
                cls = 'result has NaN';
            else
                cls = 'result finite';
            end
            fprintf('PROBE %s | %s\n', 'B-sweep', sprintf('%s | %s | %s (%s)', fn, nm, cls, note));
        catch me
            fprintf('PROBE %s | %s\n', 'B-sweep', sprintf('%s | %s | error %s', fn, nm, me.identifier));
        end
        end

        % ---- group C
        function C_report(id, label, fh)
            % Print one outcome line: result finite / has NaN / has Inf / empty / error <id>.
            lastwarn('');
            try
                v = fh();
                if isempty(v)
                    s = "result empty";
                elseif ~(isnumeric(v) || islogical(v))
                    s = "result non-numeric";
                elseif any(isnan(v(:)))
                    s = "result has NaN";
                elseif all(isfinite(v(:)))
                    s = "result finite";
                else
                    s = "result has Inf";
                end
                s = s + " [" + class(v) + " " + strjoin(string(size(v)), "x") + "]";
                [~, wid] = lastwarn;
                if ~isempty(wid)
                    s = s + " (warning " + wid + ")";
                end
                fprintf('PROBE %s | %s | %s\n', id, label, s);
            catch me
                fprintf('PROBE %s | %s | error %s\n', id, label, me.identifier);
            end
        end

        function a = C_avar(x, fs)
            [~, a] = timeSeriesPreparation.spectral.allanVariance(x, fs);
        end

        function a = C_avarM(x, fs, m)
            [~, a] = timeSeriesPreparation.spectral.allanVariance(x, fs, m);
        end

        % ---- group D
        % Helpers are Static; tests call them through the instance (tc.D_lcg(...)),
        % which MATLAB allows for static methods, so the class name is not needed.

        function u = D_lcg(n, seed)
            % Park-Miller minimal standard LCG, exact in double (a*s < 2^53), mapped
            % to zero mean / unit variance. Reproduced bit for bit in Python
            % (np.fmod(16807.0*s, 2147483647.0); (s/m - 0.5)*sqrt(12)).
            a = 16807; m = 2147483647; s = seed; u = zeros(n, 1);
            for t = 1:n
                s = mod(a*s, m); u(t) = s;
            end
            u = (u/m - 0.5)*sqrt(12);
        end

        function in = D_edgeInputs(s)
            base = filter(1, [1 -0.5], randn(s, 50, 1));
            withNaN = base; withNaN([5 17 30]) = NaN;
            withInf = base; withInf(10) = Inf;
            in = { ...
                'empty',      zeros(0, 1); ...
                'scalar',     1.5; ...
                'twoSamples', [1; 2]; ...
                'allNaN',     nan(10, 1); ...
                'withNaN',    withNaN; ...
                'withInf',    withInf; ...
                'constant',   3*ones(50, 1); ...
                'row',        base.'; ...
                'single',     single(base); ...
                'int16',      int16(round(100*base))};
        end

        function D_sweep(tc, name, f, in)
            for i = 1:size(in, 1)
                try
                    out = f(in{i, 2});
                    cls = tc.D_classify(out);
                catch me
                    cls = sprintf('error %s', me.identifier);
                end
                fprintf('PROBE D_sweep | %s | %s | %s\n', name, in{i, 1}, cls);
            end
        end

        function cls = D_classify(v)
            if isstruct(v)
                v = [double(v.ar(:)); double(v.ma(:)); double(v.sigma2); double(v.logL); double(v.stdErr(:))];
            end
            v = double(v(:));
            if isempty(v)
                cls = 'result empty';
            elseif all(isfinite(v))
                cls = 'result finite';
            elseif any(isnan(v))
                cls = 'result has NaN';
            else
                cls = 'result has Inf';
            end
        end

        % ---- group E
        function [z, e] = E_drawPair(s, n, phiZ, phiE, burn)
            % Driver AR(1) phiZ (unit innovations) and error AR(1) phiE scaled to unit variance.
            z = filter(1, [1 -phiZ], randn(s, n + burn, 1));
            z = z(burn+1:end);
            e = filter(1, [1 -phiE], randn(s, n + burn, 1)) * sqrt(1 - phiE^2);
            e = e(burn+1:end);
        end

        function X = E_threeCols(s, n)
            % Three correlated Gaussian columns: x3 drives x1 and x2, plus a direct x1-x2 link.
            x3 = randn(s, n, 1);
            x1 = 0.6 * x3 + randn(s, n, 1);
            x2 = 0.5 * x3 + 0.3 * x1 + randn(s, n, 1);
            X = [x1, x2, x3];
        end

        function id = E_errorId(fh)
            % "" when fh() succeeds, else the error identifier.
            id = "";
            try
                fh();
            catch me
                id = string(me.identifier);
            end
        end

        function cases = E_edgeCases(s)
            cases = {'empty', zeros(0, 1); 'scalar', 1; 'allNaN', NaN(50, 1); ...
                'withInf', [randn(s, 49, 1); Inf]; 'withNaN', [randn(s, 60, 1); NaN; randn(s, 39, 1)]; ...
                'constant', ones(100, 1); 'twoSamples', [1; 2]; 'row', randn(s, 1, 100); ...
                'single', single(randn(s, 100, 1))};
        end

        function E_classify(fname, label, fh)
            try
                v = fh();
                v = double(v(:));
                if isempty(v)
                    cls = 'result empty';
                elseif any(isnan(v))
                    cls = 'result has NaN';
                elseif any(isinf(v))
                    cls = 'result has Inf';
                else
                    cls = 'result finite';
                end
            catch me
                cls = sprintf('error %s', me.identifier);
            end
            fprintf('PROBE %s | %s | %s | %s\n', 'E_sweep', fname, label, cls);
        end

        function v = E_bootOut(x)
            [st, info] = timeSeriesPreparation.bootstrap(x, @(z) mean(z, 1, 'omitnan'), NBoot = 20);
            v = [st(:); info.sigma(:)];
        end

        function v = E_bootOut1(x)
            [st, info] = timeSeriesPreparation.bootstrap(x, @(z) mean(z, 1, 'omitnan'), NBoot = 20, BlockLength = 1);
            v = [st(:); info.sigma(:)];
        end

        function v = E_cvOut(x)
            mse = @(tr, te) mean((te - mean(tr, 1, 'omitnan')).^2, 1, 'omitnan');
            [l, info] = timeSeriesPreparation.crossval(x, mse, Folds = 2, Gap = 0);
            v = [l(:); info.se(:)];
        end

        function v = E_cvOutAuto(x)
            mse = @(tr, te) mean((te - mean(tr, 1, 'omitnan')).^2, 1, 'omitnan');
            [l, info] = timeSeriesPreparation.crossval(x, mse, Folds = 2);
            v = [l(:); info.se(:)];
        end

        function v = E_regOut(P, Z)
            res = timeSeriesPreparation.regressDrivers(P, Z, NBoot = 20);
            v = [res.coef(:); res.sigma(:)];
        end

        function v = E_pcOut(X)
            res = timeSeriesPreparation.partialCorrelation(X, NBoot = 20);
            v = [res.r(:); res.sigma(:)];
        end

        function v = E_mapOut(x)
            map = timeSeriesPreparation.binnedMap(x, x, x, [-3 0 3], [-3 0 3]);
            v = map.mean(:);
        end
    end
end
