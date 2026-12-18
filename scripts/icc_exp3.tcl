#config
set_app_var search_path /opt/Foundary_Library/TSMC90/aci/sc-x/synopsys
set_app_var target_library "slow.db"
set_app_var link_library "* slow.db"
set_min_library slow.db -min_version fast.db


#open
open_mw_lib aes_fifo_top.mw
remove_mw_cel -version_kept 0 04_exp3
copy_mw_cel -from 03_power -to 04_exp3
open_mw_cel 04_exp3
save_mw_cel

#remove ideal network
remove_ideal_network [get_ports rst_n]

#set congestion
set_congestion_options -max_util 0.85

#blockage
create_placement_blockage -name blk_channel -type partial -blocked_percentage 60 -bbox {{145 90} {160 240}}

create_placement_blockage -name blk_center1 -type hard -bbox {{95 90} {145 240}}
create_routing_blockage -layers {metal1Blockage metal2Blockage metal3Blockage metal4Blockage metal5Blockage} -bbox {{95 90} {145 240}}

create_placement_blockage -name blk_center2 -type hard -bbox {{160 90} {210 240}}
create_routing_blockage -layers {metal1Blockage metal2Blockage metal3Blockage metal4Blockage metal5Blockage} -bbox {{160 90} {210 240}}

#place
place_opt -continue_on_missing_scandef -congestion -effort high \
-area_recovery 

#refresh PG
derive_pg_connection -power_net VDD -power_pin VDD -ground_net VSS \
-ground_pin VSS -create_ports top
derive_pg_connection -power_net VDD -ground_net VSS -tie

#report
report_qor > ../../reports/icc_place_bad_qor.rpt
report_timing -delay max -max_paths 3 -input_pins -nets \
-transition_time -capacitance > ../../reports/icc_place_bad_setup.rpt
report_congestion > ../../reports/icc_place_bad_congestion.rpt

#save
save_mw_cel
