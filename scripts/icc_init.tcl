#config
set_app_var search_path /opt/Foundary_Library/TSMC90/aci/sc-x/synopsys
set_app_var target_library "slow.db"
set_app_var link_library "* slow.db"
set_min_library slow.db -min_version fast.db
                
#Milkyway
if {[file exists aes_fifo_top.mw]} { file delete -force aes_fifo_top.mw }
create_mw_lib aes_fifo_top.mw -technology ../../tech/tsmc090_9lm_2thick_rc.tf \
-mw_reference_library /opt/Foundary_Library/TSMC90/aci/sc-x/astro/tsmc090g_fram

open_mw_lib aes_fifo_top.mw

#import netlist
import_designs ../../output/aes_fifo_top_syn.v -format verilog -top aes_fifo_top -cel aes_fifo_top

set_operating_conditions -max slow -max_library slow \
                 -min fast -min_library fast

#import SDC
read_sdc ../../constraints/aes_fifo_top.sdc

#VDD/VSS
derive_pg_connection -power_net VDD -power_pin VDD -ground_net VSS -ground_pin VSS -create_ports top
derive_pg_connection -power_net VDD -ground_net VSS -tie


#check
check_timing > ../../reports/icc_init_check_timing.rpt
report_qor > ../../reports/icc_init_qor.rpt

#save
save_mw_cel -as 01_init

#report
report_preferred_routing_direction

exit
