//
// Academic License - for use in teaching, academic research, and meeting
// course requirements at degree granting institutions only.  Not for
// government, commercial, or other organizational use.
//
// MUE.h
//
// Code generation for function 'MUE'
//

#ifndef MUE_H
#define MUE_H

// Include files
#include "MUE_types1.h"
#include "MUE_types11.h"
#include "rtwtypes.h"
#include <cstddef>
#include <cstdlib>

// Type Declarations
struct MUEStackData;

// Type Definitions
class derivedAudioPlugin {
public:
  derivedAudioPlugin();
  ~derivedAudioPlugin();
  boolean_T matlabCodegenIsDeleted;
  double PrivateSampleRate;
  int PrivateLatency;
  MueXoverType XoverType;
  double LowXoverHz;
  double HighXoverHz;
  double XoverP1;
  double XoverP2;
  MueWeighting Weighting;
  double UpwardRatio;
  double DownwardRatio;
  double AttackMs;
  double ReleaseMs;
  double FloorDb;
  double LowThresholdDb;
  double MidThresholdDb;
  double HighThresholdDb;
  double LowGainDb;
  double MidGainDb;
  double HighGainDb;
  boolean_T LowMute;
  boolean_T MidMute;
  boolean_T HighMute;
  boolean_T Saturation;
  boolean_T ComponentVariation;
  boolean_T LRMismatch;
  boolean_T TempComp;
  boolean_T AutoGain;
  double OutputGainDb;
  boolean_T MlFloor;
  boolean_T Bypass;
  c_struct_T pState;
  d_struct_T pDrawnComponents;
};

// Function Declarations
extern void MUE_initialize(MUEStackData *SD);

extern void MUE_terminate(MUEStackData *SD);

extern void createPluginInstance(MUEStackData *SD, unsigned long long thisPtr);

extern int getLatencyInSamplesCImpl(MUEStackData *SD);

extern void onParamChangeCImpl(MUEStackData *SD, int paramIdx, double b_value);

extern void processEntryPoint(MUEStackData *SD, double samplesPerFrame,
                              const double i1_data[], const int i1_size[1],
                              const double i2_data[], const int i2_size[1],
                              double o1_data[], int o1_size[1],
                              double o2_data[], int o2_size[1]);

extern void resetCImpl(MUEStackData *SD, double rate);

#endif
// End of code generation (MUE.h)
