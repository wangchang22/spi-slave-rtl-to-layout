# Final physical checks and reports (after NanoRoute, filler and metal fill)
# Pass criteria: 0 violations from the three verify commands, non-negative slack.
verifyGeometry
verifyConnectivity -type all
verify_drc
report_timing
report_area
report_power
reportCongestion -overflow
saveDesign ../results/spi_top_final.enc
