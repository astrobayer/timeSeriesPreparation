# Is it noise? Reading residuals

A spectrum shows how much power a residual has at each frequency. It cannot show whether that power is
noise or an unmodelled signal, and the difference matters: noise averages out over a month, a signal
that repeats does not and biases the parameters. A stochastic model fitted to the spectrum can
therefore describe the residuals perfectly (variance factor 1) while the solution gets worse.

Four functions ask the questions a spectrum leaves open.

| Question | Function | Noise gives |
|---|---|---|
| In which band is the power? | `splitBands` | the noise model's share per band |
| Does it come back at the same place? | `repeatability` | share 0 |
| Do two instruments or satellites share it? | `crossCorrelation` | correlation 0 |
| Is it the signal I suspect? | `predictedShare` | share 0 or negative |

## The mathematics

**Bands.** With X the discrete Fourier transform of the series, its mean removed, band b is the inverse
transform of X where `edges(b) <= f < edges(b+1)`. The bands are orthogonal: the series is their sum
and the variance the sum of their variances.

**Repeatability.** The residual is `v = s(c) + e`, with s fixed in the coordinates c (argument of
latitude; or latitude, longitude and ascending/descending) and e noise. The days are dealt to two
halves; `m1` and `m2` are the bin means of the halves. Since the noise of different days is independent,

    E[m1 m2] = s_b^2,      share = sum_b n_b m1_b m2_b / sum_b n_b / mean(v^2).

The mean square of ONE map would contain the noise's variance / n as well; the product of two halves
does not. The null distribution flips the sign of whole days, which keeps the noise's colour.

**Cross-correlation.** The lag of the maximum tells where the error acts. For a satellite pair, lag 0
means at one time (reference frame, GNSS orbits), the flight time between them means at one place
(gravity field).

**Predicted share.** Fit the suspected shape to one half of the days, predict the other:
`1 - sum (y - y_predicted)^2 / sum y^2`. In-sample shares grow with every column, this one does not.

## Example: the kinematic positions of GRACE-FO, January 2020

Residuals of a monthly gravity field solution (26 days, positions weighted as white 35 mm noise).

| Test | GRACE-FO C, D | Reading |
|---|---|---|
| Correlation C with D at lag 0: cross-track, radial, along-track | 0.93, 0.56, 0.50 | shared errors, acting at one time |
| Repeats at the same place, cross-track | 38 %, 35 % | not noise |
| Repeats at the same place, radial | 16 %, 18 % | not noise |
| Constant offset and shift of the terrestrial origin, predicted share, cross-track | 36 %, 32 % | a third is a shift of some 3 mm, the same for both |

The KBR range-rate residuals of the same solution, by band:

| Band (mHz) | RMS (nm/s) | Repeats at the same place |
|---|---|---|
| 0 to 1.5 | 28.4 | 14.0 % |
| 1.5 to 3 | 20.8 | 1.7 % |
| 3 to 6 | 9.4 | 0.7 % |
| 6 to 17 | 6.0 | 0.0 % |
| 17 to 100 | 72.1 | 0.0 % |

Above 6 mHz the ranging residual is noise; below 1.5 mHz a part of it is not.

```matlab
% v (N,1) residual, lat, lon (deg), ascending (0 | 1), day (N,1), t (s), per satellite
place = timeSeriesPreparation.repeatability(v, [lat lon ascending], ...
    {-90:10:90, -180:15:180, [-0.5 0.5 1.5]}, day);
orbit = timeSeriesPreparation.repeatability(v, u, {0:5:360}, day);          % argument of latitude
pair  = timeSeriesPreparation.crossCorrelation(tC, vC, tD, vD, -300:30:300);
```

## What the tests cannot tell

- That a signal repeats does not say what it is. `predictedShare` tests one guess at a time.
- Parameters absorb part of every signal before it reaches the residual, so all shares are lower bounds.
- A signal that is not fixed in the chosen coordinates passes as noise.
