# CTS step 3/3: post-CTS reports and checkpoint
# Create ../report and ../results before sourcing this file.
check_timing -type clocks

report_ccopt_clock_trees -file ../report/cts_clock_trees.rpt
report_ccopt_skew_groups -file ../report/cts_skew_groups.rpt
report_timing -max_paths 10 > ../report/cts_post_timing.rpt
report_timing -late  > ../report/cts_setup.rpt
report_timing -early > ../report/cts_hold.rpt

saveDesign ../results/top_CTS.enc
