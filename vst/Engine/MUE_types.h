//
// Academic License - for use in teaching, academic research, and meeting
// course requirements at degree granting institutions only.  Not for
// government, commercial, or other organizational use.
//
// MUE_types.h
//
// Code generation for function 'onParamChangeCImpl'
//

#ifndef MUE_TYPES_H
#define MUE_TYPES_H

// Include files
#include "MUE.h"
#include "rtwtypes.h"

// Type Definitions
struct applyAutoGain {
  double powerIn_data[4096];
};

struct processFrame {
  double rest_data[4096];
  double high_data[4096];
  double b_rest_data[4096];
};

struct MUEPersistentData {
  derivedAudioPlugin plugin;
  boolean_T plugin_not_empty;
};

struct MUEStackData {
  applyAutoGain f0;
  processFrame f1;
  MUEPersistentData *pd;
};

#endif
// End of code generation (MUE_types.h)
