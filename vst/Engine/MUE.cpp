//
// Academic License - for use in teaching, academic research, and meeting
// course requirements at degree granting institutions only.  Not for
// government, commercial, or other organizational use.
//
// MUE.cpp
//
// Code generation for function 'MUE'
//

// Include files
#include "MUE.h"
#include "MUE_types.h"
#include "MUE_types1.h"
#include "MUE_types11.h"
#include "MUE_types2.h"
#include "rt_nonfinite.h"
#include "coder_array.h"
#include "coder_posix_time.h"
#include <algorithm>
#include <cmath>
#include <cstring>
#include <emmintrin.h>

// Type Definitions
struct e_struct_T {
  double xoverType;
  double xoverHz[2];
  double xoverRes[2];
  double weighting;
  double upwardRatio;
  double downwardRatio;
  double attackMs;
  double releaseMs;
  double floorDb;
  double thresholdDb[3];
  double bandGainDb[3];
  boolean_T mute[3];
  boolean_T saturationOn;
  boolean_T tempComp;
  boolean_T autoGainOn;
  boolean_T mlFloorOn;
  double outputGainDb;
};

struct f_struct_T {
  double thresholdDb;
  double slopeUp;
  double slopeDown;
  double kneeAboveDb;
  double kneeBelowDb;
};

namespace coder {
class datetime {
public:
  void init();
  creal_T data;
};

} // namespace coder

// Function Declarations
static void binary_expand_op(coder::array<double, 3U> &in1, int in2,
                             const double in4_data[], const int &in4_size,
                             const double in6_data[], const int &in6_size);

static void binary_expand_op_1(double in1_data[], int &in1_size,
                               const double in4_data[], const int &in4_size);

static void binary_expand_op_3(coder::array<double, 2U> &in1,
                               const coder::array<double, 2U> &in2, double in3);

static void binary_expand_op_4(double in1_data[], int &in1_size,
                               const double in3_data[], const int &in3_size);

static void binary_expand_op_6(coder::array<double, 2U> &in1,
                               const coder::array<double, 2U> &in2,
                               const double in3_data[], const int &in3_size);

static void binary_expand_op_7(double in1_data[], int &in1_size,
                               const double in2_data[], const int &in2_size);

namespace coder {
static void b_exp(double x_data[], const int &x_size);

static void b_log10(double x_data[], const int &x_size);

static double b_mod(double x);

static void b_tanh(array<double, 2U> &x);

static double c_mod(double x);

static int filter(double b[3], double a[3], const double x_data[], int x_size,
                  const double zi[2], double y_data[], double zf[2]);

static int filter(double b, const double a[2], const double x_data[],
                  int x_size, double zi, double y_data[], double &zf);

namespace internal {
namespace b_time {
static double getLocalTime(double &t_tm_sec, double &t_tm_min,
                           double &t_tm_hour, double &t_tm_mday,
                           double &t_tm_mon, double &t_tm_year,
                           boolean_T &t_tm_isdst);

}
} // namespace internal
namespace matlab {
namespace internal {
namespace coder {
namespace doubledouble {
static creal_T plus(const creal_T a, double b);

}
} // namespace coder
} // namespace internal
} // namespace matlab
} // namespace coder
static derivedAudioPlugin *getPluginInstance(MUEStackData *SD);

static void getPluginInstance_delete(MUEStackData *SD);

static void getPluginInstance_init(MUEStackData *SD);

static void getPluginInstance_new(MUEStackData *SD);

namespace mue {
static void b_applyAutoGain(MUEStackData *SD,
                            const coder::array<double, 2U> &in,
                            const coder::array<double, 2U> &processed,
                            b_struct_T &state, const double p_weightB[6],
                            const double p_weightA[6], double p_coeff,
                            coder::array<double, 2U> &out);

static void b_processFrame(MUEStackData *SD, const coder::array<double, 2U> &in,
                           c_struct_T &state, const e_struct_T &controls,
                           const d_struct_T &components,
                           coder::array<double, 2U> &out);

} // namespace mue
static double rt_powd_snf(double u0, double u1);

// Function Definitions
namespace coder {
void datetime::init()
{
  double b_second;
  double c_tm_hour;
  double c_tm_min;
  double c_tm_mon;
  double c_tm_year;
  double check;
  double fracSecs;
  double shi;
  boolean_T expl_temp;
  check = internal::b_time::getLocalTime(b_second, c_tm_min, c_tm_hour, shi,
                                         c_tm_mon, c_tm_year, expl_temp);
  fracSecs = check / 1.0E+6;
  check =
      (((((c_tm_year + c_tm_mon) + shi) + c_tm_hour) + c_tm_min) + b_second) +
      fracSecs;
  if ((!std::isinf(check)) && (!std::isnan(check))) {
    creal_T ahi;
    double wholeSecsFromMillis;
    if ((c_tm_mon < 1.0) || (c_tm_mon > 12.0)) {
      wholeSecsFromMillis = std::floor((c_tm_mon - 1.0) / 12.0);
      c_tm_year += wholeSecsFromMillis;
      c_tm_mon = ((c_tm_mon - 1.0) - wholeSecsFromMillis * 12.0) + 1.0;
    }
    if (c_tm_mon < 3.0) {
      c_tm_year--;
      c_tm_mon += 9.0;
    } else {
      c_tm_mon -= 3.0;
    }
    wholeSecsFromMillis =
        ((((((365.0 * c_tm_year + std::floor(c_tm_year / 4.0)) -
             std::floor(c_tm_year / 100.0)) +
            std::floor(c_tm_year / 400.0)) +
           std::floor((153.0 * c_tm_mon + 2.0) / 5.0)) +
          shi) +
         60.0) -
        719529.0;
    check = 1.34217729E+8 * wholeSecsFromMillis;
    check -= check - wholeSecsFromMillis;
    shi = wholeSecsFromMillis * 8.64E+7;
    check = (wholeSecsFromMillis - check) * 8.64E+7 + (check * 8.64E+7 - shi);
    if (std::isnan(check)) {
      check = 0.0;
    }
    if ((fracSecs < 0.0) || (fracSecs >= 1000.0)) {
      wholeSecsFromMillis = std::floor(fracSecs / 1000.0);
      b_second += wholeSecsFromMillis;
      fracSecs -= wholeSecsFromMillis * 1000.0;
    }
    ahi.re = shi;
    ahi.im = check;
    data = matlab::internal::coder::doubledouble::plus(
        matlab::internal::coder::doubledouble::plus(
            matlab::internal::coder::doubledouble::plus(
                ahi, (60.0 * c_tm_hour + c_tm_min) * 60000.0),
            b_second * 1000.0),
        fracSecs);
  } else {
    data.re = check;
    data.im = 0.0;
  }
}

} // namespace coder
static void binary_expand_op(coder::array<double, 3U> &in1, int in2,
                             const double in4_data[], const int &in4_size,
                             const double in6_data[], const int &in6_size)
{
  double b_in4_data[4096];
  int loop_ub;
  int stride_0_0;
  int stride_1_0;
  if (in6_size == 1) {
    loop_ub = in4_size;
  } else {
    loop_ub = in6_size;
  }
  stride_0_0 = (in4_size != 1);
  stride_1_0 = (in6_size != 1);
  for (int i{0}; i < loop_ub; i++) {
    b_in4_data[i] =
        in4_data[i * stride_0_0] * std::fmax(in6_data[i * stride_1_0], 0.0);
  }
  loop_ub = in1.size(0);
  for (int i{0}; i < loop_ub; i++) {
    in1[(i + in1.size(0) * in2) + in1.size(0) * 2] =
        -std::fmin(b_in4_data[i], 40.0);
  }
}

static void binary_expand_op_1(double in1_data[], int &in1_size,
                               const double in4_data[], const int &in4_size)
{
  double tmp_data[4096];
  int loop_ub;
  int stride_0_0;
  int stride_1_0;
  if (in1_size == 1) {
    loop_ub = in4_size;
  } else {
    loop_ub = in1_size;
  }
  stride_0_0 = (in4_size != 1);
  stride_1_0 = (in1_size != 1);
  for (int i{0}; i < loop_ub; i++) {
    tmp_data[i] =
        std::fmin(std::fmax(in4_data[i * stride_0_0] / 6.0 + 0.5, 0.0), 1.0) *
        in1_data[i * stride_1_0];
  }
  in1_size = loop_ub;
  if (loop_ub - 1 >= 0) {
    std::copy(&tmp_data[0], &tmp_data[loop_ub], &in1_data[0]);
  }
}

static void binary_expand_op_3(coder::array<double, 2U> &in1,
                               const coder::array<double, 2U> &in2, double in3)
{
  coder::array<double, 2U> b_in1;
  int loop_ub;
  int stride_0_0;
  int stride_1_0;
  if (in2.size(0) == 1) {
    loop_ub = in1.size(0);
  } else {
    loop_ub = in2.size(0);
  }
  b_in1.set_size(loop_ub, 2);
  stride_0_0 = (in1.size(0) != 1);
  stride_1_0 = (in2.size(0) != 1);
  for (int i{0}; i < 2; i++) {
    for (int i1{0}; i1 < loop_ub; i1++) {
      b_in1[i1 + b_in1.size(0) * i] =
          in1[i1 * stride_0_0 + in1.size(0) * i] +
          in2[i1 * stride_1_0 + in2.size(0) * i] * in3;
    }
  }
  in1.set_size(loop_ub, 2);
  for (int i{0}; i < 2; i++) {
    for (int i1{0}; i1 < loop_ub; i1++) {
      in1[i1 + in1.size(0) * i] = b_in1[i1 + b_in1.size(0) * i];
    }
  }
}

static void binary_expand_op_4(double in1_data[], int &in1_size,
                               const double in3_data[], const int &in3_size)
{
  double b_in1_data[4096];
  int loop_ub;
  int stride_0_0;
  int stride_1_0;
  if (in3_size == 1) {
    loop_ub = in1_size;
  } else {
    loop_ub = in3_size;
  }
  stride_0_0 = (in1_size != 1);
  stride_1_0 = (in3_size != 1);
  for (int i{0}; i < loop_ub; i++) {
    double varargin_1;
    varargin_1 = in3_data[i * stride_1_0];
    b_in1_data[i] = in1_data[i * stride_0_0] + varargin_1 * varargin_1 / 2.0;
  }
  in1_size = loop_ub;
  if (loop_ub - 1 >= 0) {
    std::copy(&b_in1_data[0], &b_in1_data[loop_ub], &in1_data[0]);
  }
}

static void binary_expand_op_6(coder::array<double, 2U> &in1,
                               const coder::array<double, 2U> &in2,
                               const double in3_data[], const int &in3_size)
{
  int in3_idx_0;
  int loop_ub;
  int stride_0_0;
  in3_idx_0 = in3_size;
  if (in3_idx_0 == 1) {
    loop_ub = in2.size(0);
  } else {
    loop_ub = in3_idx_0;
  }
  in1.set_size(loop_ub, 2);
  stride_0_0 = (in2.size(0) != 1);
  in3_idx_0 = (in3_idx_0 != 1);
  for (int i{0}; i < 2; i++) {
    for (int i1{0}; i1 < loop_ub; i1++) {
      in1[i1 + in1.size(0) * i] =
          in2[i1 * stride_0_0 + in2.size(0) * i] * in3_data[i1 * in3_idx_0];
    }
  }
}

static void binary_expand_op_7(double in1_data[], int &in1_size,
                               const double in2_data[], const int &in2_size)
{
  double b_in1_data[4096];
  int loop_ub;
  int stride_0_0;
  int stride_1_0;
  if (in2_size == 1) {
    loop_ub = in1_size;
  } else {
    loop_ub = in2_size;
  }
  stride_0_0 = (in1_size != 1);
  stride_1_0 = (in2_size != 1);
  for (int i{0}; i < loop_ub; i++) {
    b_in1_data[i] = (in1_data[i * stride_0_0] + 1.0E-9) /
                    (in2_data[i * stride_1_0] + 1.0E-9);
  }
  in1_size = loop_ub;
  if (loop_ub - 1 >= 0) {
    std::copy(&b_in1_data[0], &b_in1_data[loop_ub], &in1_data[0]);
  }
}

namespace coder {
static void b_exp(double x_data[], const int &x_size)
{
  int i;
  i = x_size;
  for (int k{0}; k < i; k++) {
    x_data[k] = std::exp(x_data[k]);
  }
}

static void b_log10(double x_data[], const int &x_size)
{
  int i;
  i = x_size;
  for (int k{0}; k < i; k++) {
    x_data[k] = std::log10(x_data[k]);
  }
}

static double b_mod(double x)
{
  double r;
  if (std::isnan(x) || std::isinf(x)) {
    r = rtNaN;
  } else {
    r = std::fmod(x, 2.147483646E+9);
    if (r == 0.0) {
      r = 0.0;
    } else if (r < 0.0) {
      r += 2.147483646E+9;
    }
  }
  return r;
}

static void b_tanh(array<double, 2U> &x)
{
  int i;
  i = x.size(0) << 1;
  for (int k{0}; k < i; k++) {
    x[k] = std::tanh(x[k]);
  }
}

static double c_mod(double x)
{
  double r;
  if (std::isnan(x) || std::isinf(x)) {
    r = rtNaN;
  } else {
    r = std::fmod(x, 2.147483647E+9);
    if (r == 0.0) {
      r = 0.0;
    } else if (r < 0.0) {
      r += 2.147483647E+9;
    }
  }
  return r;
}

static int filter(double b[3], double a[3], const double x_data[], int x_size,
                  const double zi[2], double y_data[], double zf[2])
{
  __m128d r;
  __m128d r1;
  int lb;
  int naxpy;
  int niccp;
  int vectorUB;
  int y_size;
  int y_tmp;
  if ((!std::isinf(a[0])) && (!std::isnan(a[0])) && (!(a[0] == 0.0)) &&
      (a[0] != 1.0)) {
    r = _mm_loadu_pd(&b[0]);
    r1 = _mm_set1_pd(a[0]);
    _mm_storeu_pd(&b[0], _mm_div_pd(r, r1));
    b[2] /= a[0];
    r = _mm_loadu_pd(&a[1]);
    _mm_storeu_pd(&a[1], _mm_div_pd(r, r1));
    a[0] = 1.0;
  }
  y_size = x_size;
  zf[0] = 0.0;
  zf[1] = 0.0;
  if (x_size < 2) {
    niccp = x_size - 1;
  } else {
    niccp = 1;
  }
  if (niccp >= 0) {
    std::copy(&zi[0], &zi[niccp + 1], &y_data[0]);
  }
  niccp += 2;
  if (niccp <= x_size) {
    std::memset(&y_data[niccp + -1], 0,
                static_cast<unsigned int>((x_size - niccp) + 1) *
                    sizeof(double));
  }
  for (int k{0}; k < x_size; k++) {
    double as;
    niccp = x_size - k;
    if (niccp <= 3) {
      naxpy = niccp;
    } else {
      naxpy = 3;
    }
    for (int j{0}; j < naxpy; j++) {
      y_tmp = k + j;
      y_data[y_tmp] += x_data[k] * b[j];
    }
    if (niccp - 1 < 2) {
      naxpy = niccp - 2;
    } else {
      naxpy = 1;
    }
    as = -y_data[k];
    for (int j{0}; j <= naxpy; j++) {
      niccp = (k + j) + 1;
      y_data[niccp] += as * a[j + 1];
    }
  }
  if (x_size < 2) {
    niccp = 2 - x_size;
    for (int j{0}; j < niccp; j++) {
      zf[j] = zi[j + x_size];
    }
  }
  if (x_size >= 3) {
    lb = x_size - 2;
  } else {
    lb = 0;
  }
  for (int j{lb}; j < x_size; j++) {
    niccp = x_size - j;
    naxpy = 3 - niccp;
    y_tmp = ((3 - niccp) / 2) << 1;
    vectorUB = y_tmp - 2;
    for (int k{0}; k <= vectorUB; k += 2) {
      r = _mm_loadu_pd(&b[niccp + k]);
      r1 = _mm_loadu_pd(&zf[k]);
      _mm_storeu_pd(&zf[k],
                    _mm_add_pd(r1, _mm_mul_pd(_mm_set1_pd(x_data[j]), r)));
    }
    for (int k{y_tmp}; k < naxpy; k++) {
      zf[k] += x_data[j] * b[niccp + k];
    }
  }
  for (int j{lb}; j < x_size; j++) {
    niccp = x_size - j;
    naxpy = 3 - niccp;
    y_tmp = ((3 - niccp) / 2) << 1;
    vectorUB = y_tmp - 2;
    for (int k{0}; k <= vectorUB; k += 2) {
      r = _mm_loadu_pd(&a[niccp + k]);
      r1 = _mm_loadu_pd(&zf[k]);
      _mm_storeu_pd(&zf[k],
                    _mm_add_pd(r1, _mm_mul_pd(_mm_set1_pd(-y_data[j]), r)));
    }
    for (int k{y_tmp}; k < naxpy; k++) {
      zf[k] += -y_data[j] * a[niccp + k];
    }
  }
  return y_size;
}

static int filter(double b, const double a[2], const double x_data[],
                  int x_size, double zi, double y_data[], double &zf)
{
  int lb;
  int naxpy;
  int niccp;
  int y_size;
  y_size = x_size;
  zf = 0.0;
  if (x_size < 1) {
    niccp = -1;
  } else {
    niccp = 0;
  }
  if (niccp >= 0) {
    y_data[0] = zi;
  }
  niccp += 2;
  if (niccp <= x_size) {
    std::memset(&y_data[niccp + -1], 0,
                static_cast<unsigned int>((x_size - niccp) + 1) *
                    sizeof(double));
  }
  for (int k{0}; k < x_size; k++) {
    double as;
    niccp = x_size - k;
    if (niccp <= 1) {
      naxpy = niccp;
    } else {
      naxpy = 1;
    }
    for (int j{0}; j < naxpy; j++) {
      y_data[k] += x_data[k] * b;
    }
    if (niccp - 2 < 0) {
      naxpy = niccp - 2;
    } else {
      naxpy = 0;
    }
    as = -y_data[k];
    for (int j{0}; j <= naxpy; j++) {
      y_data[k + 1] += as * a[1];
    }
  }
  if (x_size < 1) {
    zf = zi;
  }
  if (x_size >= 1) {
    lb = x_size;
  } else {
    lb = 0;
  }
  for (int j{lb}; j < x_size; j++) {
    naxpy = j - x_size;
    for (int k{0}; k <= naxpy; k++) {
      zf += x_data[j] * b;
    }
  }
  if (x_size >= 2) {
    lb = x_size - 1;
  } else {
    lb = 0;
  }
  for (int j{lb}; j < x_size; j++) {
    niccp = x_size - j;
    naxpy = 2 - niccp;
    for (int k{0}; k < naxpy; k++) {
      zf += -y_data[j] * a[niccp + k];
    }
  }
  return y_size;
}

namespace internal {
namespace b_time {
static double getLocalTime(double &t_tm_sec, double &t_tm_min,
                           double &t_tm_hour, double &t_tm_mday,
                           double &t_tm_mon, double &t_tm_year,
                           boolean_T &t_tm_isdst)
{
  coderTm structTm;
  double t_tm_nsec;
  coderLocalTime(&structTm);
  t_tm_nsec = (double)structTm.tm_nsec;
  t_tm_sec = structTm.tm_sec;
  t_tm_min = structTm.tm_min;
  t_tm_hour = structTm.tm_hour;
  t_tm_mday = structTm.tm_mday;
  t_tm_mon = structTm.tm_mon;
  t_tm_year = structTm.tm_year;
  t_tm_isdst = (structTm.tm_isdst != 0);
  return t_tm_nsec;
}

} // namespace b_time
} // namespace internal
namespace matlab {
namespace internal {
namespace coder {
namespace doubledouble {
static creal_T plus(const creal_T a, double b)
{
  creal_T c;
  double ahi;
  double b_slo;
  double bb;
  double shi;
  double slo;
  shi = a.re + b;
  bb = shi - a.re;
  slo = (a.re - (shi - bb)) + (b - bb);
  if (std::isnan(slo)) {
    slo = 0.0;
  }
  bb = a.im - a.im;
  b_slo = (a.im - (a.im - bb)) + (0.0 - bb);
  if (std::isnan(b_slo)) {
    b_slo = 0.0;
  }
  ahi = shi;
  if (a.im != 0.0) {
    slo += a.im;
    ahi = shi + slo;
    slo -= ahi - shi;
  }
  if (std::isnan(slo)) {
    slo = 0.0;
  }
  bb = ahi;
  if (b_slo != 0.0) {
    slo += b_slo;
    bb = ahi + slo;
    slo -= bb - ahi;
  }
  if (std::isnan(slo)) {
    slo = 0.0;
  }
  c.re = bb;
  c.im = slo;
  return c;
}

} // namespace doubledouble
} // namespace coder
} // namespace internal
} // namespace matlab
} // namespace coder
static derivedAudioPlugin *getPluginInstance(MUEStackData *SD)
{
  static const double state_weightA[6]{1.0,
                                       1.0,
                                       -1.6636551132560202,
                                       -1.9891696736297959,
                                       0.7125954280732254,
                                       0.98919903578703927};
  static const double state_weightB[6]{1.5308412300503478,  1.0,
                                       -2.6509799951547297, -2.0,
                                       1.1690790799215869,  1.0};
  coder::datetime b_this;
  double draws[24];
  double b_draws[8];
  double t0_attackScale[6];
  double t0_loopGainScale[6];
  double t0_releaseScale[6];
  double t0_thresholdOffsetDb[6];
  if (!SD->pd->plugin_not_empty) {
    __m128d r;
    __m128d r1;
    __m128d r2;
    __m128d r4;
    double seed;
    double uniformA;
    signed char state_loop[48];
    signed char state_floor[18];
    //  Pass constructor args to plugin.
    SD->pd->plugin.XoverType = MueXoverType::StateVariable12;
    SD->pd->plugin.LowXoverHz = 120.0;
    SD->pd->plugin.HighXoverHz = 2500.0;
    SD->pd->plugin.XoverP1 = 0.5;
    SD->pd->plugin.XoverP2 = 0.5;
    SD->pd->plugin.Weighting = MueWeighting::FlatRMS;
    SD->pd->plugin.UpwardRatio = 3.0;
    SD->pd->plugin.DownwardRatio = 5.0;
    SD->pd->plugin.AttackMs = 10.0;
    SD->pd->plugin.ReleaseMs = 100.0;
    SD->pd->plugin.FloorDb = -60.0;
    SD->pd->plugin.LowThresholdDb = -24.0;
    SD->pd->plugin.MidThresholdDb = -24.0;
    SD->pd->plugin.HighThresholdDb = -24.0;
    SD->pd->plugin.LowGainDb = 0.0;
    SD->pd->plugin.MidGainDb = 0.0;
    SD->pd->plugin.HighGainDb = 0.0;
    SD->pd->plugin.LowMute = false;
    SD->pd->plugin.MidMute = false;
    SD->pd->plugin.HighMute = false;
    SD->pd->plugin.Saturation = true;
    SD->pd->plugin.ComponentVariation = true;
    SD->pd->plugin.LRMismatch = true;
    SD->pd->plugin.TempComp = false;
    SD->pd->plugin.AutoGain = false;
    SD->pd->plugin.OutputGainDb = 0.0;
    SD->pd->plugin.MlFloor = true;
    SD->pd->plugin.Bypass = false;
    //  Creates the memory and draws this instance's part deviations.
    SD->pd->plugin.PrivateLatency = 0;
    // INITSTATE Creates the memory that MUE keeps between audio frames.
    //    state = mue.initState(numBands, numChannels, fs) returns every value
    //    that must survive from one frame to the next, all cleared.
    //
    //    Inputs:
    //      numBands      number of bands
    //      numChannels   number of channels
    //      fs            sample rate in Hz
    //
    //    Output:
    //      state.fs               sample rate in Hz
    //      state.xover            crossover filter memory (see mue.splitBands)
    //      state.sidechainXover   the same for the sidechain signal
    //      state.loop             detector and gain loop memory,
    //                             size [8, numChannels, numBands] (see
    //                             mue.runGainLoop)
    //      state.floor            floor detector memory,
    //                             size [3, numChannels, numBands] (see
    //                             mue.computeFloor)
    //      state.driftC           temperature offset in degC (see
    //      mue.stepDrift) state.seed             random generator state (see
    //      mue.randomNormal) state.weightB, state.weightA   K-weighting biquads
    //      for this sample rate state.autoGain         loudness measurement
    //      memory (see mue.applyAutoGain)
    //
    //    The sizes never change after creation, which code generation requires.
    //    Every value is prepared in a local variable first, because code
    //    generation does not allow a struct to gain fields after it has been
    //    read.
    //
    //    See also mue.resetState, mue.processFrame.
    for (int k{0}; k < 48; k++) {
      state_loop[k] = 0;
    }
    for (int k{0}; k < 3; k++) {
      int state_loop_tmp;
      state_loop_tmp = k << 4;
      state_loop[state_loop_tmp + 7] = -120;
      state_loop[state_loop_tmp + 15] = -120;
    }
    //  smoothed level starts at silence (dB)
    for (int k{0}; k < 18; k++) {
      state_floor[k] = 0;
    }
    for (int k{0}; k < 3; k++) {
      state_floor[6 * k + 1] = -120;
      state_floor[6 * k + 4] = -120;
    }
    //  previous level starts at silence (dB)
    SD->pd->plugin.pState.fs = 44100.0;
    std::memset(&SD->pd->plugin.pState.xover.lp[0], 0, 16U * sizeof(double));
    std::memset(&SD->pd->plugin.pState.xover.hp[0], 0, 16U * sizeof(double));
    std::memset(&SD->pd->plugin.pState.xover.ap[0], 0, 16U * sizeof(double));
    std::memset(&SD->pd->plugin.pState.sidechainXover.lp[0], 0,
                16U * sizeof(double));
    std::memset(&SD->pd->plugin.pState.sidechainXover.hp[0], 0,
                16U * sizeof(double));
    std::memset(&SD->pd->plugin.pState.sidechainXover.ap[0], 0,
                16U * sizeof(double));
    for (int k{0}; k < 48; k++) {
      SD->pd->plugin.pState.loop[k] = state_loop[k];
    }
    for (int k{0}; k < 18; k++) {
      SD->pd->plugin.pState.floor[k] = state_floor[k];
    }
    SD->pd->plugin.pState.driftC = 0.0;
    SD->pd->plugin.pState.seed = 1.0;
    for (int k{0}; k < 6; k++) {
      SD->pd->plugin.pState.weightB[k] = state_weightB[k];
      SD->pd->plugin.pState.weightA[k] = state_weightA[k];
    }
    std::memset(&SD->pd->plugin.pState.autoGain.zIn[0], 0, 8U * sizeof(double));
    std::memset(&SD->pd->plugin.pState.autoGain.zOut[0], 0,
                8U * sizeof(double));
    SD->pd->plugin.pState.autoGain.smoothIn = 0.0;
    SD->pd->plugin.pState.autoGain.smoothOut = 0.0;
    //  A different whole number (1 .. 2147483646) each time a plug-in
    //  instance is created, so that every instance is a different
    //  unit: the microseconds of the clock. Two instances created
    //  one right after the other are more than a microsecond apart.
    //  The same line runs in MATLAB and in the generated plug-in,
    //  and it leaves MATLAB's random generator alone.
    //  rng('shuffle') is not used here: in the generated plug-in it
    //  waits for the clock to advance, which made each new instance
    //  take about 1.9 s to load in a host instead of about 0.24 s.
    b_this.init();
    seed = coder::b_mod(std::floor(b_this.data.re / 1000.0 * 1.0E+6)) + 1.0;
    // DRAWCOMPONENTSET Random part deviations of one MUE hardware unit (Monte
    // Carlo).
    //    [components, seed] = mue.drawComponentSet(seed, numBands, numChannels,
    //    spread) draws, for every band and channel, how far the modeled analog
    //    parts are from their nominal values. One call describes one unit;
    //    MUE.m calls it once when a plug-in instance is created, so every
    //    instance is a different unit.
    //
    //    Inputs:
    //      seed          generator state for mue.randomNormal (1 .. 2147483646)
    //      numBands      number of bands
    //      numChannels   number of channels (each channel gets its own parts)
    //      spread        struct from config.componentSpread
    //
    //    Outputs:
    //      components.thresholdOffsetDb   dB added to Threshold, [numBands,
    //      numChannels] components.loopGainScale    multiplier of the loop
    //      gain,   [numBands, numChannels] components.attackScale multiplier of
    //      the attack time, [numBands, numChannels] components.releaseScale
    //      multiplier of the release time,[numBands, numChannels]
    //      components.xoverFreqScale   multiplier of each crossover frequency,
    //                                  [numBands-1, numChannels]
    //      components.xoverResScale    multiplier of each crossover resonance,
    //                                  [numBands-1, numChannels]
    //      seed                        generator state after the draws
    //
    //    How each deviation follows from the part tolerances (modeling
    //    assumptions, stated here so they can be checked and replaced):
    //      - Threshold: a transistor pair's base-emitter mismatch shifts the
    //      control
    //        voltage of the gain cell; mV times dB per mV gives dB.
    //      - Loop gain: set by the ratio of two resistors, so two independent
    //        resistor errors add.
    //      - Attack, release: an R-C time constant, so one resistor error and
    //        one capacitor error add.
    //      - Crossover frequency: 1/sqrt(R1*R2*C1*C2) of a 2nd-order section,
    //      so
    //        each of the four errors counts half.
    //      - Crossover resonance: set by part ratios; treated like a time
    //      constant.
    //
    //    EXTENSION POINT F27: per-component-type tables replace `spread`.
    //    EXTENSION POINT F26: a transistor-level model draws the transistor
    //    parameters themselves here instead of their effect on Threshold.
    //
    //    See also mue.selectComponentSet, mue.randomNormal,
    //    config.componentSpread.
    //  A small seed would make the first drawn number extreme (its first
    //  uniform number is close to 0), so the generator is advanced a few steps
    //  first.
    for (int k{0}; k < 10; k++) {
      seed = coder::c_mod(16807.0 * seed);
    }
    // RANDOMNORMAL Clipped standard-normal random numbers from MUE's own
    // generator.
    //    [values, seed] = mue.randomNormal(seed, count, clipSigmas)
    //
    //    MUE does not use rand or randn, because they would change MATLAB's
    //    global random state and would not give the same numbers in generated
    //    C++ code. The generator is the Park-Miller linear congruential
    //    generator (seed * 16807 mod 2^31 - 1), and the normal numbers come
    //    from the Box-Muller transform.
    //
    //    Inputs:
    //      seed         generator state, whole number from 1 to 2147483646
    //      count        how many numbers to return (fixed, >= 1)
    //      clipSigmas   values are limited to +/- clipSigmas
    //
    //    Outputs:
    //      values   size [count, 1], mean 0, standard deviation about 1
    //      seed     generator state after the draws (pass it to the next call)
    //
    //    See also mue.drawComponentSet, mue.stepDrift.
    for (int k{0}; k < 24; k++) {
      seed = coder::c_mod(16807.0 * seed);
      uniformA = seed / 2.147483647E+9;
      seed = coder::c_mod(16807.0 * seed);
      draws[k] = std::fmin(
          std::fmax(std::sqrt(-2.0 * std::log(uniformA)) *
                        std::cos(6.2831853071795862 * (seed / 2.147483647E+9)),
                    -3.0),
          3.0);
    }
    __m128d r3;
    r = _mm_loadu_pd(&draws[0]);
    r1 = _mm_set1_pd(0.22401031592520951);
    _mm_storeu_pd(&t0_thresholdOffsetDb[0], _mm_mul_pd(r1, r));
    r = _mm_loadu_pd(&draws[6]);
    r2 = _mm_set1_pd(1.0);
    r3 = _mm_set1_pd(0.0047140452079103175);
    _mm_storeu_pd(&t0_loopGainScale[0], _mm_add_pd(_mm_mul_pd(r3, r), r2));
    r = _mm_loadu_pd(&draws[12]);
    r4 = _mm_set1_pd(0.016996731711975948);
    _mm_storeu_pd(&t0_attackScale[0], _mm_add_pd(_mm_mul_pd(r4, r), r2));
    r = _mm_loadu_pd(&draws[18]);
    _mm_storeu_pd(&t0_releaseScale[0], _mm_add_pd(_mm_mul_pd(r4, r), r2));
    t0_thresholdOffsetDb[2] = 0.22401031592520951 * draws[2];
    t0_loopGainScale[2] = 0.0047140452079103175 * draws[8] + 1.0;
    t0_attackScale[2] = 0.016996731711975948 * draws[14] + 1.0;
    t0_releaseScale[2] = 0.016996731711975948 * draws[20] + 1.0;
    r = _mm_loadu_pd(&draws[3]);
    _mm_storeu_pd(&t0_thresholdOffsetDb[3], _mm_mul_pd(r1, r));
    r = _mm_loadu_pd(&draws[9]);
    _mm_storeu_pd(&t0_loopGainScale[3], _mm_add_pd(_mm_mul_pd(r3, r), r2));
    r = _mm_loadu_pd(&draws[15]);
    _mm_storeu_pd(&t0_attackScale[3], _mm_add_pd(_mm_mul_pd(r4, r), r2));
    r = _mm_loadu_pd(&draws[21]);
    _mm_storeu_pd(&t0_releaseScale[3], _mm_add_pd(_mm_mul_pd(r4, r), r2));
    t0_thresholdOffsetDb[5] = 0.22401031592520951 * draws[5];
    t0_loopGainScale[5] = 0.0047140452079103175 * draws[11] + 1.0;
    t0_attackScale[5] = 0.016996731711975948 * draws[17] + 1.0;
    t0_releaseScale[5] = 0.016996731711975948 * draws[23] + 1.0;
    // RANDOMNORMAL Clipped standard-normal random numbers from MUE's own
    // generator.
    //    [values, seed] = mue.randomNormal(seed, count, clipSigmas)
    //
    //    MUE does not use rand or randn, because they would change MATLAB's
    //    global random state and would not give the same numbers in generated
    //    C++ code. The generator is the Park-Miller linear congruential
    //    generator (seed * 16807 mod 2^31 - 1), and the normal numbers come
    //    from the Box-Muller transform.
    //
    //    Inputs:
    //      seed         generator state, whole number from 1 to 2147483646
    //      count        how many numbers to return (fixed, >= 1)
    //      clipSigmas   values are limited to +/- clipSigmas
    //
    //    Outputs:
    //      values   size [count, 1], mean 0, standard deviation about 1
    //      seed     generator state after the draws (pass it to the next call)
    //
    //    See also mue.drawComponentSet, mue.stepDrift.
    for (int k{0}; k < 8; k++) {
      seed = coder::c_mod(16807.0 * seed);
      uniformA = seed / 2.147483647E+9;
      seed = coder::c_mod(16807.0 * seed);
      b_draws[k] = std::fmin(
          std::fmax(std::sqrt(-2.0 * std::log(uniformA)) *
                        std::cos(6.2831853071795862 * (seed / 2.147483647E+9)),
                    -3.0),
          3.0);
    }
    r = _mm_loadu_pd(&b_draws[0]);
    r1 = _mm_set1_pd(0.01201850425154663);
    _mm_storeu_pd(&SD->pd->plugin.pDrawnComponents.xoverFreqScale[0],
                  _mm_add_pd(_mm_mul_pd(r1, r), r2));
    r = _mm_loadu_pd(&b_draws[4]);
    _mm_storeu_pd(&SD->pd->plugin.pDrawnComponents.xoverResScale[0],
                  _mm_add_pd(_mm_mul_pd(r4, r), r2));
    r = _mm_loadu_pd(&b_draws[2]);
    _mm_storeu_pd(&SD->pd->plugin.pDrawnComponents.xoverFreqScale[2],
                  _mm_add_pd(_mm_mul_pd(r1, r), r2));
    r = _mm_loadu_pd(&b_draws[6]);
    _mm_storeu_pd(&SD->pd->plugin.pDrawnComponents.xoverResScale[2],
                  _mm_add_pd(_mm_mul_pd(r4, r), r2));
    for (int k{0}; k < 6; k++) {
      SD->pd->plugin.pDrawnComponents.thresholdOffsetDb[k] =
          t0_thresholdOffsetDb[k];
      SD->pd->plugin.pDrawnComponents.loopGainScale[k] = t0_loopGainScale[k];
      SD->pd->plugin.pDrawnComponents.attackScale[k] = t0_attackScale[k];
      SD->pd->plugin.pDrawnComponents.releaseScale[k] = t0_releaseScale[k];
    }
    SD->pd->plugin.pState.seed = seed;
    SD->pd->plugin.matlabCodegenIsDeleted = false;
    SD->pd->plugin_not_empty = true;
  }
  return &SD->pd->plugin;
}

static void getPluginInstance_delete(MUEStackData *SD)
{
  if (!SD->pd->plugin.matlabCodegenIsDeleted) {
    SD->pd->plugin.matlabCodegenIsDeleted = true;
  }
}

static void getPluginInstance_init(MUEStackData *SD)
{
  SD->pd->plugin_not_empty = false;
}

static void getPluginInstance_new(MUEStackData *SD)
{
  SD->pd->plugin.matlabCodegenIsDeleted = true;
}

namespace mue {
static void b_applyAutoGain(MUEStackData *SD,
                            const coder::array<double, 2U> &in,
                            const coder::array<double, 2U> &processed,
                            b_struct_T &state, const double p_weightB[6],
                            const double p_weightA[6], double p_coeff,
                            coder::array<double, 2U> &out)
{
  __m128d r;
  __m128d r1;
  double b_weightedIn_data[4096];
  double powerOut_data[4096];
  double weightedIn_data[4096];
  double weightedOut_data[4096];
  double smoothA[2];
  int b_loop_ub;
  int c_loop_ub;
  int d_loop_ub;
  int loop_ub;
  int powerIn_size;
  int powerOut_size;
  int weightedIn_size;
  int weightedOut_size;
  // APPLYAUTOGAIN Matches the loudness of the processed signal to the input's.
  //    [out, state] = mue.applyAutoGain(in, processed, state, p) measures the
  //    K-weighted loudness of the plug-in input and of the processed signal
  //    and applies the difference as a slow gain, so that turning the
  //    compressor's knobs changes the dynamics but not the overall loudness.
  //
  //    Inputs:
  //      in          plug-in input, size [numSamples, numChannels]
  //      processed   sum of the processed bands, same size as in
  //      state       struct from mue.initState (field autoGain):
  //                    zIn, zOut            K-weighting filter memory,
  //                                         size [2, 2, numChannels]
  //                    smoothIn, smoothOut  memory of the two loudness averages
  //      p           struct:
  //                    weightB, weightA   K-weighting biquads, size [2, 3]
  //                    coeff              per-sample coefficient of the average
  //                    maxGainDb          limit of the correction, dB
  //
  //    Outputs:
  //      out     processed signal with the loudness correction applied
  //      state   memory for the next frame
  //
  //    Both averages are computed for every sample (not once per frame), so
  //    the output does not depend on the frame size.
  //
  //    See also mue.processFrame, mue.designKWeighting.
  loop_ub = in.size(0);
  powerIn_size = in.size(0);
  powerOut_size = in.size(0);
  if (loop_ub - 1 >= 0) {
    std::memset(&SD->f0.powerIn_data[0], 0,
                static_cast<unsigned int>(loop_ub) * sizeof(double));
    std::memset(&powerOut_data[0], 0,
                static_cast<unsigned int>(loop_ub) * sizeof(double));
  }
  b_loop_ub = processed.size(0);
  for (int c{0}; c < 2; c++) {
    double p_weightB_tmp;
    weightedIn_size = loop_ub;
    for (int i{0}; i < loop_ub; i++) {
      weightedIn_data[i] = in[i + in.size(0) * c];
    }
    weightedOut_size = b_loop_ub;
    for (int section{0}; section < b_loop_ub; section++) {
      weightedOut_data[section] = processed[section + processed.size(0) * c];
    }
    for (int section{0}; section < 2; section++) {
      double b_p_weightA[3];
      double b_p_weightB[3];
      double b_p_weightA_tmp;
      double b_p_weightB_tmp;
      double p_weightA_tmp;
      int i1;
      b_p_weightB[0] = p_weightB[section];
      b_p_weightA[0] = p_weightA[section];
      p_weightB_tmp = p_weightB[section + 2];
      b_p_weightB[1] = p_weightB_tmp;
      p_weightA_tmp = p_weightA[section + 2];
      b_p_weightA[1] = p_weightA_tmp;
      b_p_weightB_tmp = p_weightB[section + 4];
      b_p_weightB[2] = b_p_weightB_tmp;
      b_p_weightA_tmp = p_weightA[section + 4];
      b_p_weightA[2] = b_p_weightA_tmp;
      i1 = (section << 1) + (c << 2);
      c_loop_ub = weightedIn_size - 1;
      if (c_loop_ub >= 0) {
        std::copy(&weightedIn_data[0], &weightedIn_data[c_loop_ub + 1],
                  &b_weightedIn_data[0]);
      }
      weightedIn_size = coder::filter(b_p_weightB, b_p_weightA,
                                      b_weightedIn_data, weightedIn_size,
                                      &state.zIn[i1], weightedIn_data, smoothA);
      state.zIn[i1] = smoothA[0];
      state.zIn[i1 + 1] = smoothA[1];
      b_p_weightB[0] = p_weightB[section];
      b_p_weightA[0] = p_weightA[section];
      b_p_weightB[1] = p_weightB_tmp;
      b_p_weightA[1] = p_weightA_tmp;
      b_p_weightB[2] = b_p_weightB_tmp;
      b_p_weightA[2] = b_p_weightA_tmp;
      d_loop_ub = weightedOut_size - 1;
      if (d_loop_ub >= 0) {
        std::copy(&weightedOut_data[0], &weightedOut_data[d_loop_ub + 1],
                  &b_weightedIn_data[0]);
      }
      for (int i{0}; i < 2; i++) {
        smoothA[i] = state.zOut[i + i1];
      }
      weightedOut_size = coder::filter(
          b_p_weightB, b_p_weightA, b_weightedIn_data, weightedOut_size,
          smoothA, weightedOut_data, &state.zOut[(section << 1) + (c << 2)]);
    }
    //  Mean power over the channels, as loudness measurement sums channels.
    if (powerIn_size == weightedIn_size) {
      c_loop_ub = powerIn_size / 2 * 2;
      d_loop_ub = c_loop_ub - 2;
      for (int i{0}; i <= d_loop_ub; i += 2) {
        r = _mm_loadu_pd(&weightedIn_data[i]);
        r = _mm_mul_pd(r, r);
        r = _mm_div_pd(r, _mm_set1_pd(2.0));
        r1 = _mm_loadu_pd(&SD->f0.powerIn_data[i]);
        r = _mm_add_pd(r1, r);
        _mm_storeu_pd(&SD->f0.powerIn_data[i], r);
      }
      for (int i{c_loop_ub}; i < powerIn_size; i++) {
        p_weightB_tmp = weightedIn_data[i];
        SD->f0.powerIn_data[i] += p_weightB_tmp * p_weightB_tmp / 2.0;
      }
    } else {
      binary_expand_op_4(SD->f0.powerIn_data, powerIn_size, weightedIn_data,
                         weightedIn_size);
    }
    if (powerOut_size == weightedOut_size) {
      c_loop_ub = powerOut_size / 2 * 2;
      d_loop_ub = c_loop_ub - 2;
      for (int i{0}; i <= d_loop_ub; i += 2) {
        r = _mm_loadu_pd(&weightedOut_data[i]);
        r = _mm_mul_pd(r, r);
        r = _mm_div_pd(r, _mm_set1_pd(2.0));
        r1 = _mm_loadu_pd(&powerOut_data[i]);
        r = _mm_add_pd(r1, r);
        _mm_storeu_pd(&powerOut_data[i], r);
      }
      for (int i{c_loop_ub}; i < powerOut_size; i++) {
        p_weightB_tmp = weightedOut_data[i];
        powerOut_data[i] += p_weightB_tmp * p_weightB_tmp / 2.0;
      }
    } else {
      binary_expand_op_4(powerOut_data, powerOut_size, weightedOut_data,
                         weightedOut_size);
    }
  }
  //  One-pole averages: y(n) = y(n-1) + coeff * (x(n) - y(n-1)).
  smoothA[0] = 1.0;
  smoothA[1] = p_coeff - 1.0;
  weightedOut_size =
      coder::filter(p_coeff, smoothA, SD->f0.powerIn_data, powerIn_size,
                    state.smoothIn, weightedOut_data, state.smoothIn);
  weightedIn_size =
      coder::filter(p_coeff, smoothA, powerOut_data, powerOut_size,
                    state.smoothOut, weightedIn_data, state.smoothOut);
  //  Below -90 dB both averages count as silence and the correction returns to
  //  0 dB.
  if (weightedOut_size == weightedIn_size) {
    c_loop_ub = (weightedOut_size / 2) << 1;
    d_loop_ub = c_loop_ub - 2;
    for (int i{0}; i <= d_loop_ub; i += 2) {
      __m128d r2;
      r = _mm_loadu_pd(&weightedOut_data[i]);
      r1 = _mm_loadu_pd(&weightedIn_data[i]);
      r2 = _mm_set1_pd(1.0E-9);
      _mm_storeu_pd(&weightedOut_data[i],
                    _mm_div_pd(_mm_add_pd(r, r2), _mm_add_pd(r1, r2)));
    }
    for (int i{c_loop_ub}; i < weightedOut_size; i++) {
      weightedOut_data[i] =
          (weightedOut_data[i] + 1.0E-9) / (weightedIn_data[i] + 1.0E-9);
    }
  } else {
    binary_expand_op_7(weightedOut_data, weightedOut_size, weightedIn_data,
                       weightedIn_size);
  }
  coder::b_log10(weightedOut_data, weightedOut_size);
  for (int i{0}; i < weightedOut_size; i++) {
    weightedIn_data[i] = rt_powd_snf(
        10.0,
        std::fmin(std::fmax(10.0 * weightedOut_data[i], -24.0), 24.0) / 20.0);
  }
  if (processed.size(0) == weightedOut_size) {
    out.set_size(processed.size(0), 2);
    c_loop_ub = (processed.size(0) / 2) << 1;
    d_loop_ub = c_loop_ub - 2;
    for (int i{0}; i < 2; i++) {
      for (int section{0}; section <= d_loop_ub; section += 2) {
        r = _mm_loadu_pd(&weightedIn_data[section]);
        _mm_storeu_pd(
            &out[section + out.size(0) * i],
            _mm_mul_pd(
                _mm_loadu_pd(&processed[section + processed.size(0) * i]), r));
      }
      for (int section{c_loop_ub}; section < b_loop_ub; section++) {
        out[section + out.size(0) * i] =
            processed[section + processed.size(0) * i] *
            weightedIn_data[section];
      }
    }
  } else {
    binary_expand_op_6(out, processed, weightedIn_data, weightedOut_size);
  }
}

static void b_processFrame(MUEStackData *SD, const coder::array<double, 2U> &in,
                           c_struct_T &state, const e_struct_T &controls,
                           const d_struct_T &components,
                           coder::array<double, 2U> &out)
{
  __m128d r;
  __m128d r1;
  __m128d r2;
  __m128d r3;
  coder::array<double, 3U> bands;
  coder::array<double, 3U> floorControl;
  coder::array<double, 2U> y;
  double coeffs_hpA[24];
  double coeffs_hpB[24];
  double coeffs_lpA[24];
  double coeffs_lpB[24];
  double dv1[16];
  double coeffs_apA[12];
  double coeffs_apB[12];
  double freqHz[4];
  double resonance[4];
  double lowB[3];
  double b_state[2];
  double blockMean[2];
  double blockSize[2];
  double dv[2];
  double dv2[2];
  double shifted[2];
  double b_normalizer;
  double belowDb;
  double floorParams_attackCoeff;
  double floorParams_releaseCoeff;
  double floorParams_slopeCoeff;
  double highestBark;
  double loopParams_levelOffsetDb;
  double merged;
  double normalizer;
  double powerSum;
  double warped;
  int b_i;
  int coeffs_lpB_tmp;
  int high_size;
  int loop_ub;
  int loop_ub_tmp;
  int numBlocks;
  int rest_size;
  int vectorUB;
  signed char coeffs_bandSign[3];
  boolean_T useWeighting;
  // PROCESSFRAME The whole MUE signal flow for one audio frame.
  //    [out, state] = mue.processFrame(in, sidechainIn, state, controls,
  //    components)
  //
  //      in -> crossover -> per band: floor, gain loop, saturation, mute, gain
  //         -> sum of bands -> auto gain (optional) -> output gain
  //         -> saturation of the sum -> out
  //
  //    Inputs:
  //      in            audio frame, size [numSamples, numChannels]
  //      sidechainIn   external sidechain frame, same size as in (read only by
  //                    bands whose controls.sidechainOn is true)
  //      state         struct from mue.initState
  //      controls      struct of control values (see MUE.m, method
  //      getControls):
  //                      xoverType (1 or 2), xoverHz [numBands-1, 1],
  //                      xoverRes [numBands-1, 1], weighting (1 K, 2 flat),
  //                      upwardRatio, downwardRatio, attackMs, releaseMs,
  //                      floorDb, targetDb [numBands, 1], bandGainDb [numBands,
  //                      1], mute [numBands, 1], sidechainOn [numBands, 1],
  //                      saturationOn, tempComp, autoGainOn, mlFloorOn,
  //                      outputGainDb
  //      components    struct from mue.selectComponentSet
  //
  //    Outputs:
  //      out     processed frame, same size as in
  //      state   memory for the next frame
  //
  //    This function contains no filter or detector math of its own; each
  //    stage is one function in +mue, so a stage can be tested and replaced
  //    alone. The output does not depend on how the audio is cut into frames,
  //    except for the temperature drift, which is updated once per frame.
  //
  //    EXTENSION POINT F41: return the per-band gainDb of mue.runGainLoop as a
  //    third output for a MATLAB-only meter figure.
  //
  //    See also MUE, mue.splitBands, mue.computeFloor, mue.runGainLoop.
  //  --- temperature of the modeled circuit (one update per frame)
  //  -------------
  highestBark = state.seed;
  // STEPDRIFT Slow random temperature offset of the modeled circuit.
  //    [driftC, seed] = mue.stepDrift(driftC, seed, elapsedS, tempCompOn)
  //    advances the temperature offset by one audio frame.
  //
  //    Inputs:
  //      driftC       temperature offset from nominal in degC (state)
  //      seed         generator state for mue.randomNormal
  //      elapsedS     duration of the frame in seconds
  //      tempCompOn   true: the circuit is temperature compensated, the offset
  //                   is held at 0
  //
  //    Outputs:
  //      driftC   new temperature offset in degC
  //      seed     generator state after the draw
  //
  //    Model: a mean-reverting random walk (Ornstein-Uhlenbeck process) with
  //    time constant config.internalValues().driftTimeConstantS and standard
  //    deviation driftStdC. mue.makeLoopParams turns the offset into a change
  //    of loop gain (a transistor's transconductance falls as absolute
  //    temperature rises) and a shift of Threshold. This is a simplified
  //    thermal model with assumed values, not a measurement.
  //
  //    EXTENSION POINT F19: per-band or per-channel temperatures, and warm-up
  //    after the plug-in starts, go here.
  //
  //    See also mue.makeLoopParams, mue.randomNormal.
  if (controls.tempComp) {
    state.driftC = 0.0;
  } else {
    merged = std::fmin(static_cast<double>(in.size(0)) / state.fs / 30.0, 1.0);
    // RANDOMNORMAL Clipped standard-normal random numbers from MUE's own
    // generator.
    //    [values, seed] = mue.randomNormal(seed, count, clipSigmas)
    //
    //    MUE does not use rand or randn, because they would change MATLAB's
    //    global random state and would not give the same numbers in generated
    //    C++ code. The generator is the Park-Miller linear congruential
    //    generator (seed * 16807 mod 2^31 - 1), and the normal numbers come
    //    from the Box-Muller transform.
    //
    //    Inputs:
    //      seed         generator state, whole number from 1 to 2147483646
    //      count        how many numbers to return (fixed, >= 1)
    //      clipSigmas   values are limited to +/- clipSigmas
    //
    //    Outputs:
    //      values   size [count, 1], mean 0, standard deviation about 1
    //      seed     generator state after the draws (pass it to the next call)
    //
    //    See also mue.drawComponentSet, mue.stepDrift.
    highestBark = coder::c_mod(16807.0 * state.seed);
    normalizer = highestBark / 2.147483647E+9;
    highestBark = coder::c_mod(16807.0 * highestBark);
    state.driftC =
        state.driftC * (1.0 - merged) +
        3.0 * std::sqrt(2.0 * merged) *
            std::fmin(std::fmax(std::sqrt(-2.0 * std::log(normalizer)) *
                                    std::cos(6.2831853071795862 *
                                             (highestBark / 2.147483647E+9)),
                                -3.0),
                      3.0);
  }
  state.seed = highestBark;
  //  --- crossover
  //  ----------------------------------------------------------------- Knob
  //  order is kept; a knob turned into its neighbour pushes it along, so two
  //  crossovers never come closer than one critical band.
  // SPACECROSSOVERS Crossover frequencies kept in knob order and at least one
  // critical band apart.
  //    freqHz = mue.spaceCrossovers(knobHz, fs) turns the crossover knob
  //    values into the crossover frequencies the DSP uses.
  //
  //    Inputs:
  //      knobHz   crossover knob values in Hz, size [numStages, 1]; knob 1 is
  //               meant as the lowest crossover
  //      fs       sample rate in Hz
  //
  //    Output:
  //      freqHz   crossover frequencies in Hz, size [numStages, 1], rising with
  //               the stage number, neighbours at least minXoverGapBark apart
  //
  //    While the knobs are far enough apart, freqHz equals knobHz. When two
  //    knobs come closer than the gap, or cross, the two crossovers move apart
  //    by the same amount from their common centre on the Bark scale, so a
  //    knob that is turned into its neighbour pushes the neighbour along
  //    (both crossovers then follow the knob at half its rate). The result is
  //    the spaced set closest to the knob values in the least-squares sense on
  //    the Bark scale. It depends only on the knob values, never on which
  //    knob moved last, so a saved session reopens with the same sound.
  //
  //    Method: with w(i) = z(i) - (i-1)*gap, where z is the knob value in
  //    Bark, the spacing condition becomes "w does not fall". The closest
  //    such w is the isotonic regression of w (pool-adjacent-violators
  //    algorithm), clipped to the usable frequency range.
  //
  //    Bark scale: H. Traunmueller, "Analytical expressions for the tonotopic
  //    sensory scale," J. Acoust. Soc. Am. 88(1), 1990, pp. 97-100:
  //    z = 26.81 f / (1960 + f) - 0.53, f in Hz.
  //
  //    See also mue.processFrame, mue.designCrossover.
  //  Usable range: the same limits mue.designCrossover applies.
  highestBark = 0.45 * state.fs;
  // HZTOBARK Critical-band rate in Bark (Traunmueller 1990).
  highestBark = 26.81 * highestBark / (highestBark + 1960.0) - 0.53;
  // HZTOBARK Critical-band rate in Bark (Traunmueller 1990).
  // POOLADJACENTVIOLATORS Closest non-falling sequence to w (least squares,
  // equal weights).
  //    Neighbouring values that fall are merged into one block at their mean,
  //    until no block mean falls.
  r = _mm_loadu_pd(&controls.xoverHz[0]);
  b_state[0] = 0.0;
  b_state[1] = 1.0;
  r1 = _mm_loadu_pd(&b_state[0]);
  r2 = _mm_set1_pd(1960.0);
  r3 = _mm_set1_pd(0.53);
  _mm_storeu_pd(
      &shifted[0],
      _mm_sub_pd(_mm_sub_pd(_mm_div_pd(_mm_mul_pd(_mm_set1_pd(26.81), r),
                                       _mm_add_pd(r, r2)),
                            r3),
                 r1));
  r = _mm_set1_pd(0.0);
  _mm_storeu_pd(&blockMean[0], r);
  _mm_storeu_pd(&blockSize[0], r);
  numBlocks = -1;
  for (int i{0}; i < 2; i++) {
    numBlocks++;
    blockMean[numBlocks] = shifted[i];
    blockSize[numBlocks] = 1.0;
    while ((numBlocks + 1 > 1) && (blockMean[0] > blockMean[1])) {
      merged = blockSize[0] + blockSize[1];
      blockMean[0] =
          (blockMean[0] * blockSize[0] + blockMean[1] * blockSize[1]) / merged;
      blockSize[0] = merged;
      numBlocks = 0;
    }
  }
  b_i = -1;
  for (int i{0}; i <= numBlocks; i++) {
    coeffs_lpB_tmp = static_cast<int>(blockSize[i]);
    for (int k{0}; k < coeffs_lpB_tmp; k++) {
      shifted[(b_i + k) + 1] = blockMean[i];
    }
    if (coeffs_lpB_tmp - 1 >= 0) {
      b_i += coeffs_lpB_tmp;
    }
  }
  // BARKTOHZ Inverse of hzToBark.
  b_state[0] =
      std::fmin(std::fmax(shifted[0], -0.39390862944162441), highestBark - 1.0);
  b_state[1] =
      std::fmin(std::fmax(shifted[1], -0.39390862944162441), highestBark - 1.0);
  dv[0] = 0.0;
  dv[1] = 1.0;
  r = _mm_loadu_pd(&b_state[0]);
  r1 = _mm_loadu_pd(&dv[0]);
  r1 = _mm_add_pd(r, r1);
  _mm_storeu_pd(&shifted[0], _mm_div_pd(_mm_mul_pd(r2, _mm_add_pd(r1, r3)),
                                        _mm_sub_pd(_mm_set1_pd(26.28), r1)));
  r = _mm_loadu_pd(&shifted[0]);
  _mm_storeu_pd(&freqHz[0],
                _mm_mul_pd(r, _mm_loadu_pd(&components.xoverFreqScale[0])));
  r1 = _mm_loadu_pd(&controls.xoverRes[0]);
  _mm_storeu_pd(&resonance[0],
                _mm_mul_pd(r1, _mm_loadu_pd(&components.xoverResScale[0])));
  r = _mm_loadu_pd(&shifted[0]);
  _mm_storeu_pd(&freqHz[2],
                _mm_mul_pd(r, _mm_loadu_pd(&components.xoverFreqScale[2])));
  _mm_storeu_pd(&resonance[2],
                _mm_mul_pd(r1, _mm_loadu_pd(&components.xoverResScale[2])));
  belowDb = state.fs;
  // DESIGNCROSSOVER Filter coefficients of the MUE band-splitting crossover.
  //    coeffs = mue.designCrossover(freqHz, resonance, fs, xoverType) designs
  //    one split stage per crossover frequency and per channel. Stage s splits
  //    off band s as a low-pass output and passes the high-pass output on to
  //    stage s+1 (see mue.splitBands).
  //
  //    Inputs:
  //      freqHz      crossover frequencies in Hz, size [numStages,
  //      numChannels],
  //                  rising with the stage number
  //      resonance   Q of each stage, same size as freqHz (used only by the
  //                  state variable type; 0.5 gives a flat sum of the bands)
  //      fs          sample rate in Hz
  //      xoverType   1 = Linkwitz-Riley, 24 dB/octave (bands add back to a
  //                      flat magnitude)
  //                  2 = state variable, 12 dB/octave, resonant
  //
  //    Output:
  //      coeffs.lpB, coeffs.lpA   low-pass biquads,  size [2, 3, numStages,
  //      numChannels] coeffs.hpB, coeffs.hpA   high-pass biquads, same size
  //      coeffs.apB, coeffs.apA   all-pass that phase-aligns earlier bands with
  //                               this stage, size [1, 3, numStages,
  //                               numChannels]
  //      coeffs.bandSign          +1 or -1 per band, size [numStages+1, 1]
  //
  //    All filters are analog prototypes mapped with the bilinear transform and
  //    frequency pre-warping (K = tan(pi*fc/fs)), so the crossover frequency is
  //    exact at every sample rate.
  //
  //    EXTENSION POINT F37: add a type here (subtractive split that sums
  //    exactly, LC-ladder model) and a member in MueXoverType.m.
  //    EXTENSION POINT F26: a per-sample state variable structure with
  //    transistor nonlinearity replaces the biquads of type 2 here and the
  //    filter calls in mue.splitBands.
  //
  //    See also mue.splitBands, mue.initState, MueXoverType.
  coeffs_bandSign[0] = 1;
  coeffs_bandSign[1] = 1;
  coeffs_bandSign[2] = 1;
  for (int i{0}; i < 2; i++) {
    for (int k{0}; k < 2; k++) {
      //  Keep the frequency inside the range the bilinear transform can map.
      b_i = k + (i << 1);
      warped = std::tan(
          3.1415926535897931 *
          std::fmin(std::fmax(freqHz[b_i], 10.0), 0.45 * belowDb) / belowDb);
      if (controls.xoverType == 2.0) {
        //  State variable type: one resonant 2nd-order section per side.
        // LOWPASSBIQUAD H(s) = 1 / (s^2 + s/q + 1), bilinear transform.
        merged = warped * warped;
        normalizer = warped / std::fmax(resonance[b_i], 0.1);
        b_normalizer = 1.0 / ((normalizer + 1.0) + merged);
        // HIGHPASSBIQUAD H(s) = s^2 / (s^2 + s/q + 1), bilinear transform.
        b_i = 6 * k + 12 * i;
        highestBark = merged * b_normalizer;
        coeffs_lpB[b_i] = highestBark;
        coeffs_lpB[b_i + 2] = 2.0 * merged * b_normalizer;
        coeffs_lpB[b_i + 4] = highestBark;
        coeffs_lpA[b_i] = 1.0;
        powerSum = 2.0 * (merged - 1.0) * b_normalizer;
        coeffs_lpA[b_i + 2] = powerSum;
        highestBark = ((1.0 - normalizer) + merged) * b_normalizer;
        coeffs_lpA[b_i + 4] = highestBark;
        coeffs_hpA[b_i] = 1.0;
        coeffs_hpA[b_i + 2] = powerSum;
        coeffs_hpA[b_i + 4] = highestBark;
        coeffs_lpB[b_i + 1] = 1.0;
        coeffs_lpA[b_i + 1] = 1.0;
        coeffs_hpB[b_i] = b_normalizer;
        coeffs_hpB[b_i + 1] = 1.0;
        coeffs_hpA[b_i + 1] = 1.0;
        coeffs_lpB[b_i + 3] = 0.0;
        coeffs_lpA[b_i + 3] = 0.0;
        coeffs_hpB[b_i + 2] = -2.0 * b_normalizer;
        coeffs_hpB[b_i + 3] = 0.0;
        coeffs_hpA[b_i + 3] = 0.0;
        coeffs_lpB[b_i + 5] = 0.0;
        coeffs_lpA[b_i + 5] = 0.0;
        coeffs_hpB[b_i + 4] = b_normalizer;
        coeffs_hpB[b_i + 5] = 0.0;
        coeffs_hpA[b_i + 5] = 0.0;
        //  With Q = 0.5, low-pass minus high-pass is a 1st-order all-pass.
        // ALLPASSFIRSTORDER H(s) = (1 - s) / (1 + s), bilinear transform,
        // stored as a biquad.
        highestBark = (warped - 1.0) / (warped + 1.0);
        b_i = 3 * k + 6 * i;
        coeffs_apB[b_i] = highestBark;
        coeffs_apB[b_i + 1] = 1.0;
        coeffs_apB[b_i + 2] = 0.0;
        coeffs_apA[b_i] = 1.0;
        coeffs_apA[b_i + 1] = highestBark;
        coeffs_apA[b_i + 2] = 0.0;
      } else {
        //  Linkwitz-Riley 4th order: two equal Butterworth sections per side.
        // LOWPASSBIQUAD H(s) = 1 / (s^2 + s/q + 1), bilinear transform.
        merged = warped * warped;
        highestBark = warped / 0.70710678118654746;
        normalizer = 1.0 / ((highestBark + 1.0) + merged);
        powerSum = merged * normalizer;
        lowB[1] = 2.0 * merged * normalizer;
        b_normalizer = 2.0 * (merged - 1.0) * normalizer;
        highestBark = ((1.0 - highestBark) + merged) * normalizer;
        // HIGHPASSBIQUAD H(s) = s^2 / (s^2 + s/q + 1), bilinear transform.
        //  Low-pass plus high-pass of this type is a 2nd-order all-pass.
        // ALLPASSBIQUAD H(s) = (s^2 - s/q + 1) / (s^2 + s/q + 1), bilinear
        // transform.
        b_i = 3 * k + 6 * i;
        coeffs_apB[b_i] = highestBark;
        coeffs_apB[b_i + 1] = b_normalizer;
        coeffs_apB[b_i + 2] = 1.0;
        coeffs_lpB_tmp = 6 * k + 12 * i;
        coeffs_lpB[coeffs_lpB_tmp] = powerSum;
        coeffs_lpB[coeffs_lpB_tmp + 1] = powerSum;
        coeffs_lpA[coeffs_lpB_tmp] = 1.0;
        coeffs_lpA[coeffs_lpB_tmp + 1] = 1.0;
        coeffs_hpB[coeffs_lpB_tmp] = normalizer;
        coeffs_hpB[coeffs_lpB_tmp + 1] = normalizer;
        coeffs_hpA[coeffs_lpB_tmp] = 1.0;
        coeffs_hpA[coeffs_lpB_tmp + 1] = 1.0;
        coeffs_apA[b_i] = 1.0;
        merged = -2.0 * normalizer;
        coeffs_lpB[coeffs_lpB_tmp + 2] = lowB[1];
        coeffs_lpB[coeffs_lpB_tmp + 3] = lowB[1];
        coeffs_lpA[coeffs_lpB_tmp + 2] = b_normalizer;
        coeffs_lpA[coeffs_lpB_tmp + 3] = b_normalizer;
        coeffs_hpB[coeffs_lpB_tmp + 2] = merged;
        coeffs_hpB[coeffs_lpB_tmp + 3] = merged;
        coeffs_hpA[coeffs_lpB_tmp + 2] = b_normalizer;
        coeffs_hpA[coeffs_lpB_tmp + 3] = b_normalizer;
        coeffs_apA[b_i + 1] = b_normalizer;
        coeffs_lpB[coeffs_lpB_tmp + 4] = powerSum;
        coeffs_lpB[coeffs_lpB_tmp + 5] = powerSum;
        coeffs_lpA[coeffs_lpB_tmp + 4] = highestBark;
        coeffs_lpA[coeffs_lpB_tmp + 5] = highestBark;
        coeffs_hpB[coeffs_lpB_tmp + 4] = normalizer;
        coeffs_hpB[coeffs_lpB_tmp + 5] = normalizer;
        coeffs_hpA[coeffs_lpB_tmp + 4] = highestBark;
        coeffs_hpA[coeffs_lpB_tmp + 5] = highestBark;
        coeffs_apA[b_i + 2] = highestBark;
      }
    }
  }
  if (controls.xoverType == 2.0) {
    //  A 12 dB/octave pair is 180 degrees apart at the crossover, so every
    //  second band is inverted to make the bands add instead of cancel.
    coeffs_bandSign[0] = 1;
    coeffs_bandSign[1] = -1;
    coeffs_bandSign[2] = 1;
  }
  // SPLITBANDS Splits a signal into frequency bands with the MUE crossover.
  //    [bands, state] = mue.splitBands(x, state, coeffs)
  //
  //    Inputs:
  //      x        audio frame, size [numSamples, numChannels]
  //      state    filter memory from the previous frame, struct with
  //                 state.lp, state.hp   size [2, 2, numStages, numChannels]
  //                 state.ap             size [2, numStages, numStages,
  //                 numChannels]
  //               (created by mue.initState)
  //      coeffs   struct from mue.designCrossover
  //
  //    Outputs:
  //      bands    size [numSamples, numChannels, numStages+1]; band 1 is the
  //               lowest. The bands of one channel add back to the input with
  //               the phase of an all-pass filter (Linkwitz-Riley type).
  //      state    filter memory for the next frame
  //
  //    Structure: stage s low-passes the signal into band s and high-passes
  //    the rest on to stage s+1. Band s then goes through the all-pass of every
  //    later stage, so that all bands have the same phase when they are summed.
  //
  //    See also mue.designCrossover, mue.processFrame.
  loop_ub = in.size(0);
  bands.set_size(in.size(0), 2, 3);
  loop_ub_tmp = in.size(0) << 1;
  b_i = loop_ub_tmp * 3;
  if (b_i - 1 >= 0) {
    std::memset(&bands[0], 0, static_cast<unsigned int>(b_i) * sizeof(double));
  }
  for (int c{0}; c < 2; c++) {
    rest_size = loop_ub;
    for (int i{0}; i < loop_ub; i++) {
      SD->f1.rest_data[i] = in[i + in.size(0) * c];
    }
    for (int s{0}; s < 2; s++) {
      double lowA[3];
      high_size = rest_size;
      if (rest_size - 1 >= 0) {
        std::copy(&SD->f1.rest_data[0], &SD->f1.rest_data[rest_size],
                  &SD->f1.high_data[0]);
      }
      //  Two cascaded 2nd-order sections per side (the second one passes
      //  the signal unchanged in the 12 dB/octave type).
      for (int k{0}; k < 2; k++) {
        b_i = (k + 6 * s) + 12 * c;
        lowB[0] = coeffs_lpB[b_i];
        lowA[0] = coeffs_lpA[b_i];
        lowB[1] = coeffs_lpB[b_i + 2];
        lowA[1] = coeffs_lpA[b_i + 2];
        lowB[2] = coeffs_lpB[b_i + 4];
        lowA[2] = coeffs_lpA[b_i + 4];
        numBlocks = ((k << 1) + (s << 2)) + (c << 3);
        coeffs_lpB_tmp = rest_size - 1;
        if (coeffs_lpB_tmp >= 0) {
          std::copy(&SD->f1.rest_data[0], &SD->f1.rest_data[coeffs_lpB_tmp + 1],
                    &SD->f1.b_rest_data[0]);
        }
        for (int i{0}; i < 2; i++) {
          b_state[i] = state.xover.lp[i + numBlocks];
        }
        rest_size =
            coder::filter(lowB, lowA, SD->f1.b_rest_data, rest_size, b_state,
                          SD->f1.rest_data,
                          &state.xover.lp[((k << 1) + (s << 2)) + (c << 3)]);
        lowB[0] = coeffs_hpB[b_i];
        lowA[0] = coeffs_hpA[b_i];
        lowB[1] = coeffs_hpB[b_i + 2];
        lowA[1] = coeffs_hpA[b_i + 2];
        lowB[2] = coeffs_hpB[b_i + 4];
        lowA[2] = coeffs_hpA[b_i + 4];
        coeffs_lpB_tmp = high_size - 1;
        if (coeffs_lpB_tmp >= 0) {
          std::copy(&SD->f1.high_data[0], &SD->f1.high_data[coeffs_lpB_tmp + 1],
                    &SD->f1.b_rest_data[0]);
        }
        for (int i{0}; i < 2; i++) {
          b_state[i] = state.xover.hp[i + numBlocks];
        }
        high_size =
            coder::filter(lowB, lowA, SD->f1.b_rest_data, high_size, b_state,
                          SD->f1.high_data,
                          &state.xover.hp[((k << 1) + (s << 2)) + (c << 3)]);
      }
      //  Phase-align band s with the splits that come after it.
      b_i = 1 - s;
      for (int k{0}; k < b_i; k++) {
        numBlocks = 6 * c + 3;
        coeffs_lpB_tmp = rest_size - 1;
        if (coeffs_lpB_tmp >= 0) {
          std::copy(&SD->f1.rest_data[0], &SD->f1.rest_data[coeffs_lpB_tmp + 1],
                    &SD->f1.b_rest_data[0]);
        }
        for (int i{0}; i < 2; i++) {
          b_state[i] = state.xover.ap[((i + (s << 1)) + (c << 3)) + 4];
        }
        lowB[0] = coeffs_apB[numBlocks];
        lowB[1] = coeffs_apB[1 + numBlocks];
        lowB[2] = coeffs_apB[2 + numBlocks];
        lowA[0] = coeffs_apA[numBlocks];
        lowA[1] = coeffs_apA[1 + numBlocks];
        lowA[2] = coeffs_apA[2 + numBlocks];
        rest_size = coder::filter(lowB, lowA, SD->f1.b_rest_data, rest_size,
                                  b_state, SD->f1.rest_data,
                                  &state.xover.ap[((s << 1) + (c << 3)) + 4]);
      }
      coeffs_lpB_tmp = coeffs_bandSign[s];
      b_i = bands.size(0);
      numBlocks = (bands.size(0) / 2) << 1;
      rest_size = numBlocks - 2;
      for (int i{0}; i <= rest_size; i += 2) {
        r = _mm_loadu_pd(&SD->f1.rest_data[i]);
        _mm_storeu_pd(
            &bands[(i + bands.size(0) * c) + bands.size(0) * 2 * s],
            _mm_mul_pd(_mm_set1_pd(static_cast<double>(coeffs_lpB_tmp)), r));
      }
      for (int i{numBlocks}; i < b_i; i++) {
        bands[(i + bands.size(0) * c) + bands.size(0) * 2 * s] =
            static_cast<double>(coeffs_lpB_tmp) * SD->f1.rest_data[i];
      }
      rest_size = high_size;
      if (high_size - 1 >= 0) {
        std::copy(&SD->f1.high_data[0], &SD->f1.high_data[high_size],
                  &SD->f1.rest_data[0]);
      }
    }
    coeffs_lpB_tmp = bands.size(0);
    b_i = (bands.size(0) / 2) << 1;
    numBlocks = b_i - 2;
    for (int i{0}; i <= numBlocks; i += 2) {
      r = _mm_loadu_pd(&SD->f1.rest_data[i]);
      _mm_storeu_pd(&bands[(i + bands.size(0) * c) + bands.size(0) * 2 * 2],
                    _mm_mul_pd(_mm_set1_pd(1.0), r));
    }
    for (int i{b_i}; i < coeffs_lpB_tmp; i++) {
      bands[(i + bands.size(0) * c) + bands.size(0) * 2 * 2] =
          SD->f1.rest_data[i];
    }
  }
  //  --- per band
  //  ---------------------------------------------------------------------
  // MAKEFLOORPARAMS Turns the Floor knob and internal values into floor
  // coefficients.
  //    p = mue.makeFloorParams(controls, fs)
  //
  //    Inputs:
  //      controls   struct of control values (see MUE.m, method getControls);
  //                 read here: floorDb (dB) and mlFloorOn (logical)
  //      fs         sample rate in Hz
  //
  //    Output:
  //      p          struct, see mue.computeFloor
  //
  //    See also mue.computeFloor, config.internalValues.
  //  One-pole coefficients from time constants in ms (see mue.makeLoopParams).
  floorParams_attackCoeff = 1.0 - std::exp(-1.0 / (0.002 * state.fs));
  floorParams_releaseCoeff = 1.0 - std::exp(-1.0 / (0.08 * state.fs));
  floorParams_slopeCoeff = 1.0 - std::exp(-1.0 / (0.05 * state.fs));
  //  The classifier acts when the team has enabled it (internal value) and
  //  the user has left the ML Floor switch on.
  out.set_size(in.size(0), 2);
  for (int i{0}; i < loop_ub_tmp; i++) {
    out[i] = 0.0;
  }
  rest_size = bands.size(0);
  useWeighting = (controls.weighting == 1.0);
  if (useWeighting) {
    loopParams_levelOffsetDb = -0.691;
  } else {
    loopParams_levelOffsetDb = 0.0;
  }
  loop_ub_tmp = (rest_size / 2) << 1;
  vectorUB = loop_ub_tmp - 2;
  for (int s{0}; s < 3; s++) {
    f_struct_T law[2];
    //  Floor: measured on the band input, one channel at a time.
    floorControl.set_size(loop_ub, 2, 2);
    for (int k{0}; k < 2; k++) {
      // COMPUTEFLOOR Floor of one band: removes the boost from quiet tails,
      // then expands.
      //    [boostScale, floorCutDb, state, features] = mue.computeFloor(x,
      //    state, p)
      //
      //    Upward compression raises everything below Threshold, including
      //    reverb tails and hiss. The floor measures the level of the band
      //    INPUT (before any gain) and, below the Floor level, first removes
      //    the boost and then lowers the band further.
      //
      //    Inputs:
      //      x       band input of one channel, size [numSamples, 1]
      //      state   [meanSquare; previousLevelDb; slopeDbPerS], size [3, 1]
      //      p       struct from mue.makeFloorParams:
      //                floorDb, kneeDb, expansionRatio, maxCutDb   (dB, dB, :1,
      //                dB) attackCoeff, releaseCoeff, slopeCoeff       (per
      //                sample, 0..1) fs (Hz) classifierOn, classifierWeights
      //                (see mue.classifyTail)
      //
      //    Outputs:
      //      boostScale   0..1, multiplies the upward gain (1 = boost allowed)
      //      floorCutDb   <= 0, extra gain in dB below the Floor
      //      state        memory for the next frame
      //      features     [dB below Floor, level slope in dB/s], size
      //      [numSamples, 2];
      //                   the inputs of the tail-or-note classifier (F25) and
      //                   of its training script
      //
      //    EXTENSION POINT F33: a floor that follows the measured noise level
      //    replaces p.floorDb here; a floor linked across bands combines the
      //    belowDb values of all bands in mue.processFrame.
      //
      //    See also mue.classifyTail, mue.makeFloorParams, mue.runGainLoop.
      coeffs_lpB_tmp = 3 * k + 6 * s;
      merged = state.floor[coeffs_lpB_tmp];
      b_normalizer = state.floor[coeffs_lpB_tmp + 1];
      normalizer = state.floor[coeffs_lpB_tmp + 2];
      high_size = rest_size;
      for (int i{0}; i < rest_size; i++) {
        //  Mean-square level of the band input with separate rise and fall
        //  times.
        highestBark = bands[(i + bands.size(0) * k) + bands.size(0) * 2 * s];
        highestBark *= highestBark;
        if (highestBark > merged) {
          merged += floorParams_attackCoeff * (highestBark - merged);
        } else {
          merged += floorParams_releaseCoeff * (highestBark - merged);
        }
        highestBark = 10.0 * std::log10(merged + 1.0E-12);
        //  1e-12 keeps silence at -120 dB
        //  Smoothed slope of the level in dB per second: negative while a sound
        //  decays.
        normalizer += floorParams_slopeCoeff *
                      ((highestBark - b_normalizer) * state.fs - normalizer);
        b_normalizer = highestBark;
        SD->f1.rest_data[i] = highestBark;
        SD->f1.high_data[i] = normalizer;
      }
      state.floor[coeffs_lpB_tmp] = merged;
      state.floor[coeffs_lpB_tmp + 1] = b_normalizer;
      state.floor[coeffs_lpB_tmp + 2] = normalizer;
      //  How far the input is below the Floor (positive below it).
      for (int i{0}; i <= vectorUB; i += 2) {
        r = _mm_loadu_pd(&SD->f1.rest_data[i]);
        _mm_storeu_pd(&SD->f1.rest_data[i],
                      _mm_sub_pd(_mm_set1_pd(controls.floorDb), r));
      }
      for (int i{loop_ub_tmp}; i < rest_size; i++) {
        SD->f1.rest_data[i] = controls.floorDb - SD->f1.rest_data[i];
      }
      //  0 above the knee, 1 below it, linear in between.
      //  The classifier decides how much of the floor acts (1 everywhere while
      //  it is off).
      // CLASSIFYTAIL Probability that a quiet passage is a tail or steady
      // sound, not a starting note.
      //    tailProbability = mue.classifyTail(belowDb, slopeDbPerS,
      //    classifierOn, weights)
      //
      //    A fixed Floor level acts on every quiet sound, including the start
      //    of a quiet new note. This function lets the Floor hold back while a
      //    band's level rises clearly, and act fully on decaying sound (reverb
      //    tails) and on steady sound (hiss).
      //
      //    Inputs:
      //      belowDb        how far the band input is below Floor, dB (positive
      //      below) slopeDbPerS    smoothed slope of the band input level, dB
      //      per second
      //                     (negative while a sound decays)
      //      classifierOn   false: returns 1 everywhere (the floor is a plain
      //                     threshold rule); true: logistic regression below
      //      weights        [bias, weight of belowDb, weight of slopeDbPerS]
      //
      //    Output:
      //      tailProbability   0..1, same size as belowDb; the Floor acts in
      //                        proportion to it (see mue.computeFloor)
      //
      //    The weights in config.internalValues were fitted by
      //    scripts/trainTailClassifier.m on synthesized notes, hiss and added
      //    reverberation; that script prints the accuracy on clips it did not
      //    use for the fit. FEATURES.md, row F25, states the measured numbers
      //    and the limits (for example, a held quiet note is treated like hiss
      //    once its level has stopped rising).
      //
      //    More inputs (for example the slope of the full-band level) are added
      //    as further elements of weights here and further columns of features
      //    in mue.computeFloor.
      //
      //    See also mue.computeFloor, config.internalValues.
      if (controls.mlFloorOn) {
        coeffs_lpB_tmp = loop_ub_tmp - 2;
        for (int i{0}; i <= coeffs_lpB_tmp; i += 2) {
          r = _mm_loadu_pd(&SD->f1.rest_data[i]);
          r1 = _mm_loadu_pd(&SD->f1.high_data[i]);
          _mm_storeu_pd(
              &SD->f1.high_data[i],
              _mm_mul_pd(
                  _mm_add_pd(_mm_add_pd(_mm_mul_pd(_mm_set1_pd(0.04607), r),
                                        _mm_set1_pd(2.022)),
                             _mm_mul_pd(_mm_set1_pd(-0.08627), r1)),
                  _mm_set1_pd(-1.0)));
        }
        for (int i{loop_ub_tmp}; i < rest_size; i++) {
          SD->f1.high_data[i] = -((0.04607 * SD->f1.rest_data[i] + 2.022) +
                                  -0.08627 * SD->f1.high_data[i]);
        }
        coder::b_exp(SD->f1.high_data, high_size);
        coeffs_lpB_tmp = (high_size / 2) << 1;
        b_i = coeffs_lpB_tmp - 2;
        for (int i{0}; i <= b_i; i += 2) {
          r = _mm_loadu_pd(&SD->f1.high_data[i]);
          r1 = _mm_set1_pd(1.0);
          _mm_storeu_pd(&SD->f1.high_data[i],
                        _mm_div_pd(r1, _mm_add_pd(r, r1)));
        }
        for (int i{coeffs_lpB_tmp}; i < high_size; i++) {
          SD->f1.high_data[i] = 1.0 / (SD->f1.high_data[i] + 1.0);
        }
      } else {
        for (int i{0}; i < rest_size; i++) {
          SD->f1.high_data[i] = 1.0;
        }
      }
      if (rest_size == high_size) {
        high_size = rest_size;
        coeffs_lpB_tmp = rest_size / 2 * 2;
        b_i = coeffs_lpB_tmp - 2;
        for (int i{0}; i <= b_i; i += 2) {
          r = _mm_loadu_pd(&SD->f1.rest_data[i]);
          r = _mm_div_pd(r, _mm_set1_pd(6.0));
          r = _mm_add_pd(r, _mm_set1_pd(0.5));
          _mm_storeu_pd(&dv2[0], r);
          b_state[0] = std::fmax(dv2[0], 0.0);
          b_state[1] = std::fmax(dv2[1], 0.0);
          dv[0] = std::fmin(b_state[0], 1.0);
          dv[1] = std::fmin(b_state[1], 1.0);
          r = _mm_loadu_pd(&dv[0]);
          r1 = _mm_loadu_pd(&SD->f1.high_data[i]);
          r = _mm_mul_pd(r, r1);
          _mm_storeu_pd(&SD->f1.high_data[i], r);
        }
        for (int i{coeffs_lpB_tmp}; i < rest_size; i++) {
          SD->f1.high_data[i] *=
              std::fmin(std::fmax(SD->f1.rest_data[i] / 6.0 + 0.5, 0.0), 1.0);
        }
      } else {
        binary_expand_op_1(SD->f1.high_data, high_size, SD->f1.rest_data,
                           rest_size);
      }
      coeffs_lpB_tmp = floorControl.size(0);
      b_i = (floorControl.size(0) / 2) << 1;
      numBlocks = b_i - 2;
      for (int i{0}; i <= numBlocks; i += 2) {
        r = _mm_loadu_pd(&SD->f1.high_data[i]);
        _mm_storeu_pd(&floorControl[i + floorControl.size(0) * k],
                      _mm_sub_pd(_mm_set1_pd(1.0), r));
      }
      for (int i{b_i}; i < coeffs_lpB_tmp; i++) {
        floorControl[i + floorControl.size(0) * k] = 1.0 - SD->f1.high_data[i];
      }
      if (high_size == rest_size) {
        coeffs_lpB_tmp = floorControl.size(0);
        for (int i{0}; i < coeffs_lpB_tmp; i++) {
          floorControl[(i + floorControl.size(0) * k) +
                       floorControl.size(0) * 2] =
              -std::fmin(SD->f1.high_data[i] *
                             std::fmax(SD->f1.rest_data[i], 0.0),
                         40.0);
        }
      } else {
        binary_expand_op(floorControl, k, SD->f1.high_data, high_size,
                         SD->f1.rest_data, rest_size);
      }
    }
    //  Detector, gain law and gain element.
    // MAKELOOPPARAMS Turns knob values and part deviations into loop
    // coefficients.
    //    p = mue.makeLoopParams(controls, components, state, band) prepares
    //    everything mue.runGainLoop needs for one band and all its channels.
    //
    //    Inputs:
    //      controls     struct of control values (see MUE.m, method
    //      getControls) components   struct from mue.selectComponentSet state
    //      struct from mue.initState (fs, driftC, weighting filter) band band
    //      number, 1 = lowest
    //
    //    Output:
    //      p            struct, see mue.runGainLoop
    //
    //    Where the analog model enters:
    //      - Threshold of each channel = knob + part offset + temperature shift
    //      - loop gain of each channel = nominal * part scale * temperature
    //      scale
    //        (a transistor's transconductance is proportional to 1/T in kelvin)
    //      - attack and release times = knob * part scale
    //      - the short mean-square average takes a quarter of the shorter of
    //        the two times, at most 5 ms (config.internalValues)
    //
    //    Every value is prepared in a local variable and the struct is filled
    //    at the end, because code generation does not allow a struct to gain
    //    fields after it has been read.
    //
    //    See also mue.runGainLoop, mue.makeGainLaw, mue.stepDrift.
    b_normalizer = state.fs;
    //  Which signal the detector reads.
    //  own output: feedback loop
    //  Temperature: offset in degC from the nominal temperature.
    normalizer = 300.0 / (state.driftC + 300.0);
    warped = 0.05 * state.driftC;
    for (int i{0}; i < 2; i++) {
      coeffs_lpB_tmp = s + 3 * i;
      law[i].thresholdDb = (controls.thresholdDb[s] +
                            components.thresholdOffsetDb[coeffs_lpB_tmp]) +
                           warped;
      highestBark = components.loopGainScale[coeffs_lpB_tmp] * normalizer;
      // MAKEGAINLAW Builds the gain-law struct that mue.computeGainDb uses.
      //    law = mue.makeGainLaw(thresholdDb, upwardRatio, downwardRatio,
      //    isFeedback, loopGainScale)
      //
      //    Inputs:
      //      thresholdDb        level the band moves toward, dB
      //      upwardRatio     :1 ratio below Threshold (>= 1; 2 means 2 dB of
      //      input
      //                      change give 1 dB of output change)
      //      downwardRatio   :1 ratio above Threshold (>= 1)
      //      isFeedback      true when the detector reads the gain element's
      //                      output, false when it reads the band input or the
      //                      sidechain
      //      loopGainScale   multiplier of the loop gain from component
      //      deviations
      //                      and temperature (1 = nominal parts)
      //
      //    Output:
      //      law             struct, see mue.computeGainDb
      //
      //    Why two slope formulas: for a ratio R the output must change 1/R dB
      //    per dB of input. A feedback detector sees the output, so the gain
      //    must change (R - 1) dB per dB of detected level. A feedforward
      //    detector sees the input, so the gain must change (1 - 1/R) dB per dB
      //    of detected level. Abel and Berners, "On Peak-Detecting and RMS
      //    Feedback and Feedforward Compressors", AES Convention Paper 5914,
      //    2003 (section 2.1, "Gain Computer"; in Research Papers/) derive the
      //    feedback gain computer for a given static curve in the same way.
      //
      //    See also mue.computeGainDb, config.internalValues.
      //  Depth scales the amount of ratio: 0 gives 1:1, 1 gives the set ratio.
      merged = (((controls.upwardRatio - 1.0) + 1.0) - 1.0) * highestBark;
      highestBark *= ((controls.downwardRatio - 1.0) + 1.0) - 1.0;
      //  Width of the corner at Threshold on each side, in detected level. A
      //  feedback detector reads the output, and near Threshold one dB of
      //  output level stands for (1 + slope) dB of input level, which is the
      //  ratio. Each side is therefore made narrower by its ratio, so that the
      //  corner covers about kneeWidthDb of input level at every ratio. Without
      //  this, a 6 dB corner in output level reached 60 dB of input level at
      //  20:1. A feedforward detector reads the input, so its corner needs no
      //  change.
      law[i].kneeAboveDb = 3.0 / (highestBark + 1.0);
      law[i].kneeBelowDb = 3.0 / (merged + 1.0);
      law[i].slopeUp = merged;
      law[i].slopeDown = highestBark;
      //  One-pole coefficient from a time constant: the average moves about
      //  63 % of the way to a new value in the given time, at any sample rate.
      highestBark =
          controls.attackMs * 0.001 * components.attackScale[coeffs_lpB_tmp];
      merged =
          controls.releaseMs * 0.001 * components.releaseScale[coeffs_lpB_tmp];
      blockMean[i] =
          std::fmin(1.0 - std::exp(-1.0 / (highestBark * b_normalizer)), 0.5);
      blockSize[i] =
          std::fmin(1.0 - std::exp(-1.0 / (merged * b_normalizer)), 0.5);
      //  The short mean-square average must be faster than attack and release,
      //  or the two stages would make the feedback loop overshoot.
      shifted[i] = std::fmin(
          1.0 - std::exp(-1.0 / (std::fmin(0.005, 0.25 * std::fmin(highestBark,
                                                                   merged)) *
                                 b_normalizer)),
          0.5);
      std::copy(&state.loop[s * 16 + i * 8],
                &state.loop[static_cast<int>(
                    static_cast<unsigned int>(s * 16 + i * 8) + 8U)],
                &dv1[i * 8]);
    }
    // RUNGAINLOOP Detector, gain law and gain element of one MUE band (all
    // channels).
    //    [y, state, gainDb] = mue.runGainLoop(x, sidechain, floorControl,
    //    state, p) runs the automatic gain control loop of one band sample by
    //    sample:
    //
    //      detector input -> weighting -> square -> stereo link
    //                     -> short mean-square average -> level in dB
    //                     -> attack/release smoothing of the level in dB
    //      level -> gain law (mue.computeGainDb) -> floor -> gain element ->
    //      output
    //
    //    In the feedback path the detector input is the gain element's own
    //    previous output sample, so the loop measures what it has already done,
    //    as in an analog feedback compressor.
    //
    //    Inputs:
    //      x              band input, size [numSamples, numChannels]
    //      sidechain      external detector signal of this band, same size as x
    //                     (used only when p.detectorSource is 2)
    //      floorControl   from mue.computeFloor, size [numSamples, numChannels,
    //      2]:
    //                     (:,:,1) boostScale 0..1, (:,:,2) floorCutDb <= 0
    //      state          size [8, numChannels], one column per channel:
    //                     [meanSquare; previousOutput; loopGain; z1; z2; z3;
    //                     z4; levelDb] (z1..z4 are the weighting filter memory;
    //                     levelDb starts at -120, see mue.initState)
    //      p              struct from mue.makeLoopParams:
    //                       law              gain laws, struct array [1,
    //                       numChannels] meanSquareCoeff  per-sample
    //                       coefficient of the short
    //                                        mean-square average, [1,
    //                                        numChannels]
    //                       attackCoeff      per-sample coefficient while the
    //                       level
    //                                        in dB rises, size [1, numChannels]
    //                       releaseCoeff     the same while the level falls
    //                       detectorSource   0 own output (feedback), 1 band
    //                       input
    //                                        (feedforward), 2 external
    //                                        sidechain
    //                       useWeighting     true: K-weighting before the
    //                       square weightB, weightA K-weighting biquads, size
    //                       [2, 3] levelOffsetDb    dB added to the detected
    //                       level compensateLoop   true: divide the attack and
    //                       release
    //                                        coefficients by (1 + loop gain)
    //                       stereoLink       0..1; 1 = all channels detect the
    //                                        same (mean) power
    //
    //    Outputs:
    //      y        gain element output, same size as x
    //      state    memory for the next frame
    //      gainDb   applied gain in dB per sample, same size as x
    //
    //    Why two smoothing stages: the short mean-square average gives the true
    //    (RMS or K-weighted) level without leaning toward the peaks. Attack and
    //    release then act on that level in dB, so the time a level change takes
    //    does not depend on how large the change is, and the Attack and Release
    //    knobs mean the same for a 2 dB step and a 30 dB step. Giannoulis,
    //    Massberg and Reiss, "Digital Dynamic Range Compressor Design - A
    //    Tutorial and Analysis", JAES 2012 (in Research Papers/) prefer a
    //    detector in the log domain for the same reason: its trajectory is
    //    exponential in decibels. They place it after the gain computer; MUE
    //    smooths the level before the gain law, because its detector sits
    //    inside a feedback loop.
    //
    //    Loop stability and times: in a feedback compressor the time constant
    //    is scaled by the instantaneous compression ratio, compared with a
    //    feedforward compressor that has the same detector (Abel and Berners,
    //    "On Peak-Detecting and RMS Feedback and Feedforward Compressors", AES
    //    Convention Paper 5914, 2003, in Research Papers/). Here 1 + loop gain
    //    is that ratio. Dividing the attack and release coefficients by
    //    (1 + loop gain) therefore makes the closed loop react with the times
    //    set by the knobs and keeps the loop stable at every ratio.
    //
    //    EXTENSION POINT F26: transistor gain-cell law. Replace the line marked
    //    "gain element" below; available there: x(n,c), totalGainDb, p. Extend
    //    tests/runGainLoopTest.m.
    //    EXTENSION POINT F28: vactrol gain element (release that slows with
    //    recent level) goes in the same place and needs one more state row.
    //    EXTENSION POINT F29, F31, F32: signal-dependent release, a transient
    //    and sustain split, and a choice of absolute value or square go at the
    //    block marked "rectifier" and the block marked "attack and release".
    //
    //    See also mue.computeGainDb, mue.computeFloor, mue.makeLoopParams.
    y.set_size(rest_size, 2);
    for (int i{0}; i < rest_size; i++) {
      double d;
      double meanPower;
      //  --- detector input, weighting and rectifier of every channel
      //  ---------- previous output sample
      if (useWeighting) {
        //  Two biquads in transposed direct form II (shelf, then high-pass).
        highestBark = state.weightB[0] * dv1[1] + dv1[3];
        dv1[3] = (dv1[1] * state.weightB[2] - state.weightA[2] * highestBark) +
                 dv1[4];
        dv1[4] = dv1[1] * state.weightB[4] - state.weightA[4] * highestBark;
        merged = state.weightB[1] * highestBark + dv1[5];
        dv1[5] = (state.weightB[3] * highestBark - state.weightA[3] * merged) +
                 dv1[6];
        dv1[6] = state.weightB[5] * highestBark - state.weightA[5] * merged;
      } else {
        merged = dv1[1];
      }
      //  --- rectifier: squaring gives the instantaneous power -------------
      //  1e-25 keeps the average away from denormal numbers in silence.
      d = merged * merged + 1.0E-25;
      b_normalizer = d;
      powerSum = d;
      //  previous output sample
      if (useWeighting) {
        //  Two biquads in transposed direct form II (shelf, then high-pass).
        highestBark = state.weightB[0] * dv1[9] + dv1[11];
        dv1[11] = (state.weightB[2] * dv1[9] - state.weightA[2] * highestBark) +
                  dv1[12];
        dv1[12] = state.weightB[4] * dv1[9] - state.weightA[4] * highestBark;
        merged = state.weightB[1] * highestBark + dv1[13];
        dv1[13] = (state.weightB[3] * highestBark - state.weightA[3] * merged) +
                  dv1[14];
        dv1[14] = state.weightB[5] * highestBark - state.weightA[5] * merged;
      } else {
        merged = dv1[9];
      }
      //  --- rectifier: squaring gives the instantaneous power -------------
      //  1e-25 keeps the average away from denormal numbers in silence.
      d = merged * merged + 1.0E-25;
      powerSum += d;
      meanPower = powerSum / 2.0;
      //  --- stereo link: move each channel's power toward the mean --------
      //  --- short mean-square average, the same for rising and falling ----
      highestBark =
          dv1[0] +
          shifted[0] * ((b_normalizer + (meanPower - b_normalizer)) - dv1[0]);
      dv1[0] = highestBark;
      highestBark =
          10.0 * std::log10(highestBark + 1.0E-12) + loopParams_levelOffsetDb;
      //  --- attack and release: smoothing of the level in dB ---------------
      if (highestBark > dv1[7]) {
        merged = blockMean[0];
      } else {
        merged = blockSize[0];
      }
      merged /= dv1[2] + 1.0;
      highestBark = dv1[7] + merged * (highestBark - dv1[7]);
      dv1[7] = highestBark;
      //  --- gain law -------------------------------------------------------
      // COMPUTEGAINDB Static gain law of one MUE band: boost below Threshold,
      // cut above.
      //    [gainDb, loopGain] = mue.computeGainDb(levelDb, law) returns the
      //    gain that the gain element should apply for a detected level.
      //
      //    Inputs:
      //      levelDb   detected level in dB (scalar or array)
      //      law       struct from mue.makeGainLaw with the fields
      //                  thresholdDb     level the loop moves toward, dB
      //                  slopeUp      dB of boost per dB below Threshold (>= 0)
      //                  slopeDown    dB of cut per dB above Threshold (>= 0)
      //                  kneeAboveDb  how far above Threshold, in detected
      //                  level,
      //                               the corner at Threshold starts, dB (>= 0)
      //                  kneeBelowDb  how far below Threshold, in detected
      //                  level,
      //                               the corner at Threshold ends, dB (>= 0)
      //                  limitKneeDb  width of the corners at the largest boost
      //                               and the largest cut, dB (>= 0)
      //                  maxBoostDb   largest boost, dB (> 0)
      //                  maxCutDb     largest cut, dB (> 0)
      //
      //    Outputs:
      //      gainDb    gain to apply in dB, same size as levelDb
      //                (-maxCutDb <= gainDb <= maxBoostDb)
      //      loopGain  how many dB the gain changes per dB of level change
      //                (>= 0); mue.runGainLoop uses it to keep the feedback
      //                loop stable and its times equal to the knob values
      //
      //    The law has three corners: at Threshold (when slopeUp differs from
      //    slopeDown), at the largest boost and at the largest cut. Each corner
      //    is replaced by a quadratic section, the knee form of Giannoulis,
      //    Massberg and Reiss, "Digital Dynamic Range Compressor Design - A
      //    Tutorial and Analysis", JAES 2012 (see Research Papers/), applied
      //    here to all three corners. The corner at Threshold may reach further
      //    on one side than on the other (kneeAboveDb, kneeBelowDb):
      //    mue.makeGainLaw makes each side narrower by its ratio, so that with
      //    a feedback detector the corner covers the same width of INPUT level
      //    at every ratio. With equal sides the section is the quadratic knee
      //    of the paper.
      //
      //    EXTENSION POINT F10: a Knee knob only needs the knee width in
      //    mue.makeGainLaw to come from a control instead of
      //    config.internalValues.
      //
      //    See also mue.makeGainLaw, mue.runGainLoop.
      //  Error in dB: positive when the level is below Threshold (boost
      //  wanted).
      b_normalizer = law[0].thresholdDb - highestBark;
      //  Corner at Threshold, then the smooth limit at the largest boost (the
      //  gain element cannot give more), then the same limit form applied to
      //  the negated gain for the largest cut.
      // TARGETCORNER Gain at Threshold: slopeDown above, slopeUp below, one
      // smooth corner.
      //    The two straight lines (gain = slopeDown*error above Threshold and
      //    slopeUp*error below it) meet at Threshold. Between error =
      //    -kneeAboveDb and error = +kneeBelowDb they are replaced by a
      //    quadratic Bezier curve whose control point is that meeting point, so
      //    the curve touches both lines at its ends and its slope moves
      //    smoothly from slopeDown to slopeUp. Outside the corner the curve is
      //    the straight lines themselves.
      powerSum = std::fmax(law[0].kneeAboveDb, 1.0E-6);
      //  avoids a division by zero for a hard knee
      belowDb = std::fmax(law[0].kneeBelowDb, 1.0E-6);
      //  Distance into the corner from its upper-level end (0 to aboveDb +
      //  belowDb).
      highestBark = b_normalizer + powerSum;
      merged = std::fmin(std::fmax(highestBark, 0.0), powerSum + belowDb);
      //  Curve parameter t (0 at the upper-level end, 1 at the lower-level
      //  end): the root in [0, 1] of the Bezier abscissa equation (belowDb -
      //  aboveDb)*t^2 + 2*aboveDb*t = insideDb, written in a form that stays
      //  accurate when the two sides are equal.
      warped = merged / (powerSum + std::sqrt(powerSum * powerSum +
                                              (belowDb - powerSum) * merged));
      //  Gain on the curve, plus the straight lines beyond each end of the
      //  corner.
      normalizer = law[0].slopeUp * belowDb;
      highestBark =
          ((-law[0].slopeDown * powerSum * ((1.0 - warped) * (1.0 - warped)) +
            normalizer * (warped * warped)) +
           law[0].slopeDown * std::fmin(highestBark, 0.0)) +
          law[0].slopeUp * std::fmax(b_normalizer - belowDb, 0.0);
      //  Slope of the curve (dGain/dError): a weighted mean of the two slopes,
      //  equal to slopeDown or slopeUp outside the corner.
      //  avoids a division by zero for a hard knee
      // SOFTUPPERLIMIT Limits value to limit with a quadratic transition of
      // width kneeDb.
      //    slope is the derivative of limited with respect to value (1 below
      //    the knee, 0 above it).
      b_normalizer = std::fmin(std::fmax(highestBark - 12.0, 0.0), 6.0);
      highestBark = -((highestBark - b_normalizer * b_normalizer / 12.0) -
                      std::fmax(highestBark - 18.0, 0.0));
      // SOFTUPPERLIMIT Limits value to limit with a quadratic transition of
      // width kneeDb.
      //    slope is the derivative of limited with respect to value (1 below
      //    the knee, 0 above it).
      merged = std::fmin(std::fmax(highestBark - 33.0, 0.0), 6.0);
      highestBark = -((highestBark - merged * merged / 12.0) -
                      std::fmax(highestBark - 39.0, 0.0));
      dv1[2] =
          (law[0].slopeDown * powerSum * (1.0 - warped) + normalizer * warped) /
          (powerSum * (1.0 - warped) + belowDb * warped) *
          (1.0 - b_normalizer / 6.0) * (1.0 - merged / 6.0);
      //  --- floor: scale the boost, keep the cut, add the floor's own cut -
      //  --- gain element ---------------------------------------------------
      coeffs_lpB_tmp = bands.size(0) * 2 * s;
      highestBark =
          bands[i + coeffs_lpB_tmp] *
          rt_powd_snf(10.0, ((std::fmax(highestBark, 0.0) * floorControl[i] +
                              std::fmin(highestBark, 0.0)) +
                             floorControl[i + floorControl.size(0) * 2]) /
                                20.0);
      dv1[1] = highestBark;
      y[i] = highestBark;
      //  --- stereo link: move each channel's power toward the mean --------
      //  --- short mean-square average, the same for rising and falling ----
      highestBark = dv1[8] + shifted[1] * ((d + (meanPower - d)) - dv1[8]);
      dv1[8] = highestBark;
      highestBark =
          10.0 * std::log10(highestBark + 1.0E-12) + loopParams_levelOffsetDb;
      //  --- attack and release: smoothing of the level in dB ---------------
      if (highestBark > dv1[15]) {
        merged = blockMean[1];
      } else {
        merged = blockSize[1];
      }
      merged /= dv1[10] + 1.0;
      highestBark = dv1[15] + merged * (highestBark - dv1[15]);
      dv1[15] = highestBark;
      //  --- gain law -------------------------------------------------------
      // COMPUTEGAINDB Static gain law of one MUE band: boost below Threshold,
      // cut above.
      //    [gainDb, loopGain] = mue.computeGainDb(levelDb, law) returns the
      //    gain that the gain element should apply for a detected level.
      //
      //    Inputs:
      //      levelDb   detected level in dB (scalar or array)
      //      law       struct from mue.makeGainLaw with the fields
      //                  thresholdDb     level the loop moves toward, dB
      //                  slopeUp      dB of boost per dB below Threshold (>= 0)
      //                  slopeDown    dB of cut per dB above Threshold (>= 0)
      //                  kneeAboveDb  how far above Threshold, in detected
      //                  level,
      //                               the corner at Threshold starts, dB (>= 0)
      //                  kneeBelowDb  how far below Threshold, in detected
      //                  level,
      //                               the corner at Threshold ends, dB (>= 0)
      //                  limitKneeDb  width of the corners at the largest boost
      //                               and the largest cut, dB (>= 0)
      //                  maxBoostDb   largest boost, dB (> 0)
      //                  maxCutDb     largest cut, dB (> 0)
      //
      //    Outputs:
      //      gainDb    gain to apply in dB, same size as levelDb
      //                (-maxCutDb <= gainDb <= maxBoostDb)
      //      loopGain  how many dB the gain changes per dB of level change
      //                (>= 0); mue.runGainLoop uses it to keep the feedback
      //                loop stable and its times equal to the knob values
      //
      //    The law has three corners: at Threshold (when slopeUp differs from
      //    slopeDown), at the largest boost and at the largest cut. Each corner
      //    is replaced by a quadratic section, the knee form of Giannoulis,
      //    Massberg and Reiss, "Digital Dynamic Range Compressor Design - A
      //    Tutorial and Analysis", JAES 2012 (see Research Papers/), applied
      //    here to all three corners. The corner at Threshold may reach further
      //    on one side than on the other (kneeAboveDb, kneeBelowDb):
      //    mue.makeGainLaw makes each side narrower by its ratio, so that with
      //    a feedback detector the corner covers the same width of INPUT level
      //    at every ratio. With equal sides the section is the quadratic knee
      //    of the paper.
      //
      //    EXTENSION POINT F10: a Knee knob only needs the knee width in
      //    mue.makeGainLaw to come from a control instead of
      //    config.internalValues.
      //
      //    See also mue.makeGainLaw, mue.runGainLoop.
      //  Error in dB: positive when the level is below Threshold (boost
      //  wanted).
      b_normalizer = law[1].thresholdDb - highestBark;
      //  Corner at Threshold, then the smooth limit at the largest boost (the
      //  gain element cannot give more), then the same limit form applied to
      //  the negated gain for the largest cut.
      // TARGETCORNER Gain at Threshold: slopeDown above, slopeUp below, one
      // smooth corner.
      //    The two straight lines (gain = slopeDown*error above Threshold and
      //    slopeUp*error below it) meet at Threshold. Between error =
      //    -kneeAboveDb and error = +kneeBelowDb they are replaced by a
      //    quadratic Bezier curve whose control point is that meeting point, so
      //    the curve touches both lines at its ends and its slope moves
      //    smoothly from slopeDown to slopeUp. Outside the corner the curve is
      //    the straight lines themselves.
      powerSum = std::fmax(law[1].kneeAboveDb, 1.0E-6);
      //  avoids a division by zero for a hard knee
      belowDb = std::fmax(law[1].kneeBelowDb, 1.0E-6);
      //  Distance into the corner from its upper-level end (0 to aboveDb +
      //  belowDb).
      highestBark = b_normalizer + powerSum;
      merged = std::fmin(std::fmax(highestBark, 0.0), powerSum + belowDb);
      //  Curve parameter t (0 at the upper-level end, 1 at the lower-level
      //  end): the root in [0, 1] of the Bezier abscissa equation (belowDb -
      //  aboveDb)*t^2 + 2*aboveDb*t = insideDb, written in a form that stays
      //  accurate when the two sides are equal.
      warped = merged / (powerSum + std::sqrt(powerSum * powerSum +
                                              (belowDb - powerSum) * merged));
      //  Gain on the curve, plus the straight lines beyond each end of the
      //  corner.
      normalizer = law[1].slopeUp * belowDb;
      highestBark =
          ((-law[1].slopeDown * powerSum * ((1.0 - warped) * (1.0 - warped)) +
            normalizer * (warped * warped)) +
           law[1].slopeDown * std::fmin(highestBark, 0.0)) +
          law[1].slopeUp * std::fmax(b_normalizer - belowDb, 0.0);
      //  Slope of the curve (dGain/dError): a weighted mean of the two slopes,
      //  equal to slopeDown or slopeUp outside the corner.
      //  avoids a division by zero for a hard knee
      // SOFTUPPERLIMIT Limits value to limit with a quadratic transition of
      // width kneeDb.
      //    slope is the derivative of limited with respect to value (1 below
      //    the knee, 0 above it).
      b_normalizer = std::fmin(std::fmax(highestBark - 12.0, 0.0), 6.0);
      highestBark = -((highestBark - b_normalizer * b_normalizer / 12.0) -
                      std::fmax(highestBark - 18.0, 0.0));
      // SOFTUPPERLIMIT Limits value to limit with a quadratic transition of
      // width kneeDb.
      //    slope is the derivative of limited with respect to value (1 below
      //    the knee, 0 above it).
      merged = std::fmin(std::fmax(highestBark - 33.0, 0.0), 6.0);
      highestBark = -((highestBark - merged * merged / 12.0) -
                      std::fmax(highestBark - 39.0, 0.0));
      dv1[10] =
          (law[1].slopeDown * powerSum * (1.0 - warped) + normalizer * warped) /
          (powerSum * (1.0 - warped) + belowDb * warped) *
          (1.0 - b_normalizer / 6.0) * (1.0 - merged / 6.0);
      //  --- floor: scale the boost, keep the cut, add the floor's own cut -
      //  --- gain element ---------------------------------------------------
      b_i = i + floorControl.size(0);
      highestBark =
          bands[(i + bands.size(0)) + coeffs_lpB_tmp] *
          rt_powd_snf(10.0, ((std::fmax(highestBark, 0.0) * floorControl[b_i] +
                              std::fmin(highestBark, 0.0)) +
                             floorControl[b_i + floorControl.size(0) * 2]) /
                                20.0);
      dv1[9] = highestBark;
      y[i + y.size(0)] = highestBark;
    }
    std::copy(&dv1[0], &dv1[16], &state.loop[s * 16]);
    //  Saturation after the gain element (peak compression).
    if (controls.saturationOn) {
      // SATURATE Soft saturation after the gain element; acts as peak
      // compression.
      //    y = mue.saturate(x, ceilingLin) leaves small signals unchanged and
      //    bends large ones smoothly toward +/- ceilingLin, so that the short
      //    level overshoot at the start of a note (before the detector has
      //    reacted) is compressed instead of clipped.
      //
      //    Inputs:
      //      x            signal (any size), linear amplitude
      //      ceilingLin   level the output approaches, linear amplitude (> 0)
      //
      //    Output:
      //      y            same size as x, |y| < ceilingLin
      //
      //    The curve is ceiling * tanh(x / ceiling): slope 1 at zero, so levels
      //    well below the ceiling pass without change.
      //
      //    EXTENSION POINT F26: replace tanh with the transfer curve of the
      //    modeled transistor stage.
      //    EXTENSION POINT F34: lower ceilingLin while the gain reduction is
      //    large (power-supply sag), or raise the drive with gain reduction.
      //    EXTENSION POINT F35: this memoryless curve creates harmonics above
      //    half the sample rate; add oversampling or antiderivative
      //    anti-aliasing here.
      //
      //    See also mue.processFrame.
      coeffs_lpB_tmp = y.size(0) << 1;
      for (int i{0}; i < coeffs_lpB_tmp; i++) {
        y[i] = std::tanh(y[i]);
      }
    }
    //  Mute and band gain, then add the band to the output.
    if (!controls.mute[s]) {
      highestBark = rt_powd_snf(10.0, controls.bandGainDb[s] / 20.0);
      if (out.size(0) == y.size(0)) {
        coeffs_lpB_tmp = out.size(0) << 1;
        out.set_size(out.size(0), 2);
        b_i = (coeffs_lpB_tmp / 2) << 1;
        numBlocks = b_i - 2;
        for (int i{0}; i <= numBlocks; i += 2) {
          r = _mm_loadu_pd(&y[i]);
          r1 = _mm_loadu_pd(&out[i]);
          _mm_storeu_pd(
              &out[i], _mm_add_pd(r1, _mm_mul_pd(r, _mm_set1_pd(highestBark))));
        }
        for (int i{b_i}; i < coeffs_lpB_tmp; i++) {
          out[i] = out[i] + y[i] * highestBark;
        }
      } else {
        binary_expand_op_3(out, y, highestBark);
      }
    }
  }
  //  --- final stage
  //  --------------------------------------------------------------- Auto gain
  //  matches the loudness of the sum of the bands to the loudness of the input.
  if (controls.autoGainOn) {
    y.set_size(out.size(0), 2);
    b_i = out.size(0) * out.size(1) - 1;
    for (int i{0}; i <= b_i; i++) {
      y[i] = out[i];
    }
    b_applyAutoGain(SD, in, y, state.autoGain, state.weightB, state.weightA,
                    1.0 - std::exp(-1.0 / state.fs), out);
  }
  highestBark = rt_powd_snf(10.0, controls.outputGainDb / 20.0);
  b_i = out.size(0) << 1;
  out.set_size(out.size(0), 2);
  coeffs_lpB_tmp = (b_i / 2) << 1;
  numBlocks = coeffs_lpB_tmp - 2;
  for (int i{0}; i <= numBlocks; i += 2) {
    r = _mm_loadu_pd(&out[i]);
    _mm_storeu_pd(&out[i], _mm_mul_pd(r, _mm_set1_pd(highestBark)));
  }
  for (int i{coeffs_lpB_tmp}; i < b_i; i++) {
    out[i] = out[i] * highestBark;
  }
  //  The bands were limited one by one, but their sum can still exceed the
  //  ceiling, so the sum goes through the same soft saturation. It comes last,
  //  after Auto Gain and Output, as in the output stage of analog equipment:
  //  with Saturation on nothing after it can raise the signal above the
  //  ceiling, and Output above 0 dB drives the saturation instead of clipping.
  //  Measured before this order (Saturation on, Output 0 dB): Auto Gain raised
  //  a hot bass line to +4.7 dBFS, and Output +3 dB a drum loop to +2.7 dBFS.
  if (controls.saturationOn) {
    // SATURATE Soft saturation after the gain element; acts as peak
    // compression.
    //    y = mue.saturate(x, ceilingLin) leaves small signals unchanged and
    //    bends large ones smoothly toward +/- ceilingLin, so that the short
    //    level overshoot at the start of a note (before the detector has
    //    reacted) is compressed instead of clipped.
    //
    //    Inputs:
    //      x            signal (any size), linear amplitude
    //      ceilingLin   level the output approaches, linear amplitude (> 0)
    //
    //    Output:
    //      y            same size as x, |y| < ceilingLin
    //
    //    The curve is ceiling * tanh(x / ceiling): slope 1 at zero, so levels
    //    well below the ceiling pass without change.
    //
    //    EXTENSION POINT F26: replace tanh with the transfer curve of the
    //    modeled transistor stage.
    //    EXTENSION POINT F34: lower ceilingLin while the gain reduction is
    //    large (power-supply sag), or raise the drive with gain reduction.
    //    EXTENSION POINT F35: this memoryless curve creates harmonics above
    //    half the sample rate; add oversampling or antiderivative anti-aliasing
    //    here.
    //
    //    See also mue.processFrame.
    coder::b_tanh(out);
  }
}

} // namespace mue
static double rt_powd_snf(double u0, double u1)
{
  double y;
  if (std::isnan(u0) || std::isnan(u1)) {
    y = rtNaN;
  } else {
    double d;
    y = std::abs(u0);
    d = std::abs(u1);
    if (std::isinf(u1)) {
      if (y == 1.0) {
        y = 1.0;
      } else if (y > 1.0) {
        if (u1 > 0.0) {
          y = rtInf;
        } else {
          y = 0.0;
        }
      } else if (u1 > 0.0) {
        y = 0.0;
      } else {
        y = rtInf;
      }
    } else if (d == 0.0) {
      y = 1.0;
    } else if (d == 1.0) {
      if (u1 > 0.0) {
        y = u0;
      } else {
        y = 1.0 / u0;
      }
    } else if (u1 == 2.0) {
      y = u0 * u0;
    } else if ((u1 == 0.5) && (u0 >= 0.0)) {
      y = std::sqrt(u0);
    } else if ((u0 < 0.0) && (u1 > std::floor(u1))) {
      y = rtNaN;
    } else {
      y = std::pow(u0, u1);
    }
  }
  return y;
}

derivedAudioPlugin::derivedAudioPlugin() = default;

derivedAudioPlugin::~derivedAudioPlugin() = default;

void MUE_initialize(MUEStackData *SD)
{
  getPluginInstance_new(SD);
  getPluginInstance_init(SD);
}

void MUE_terminate(MUEStackData *SD)
{
  getPluginInstance_delete(SD);
}

void createPluginInstance(MUEStackData *SD, unsigned long long)
{
  getPluginInstance(SD);
}

int getLatencyInSamplesCImpl(MUEStackData *SD)
{
  derivedAudioPlugin *plugin;
  plugin = getPluginInstance(SD);
  return plugin->PrivateLatency;
}

void onParamChangeCImpl(MUEStackData *SD, int paramIdx, double b_value)
{
  static const MueWeighting rv1[2]{MueWeighting::KWeighted,
                                   MueWeighting::FlatRMS};
  static const MueXoverType rv[2]{MueXoverType::LinkwitzRiley24,
                                  MueXoverType::StateVariable12};
  derivedAudioPlugin *plugin;
  plugin = getPluginInstance(SD);
  switch (paramIdx) {
  case 0:
    plugin->XoverType = rv[static_cast<int>(b_value + 1.0) - 1];
    break;
  case 1:
    plugin->LowXoverHz = b_value;
    break;
  case 2:
    plugin->HighXoverHz = b_value;
    break;
  case 3:
    plugin->XoverP1 = b_value;
    break;
  case 4:
    plugin->XoverP2 = b_value;
    break;
  case 5:
    plugin->Weighting = rv1[static_cast<int>(b_value + 1.0) - 1];
    break;
  case 6:
    plugin->UpwardRatio = b_value;
    break;
  case 7:
    plugin->DownwardRatio = b_value;
    break;
  case 8:
    plugin->AttackMs = b_value;
    break;
  case 9:
    plugin->ReleaseMs = b_value;
    break;
  case 10:
    plugin->FloorDb = b_value;
    break;
  case 11:
    plugin->LowThresholdDb = b_value;
    break;
  case 12:
    plugin->MidThresholdDb = b_value;
    break;
  case 13:
    plugin->HighThresholdDb = b_value;
    break;
  case 14:
    plugin->LowGainDb = b_value;
    break;
  case 15:
    plugin->MidGainDb = b_value;
    break;
  case 16:
    plugin->HighGainDb = b_value;
    break;
  case 17:
    plugin->LowMute = (b_value != 0.0);
    break;
  case 18:
    plugin->MidMute = (b_value != 0.0);
    break;
  case 19:
    plugin->HighMute = (b_value != 0.0);
    break;
  case 20:
    plugin->Saturation = (b_value != 0.0);
    break;
  case 21:
    plugin->ComponentVariation = (b_value != 0.0);
    break;
  case 22:
    plugin->LRMismatch = (b_value != 0.0);
    break;
  case 23:
    plugin->TempComp = (b_value != 0.0);
    break;
  case 24:
    plugin->AutoGain = (b_value != 0.0);
    break;
  case 25:
    plugin->OutputGainDb = b_value;
    break;
  case 26:
    plugin->MlFloor = (b_value != 0.0);
    break;
  case 27:
    plugin->Bypass = (b_value != 0.0);
    break;
  }
}

void processEntryPoint(MUEStackData *SD, double samplesPerFrame,
                       const double i1_data[], const int i1_size[1],
                       const double i2_data[], const int i2_size[1],
                       double o1_data[], int o1_size[1], double o2_data[],
                       int o2_size[1])
{
  derivedAudioPlugin *plugin;
  coder::array<double, 2U> result;
  coder::array<double, 2U> t1;
  c_struct_T r;
  d_struct_T b_expl_temp;
  e_struct_T expl_temp;
  double controls_attackMs;
  double controls_downwardRatio;
  double controls_floorDb;
  double controls_outputGainDb;
  double controls_releaseMs;
  double controls_upwardRatio;
  int controls_weighting;
  int loop_ub;
  boolean_T controls_autoGainOn;
  boolean_T controls_mlFloorOn;
  boolean_T controls_saturationOn;
  boolean_T controls_tempComp;
  boolean_T mismatchOn;
  boolean_T variationOn;
  plugin = getPluginInstance(SD);
  loop_ub = i1_size[0];
  result.set_size(i1_size[0], 2);
  if (loop_ub - 1 >= 0) {
    std::copy(&i1_data[0], &i1_data[loop_ub], &result[0]);
  }
  loop_ub = i2_size[0];
  for (int i{0}; i < loop_ub; i++) {
    result[i + result.size(0)] = i2_data[i];
  }
  //  in, out: [numSamples, 2]. All signal processing is in +mue.
  //  Collects the control values into the struct that +mue expects.
  //  Band values are column vectors, band 1 = low.
  loop_ub = static_cast<int>(plugin->XoverType);
  expl_temp.xoverHz[0] = plugin->LowXoverHz;
  expl_temp.xoverHz[1] = plugin->HighXoverHz;
  expl_temp.xoverRes[0] = plugin->XoverP1;
  expl_temp.xoverRes[1] = plugin->XoverP2;
  controls_weighting = static_cast<int>(plugin->Weighting);
  controls_upwardRatio = plugin->UpwardRatio;
  controls_downwardRatio = plugin->DownwardRatio;
  controls_attackMs = plugin->AttackMs;
  controls_releaseMs = plugin->ReleaseMs;
  controls_floorDb = plugin->FloorDb;
  expl_temp.thresholdDb[0] = plugin->LowThresholdDb;
  expl_temp.thresholdDb[1] = plugin->MidThresholdDb;
  expl_temp.thresholdDb[2] = plugin->HighThresholdDb;
  expl_temp.bandGainDb[0] = plugin->LowGainDb;
  expl_temp.bandGainDb[1] = plugin->MidGainDb;
  expl_temp.bandGainDb[2] = plugin->HighGainDb;
  expl_temp.mute[0] = plugin->LowMute;
  expl_temp.mute[1] = plugin->MidMute;
  expl_temp.mute[2] = plugin->HighMute;
  controls_saturationOn = plugin->Saturation;
  controls_tempComp = plugin->TempComp;
  controls_autoGainOn = plugin->AutoGain;
  controls_mlFloorOn = plugin->MlFloor;
  controls_outputGainDb = plugin->OutputGainDb;
  for (int i{0}; i < 6; i++) {
    b_expl_temp.thresholdOffsetDb[i] =
        plugin->pDrawnComponents.thresholdOffsetDb[i];
    b_expl_temp.loopGainScale[i] = plugin->pDrawnComponents.loopGainScale[i];
    b_expl_temp.attackScale[i] = plugin->pDrawnComponents.attackScale[i];
    b_expl_temp.releaseScale[i] = plugin->pDrawnComponents.releaseScale[i];
  }
  b_expl_temp.xoverFreqScale[0] = plugin->pDrawnComponents.xoverFreqScale[0];
  b_expl_temp.xoverResScale[0] = plugin->pDrawnComponents.xoverResScale[0];
  b_expl_temp.xoverFreqScale[1] = plugin->pDrawnComponents.xoverFreqScale[1];
  b_expl_temp.xoverResScale[1] = plugin->pDrawnComponents.xoverResScale[1];
  b_expl_temp.xoverFreqScale[2] = plugin->pDrawnComponents.xoverFreqScale[2];
  b_expl_temp.xoverResScale[2] = plugin->pDrawnComponents.xoverResScale[2];
  b_expl_temp.xoverFreqScale[3] = plugin->pDrawnComponents.xoverFreqScale[3];
  b_expl_temp.xoverResScale[3] = plugin->pDrawnComponents.xoverResScale[3];
  variationOn = plugin->ComponentVariation;
  mismatchOn = plugin->LRMismatch;
  // SELECTCOMPONENTSET Applies the Component variation and L/R mismatch
  // switches.
  //    components = mue.selectComponentSet(drawn, variationOn, mismatchOn)
  //
  //    Inputs:
  //      drawn         struct from mue.drawComponentSet (the unit as drawn)
  //      variationOn   false: every part is nominal (no deviation at all)
  //      mismatchOn    false: the right channel uses the left channel's parts,
  //                    so both channels behave the same; true: each channel
  //                    keeps its own parts, as two hardware units would
  //
  //    Output:
  //      components    struct with the same fields and sizes as drawn
  //
  //    See also mue.drawComponentSet, mue.processFrame.
  if (!variationOn) {
    for (int i{0}; i < 6; i++) {
      b_expl_temp.thresholdOffsetDb[i] = 0.0;
      b_expl_temp.loopGainScale[i] = 1.0;
      b_expl_temp.attackScale[i] = 1.0;
      b_expl_temp.releaseScale[i] = 1.0;
    }
    b_expl_temp.xoverFreqScale[0] = 1.0;
    b_expl_temp.xoverResScale[0] = 1.0;
    b_expl_temp.xoverFreqScale[1] = 1.0;
    b_expl_temp.xoverResScale[1] = 1.0;
    b_expl_temp.xoverFreqScale[2] = 1.0;
    b_expl_temp.xoverResScale[2] = 1.0;
    b_expl_temp.xoverFreqScale[3] = 1.0;
    b_expl_temp.xoverResScale[3] = 1.0;
  } else if (!mismatchOn) {
    b_expl_temp.thresholdOffsetDb[3] = b_expl_temp.thresholdOffsetDb[0];
    b_expl_temp.loopGainScale[3] = b_expl_temp.loopGainScale[0];
    b_expl_temp.attackScale[3] = b_expl_temp.attackScale[0];
    b_expl_temp.releaseScale[3] = b_expl_temp.releaseScale[0];
    b_expl_temp.thresholdOffsetDb[4] = b_expl_temp.thresholdOffsetDb[1];
    b_expl_temp.loopGainScale[4] = b_expl_temp.loopGainScale[1];
    b_expl_temp.attackScale[4] = b_expl_temp.attackScale[1];
    b_expl_temp.releaseScale[4] = b_expl_temp.releaseScale[1];
    b_expl_temp.thresholdOffsetDb[5] = b_expl_temp.thresholdOffsetDb[2];
    b_expl_temp.loopGainScale[5] = b_expl_temp.loopGainScale[2];
    b_expl_temp.attackScale[5] = b_expl_temp.attackScale[2];
    b_expl_temp.releaseScale[5] = b_expl_temp.releaseScale[2];
    b_expl_temp.xoverFreqScale[2] = b_expl_temp.xoverFreqScale[0];
    b_expl_temp.xoverResScale[2] = b_expl_temp.xoverResScale[0];
    b_expl_temp.xoverFreqScale[3] = b_expl_temp.xoverFreqScale[1];
    b_expl_temp.xoverResScale[3] = b_expl_temp.xoverResScale[1];
  }
  //  EXTENSION POINT F22: with a second input bus, the sidechain
  //  audio replaces the second `in` below, and getControls reads
  //  the three sidechain switches.
  r = plugin->pState;
  expl_temp.outputGainDb = controls_outputGainDb;
  expl_temp.mlFloorOn = controls_mlFloorOn;
  expl_temp.autoGainOn = controls_autoGainOn;
  expl_temp.tempComp = controls_tempComp;
  expl_temp.saturationOn = controls_saturationOn;
  expl_temp.floorDb = controls_floorDb;
  expl_temp.releaseMs = controls_releaseMs;
  expl_temp.attackMs = controls_attackMs;
  expl_temp.downwardRatio = controls_downwardRatio;
  expl_temp.upwardRatio = controls_upwardRatio;
  expl_temp.weighting = controls_weighting;
  expl_temp.xoverType = loop_ub;
  mue::b_processFrame(SD, result, r, expl_temp, b_expl_temp, t1);
  plugin->pState = r;
  //  With Bypass on, the processing above still runs, so the
  //  levels on the panel stay alive and the sound is settled when
  //  Bypass is switched off again.
  if (plugin->Bypass) {
    t1.set_size(i1_size[0], 2);
    loop_ub = result.size(0) << 1;
    if (loop_ub - 1 >= 0) {
      std::copy(&result[0], &result[loop_ub], &t1[0]);
    }
  }
  //  The panel exists only in MATLAB, so the generated plug-in
  //  does not keep these samples.
  if (samplesPerFrame < 1.0) {
    loop_ub = 0;
  } else {
    loop_ub = static_cast<int>(samplesPerFrame);
  }
  o1_size[0] = loop_ub;
  o2_size[0] = loop_ub;
  if (loop_ub - 1 >= 0) {
    std::copy(&t1[0], &t1[loop_ub], &o1_data[0]);
  }
  for (int i{0}; i < loop_ub; i++) {
    o2_data[i] = t1[i + t1.size(0)];
  }
}

void resetCImpl(MUEStackData *SD, double rate)
{
  static const signed char iv[3]{1, -2, 1};
  derivedAudioPlugin *plugin;
  c_struct_T state;
  double shelfA[3];
  double shelfB[3];
  double fs;
  double normalizer;
  double normalizer_tmp;
  double warped;
  int i1;
  plugin = getPluginInstance(SD);
  plugin->PrivateSampleRate = rate;
  //  Called when playback restarts or the sample rate changes.
  state = plugin->pState;
  fs = plugin->PrivateSampleRate;
  // RESETSTATE Clears MUE's memory for a new sample rate or a restart of
  // playback.
  //    state = mue.resetState(state, fs) clears every filter and detector
  //    memory and redesigns the filters that depend on the sample rate. The
  //    random generator state is kept, so the temperature drift does not
  //    repeat the same sequence after every restart.
  //
  //    Inputs:
  //      state   struct from mue.initState
  //      fs      new sample rate in Hz
  //
  //    Output:
  //      state   cleared struct with the same field sizes
  //
  //    See also mue.initState.
  // INITSTATE Creates the memory that MUE keeps between audio frames.
  //    state = mue.initState(numBands, numChannels, fs) returns every value
  //    that must survive from one frame to the next, all cleared.
  //
  //    Inputs:
  //      numBands      number of bands
  //      numChannels   number of channels
  //      fs            sample rate in Hz
  //
  //    Output:
  //      state.fs               sample rate in Hz
  //      state.xover            crossover filter memory (see mue.splitBands)
  //      state.sidechainXover   the same for the sidechain signal
  //      state.loop             detector and gain loop memory,
  //                             size [8, numChannels, numBands] (see
  //                             mue.runGainLoop)
  //      state.floor            floor detector memory,
  //                             size [3, numChannels, numBands] (see
  //                             mue.computeFloor)
  //      state.driftC           temperature offset in degC (see mue.stepDrift)
  //      state.seed             random generator state (see mue.randomNormal)
  //      state.weightB, state.weightA   K-weighting biquads for this sample
  //      rate state.autoGain         loudness measurement memory (see
  //      mue.applyAutoGain)
  //
  //    The sizes never change after creation, which code generation requires.
  //    Every value is prepared in a local variable first, because code
  //    generation does not allow a struct to gain fields after it has been
  //    read.
  //
  //    See also mue.resetState, mue.processFrame.
  std::memset(&state.loop[0], 0, 48U * sizeof(double));
  for (int i{0}; i < 3; i++) {
    i1 = i << 4;
    state.loop[i1 + 7] = -120.0;
    state.loop[i1 + 15] = -120.0;
  }
  double b_normalizer_tmp;
  //  smoothed level starts at silence (dB)
  std::memset(&state.floor[0], 0, 18U * sizeof(double));
  //  previous level starts at silence (dB)
  // DESIGNKWEIGHTING K-weighting filter (the weighting LUFS uses) for any
  // sample rate.
  //    [b, a] = mue.designKWeighting(fs) returns two biquads: a high shelf
  //    (about +4 dB above 1.7 kHz) followed by a high-pass at about 38 Hz.
  //    Together they are the K-weighting of ITU-R BS.1770, which the standard
  //    states as coefficients at 48 kHz only.
  //
  //    Input:
  //      fs   sample rate in Hz (> 4 kHz)
  //
  //    Outputs:
  //      b    numerator coefficients, size [2, 3] (row 1 shelf, row 2
  //      high-pass) a    denominator coefficients, size [2, 3], a(:,1) = 1
  //
  //    Method: each biquad is described by an analog prototype (frequency, Q
  //    and shelf gain chosen so that the result at 48 kHz equals the published
  //    coefficients) and mapped with the bilinear transform at the requested
  //    sample rate. tests/tDesignKWeighting.m checks the 48 kHz result against
  //    the coefficients printed in ITU-R BS.1770.
  //
  //    EXTENSION POINT F30: level-dependent equal-loudness weighting and a
  //    user low-cut and high-cut for the detector go next to this function.
  //
  //    See also mue.runGainLoop, mue.initState.
  //  High shelf prototype.
  warped = std::tan(5284.0785786476281 / fs);
  normalizer_tmp = warped * warped;
  b_normalizer_tmp = warped / 0.70717523695541962;
  normalizer = 1.0 / ((b_normalizer_tmp + 1.0) + normalizer_tmp);
  warped = 1.2587209302325617 * warped / 0.70717523695541962;
  shelfB[0] = ((warped + 1.5848647011308556) + normalizer_tmp) * normalizer;
  shelfB[1] = 2.0 * (normalizer_tmp - 1.5848647011308556) * normalizer;
  shelfB[2] = ((1.5848647011308556 - warped) + normalizer_tmp) * normalizer;
  shelfA[0] = 1.0;
  shelfA[1] = 2.0 * (normalizer_tmp - 1.0) * normalizer;
  shelfA[2] = ((1.0 - b_normalizer_tmp) + normalizer_tmp) * normalizer;
  //  High-pass prototype.
  warped = std::tan(119.8061151453059 / fs);
  normalizer_tmp = warped * warped;
  warped /= 0.50032703732387729;
  normalizer = 1.0 / ((warped + 1.0) + normalizer_tmp);
  for (int i{0}; i < 3; i++) {
    state.floor[6 * i + 1] = -120.0;
    state.floor[6 * i + 4] = -120.0;
    i1 = i << 1;
    state.weightB[i1] = shelfB[i];
    state.weightB[i1 + 1] = iv[i];
    state.weightA[i1] = shelfA[i];
  }
  state.weightA[1] = 1.0;
  state.weightA[3] = 2.0 * (normalizer_tmp - 1.0) * normalizer;
  state.weightA[5] = ((1.0 - warped) + normalizer_tmp) * normalizer;
  state.fs = fs;
  std::memset(&state.xover.lp[0], 0, 16U * sizeof(double));
  std::memset(&state.xover.hp[0], 0, 16U * sizeof(double));
  std::memset(&state.xover.ap[0], 0, 16U * sizeof(double));
  std::memset(&state.sidechainXover.lp[0], 0, 16U * sizeof(double));
  std::memset(&state.sidechainXover.hp[0], 0, 16U * sizeof(double));
  std::memset(&state.sidechainXover.ap[0], 0, 16U * sizeof(double));
  state.driftC = 0.0;
  std::memset(&state.autoGain.zIn[0], 0, 8U * sizeof(double));
  std::memset(&state.autoGain.zOut[0], 0, 8U * sizeof(double));
  state.autoGain.smoothIn = 0.0;
  state.autoGain.smoothOut = 0.0;
  plugin->pState = state;
}

// End of code generation (MUE.cpp)
