# Area and timing of cpu_top in Vivado.
# vivado -mode batch -source scripts/synth.tcl -tclargs PART [HEX] [PERIOD_NS]
if {$argc < 1} {
  puts "usage: vivado -mode batch -source scripts/synth.tcl -tclargs PART ?HEX? ?PERIOD_NS?"
  exit 1
}
set root   [file normalize [file join [file dirname [info script]] ..]]
set part   [lindex $argv 0]
set hex    [expr {$argc > 1 ? [lindex $argv 1] : "$root/build/prog/demo.hex"}]
set period [expr {$argc > 2 ? [lindex $argv 2] : 20.0}]
set out    $root/build/synth

if {![file exists $hex]} { puts "missing $hex, run: make programs"; exit 1 }
file mkdir $out

# The program is part of the design: with an empty instruction memory the
# tool would remove most of the core as constant logic. Vivado cannot set a
# string parameter from Tcl (UG901), so a small top level does it.
set f [open $out/top.sv w]
puts $f "module top (input logic clk, rst, output logic halt, error);
  cpu_top #(.INIT_FILE(\"[file normalize $hex]\")) u_cpu (.*);
endmodule"
close $f

read_verilog -sv [list $root/rtl/rv32i_pkg.sv {*}[lsearch -all -inline -not \
  [glob $root/rtl/*.sv] */rv32i_pkg.sv] $out/top.sv]
synth_design -top top -part $part -mode out_of_context
if {![llength [get_cells -hier -filter {REF_NAME =~ RAM*}]]} {
  puts "no memory left after synthesis, the program was not loaded: $hex"; exit 1
}
create_clock -name clk -period $period [get_ports clk]
opt_design
place_design
route_design

report_utilization -hierarchical -file $out/utilization.rpt
report_timing_summary -file $out/timing.rpt
report_timing -max_paths 1 -file $out/critical_path.rpt

set path [get_timing_paths -max_paths 1]
set wns  [get_property SLACK $path]
puts "LUT cells:     [llength [get_cells -hier -filter {REF_NAME =~ LUT* || REF_NAME =~ RAM*}]]"
puts "FF cells:      [llength [get_cells -hier -filter {REF_NAME =~ FD*}]]"
puts [format "Fmax:          %.1f MHz" [expr {1000.0 / ($period - $wns)}]]
puts "Critical path: [get_property STARTPOINT_PIN $path] -> [get_property ENDPOINT_PIN $path]"
