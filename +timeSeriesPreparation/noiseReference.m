function [asd, info] = noiseReference(model, f, varargin)
%NOISEREFERENCE  Published noise ASDs of gravity missions: ranging, accelerometers, star camera, clock.
%
%   SYNTAX
%     [asd, info] = timeSeriesPreparation.noiseReference(model, f)
%     [asd, info] = timeSeriesPreparation.noiseReference("ACC", f, Axis = "y", Derivative = 0)
%
%   DESCRIPTION
%     The reference noise-model library of the noise stage (CONCEPT 6.1,
%     row 5; W-12). These are amplitude spectral densities (ASD, one-sided)
%     as printed in the sources, to be used as priors and as validation
%     targets for a fitted noise model (noise, spectral.spec2acv). Each
%     formula below was read from the page image of the cited copy on
%     2026-09-23:
%       "LRI"       the GRACE-FO LRI ranging-noise REQUIREMENT, in m/sqrt(Hz):
%                   80e-9 sqrt(1 + (3 mHz/f)^2) sqrt(1 + (10 mHz/f)^2),
%                   stated for 2 mHz <= f <= 100 mHz (Abich et al. 2019,
%                   arXiv:1907.00104v1 p. 4, the unnumbered display).
%       "LRI-laser" the LRI laser-frequency ranging noise of the simulation
%                   model, for a separation of 238 km, in m/sqrt(Hz):
%                   5e-9 sqrt(1 + (0.0182 Hz/f)^2) (Darbeheshti et al.
%                   2017, Eq. 21, p. 841). The equation states no band;
%                   info.band is the range its Figure 12 plots, 1e-4 to
%                   1e-1 Hz.
%       "KBR"       the KBR system and oscillator range noise of the
%                   simulation model, for a separation of 238 km, in
%                   m/sqrt(Hz): 1e-6 sqrt(1 + (0.0018 Hz/f)^4), stated
%                   for 1e-5 <= f <= 1e-1 Hz (Darbeheshti et al. 2017,
%                   Eq. 15, p. 839, after Kim 2000).
%       "ACC"       the accelerometer noise of the simulation model, in
%                   m s^-2/sqrt(Hz): sensitive axes x and z 1e-10
%                   sqrt(1 + 0.005 Hz/f), less-sensitive axis y 1e-9
%                   sqrt(1 + 0.1 Hz/f), stated for 1e-5 <= f <= 1e-1 Hz
%                   (Darbeheshti et al. 2017, Eq. 9, p. 838, after Kim
%                   2000). Axes are the science frame (SF).
%     Added in 4.3.0, each read on the page named (2026-12-28):
%       "LRI-inorbit" the GRACE-FO LRI of the MAGIC study, L the separation:
%                   sqrt((L 1e-15/sqrt(f))^2 + (1e-12/f^2)^2), m/sqrt(Hz)
%                   (MAGIC CCN1 2023, Eq. 3, p. 142). The first term is the
%                   laser frequency noise seen in orbit at high frequency
%                   (Mueller et al. 2022, Eq. 69); below about 30 mHz the
%                   ranging signal hides the noise: a model there.
%       "NGGM"      the NGGM laser ranging of the same study, m/sqrt(Hz):
%                   L 2e-13 sqrt(1 + (10 mHz/f)^2) sqrt(1 + (1 mHz/f)^2)
%                   (Eq. 4, p. 142).
%       "NGGM-goal" its goal, 20e-9 m/sqrt(Hz) times the same shape, for
%                   every separation (Eq. 23-36, p. 238).
%       "NGGM-ACC"  the accelerometers of NGGM, 1e-11 sqrt((1e-3/f)^2 /
%                   ((1e-5/f)^2 + 1) + 1 + (f/0.1)^4) (Eq. 2, p. 142;
%                   Heller-Kaikov et al. 2023, Eq. 2): the DIFFERENCE of
%                   the two satellites along the line of sight
%                   (info.perPair is true). One accelerometer of two alike
%                   and independent ones has 1/sqrt(2) of it.
%       "ACC-2007", "ACC-2014"  the effective error of GRACE's
%                   accelerometer data found in orbit from transplant
%                   residuals, 1.3e-10/sqrt(f) and 4.7e-10/sqrt(f), below
%                   10 mHz (Murboeck et al. 2023, p. 3).
%       "H-STAR"    an improved electrostatic accelerometer, 2.4e-13
%                   f^(-1/4) + 1e-18/f^2 + 8e-11 f^2 (Zingerle et al. 2024,
%                   Eq. 3, p. 3).
%       "S-GRS", "S-GRS-drag"  the simplified gravitational reference
%                   sensor with its sensing noise, drag compensated at 350
%                   km, 3e-8 f^2 + 4e-13 sqrt(1 + 7e-4/f + (3e-4/f)^2), and
%                   not compensated at 500 km, 3e-8 f^2 + 5e-13 sqrt(1 +
%                   f^(-2/3)) (Zingerle et al. 2024, Eqs. 1 and 2, p. 2 and
%                   3, after Davila Alvarez et al. 2022). Predicted.
%       "ACC-low"   a low-grade accelerometer of small satellites, 1e-8
%                   sqrt(1 + 1e-3/f) (Zhang et al. 2025, Eq. 13, p. 5807,
%                   the better of its two cases).
%       "SCA1B"     the pointing angles of GRACE-FO's SCA1B, 2e-4 /
%                   (1 + f/1 mHz) rad/sqrt(Hz), about any axis (Wang et al.
%                   2024, Eq. 38): from its difference to the steering
%                   mirror, below 50 mHz.
%       "clock"     the time tags after the GNSS clock solution, (1.5e-3
%                   f^-0.5 + 1e-5 f^-1.25) / c s/sqrt(Hz), "an educated
%                   guess" of Mueller et al. 2022 (Eq. 60).
%     Sources that do not say so are taken as one-sided.
%     Derivative n multiplies by (2 pi f)^n: range to range rate (1) and
%     range acceleration (2), the ASD of the n-th time derivative of a
%     stationary process.
%
%     These are models and a requirement, not measurements. For scale:
%     the in-orbit LRI reached about 1 nm/sqrt(Hz) above 100 mHz (Abich et
%     al. 2019, abstract), well below its requirement. The KBR-LRI
%     residuals show a KBR white-noise level of about 0.6 um/sqrt(Hz)
%     (Mueller et al. 2022, sect. 6.3), below the model's 1 um/sqrt(Hz).
%
%   INPUTS
%     model  (1,1) string   -    One of the names above.
%     f      (:,:) double   Hz   Frequencies, > 0; any shape.
%
%   OPTIONS
%     Axis        (1,1) string   [none]  "x", "y" or "z"; required for
%                                        "ACC", refused otherwise.
%     Derivative  (1,1) double   [0]     Order n of the time derivative,
%                                        0, 1 or 2.
%     Separation_m (1,1) double  [none]  Distance L of the satellites;
%                                        required for "LRI-inorbit" and
%                                        "NGGM", refused otherwise.
%
%   OUTPUTS
%     asd   (size f) double   unit/sqrt(Hz)   The ASD at f.
%     info  (1,1) struct      -               Fields: model, axis,
%                                             quantity (e.g. "range
%                                             rate"), unit (string, per
%                                             sqrt(Hz)), status
%                                             ("requirement", "simulation
%                                             model", "measured" or
%                                             "prediction"), perPair
%                                             logical (true: both
%                                             satellites together), band
%                                             (1,2) Hz where the source
%                                             states the formula
%                                             (NaN: no limit), inBand
%                                             (size f) logical, source
%                                             (citation with page and
%                                             equation).
%
%   ACCURACY
%     Exact evaluation of the printed formulas. TestNoiseReference pins
%     each at its corner frequencies, where the printed constants give
%     closed forms (e.g. KBR at 1.8 mHz is sqrt(2) um/sqrt(Hz)), to 1e-15
%     relative. The formulas themselves carry no stated uncertainty.
%
%   ERRORS
%     Input:
%       timeSeriesPreparation:noiseReference:unknownModel - model is not
%           one of those named above.
%       timeSeriesPreparation:noiseReference:axis - "ACC" without Axis, or
%           Axis given for another model.
%       timeSeriesPreparation:noiseReference:separation - "LRI-inorbit" or
%           "NGGM" without Separation_m, or Separation_m for another model.
%       Options outside their domain are refused by the arguments block
%           with a MATLAB: identifier.
%
%   EXAMPLE
%     % The LRI requirement and the KBR model from 1 to 100 mHz.
%     f = logspace(-3, -1, 50)';
%     lri = timeSeriesPreparation.noiseReference("LRI", f);
%     [kbr, info] = timeSeriesPreparation.noiseReference("KBR", f);
%
%   LIMITATIONS
%     Outside info.band the formulas are evaluated as printed; the source
%     does not state them there (info.inBand is false). "KBR" and
%     "LRI-laser" hold for a separation of 238 km; the other separations
%     are not modelled. The requirement is an upper bound on the noise,
%     not a model of it. GRACE's own ranging and star cameras are not
%     covered. No published formula was found for GRACE-C's instruments,
%     for the actual pointing of the satellites or for a star camera per
%     head and axis. "clock" is not to be added to "KBR", which holds
%     oscillator noise already.
%
%   REFERENCES
%     Abich, K. et al. (2019). In-orbit performance of the GRACE Follow-on
%     Laser Ranging Interferometer. Phys. Rev. Lett. 123, 031101,
%     doi:10.1103/PhysRevLett.123.031101 (read: arXiv:1907.00104v1, p. 4).
%     Darbeheshti, N., Wegener, H., Mueller, V., Naeimi, M., Heinzel, G.,
%     Hewitson, M. (2017). Instrument data simulations for GRACE
%     Follow-on: observation and noise models. Earth Syst. Sci. Data 9,
%     833-848, doi:10.5194/essd-9-833-2017 (Eqs. 9, 15, 21). Kim, J.
%     (2000). Simulation study of a low-low satellite-to-satellite
%     tracking mission. PhD thesis, University of Texas at Austin (the
%     origin of the ACC and KBR models, not read here). Mueller, V. et al.
%     (2022). Comparing GRACE-FO KBR and LRI ranging data with focus on
%     carrier frequency variations. Remote Sens. 14, 4335,
%     doi:10.3390/rs14174335 (read: arXiv:2205.08862v1, sect. 6.3).
%     docs/dev/references/REFERENCES.md P-9, P-13, P-21 to P-28.
%     MAGIC CCN1 (2023). NGGM/MAGIC - Science Support Study During Phase A
%     - CCN1, Final Report, issue 1.0 (TU Munich for ESA). Heller-Kaikov,
%     B., Pail, R., Daras, I. (2023). Geophys. J. Int. 235, 718-735.
%     Murboeck, M. et al. (2023). GFZ Data Services,
%     doi:10.5880/nerograv.2023.001. Zingerle, P. et al. (2024). Earth
%     Space Sci. 11, e2024EA003630, doi:10.1029/2024EA003630. Davila Alvarez,
%     A. et al. (2022). arXiv:2107.08545. Zhang et al. (2025). Adv. Space
%     Res. 76, 5797-5813. Wang et al. (2024). Remote Sens. 16, 862,
%     doi:10.3390/rs16050862.
%
%   See also timeSeriesPreparation.noise, timeSeriesPreparation.spectral.spec2acv, timeSeriesPreparation.crnKernel.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.3.1 | 2026-12-28 21:40 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    arguments
        model (1,1) string
        f double {mustBePositive, mustBeFinite}
    end
    arguments (Repeating)
        varargin
    end
    options = timeSeriesPreparation.internal.optionsEntry( ...
        "noiseReference", string.empty, varargin);
    darbeheshti = "Darbeheshti et al. (2017), Earth Syst. Sci. Data 9, 833-848";
    zingerle = "Zingerle et al. (2024), Earth Space Sci. 11, e2024EA003630";
    magic = "MAGIC CCN1 Final Report (2023)";
    laser = @(f) sqrt(1 + (10e-3 ./ f).^2) .* sqrt(1 + (1e-3 ./ f).^2);
    hasAxis = ~isempty(options.Axis);
    L = options.Separation_m;
    if isempty(L) == any(model == ["LRI-inorbit" "NGGM"])
        error("timeSeriesPreparation:noiseReference:separation", ...
            "Separation_m belongs to ""LRI-inorbit"" and ""NGGM"", and both need it.");
    end
    perPair = false;
    switch model
        case "LRI"
            asd = 80e-9 * sqrt(1 + (3e-3 ./ f).^2) .* sqrt(1 + (10e-3 ./ f).^2);
            status = "requirement";
            band = [2e-3 100e-3];
            base = "range";
            source = "Abich et al. (2019), Phys. Rev. Lett. 123, 031101, p. 4 (arXiv:1907.00104v1)";
        case "LRI-laser"
            asd = 5e-9 * sqrt(1 + (0.0182 ./ f).^2);
            status = "simulation model";
            band = [1e-4 1e-1];
            base = "range";
            source = darbeheshti + ", Eq. 21, p. 841 (separation 238 km)";
        case "KBR"
            asd = 1e-6 * sqrt(1 + (0.0018 ./ f).^4);
            status = "simulation model";
            band = [1e-5 1e-1];
            base = "range";
            source = darbeheshti + ", Eq. 15, p. 839 (separation 238 km, after Kim 2000)";
        case "ACC"
            if ~hasAxis || ~any(options.Axis == ["x" "y" "z"])
                error("timeSeriesPreparation:noiseReference:axis", ...
                    "Model ""ACC"" needs Axis ""x"", ""y"" or ""z"".");
            end
            if options.Axis == "y"
                asd = 1e-9 * sqrt(1 + 0.1 ./ f);
            else
                asd = 1e-10 * sqrt(1 + 0.005 ./ f);
            end
            status = "simulation model";
            band = [1e-5 1e-1];
            base = "acceleration";
            source = darbeheshti + ", Eq. 9, p. 838 (after Kim 2000)";
        case "LRI-inorbit"
            asd = sqrt((L * 1e-15 ./ sqrt(f)).^2 + (1e-12 ./ f.^2).^2);
            [status, band, base] = deal("simulation model", [1e-5 1e-1], "range");
            source = magic + ", Eq. 3, p. 142";
        case "NGGM"
            asd = L * 2e-13 * laser(f);
            [status, band, base] = deal("simulation model", [1e-5 1e-1], "range");
            source = magic + ", Eq. 4, p. 142";
        case "NGGM-goal"
            asd = 20e-9 * laser(f);
            [status, band, base] = deal("requirement", [1.8e-4 1e-1], "range");
            source = magic + ", Eq. 23-36, p. 238";
        case "NGGM-ACC"
            asd = 1e-11 * sqrt((1e-3 ./ f).^2 ./ ((1e-5 ./ f).^2 + 1) + 1 + (f / 0.1).^4);
            [status, band, base] = deal("simulation model", [1e-5 1e-1], "acceleration");
            perPair = true;
            source = magic + ", Eq. 2, p. 142; Heller-Kaikov et al. (2023), Eq. 2";
        case {"ACC-2007", "ACC-2014"}
            level = [1.3e-10 4.7e-10];
            asd = level(1 + (model == "ACC-2014")) ./ sqrt(f);
            [status, band, base] = deal("measured", [NaN 1e-2], "acceleration");
            source = "Murboeck et al. (2023), doi:10.5880/nerograv.2023.001, p. 3";
        case "H-STAR"
            asd = 2.4e-13 * f.^(-1/4) + 1e-18 ./ f.^2 + 8e-11 * f.^2;
            [status, band, base] = deal("simulation model", [NaN NaN], "acceleration");
            source = zingerle + ", Eq. 3, p. 3";
        case "S-GRS"
            asd = 3e-8 * f.^2 + 4e-13 * sqrt(1 + 7e-4 ./ f + (3e-4 ./ f).^2);
            [status, band, base] = deal("prediction", [NaN NaN], "acceleration");
            source = zingerle + ", Eq. 1, p. 2 (350 km)";
        case "S-GRS-drag"
            asd = 3e-8 * f.^2 + 5e-13 * sqrt(1 + f.^(-2/3));
            [status, band, base] = deal("prediction", [NaN NaN], "acceleration");
            source = zingerle + ", Eq. 2, p. 3 (500 km)";
        case "ACC-low"
            asd = 1e-8 * sqrt(1 + 1e-3 ./ f);
            [status, band, base] = deal("simulation model", [NaN NaN], "acceleration");
            source = "Zhang et al. (2025), Adv. Space Res. 76, 5797-5813, Eq. 13, p. 5807";
        case "SCA1B"
            asd = 2e-4 ./ (1 + f / 1e-3);
            [status, band, base] = deal("measured", [NaN 50e-3], "angle");
            source = "Wang et al. (2024), Remote Sens. 16, 862, Eq. 38";
        case "clock"
            asd = (1.5e-3 ./ sqrt(f) + 1e-5 ./ f.^1.25) / 299792458;
            [status, band, base] = deal("simulation model", [1e-4 5e-2], "time");
            source = "Mueller et al. (2022), Remote Sens. 14, 4335, Eq. 60";
        otherwise
            error("timeSeriesPreparation:noiseReference:unknownModel", ...
                "Unknown model ""%s""; the help names them.", model);
    end
    if hasAxis && model ~= "ACC"
        error("timeSeriesPreparation:noiseReference:axis", ...
            "Axis applies to ""ACC"" only, not to ""%s"".", model);
    end

    n = options.Derivative;
    asd = asd .* (2 * pi * f).^n;
    switch base
        case "range"
            names = ["range" "range rate" "range acceleration"];
            units = ["m" "m/s" "m/s^2"];
        case "acceleration"
            names = ["acceleration" "jerk" "acceleration, second derivative"];
            units = ["m/s^2" "m/s^3" "m/s^4"];
        case "angle"
            names = ["angle" "angular rate" "angular acceleration"];
            units = ["rad" "rad/s" "rad/s^2"];
        case "time"
            names = ["time" "relative frequency" "relative frequency drift"];
            units = ["s" "s/s" "1/s"];
    end
    axisName = "";
    if hasAxis
        axisName = options.Axis;
    end
    info = struct("model", model, "axis", axisName, "quantity", names(n + 1), ...
        "unit", units(n + 1) + "/sqrt(Hz)", "status", status, "perPair", perPair, ...
        "band", band, "inBand", inBand(f, band), "source", source);
end

function in = inBand(f, band)
% Inside the band the source states; NaN: it states no limit at that end.
    band(isnan(band) & [true false]) = 0;
    band(isnan(band)) = Inf;
    in = f >= band(1) & f <= band(2);
end
