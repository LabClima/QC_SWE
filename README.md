# QCswe

`QCswe` is a MATLAB function for applying quality control (QC) to daily
snow water equivalent (SWE) time series derived from Cosmic-Ray Neutron
Sensing (CRNS) measurements. The procedure was developed for the CRITSWE
dataset.

## Reference for the QC procedure

Further details on the QC procedure and the rationale for its thresholds
may be found in:

Gallarate et al., **"CRITSWE, a quality-controlled snow water equivalent
dataset from the cosmic rays network of the Italian Alps."** *Geoscience
Data Journal* (under review; DOI pending).

## Requirements

-   MATLAB.
-   An input `timetable` containing the daily aggregated variables
    listed below.

## Input data

The input timetable must contain these variables, using the following
exact names:

  -----------------------------------------------------------------------
  Variable                            Description
  ----------------------------------- -----------------------------------
  `HS_AWS`                            Snow depth measured by an automated
                                      weather station (AWS).

  `Nr`                                Normalised neutron counts.

  `SWE`                               Snow water equivalent from the CRNS
                                      probe.

  `StDev`                             Standard deviation of SWE.

  `MaxErr`                            Maximum error of SWE.
  -----------------------------------------------------------------------

The function uses `SWE`, `HS_AWS`, and either `StDev` or `MaxErr`
depending on the selected `err_type`. `Nr` is part of the documented
input naming convention but is not currently used by the QC
calculations.

## Usage

``` matlab
QCseries = QCswe(TT, min_SWE, max_SWE, min_rho, max_rho, max_freshrho, err_type);
```

### Arguments

  -----------------------------------------------------------------------
  Argument                            Description
  ----------------------------------- -----------------------------------
  `TT`                                Input timetable with daily
                                      aggregated data and the required
                                      variables.

  `min_SWE`                           Lower acceptable SWE threshold.

  `max_SWE`                           Upper acceptable SWE threshold.

  `min_rho`                           Lower acceptable snow-density
                                      threshold.

  `max_rho`                           Upper acceptable snow-density
                                      threshold.

  `max_freshrho`                      Upper acceptable fresh-snow-density
                                      threshold.

  `err_type`                          Selects the SWE uncertainty
                                      measure: `"StDev"` or `"MaxErr"`.
                                      Any other value selects
                                      calculations based on SWE without
                                      an uncertainty range.
  -----------------------------------------------------------------------

### Thresholds used for CRITSWE

The thresholds adopted for the CRITSWE dataset are:

  Parameter              Value
  ---------------- -----------
  `min_SWE`                  0
  `max_SWE`               3000
  `min_rho`                 50
  `max_rho`                800
  `max_freshrho`           250
  `err_type`         `"StDev"`

Example:

``` matlab
QCseries = QCswe(TT, 0, 3000, 50, 800, 250, "StDev");
```

## Quality-control procedure

The function copies the input timetable, changes its row-dimension name
to `Day`, and rounds `SWE`, `StDev`, `MaxErr`, and `HS_AWS` to the
nearest integer. It then assigns a QC flag to each record.

  -----------------------------------------------------------------------
                                      Flag Meaning
  ---------------------------------------- ------------------------------
                                       `0` Record passed the implemented
                                           QC checks.

                                       `1` SWE is outside the specified
                                           `[min_SWE, max_SWE]` range.

                                       `2` AWS snow depth is missing or
                                           is less than or equal to zero.

                                       `3` Snow density is outside the
                                           specified `[min_rho, max_rho]`
                                           range.

                                       `4` SWE and snow-depth variations
                                           are incongruent.

                                       `5` Estimated fresh-snow density
                                           is outside the specified
                                           `[min_rho, max_freshrho]`
                                           range.

                                       `6` High internal variability of
                                           hourly SWE data, according to
                                           the selected uncertainty
                                           measure. This check overrides
                                           any previous flag.

                                     `NaN` SWE is missing.
  -----------------------------------------------------------------------

### Density checks

Snow density is calculated using SWE divided by snow depth converted
from centimetres to metres. When `err_type` is `"StDev"` or `"MaxErr"`,
the function calculates lower and upper density bounds using the
corresponding uncertainty measure and flags records if the lower bound
is below `min_rho` or the upper bound is above `max_rho`. For other
`err_type` values, it checks the density calculated directly from SWE.

### Variation and fresh-snow checks

For records that have passed the preceding checks, the function compares
SWE and snow-depth changes with the preceding good record when the
separation between their indices is less than five. It flags incongruent
changes (flag `4`) and then evaluates fresh-snow density for records
associated with an increase in snow depth of at least 5 cm (flag `5`
when outside the specified density limits).

### Internal-variability check

When `err_type` is `"StDev"`, flag `6` is assigned if `StDev` is greater
than 10 and greater than 12.5% of the absolute SWE value. When
`err_type` is `"MaxErr"`, the same test is applied to `MaxErr`. This
check is applied last and overrides earlier flags.

## Output

The function returns a timetable, `QCseries`, containing the input
variables, rounded as described above, and an additional `flag`
variable. The row-dimension name is set to `Day`.

Intermediate variables used during QC calculations (`rho`, `rhomin`,
`rhomax`, `deltaw`, `hsdelta`, and `delrho`) are removed before the
output is returned.

## Notes

-   A flag of `0` indicates that a record passed the checks implemented
    in this function; it should not be interpreted as a guarantee that
    the measurement is free of all uncertainty.
-   The function sets the flag to `NaN` when `SWE` is missing.
-   The QC thresholds and procedure are specific to the CRITSWE dataset.
    Consult the paper cited above for further scientific and
    methodological details.
