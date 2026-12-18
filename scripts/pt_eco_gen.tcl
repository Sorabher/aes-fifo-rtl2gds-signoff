#config
set_app_var search_path "$search_path /opt/Foundary_Library/TSMC90/aci/sc-x/synopsys"
set_app_var link_path "* slow.db"
set_app_var si_enable_analysis true
set_app_var timing_remove_clock_reconvergence_pessimism true

#load
read_verilog ../../output/aes_fifo_top_pr.v
current_design aes_fifo_top
link_design

#sdc
source -echo -verbose ../../constraints/aes_fifo_top.sdc
set_propagated_clock [all_clocks]
remove_clock_transition [all_clocks]
remove_ideal_network [get_ports rst_n]

set_clock_uncertainty -setup 0.15 [all_clocks]
set_clock_uncertainty -hold  0.05 [all_clocks]

#OCV
set_timing_derate -early 0.95
set_timing_derate -late 1.05

#read
read_parasitics -keep_capacitive_coupling ../../output/aes_fifo_top_pr.spef.max
report_annotated_parasitics -check > ../../reports/pt_setup_annotated.rpt

#eco
update_timing -full
fix_eco_drc -type max_transition -methods size_cell
#-method {size_cell insert_buffer} -buffer_list {BUFX2 BUFX4}
fix_eco_timing -type setup -methods size_cell

update_timing -full

#report
report_global_timing > ../../reports/pt_setup_global.rpt
report_constraint -all_violators -nosplit > ../../reports/pt_setup_violators.rpt
report_timing -delay_type max -max_paths 5 -input_pins -nets -transition_time -capacitance -crosstalk_delta -derate -nosplit > ../../reports/pt_setup_timing.rpt

write_changes -format icctcl -output ../../scripts/icc_eco_changes.tcl
