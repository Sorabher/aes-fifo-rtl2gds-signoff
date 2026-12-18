#config
set_app_var search_path /opt/Foundary_Library/TSMC90/aci/sc-x/synopsys
set_app_var target_library "slow.db"
set_app_var link_library "* slow.db"
set_min_library slow.db -min_version fast.db


#open
open_mw_lib aes_fifo_top.mw
catch {remove_mw_cel -version_kept 0 05_cts}
copy_mw_cel -from 04_place -to 05_cts
open_mw_cel 05_cts
set_tlu_plus_files \
    -max_tluplus ../../tech/tsmc090_9lm.tluplus \
        -min_tluplus ../../tech/tsmc090_9lm.tluplus \
            -tech2itf_map ../../tech/tsmc090_9lm.map
check_tlu_plus_files
set_operating_conditions -analysis_type bc_wc \
-max slow -max_library slow -min fast -min_library fast
save_mw_cel

#NDR
catch {remove_routing_rules clk_ndr_2w2s}
define_routing_rule clk_ndr_2w2s -multiplier_width 2.0 \
-multiplier_spacing 2.0 

#set
set_clock_tree_options -target_skew 0.05 -max_transition 0.15 \
-layer_list {M4 M5 M6 M7} -routing_rule clk_ndr_2w2s \
-use_default_routing_for_sinks 1
set_clock_tree_references -references {CLKBUFX2 CLKBUFX4 CLKBUFX8 CLKBUFX12 CLKBUFX16 CLKINVX2 CLKINVX4 CLKINVX8 CLKINVX12 CLKINVX16}

#cts
clock_opt -only_cts -no_clock_route

#report
report_clock_tree -summary > ../../reports/icc_cts_summary.rpt
report_clock_timing -type skew > ../../reports/icc_cts_skew.rpt
report_qor > ../../reports/icc_cts_before_holdfix_qor.rpt

#post-cts
set_fix_hold [all_clocks]
clock_opt -only_psyn -no_clock_route \
-continue_on_missing_scandef -area_recovery
route_zrt_group -all_clock_nets
#clock_opt -only_psyn -no_clock_route

#refresh PG
derive_pg_connection -power_net VDD -power_pin VDD -ground_net VSS \
-ground_pin VSS -create_ports top
derive_pg_connection -power_net VDD -ground_net VSS -tie

#report
report_qor > ../../reports/icc_cts_after_holdfix_qor.rpt

report_timing -delay max -max_paths 3 -input_pins -nets \
-transition_time -capacitance > ../../reports/icc_cts_setup.rpt

report_timing -delay min -max_paths 3 -input_pins -nets \
-transition_time -capacitance > ../../reports/icc_cts_hold.rpt

#save
save_mw_cel
