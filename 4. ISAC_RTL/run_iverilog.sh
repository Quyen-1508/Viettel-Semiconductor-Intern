#!/usr/bin/env bash
# Icarus Verilog (not GCC): run from any directory.
set -euo pipefail
cd "$(dirname "$0")"
build=$(mktemp -d)
trap 'rm -rf "$build"' EXIT
sv=(Ace_memory_RAM/ace_Memory.sv Cfar_cutscan_Counter_Comparator/cfar_CutScan.sv Cfar_sum_Adder_Subtractor_Register/cfar_Sum.sv Cfar_detect_Multiplier_Comparator/cfar_Detect.sv Cfar_control_FSM/cfar_Control.sv Cfar_top_Interconnect/cfar_Top.sv)
for folder in Ace_memory_RAM Cfar_cutscan_Counter_Comparator Cfar_sum_Adder_Subtractor_Register Cfar_detect_Multiplier_Comparator Cfar_top_Interconnect; do
    tb=$(find "$folder" -name '*_tb.sv')
    top=$(basename "$tb" .sv)
    iverilog -g2012 -s "$top" -o "$build/run" "${sv[@]}" "$tb"
    vvp "$build/run"
done
