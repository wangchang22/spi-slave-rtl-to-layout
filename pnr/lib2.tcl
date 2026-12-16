# CTS step 2/3: clock tree synthesis with CCOpt, then post-CTS optimization
set_db cts_buffer_cells {BUFX2 BUFX4 BUFX8}
set_db cts_inverter_cells {INVX2 INVX4 INVX8}
set_db cts_use_inverters true

set_db cts_target_max_transition_time 0.5
set_db cts_target_skew 0.15

create_ccopt_clock_tree_spec

redirect ccopt.log { ccopt_design }
ccopt_design -cts

optDesign -postCTS
optDesign -postCTS -hold
