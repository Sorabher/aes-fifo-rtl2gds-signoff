#config
set_app_var search_path /opt/Foundary_Library/TSMC90/aci/sc-x/synopsys
set_app_var target_library "slow.db"
set_app_var link_library "* slow.db"
set_min_library slow.db -min_version fast.db


#open

open_mw_lib aes_fifo_top.mw
catch {remove_mw_cel -version_kept 0 07_signoff}
copy_mw_cel -from 06_route -to 07_signoff
open_mw_cel 07_signoff

set_tlu_plus_files \
-max_tluplus ../../tech/tsmc090_9lm.tluplus \
-min_tluplus ../../tech/tsmc090_9lm.tluplus \
-tech2itf_map ../../tech/tsmc090_9lm.map
check_tlu_plus_files


set_operating_conditions -analysis_type bc_wc \
-max slow -max_library slow -min fast -min_library fast
save_mw_cel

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
write_stream -format gds -lib_name aes_fifo_top.mw -cells {07_signoff} ../../output/aes_fifo_top.gds

