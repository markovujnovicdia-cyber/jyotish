#include "include/SwissBridge.h"
#include "swephexp.h"
#include <stdlib.h>
#include <string.h>
#include <math.h>

int jy_equation_time(double jd, double *days, char *error) {
    return swe_time_equ(jd, days, error);
}
int jy_motion_input(double jd, int body, double *mean, double *actual, char *error) {
    // Both angles must use the orbital elements' J2000 ecliptic.
    double orbital[50], position[6];
    double tt = jd + swe_deltat_ex(jd, SEFLG_SWIEPH, error);
    int flags = SEFLG_SWIEPH | SEFLG_J2000 | SEFLG_TRUEPOS | SEFLG_NONUT;
    int status = swe_calc(tt, body, flags, position, error);
    if (status < 0 || !(status & SEFLG_SWIEPH) ||
        swe_get_orbital_elements(tt, body == SE_SUN ? SE_EARTH : body,
            SEFLG_SWIEPH | SEFLG_HELCTR | SEFLG_J2000, orbital, error) < 0) return -1;
    *mean = swe_degnorm(orbital[9] + (body == SE_SUN ? 180 : 0));
    *actual = position[0];
    return 0;
}
int jy_max_path_bytes(void) {
    /* Match swe_set_ephe_path's actual bound, including filename allowance. */
    return AS_MAXCH - 1 - 13;
}
int jy_set_path(const char *path) {
    const char *override = getenv("SE_EPHE_PATH");
    if (path == NULL || *path == '\0' || strlen(path) > (size_t)jy_max_path_bytes()) return -1;
    /* Do not silently let a developer environment override the bundled data. */
    if (override != NULL && *override != '\0' &&
        strlen(override) <= (size_t)jy_max_path_bytes() && strcmp(override, path) != 0) return -2;
    swe_set_delta_t_userdef(SE_DELTAT_AUTOMATIC);
    swe_set_ephe_path(path);
    swe_set_sid_mode(SE_SIDM_LAHIRI, 0, 0);
    return 0;
}
const char *jy_version(void) {
    static char version[256];
    return swe_version(version);
}
int jy_calc(double jd, int body, double *values, char *error) {
    return swe_calc_ut(jd, body, SEFLG_SIDEREAL | SEFLG_SWIEPH | SEFLG_SPEED, values, error);
}
int jy_mean_lahiri_ayanamsha(double jd, double *result, char *error) {
    if (!isfinite(jd) || result == NULL) {
        strcpy(error, "Invalid input for mean Lahiri ayanamsha");
        return -1;
    }
    int status = swe_get_ayanamsa_ex_ut(jd, SEFLG_SWIEPH | SEFLG_NONUT, result, error);
    if (status < 0) return status;
    if (!(status & SEFLG_SWIEPH) || !isfinite(*result)) {
        strcpy(error, "Swiss mean Lahiri ayanamsha is unavailable");
        return -1;
    }
    return status;
}
int jy_calc_tropical(double jd, int body, double *values, char *error) {
    return swe_calc_ut(jd, body, SEFLG_SWIEPH | SEFLG_SPEED, values, error);
}
int jy_ascendant(double jd, double latitude, double longitude, double *ascendant) {
    double cusps[13], ascmc[10];
    int result = swe_houses_ex(jd, SEFLG_SIDEREAL | SEFLG_SWIEPH | SEFLG_SPEED,
                               latitude, longitude, 'W', cusps, ascmc);
    *ascendant = ascmc[0];
    return result;
}
int jy_sripati_cusps(double jd, double latitude, double longitude, double *output) {
    double cusps[13], ascmc[10];
    if (!isfinite(jd) || !isfinite(latitude) || !isfinite(longitude) || output == NULL)
        return -1;
    int result = swe_houses_ex(jd, SEFLG_SIDEREAL,
                               latitude, longitude, 'O', cusps, ascmc);
    if (result < 0) return result;
    for (int index = 0; index < 12; index++) {
        if (!isfinite(cusps[index + 1])) return -1;
        output[index] = swe_degnorm(cusps[index + 1]);
    }
    return result;
}
int jy_daytime(double jd, double latitude, double longitude, double *altitude, char *error) {
    double solar[6], geographic[3] = {longitude, latitude, 0}, horizontal[3];
    int result = swe_calc_ut(jd, SE_SUN, SEFLG_SWIEPH | SEFLG_SPEED, solar, error);
    if (result < 0) return result;
    swe_azalt(jd, SE_ECL2HOR, geographic, 0, 15, solar, horizontal);
    *altitude = horizontal[1];
    return result;
}
int jy_rise_set(double jd, double latitude, double longitude, int is_rise, double *result, char *error) {
    double geographic[3] = {longitude, latitude, 0}, times[10];
    int status = swe_rise_trans(jd, SE_SUN, NULL, SEFLG_SWIEPH,
                                is_rise ? SE_CALC_RISE : SE_CALC_SET,
                                geographic, 0, 0, times, error);
    *result = times[0];
    return status;
}
