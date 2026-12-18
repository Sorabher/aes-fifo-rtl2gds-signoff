#config
set_app_var search_path /opt/Foundary_Library/TSMC90/aci/sc-x/synopsys
set_app_var target_library "slow.db"
set_app_var link_library "* slow.db"
set_min_library slow.db -min_version fast.db

#open
open_mw_lib aes_fifo_top.mw
catch {remove_mw_cel -version_kept 0 08_eco}
copy_mw_cel -from 07_signoff -to 08_eco
open_mw_cel 08_eco

#tlu
set_tlu_plus_files \
-max_tluplus ../../tech/tsmc090_9lm.tluplus \
-min_tluplus ../../tech/tsmc090_9lm.tluplus \
-tech2itf_map ../../tech/tsmc090_9lm.map
check_tlu_plus_files

#operating_conditions
set_operating_conditions -analysis_type bc_wc \
-max slow -max_library slow -min fast -min_library fast

#SI
set_si_options -delta_delay true -min_delta_delay true \
-route_xtalk_prevention true

#remove filler
remove_stdcell_filler -stdcell

#souce eco tcl
source -echo -verbose ../../scripts/icc_eco_changes.tcl

#replacement
legalize_placement -incremental

#filler
insert_stdcell_filler -cell_with_metal "FILLCAP64 FILLCAP32 FILLCAP16 FILLCAP8 FILLCAP4 FILLCAP3" -connect_to_power VDD -connect_to_ground VSS
insert_stdcell_filler -cell_without_metal "FILL64 FILL32 FILL16 FILL8 FILL4 FILL2 FILL1" -connect_to_power VDD -connect_to_ground VSS

#refresh PG
derive_pg_connection -power_net VDD -power_pin VDD -ground_net VSS \
-ground_pin VSS -create_ports top
derive_pg_connection -power_net VDD -ground_net VSS -tie

#route
route_zrt_detail

#report
verify_pg_nets > ../../reports/icc_eco_route_pg.rpt
verify_zrt_route > ../../reports/icc_eco_route_drc.rpt
verify_lvs > ../../reports/icc_eco_route_lvs.rpt

#RC extract
extract_rc -coupling_cap

#export
write_verilog -no_physical_only_cells \
-no_unconnected_cells ../../output/aes_fifo_top_pr.v

write_parasitics -format SPEF \
-output ../../output/aes_fifo_top_pr.spef

write_sdf ../../output/aes_fifo_top_pr.sdf

save_mw_cel
close_mw_cel

set_write_stream_options -map_layer /opt/Foundary_Library/TSMC90/aci/sc-x/astro/gds2OutLayer.map -child_depth 0 -flatten_via
write_stream -format gds -lib_name aes_fifo_top.mw -cells {08_eco} ../../output/aes_fifo_top.gds
