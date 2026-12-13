//
// Academic License - for use in teaching, academic research, and meeting
// course requirements at degree granting institutions only.  Not for
// government, commercial, or other organizational use.
//
// MUE_types1.h
//
// Code generation for function 'MUE_types1'
//

#ifndef MUE_TYPES1_H
#define MUE_TYPES1_H

// Include files
#include "MUE_types2.h"
#include "rtwtypes.h"
#include <cstddef>
#include <cstdlib>

// Type Definitions
struct c_struct_T {
  double fs;
  struct_T xover;
  struct_T sidechainXover;
  double loop[48];
  double floor[18];
  double driftC;
  double seed;
  double weightB[6];
  double weightA[6];
  b_struct_T autoGain;
};

struct d_struct_T {
  double thresholdOffsetDb[6];
  double loopGainScale[6];
  double attackScale[6];
  double releaseScale[6];
  double xoverFreqScale[4];
  double xoverResScale[4];
};

#endif
// End of code generation (MUE_types1.h)
