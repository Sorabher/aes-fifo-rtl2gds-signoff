set_app_var hdlin_dwroot /opt/Synopsys/Synplify2015
#set_svf ../../output/aes_fifo_top.svf
read_db /opt/Foundary_Library/TSMC90/aci/sc-x/synopsys/slow.db

read_verilog -r ../../output/aes_fifo_top_syn.v
set_top r:/WORK/aes_fifo_top

read_verilog -i ../../output/aes_fifo_top_pr.v
set_top i:/WORK/aes_fifo_top

match
verify

redirect ../../reports/fm_pr_failing_points.rpt {report_failing_points}
redirect ../../reports/fm_pr_matched_points.rpt {report_matched_points}

exit
