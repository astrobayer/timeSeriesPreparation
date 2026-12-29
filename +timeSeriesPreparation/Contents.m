% timeSeriesPreparation - physics-free preparation of GRACE and GRACE-FO time series
% Version 4.3.1  2026-12-29
%
%   Design: docs/CONCEPT.md. Order of work: docs/GUIDE.md.
%   Setup: setup_timeSeriesPreparation. Tests: runTest_timeSeriesPreparation(tier),
%   tier "fast" or "deep". Data: docs/DATA_POOL.md.
%
%   Single point of access (L3)
%     run        - The instrument stages on one arc or a campaign, each run
%                  when its input is given.
%
%   Containers (L1)
%     Arc        - One instrument time series on int64 GPS-ns epochs, with
%                  weights, layers and provenance.
%     Config     - Instrument settings in ten sections.
%
%   Reference models and time (L1)
%     crnKernel      - The CRN-class digital filter of the GRACE L1B ATBD, as
%                      printed.
%     noiseReference - Published noise ASDs of gravity missions' instruments
%                      (LRI, KBR, ACC).
%     gpsnsToUtc     - UTC datetimes of int64 GPS nanoseconds, leap seconds
%                      counted, whole seconds exact.
%     utcToGpsns     - int64 GPS nanoseconds of UTC datetimes, exact to the
%                      nanosecond.
%
%   Stages (L2)
%     mask            - Named removal layers from qualflg, SNR, THR1B,
%                       eclipse, official event lists and the caller.
%     align           - Move a reference series onto the epochs of an
%                       observation, units checked.
%     checkAlignment  - Report a time lag between observation and reference;
%                       never shift.
%     crnApply        - Apply a CRN kernel to an arc, evaluated only at the
%                       output epochs.
%     noise           - Residual noise model per axis: ARMA by exact ML with
%                       gaps, or PSD -> ARMA.
%     fill            - Report the gaps of an arc, or fill the short ones by
%                       covariance collocation.
%     observability   - Identifiability metrics of a design before the fit,
%                       and the minimum-data gate.
%     bootstrap       - Moving-block bootstrap of a statistic, one RNG
%                       substream per replicate.
%     crossval        - Blocked cross-validation with a buffer, for serially
%                       correlated rows.
%     drivers         - Supplied driver series on the epochs of an arc, names
%                       and units checked.
%     correlate       - Lagged correlation of pre-whitened residuals and
%                       drivers, with effective sample size and CIs.
%     regressDrivers  - Regression of per-revolution parameters on drivers,
%                       with a VIF gate and block-bootstrap sigmas.
%     partialCorrelation - Partial correlation of each pair of columns given
%                       all others, with block-bootstrap sigmas.
%     binnedMap       - Mean, standard deviation and count of a value in bins
%                       of two coordinates.
%     repeatability   - Share of a residual's variance that repeats: the
%                       split-half test for deterministic signal.
%     predictedShare  - Share of a residual that a linear model predicts for
%                       data it has not seen.
%     crossCorrelation - Correlation of two series over their common epochs,
%                       for a list of lags.
%     splitBands      - A regular series split into frequency bands that add
%                       up to it, and their RMS.
%     qc              - Residual quality control: outliers, impulses, jumps,
%                       event table (NonGravForces.qc 0.12.0, numbers
%                       unchanged), template bank and its matched filter
%                       (X-17; help timeSeriesPreparation.qc).
%     exportNetcdf    - One arc, its residual and QC events as a CF-1.12/
%                       ACDD-1.3 NetCDF-4 file with PROV-O provenance.
%     readNetcdf      - A file of exportNetcdf back as a struct.
%     report          - Figures and a self-contained HTML page of a run
%                       result; for a campaign, one page per day and an index.
%
%   Spectra and time-series models (L0, sigtools v1.3.1; conventions of X-02)
%     spectral   - help timeSeriesPreparation.spectral
%     tsmodels   - help timeSeriesPreparation.tsmodels
%
%   Internal
%     internal.armaStateSpace  - Harvey state-space form of an ARMA model
%                                (tsmodels).
%     internal.assignPriors    - Each event gets the source of the nearest
%                                prior within a window (qc detectors).
%     internal.blockLength     - Automatic block length for block resampling
%                                (Politis-White, Patton correction).
%     internal.contentHash     - SHA-256 of the content of values, the key of
%                                the stage cache.
%     internal.dataCatalogue   - The products the realdata tests read from the
%                                pool, and the owner documenting each.
%     internal.dataPool        - The data pool root: the argument, else
%                                DATAPOOL (docs/DATA_POOL.md 1).
%     internal.dlyap           - Stationary covariance P = T P T' + Q, the one
%                                Lyapunov solver of the toolbox.
%     internal.fileSha256      - SHA-256 of a file's bytes, the integrity
%                                record of a campaign's day files.
%     internal.fnv1a32         - 32-bit FNV-1a hash of a text's UTF-8 bytes,
%                                exact (the hash of internal.stageSeed).
%     internal.isLogSpacedGrid     - True if the positive frequencies are about
%                                    evenly spaced in log(f) (spectral).
%     internal.kalmanFilter    - Missing-data Kalman filter of an ARMA state
%                                space to the end of a record (tsForecast).
%     internal.mustBeTextOption    - Validate a text option against its allowed
%                                    values, in any letter case (spectral).
%     internal.nConditioned    - Number of leading residuals a fit fixes at
%                                zero (no innovations).
%     internal.normInv         - Standard-normal quantile (Acklam), no
%                                Statistics Toolbox needed.
%     internal.pacf2coef       - Durbin-Levinson map from partial
%                                autocorrelations to coefficients.
%     internal.poolReport      - Which catalogued products are in the pool;
%                                the message setup prints.
%     internal.provenance      - Metadata record of the qc units.
%     internal.provJsonLd      - W3C PROV-O graph of an arc's provenance, as
%                                JSON-LD.
%     internal.requireAbsolutePath - Refuse a folder, or a file to write,
%                                    not named by its absolute path.
%     internal.requirePackage  - Refuse at the point of use when an optional
%                                dependency is not on the path.
%     internal.resampleOnto    - Interpolate a series onto new epochs, never
%                                across a hole.
%     internal.resolveFilePath - The file to read: absolute, or a bare name on
%                                the MATLAB path.
%     internal.resolveRenamedOption - Value of a renamed option, given its
%                                    deprecated alias (spectral).
%     internal.stageCache      - A stage's outputs from the cache, or computed
%                                and stored.
%     internal.stageSeed       - RNG seed of a stage: its name hashed, plus the
%                                caller's seed.
%     internal.suppressPeaks   - Greedy peak picking above a threshold (qc
%                                detectors).
%     internal.toolboxVersion  - The version stated in this file.
%     internal.validateEpoch   - Refuse an Epoch that is not a K x 1 UTC
%                                datetime (qc detectors).
%     internal.validatePriors  - The priors as a qc.eventTable, or a
%                                refusal (qc detectors).
%
%   Demos: examples/sigtoolsDemo lists the sigtools demos.
