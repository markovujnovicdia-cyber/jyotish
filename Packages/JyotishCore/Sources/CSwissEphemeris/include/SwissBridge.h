#ifndef JY_SWISS_BRIDGE_H
#define JY_SWISS_BRIDGE_H
int jy_motion_input(double jd, int body, double *mean, double *actual, char *error);
int jy_equation_time(double jd, double *days, char *error);
int jy_max_path_bytes(void);
/* 0 success; -1 invalid/overlong path; -2 conflicting SE_EPHE_PATH override. */
int jy_set_path(const char *path);
const char *jy_version(void);
/* Mean Lahiri ayanamsha (without nutation), with checked Swiss backend. */
int jy_mean_lahiri_ayanamsha(double jd, double *result, char *error);
int jy_calc(double jd, int body, double *values, char *error);
/* Apparent geocentric tropical coordinates, SWIEPH|SPEED; values[0..5]. */
int jy_calc_tropical(double jd, int body, double *values, char *error);
int jy_ascendant(double jd, double latitude, double longitude, double *ascendant);
/* Twelve Sripati house midpoints, output[0] = house 1. No fallback on error. */
int jy_sripati_cusps(double jd, double latitude, double longitude, double *output);
int jy_daytime(double jd, double latitude, double longitude, double *altitude, char *error);
int jy_rise_set(double jd, double latitude, double longitude, int is_rise, double *result, char *error);
#endif
