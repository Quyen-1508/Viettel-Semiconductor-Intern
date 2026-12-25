# Compile RTL
if {![file isdirectory cfar_work]} {
    vlib cfar_work
}

vmap cfar_work cfar_work

vlog -work cfar_work -sv Ace_memory_RAM/ace_Memory.sv
vlog -work cfar_work -sv Cfar_cutscan_Counter_Comparator/cfar_CutScan.sv
vlog -work cfar_work -sv Cfar_sum_Adder_Subtractor_Register/cfar_Sum.sv
vlog -work cfar_work -sv Cfar_detect_Multiplier_Comparator/cfar_Detect.sv
vlog -work cfar_work -sv Cfar_control_FSM/cfar_Control.sv
vlog -work cfar_work -sv Cfar_top_Interconnect/cfar_Top.sv
vlog -work cfar_work -sv Cfar_top_Interconnect/cfar_Top_tb.sv

# Simulation
vsim -voptargs=+acc -onfinish stop cfar_work.cfar_Top_tb

# SYSTEM CONTROL
add wave -divider "SYSTEM CONTROL"
add wave sim:/cfar_Top_tb/dut/clk_i
add wave sim:/cfar_Top_tb/dut/start_i
add wave sim:/cfar_Top_tb/dut/processing_o
add wave sim:/cfar_Top_tb/dut/completed_o

# CUT SCAN
add wave -divider "CUT SCAN"
add wave -radix unsigned sim:/cfar_Top_tb/dut/rd_idx_o
add wave sim:/cfar_Top_tb/dut/cut_valid

# MEMORY
add wave -divider "MEMORY"
add wave -radix unsigned sim:/cfar_Top_tb/dut/rd_addr
add wave sim:/cfar_Top_tb/dut/rd_valid
add wave -radix unsigned sim:/cfar_Top_tb/dut/ace_value

# CFAR PROCESSING
add wave -divider "CFAR PROCESSING"
add wave sim:/cfar_Top_tb/dut/u_control/state
add wave sim:/cfar_Top_tb/dut/sum_add
add wave sim:/cfar_Top_tb/dut/sum_sub
add wave -radix unsigned sim:/cfar_Top_tb/dut/sum_train

# DETECTION
add wave -divider "DETECTION"
add wave sim:/cfar_Top_tb/dut/detect_valid_o
add wave sim:/cfar_Top_tb/dut/detect_o

# Waveform configuration
configure wave -signalnamewidth 1
configure wave -rowmargin 0
configure wave -childrowmargin 0

# First detection
run 266310 ns
WaveRestoreZoom {266150 ns} {266310 ns}