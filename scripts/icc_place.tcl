#config
set_app_var search_path /opt/Foundary_Library/TSMC90/aci/sc-x/synopsys
set_app_var target_library "slow.db"
set_app_var link_library "* slow.db"
set_min_library slow.db -min_version fast.db


#open
open_mw_lib aes_fifo_top.mw
remove_mw_cel -version_kept 0 04_place
copy_mw_cel -from 03_power -to 04_place
open_mw_cel 04_place
save_mw_cel

#remove ideal network
remove_ideal_network [get_ports rst_n]

#set congestion
set_congestion_options -max_util 0.78

#place
place_opt -area_recovery -congestion -effort high \
-continue_on_missing_scandef

#refresh PG
derive_pg_connection -power_net VDD -power_pin VDD -ground_net VSS \
-ground_pin VSS -create_ports top
derive_pg_connection -power_net VDD -ground_net VSS -tie

#report
report_qor > ../../reports/icc_place_qor.rpt
report_timing -delay max -max_paths 3 -input_pins -nets \
-transition_time -capacitance > ../../reports/icc_place_setup.rpt
report_congestion > ../../reports/icc_place_congestion.rpt

#save
save_mw_cel
