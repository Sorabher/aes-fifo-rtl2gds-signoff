#set_svf ../../output/aes_fifo_top.svf

set search_path    "$search_path /opt/Foundary_Library/TSMC90/aci/sc-x/synopsys"
set target_library "slow.db"
set link_library   "* $target_library"

analyze -format verilog [glob ../../rtl/*.v]
elaborate aes_fifo_top
current_design aes_fifo_top
link

source -echo -verbose ../../constraints/aes_fifo_top_2ns.sdc

set_fix_multiple_port_nets -all -buffer_constants

redirect ../../reports/dc_check_timing_2ns.rpt {check_timing}
check_design > ../../reports/dc_check_design_2ns.rpt

group_path -name in2reg -from [remove_from_collection [all_inputs] [get_ports {clk_in clk_core rst_n}]]
group_path -name reg2out -to [all_outputs]
group_path -name clk_core -weight 5.0 -critical_range 0.5



# compile
compile_ultra -no_autoungroup
compile_ultra -no_autoungroup -incremental


report_qor > ../../reports/dc_qor_2ns_base.rpt
report_timing -delay max -max_paths 5 \
-input_pins \
-nets -transition_time -capacitance \
> ../../reports/dc_timing_2ns_base.rpt

report_area -hierarchy > ../../reports/dc_area_2ns.rpt
report_constraint -all_violators > ../../reports/dc_violators_2ns.rpt

change_names -rules verilog -hierarchy

  
#write -format verilog -hierarchy -output ../../output/aes_fifo_top_syn.v

  
#write -format ddc -hierarchy -output ../../output/aes_fifo_top_syn.ddc

  
#write_sdc ../../output/aes_fifo_top_syn.sdc

  
#set_svf -off

  
exit
