#config
set_app_var search_path /opt/Foundary_Library/TSMC90/aci/sc-x/synopsys
set_app_var target_library "slow.db"
set_app_var link_library "* slow.db"
set_min_library slow.db -min_version fast.db


#open

open_mw_lib aes_fifo_top.mw
catch {remove_mw_cel -version_kept 0 06_route}
copy_mw_cel -from 05_cts -to 06_route
open_mw_cel 06_route
set_tlu_plus_files \
    -max_tluplus ../../tech/tsmc090_9lm.tluplus \
            -min_tluplus ../../tech/tsmc090_9lm.tluplus \
            -tech2itf_map ../../tech/tsmc090_9lm.map
check_tlu_plus_files
set_operating_conditions -analysis_type bc_wc \
-max slow -max_library slow -min fast -min_library fast
save_mw_cel
set_fix_hold [all_clocks]

#SI
set_si_options -delta_delay true -min_delta_delay true \
-route_xtalk_prevention true

#route
route_opt
route_opt -incremental

#filler
insert_stdcell_filler -cell_with_metal "FILLCAP64 FILLCAP32 FILLCAP16 FILLCAP8 FILLCAP4 FILLCAP3" -connect_to_power VDD -connect_to_ground VSS
insert_stdcell_filler -cell_without_metal "FILL64 FILL32 FILL16 FILL8 FILL4 FILL2 FILL1" -connect_to_power VDD -connect_to_ground VSS

#refresh PG
derive_pg_connection -power_net VDD -power_pin VDD -ground_net VSS \
-ground_pin VSS -create_ports top
derive_pg_connection -power_net VDD -ground_net VSS -tie

route_zrt_detail -incremental true -initial_drc_from_input true

#report
verify_pg_nets > ../../reports/icc_route_pg.rpt
verify_zrt_route > ../../reports/icc_route_drc.rpt
verify_lvs > ../../reports/icc_route_lvs.rpt

report_qor > ../../reports/icc_route_qor.rpt
report_timing -delay max -max_paths 3 -input_pins -nets -transition_time -capacitance > ../../reports/icc_route_setup.rpt
report_timing -delay min -max_paths 3 -input_pins -nets -transition_time -capacitance > ../../reports/icc_route_hold.rpt

#save
save_mw_cel
