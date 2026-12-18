create_clock -name "clk_in" -period 10 [get_ports clk_in]
create_clock -name "clk_core" -period 1.5 [get_ports clk_core]
create_generated_clock -name "clk_div2" \
                         -divide_by 2 \
                         -source [get_ports clk_core] \
                         [get_pins u_clk_div/clk_div2]

set_clock_groups -asynchronous -name g1 \
                              -group {clk_core clk_div2} -group clk_in


set_clock_uncertainty -setup 0.3 [get_clocks clk_in]
set_clock_uncertainty -hold 0.1 [get_clocks clk_in]

set_clock_uncertainty -setup 0.3 [get_clocks clk_core]
set_clock_uncertainty -hold 0.1 [get_clocks clk_core]

set_clock_uncertainty -setup 0.3 [get_clocks clk_div2]
set_clock_uncertainty -hold 0.1 [get_clocks clk_div2]

set_clock_transition 0.15 [all_clocks]

set_input_delay 4.0 -max [get_ports {din_valid din}] \
                  -clock clk_in

set_input_delay 0.6 -max [get_ports {key_load key_word_idx key_word_data}] \
                  -clock clk_core
set_input_delay 0.3 -min [get_ports {din_valid din}] \
                  -clock clk_in
set_input_delay 0.3 -min [get_ports {key_load key_word_idx key_word_data}] \
                  -clock clk_core


set_output_delay 4.0 -max [get_ports {din_ready}] \
                   -clock clk_in
set_output_delay 3.2 -max [get_ports {dout_valid dout}] \
                   -clock clk_div2
set_output_delay 0.3 -min [get_ports {din_ready}] \
                   -clock clk_in
set_output_delay 0.3 -min [get_ports {dout_valid dout}] \
                   -clock clk_div2

set_driving_cell -lib_cell BUFX4 -library slow \
                                 -no_design_rule [get_ports {din_valid din key_load key_word_idx key_word_data}]
           
set_load 0.05 [all_outputs]

set_max_transition 0.5 [current_design]
set_max_fanout 16 [current_design]

set_false_path -from [get_ports rst_n]
set_ideal_network [get_ports rst_n]



