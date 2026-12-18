#config
set_app_var search_path /opt/Foundary_Library/TSMC90/aci/sc-x/synopsys
set_app_var target_library "slow.db"
set_app_var link_library "* slow.db"
set_min_library slow.db -min_version fast.db


#open
open_mw_lib aes_fifo_top.mw
remove_mw_cel -version_kept 0 03_power
copy_mw_cel -from 02_floorplan -to 03_power
open_mw_cel 03_power
save_mw_cel

#refresh PG
derive_pg_connection -power_net VDD -power_pin VDD -ground_net VSS -ground_pin VSS -create_ports top
derive_pg_connection -power_net VDD -ground_net VSS -tie

#power ring
create_rectangular_rings -nets VDD \
-left_segment_layer M8 -right_segment_layer M8 \
         -bottom_segment_layer M9 -top_segment_layer M9 \
         -left_segment_width 3.0 -right_segment_width 3.0 \
         -bottom_segment_width 3.0 -top_segment_width 3.0 \
         -left_offset 2.0 -right_offset 2.0 \
         -bottom_offset 2.0 -top_offset 2.0

create_rectangular_rings -nets VSS \
-left_segment_layer M8 -right_segment_layer M8 \
         -bottom_segment_layer M9 -top_segment_layer M9 \
         -left_segment_width 3.0 -right_segment_width 3.0 \
         -bottom_segment_width 3.0 -top_segment_width 3.0 \
         -left_offset 7.0 -right_offset 7.0 \
         -bottom_offset 7.0 -top_offset 7.0 \
         -offsets absolute

#power straps
create_power_straps -configure step_and_stop -nets {VDD VSS} \
-direction vertical -layer M8 -width 2.0 -start_at 40 \
-step 40 -stop 290 -extend_low_ends to_first_target \
-extend_high_ends to_first_target -pitch_within_group 4.0

create_power_straps -configure step_and_stop -nets {VDD VSS} \
-direction horizontal -layer M9 -width 2.0 -start_at 40 \
-step 40 -stop 290 -extend_low_ends to_first_target \
-extend_high_ends to_first_target -pitch_within_group 4.0


#cell
preroute_standard_cells \
         -nets {VDD VSS} -connect horizontal \
         -route_pins_on_layer M1 \
         -within {{15.0 15.0} {320.0 320.0}} \
         -remove_floating_pieces \
         -fill_empty_rows

         
         
#verify
verify_pg_nets
#save
save_mw_cel
