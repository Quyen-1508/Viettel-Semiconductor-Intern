# Run from the ISAC_RTL directory: vsim -c -do run_all.do
# Uses a separate compiled library; does not delete an existing work library.
onerror {quit -code 1}
if {![file isdirectory cfar_work]} {vlib cfar_work}
vmap cfar_work cfar_work
vlog -work cfar_work -sv Ace_memory_RAM/ace_Memory.sv Cfar_cutscan_Counter_Comparator/cfar_CutScan.sv Cfar_sum_Adder_Subtractor_Register/cfar_Sum.sv Cfar_detect_Multiplier_Comparator/cfar_Detect.sv Cfar_control_FSM/cfar_Control.sv Cfar_top_Interconnect/cfar_Top.sv
vlog -work cfar_work -sv Ace_memory_RAM/ace_Memory_tb.sv Cfar_cutscan_Counter_Comparator/cfar_CutScan_tb.sv Cfar_sum_Adder_Subtractor_Register/cfar_Sum_tb.sv Cfar_detect_Multiplier_Comparator/cfar_Detect_tb.sv Cfar_top_Interconnect/cfar_Top_tb.sv
foreach tb {ace_Memory_tb cfar_CutScan_tb cfar_Sum_tb cfar_Detect_tb cfar_Top_tb} {
    vsim -voptargs=+acc -onfinish stop cfar_work.$tb
    run -all
    if {[examine -radix unsigned /$tb/test_pass] != 1} {
        echo "FAIL: $tb"
        quit -code 1
    }
    quit -sim
}
echo "ALL RTL TESTBENCHES PASSED"
# quit -code 0
