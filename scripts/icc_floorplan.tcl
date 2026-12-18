#config
set_app_var search_path /opt/Foundary_Library/TSMC90/aci/sc-x/synopsys
set_app_var target_library "slow.db"
set_app_var link_library "* slow.db"
set_min_library slow.db -min_version fast.db

#open
open_mw_lib aes_fifo_top.mw
open_mw_cel 01_init

#met direction
set_preferred_routing_direction \
            -layers {M1 M3 M5 M7 M9} -direction horizontal
set_preferred_routing_direction \
            -layers {M2 M4 M6 M8} -direction vertical
report_preferred_routing_direction

#IO cons
set_fp_pin_constraints -block_level \
            -use_physical_constraints on \
            -corner_keepout_num_wiretracks 80 \
            -allowed_layers {M5 M6} -pin_spacing 8

foreach_in_collection p [get_ports {clk_in rst_n din_valid din[*] din_ready}] {
    set_pin_physical_constraints -pin_name [get_object_name $p] -layers {M5} -side 1
}


foreach_in_collection p [get_ports {clk_core key_load key_word_idx[*] key_word_data[*]}] {
    set_pin_physical_constraints -pin_name [get_object_name $p] -layers {M6} -side 2
}

foreach_in_collection p [get_ports {clk_out dout_valid dout[*]}] {
    set_pin_physical_constraints -pin_name [get_object_name $p] -layers {M5} -side 3
}


#floorplan
create_floorplan -control_type aspect_ratio -core_aspect_ratio 1.0 -core_utilization 0.70 \
-left_io2core 15 -right_io2core 15 -bottom_io2core 15 -top_io2core 15 \
-start_first_row

#corner keepout
place_fp_pins -block_level

#refresh PG
derive_pg_connection -power_net VDD -power_pin VDD -ground_net VSS -ground_pin VSS -create_ports top
derive_pg_connection -power_net VDD -ground_net VSS -tie

#save
save_mw_cel -as 02_floorplan
