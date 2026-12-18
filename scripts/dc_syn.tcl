set_svf ../../output/aes_fifo_top.svf

set search_path    "$search_path /opt/Foundary_Library/TSMC90/aci/sc-x/synopsys"
set target_library "slow.db"
set link_library   "* $target_library"

analyze -format verilog [glob ../../rtl/*.v]
elaborate aes_fifo_top
current_design aes_fifo_top
link

source -echo -verbose ../../constraints/aes_fifo_top.sdc

set_fix_multiple_port_nets -all -buffer_constants

redirect ../../reports/dc_check_timing.rpt {check_timing}
check_design > ../../reports/dc_check_design.rpt


# compile
compile_ultra -no_autoungroup


report_qor > ../../reports/dc_qor.rpt
report_timing -delay max -max_paths 5 \
-input_pins \
-nets -transition_time -capacitance \
> ../../reports/dc_timing_setup.rpt


report_area -hierarchy > ../../reports/dc_area.rpt
report_constraint -all_violators > ../../reports/dc_violators.rpt

change_names -rules verilog -hierarchy

  
write -format verilog -hierarchy -output ../../output/aes_fifo_top_syn.v

  
write -format ddc -hierarchy -output ../../output/aes_fifo_top_syn.ddc

  
write_sdc ../../output/aes_fifo_top_syn.sdc

  
set_svf -off

  
exit
