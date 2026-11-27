#include "include/SwissBridge.h"
#include "swephexp.h"
#include <math.h>

/* Historical future Delta T forecast, not a fitted offset.
 * Source: Astrodienst Swiss Ephemeris swephlib.c, deltat_aa(), commit
 * cb7971a07d166ff8768e22247f63568718f2cd66 (official repository).
 * https://github.com/aloistr/swisseph/blob/cb7971a07d166ff8768e22247f63568718f2cd66/swephlib.c
 * Source SHA-256:
 * af3bd16fb4213eae201c146f156df0cd6421b0cdecb20a9258cde4132393ac9f
 * Its table ends at fractional year 2019 with 69.50 seconds; the future
 * branch blends to the Stephenson (1997) quadratic over the next century.
 * Earlier observational epochs deliberately retain the current Swiss model.
 * The source's tag labels and embedded version differ, hence the commit pin.
 */
double jy_historical_2019_forecast_seconds(double jd) {
    if (!isfinite(jd)) return NAN;
    double year = 2000.0 + (jd - 2451545.0) / 365.2425;
    if (year <= 2019.0) return NAN;
    double b = 0.01 * (year - 1820.0);
    double seconds = -20.0 + 31.0 * b * b;
    if (year <= 2119.0) {
        double b2 = 0.01 * (2019.0 - 1820.0);
        double at_table_end = -20.0 + 31.0 * b2 * b2;
        seconds += (at_table_end - 69.50) * (year - 2119.0) * 0.01;
    }
    return seconds;
}


/* Historical annual Delta T data (1620..2019), Swiss Ephemeris 2.00.00.
 * Values are numerical observations/predictions, not fitted to this app.
 * Published compatibility description and data provenance:
 * https://github.com/rhuan28/ganaka/blob/08589fa0c0b2b75bb4c99303016f1c651f610035/docs/spec/delta-t.md
 * Swiss Ephemeris source is already bundled with its license in this package.
 * This interpolation is an independent finite-difference implementation of
 * the standard Bessel polynomial, including the old table-edge convention.
 */
static const double pl2000_delta_t_table[] = {
    124, 119, 115, 110, 106, 102, 98, 95, 91, 88, /* 1620 */
    85, 82, 79, 77, 74, 72, 70, 67, 65, 63, /* 1630 */
    62, 60, 58, 57, 55, 54, 53, 51, 50, 49, /* 1640 */
    48, 47, 46, 45, 44, 43, 42, 41, 40, 38, /* 1650 */
    37, 36, 35, 34, 33, 32, 31, 30, 28, 27, /* 1660 */
    26, 25, 24, 23, 22, 21, 20, 19, 18, 17, /* 1670 */
    16, 15, 14, 14, 13, 12, 12, 11, 11, 10, /* 1680 */
    10, 10, 9, 9, 9, 9, 9, 9, 9, 9, /* 1690 */
    9, 9, 9, 9, 9, 9, 9, 9, 10, 10, /* 1700 */
    10, 10, 10, 10, 10, 10, 10, 11, 11, 11, /* 1710 */
    11, 11, 11, 11, 11, 11, 11, 11, 11, 11, /* 1720 */
    11, 11, 11, 11, 12, 12, 12, 12, 12, 12, /* 1730 */
    12, 12, 12, 12, 13, 13, 13, 13, 13, 13, /* 1740 */
    13, 14, 14, 14, 14, 14, 14, 14, 15, 15, /* 1750 */
    15, 15, 15, 15, 15, 16, 16, 16, 16, 16, /* 1760 */
    16, 16, 16, 16, 16, 17, 17, 17, 17, 17, /* 1770 */
    17, 17, 17, 17, 17, 17, 17, 17, 17, 17, /* 1780 */
    17, 17, 16, 16, 16, 16, 15, 15, 14, 14, /* 1790 */
    13.7, 13.4, 13.1, 12.9, 12.7, 12.6, 12.5, 12.5, 12.5, 12.5, /* 1800 */
    12.5, 12.5, 12.5, 12.5, 12.5, 12.5, 12.5, 12.4, 12.3, 12.2, /* 1810 */
    12, 11.7, 11.4, 11.1, 10.6, 10.2, 9.6, 9.1, 8.6, 8, /* 1820 */
    7.5, 7, 6.6, 6.3, 6, 5.8, 5.7, 5.6, 5.6, 5.6, /* 1830 */
    5.7, 5.8, 5.9, 6.1, 6.2, 6.3, 6.5, 6.6, 6.8, 6.9, /* 1840 */
    7.1, 7.2, 7.3, 7.4, 7.5, 7.6, 7.7, 7.7, 7.8, 7.8, /* 1850 */
    7.88, 7.82, 7.54, 6.97, 6.4, 6.02, 5.41, 4.1, 2.92, 1.82, /* 1860 */
    1.61, 0.1, -1.02, -1.28, -2.69, -3.24, -3.64, -4.54, -4.71, -5.11, /* 1870 */
    -5.4, -5.42, -5.2, -5.46, -5.46, -5.79, -5.63, -5.64, -5.8, -5.66, /* 1880 */
    -5.87, -6.01, -6.19, -6.64, -6.44, -6.47, -6.09, -5.76, -4.66, -3.74, /* 1890 */
    -2.72, -1.54, -0.02, 1.24, 2.64, 3.86, 5.37, 6.14, 7.75, 9.13, /* 1900 */
    10.46, 11.53, 13.36, 14.65, 16.01, 17.2, 18.24, 19.06, 20.25, 20.95, /* 1910 */
    21.16, 22.25, 22.41, 23.03, 23.49, 23.62, 23.86, 24.49, 24.34, 24.08, /* 1920 */
    24.02, 24, 23.87, 23.95, 23.86, 23.93, 23.73, 23.92, 23.96, 24.02, /* 1930 */
    24.33, 24.83, 25.3, 25.7, 26.24, 26.77, 27.28, 27.78, 28.25, 28.71, /* 1940 */
    29.15, 29.57, 29.97, 30.36, 30.72, 31.07, 31.35, 31.68, 32.18, 32.68, /* 1950 */
    33.15, 33.59, 34, 34.47, 35.03, 35.73, 36.54, 37.43, 38.29, 39.2, /* 1960 */
    40.18, 41.17, 42.23, 43.37, 44.49, 45.48, 46.46, 47.52, 48.53, 49.59, /* 1970 */
    50.54, 51.38, 52.17, 52.96, 53.79, 54.34, 54.87, 55.32, 55.82, 56.3, /* 1980 */
    56.86, 57.57, 58.31, 59.12, 59.98, 60.78, 61.63, 62.3, 62.97, 63.47, /* 1990 */
    63.83, 64.09, 64.3, 64.47, 64.57, 64.69, 64.85, 65.15, 65.46, 65.78, /* 2000 */
    66.07, 66.32, 66.6, 66.907, 67.267, 67.9, 68.4, 69, 69.5, 70, /* 2010 */
};

/* A missing first difference contributes zero at the historical table edge. */
static double pl2000_difference(int index, int order) {
    const int count = (int)(sizeof(pl2000_delta_t_table) / sizeof(double));
    if (order == 1) {
        if (index < 0 || index + 1 >= count) return 0.0;
        return pl2000_delta_t_table[index + 1] - pl2000_delta_t_table[index];
    }
    return pl2000_difference(index + 1, order - 1) - pl2000_difference(index, order - 1);
}

double jy_parashara_light_2000_delta_t_seconds(double jd) {
    if (!isfinite(jd)) return NAN;
    const double year = 2000.0 + (jd - 2451545.0) / 365.2425;
    if (!isfinite(year) || year < 1620.0) return NAN;
    if (year > 2019.0) {
        const double b = (year - 1820.0) / 100.0;
        double result = -20.0 + 31.0 * b * b;
        if (year <= 2119.0) {
            const double end_b = (2019.0 - 1820.0) / 100.0;
            result += (-20.0 + 31.0 * end_b * end_b - 70.00) * (year - 2119.0) / 100.0;
        }
        return result;
    }
    const int count = (int)(sizeof(pl2000_delta_t_table) / sizeof(double));
    const int index = (int)floor(year) - 1620;
    const double phase = year - floor(year);
    double result = pl2000_delta_t_table[index];
    if (index + 1 < count) {
        result += phase * pl2000_difference(index, 1);
        if (index >= 1 && index + 2 < count) {
            const double pair = phase * (phase - 1.0);
            result += pair / 4.0 * (pl2000_difference(index - 1, 2) + pl2000_difference(index, 2));
            result += pair * (phase - 0.5) / 6.0 * pl2000_difference(index - 1, 3);
            if (index >= 2 && index + 3 <= count) {
                result += pair * (phase + 1.0) * (phase - 2.0) / 48.0
                    * (pl2000_difference(index - 2, 4) + pl2000_difference(index - 1, 4));
            }
        }
    }
    if (year < 1955.0) result -= 0.000091 * (-25.82 + 26.0) * (year - 1955.0) * (year - 1955.0);
    return result;
}

int jy_set_time_convention(double jd, int historical_forecast) {
    /* Reset on every call so an alternate forecast cannot leak into the
     * current model or an earlier observational epoch. The Swift caller owns
     * the process-wide ephemeris lock for this and the dependent calculation. */
    swe_set_delta_t_userdef(SE_DELTAT_AUTOMATIC);
    if (!isfinite(jd) || (historical_forecast != 0 && historical_forecast != 1 && historical_forecast != 2)) return -1;
    if (historical_forecast == 2) {
        double seconds = jy_parashara_light_2000_delta_t_seconds(jd);
        if (!isfinite(seconds)) return -1;
        swe_set_delta_t_userdef(seconds / 86400.0);
    } else if (historical_forecast == 1) {
        double year = 2000.0 + (jd - 2451545.0) / 365.2425;
        if (year > 2019.0) {
            double seconds = jy_historical_2019_forecast_seconds(jd);
            if (!isfinite(seconds)) return -1;
            swe_set_delta_t_userdef(seconds / 86400.0);
        }
    }
    return 0;
}
