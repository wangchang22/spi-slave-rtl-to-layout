# Fix used in this project for the 2 Metal3 shorts reported by verify_drc
# (master_tx_byte_internal[7] to VDD, FE_PHN88_master_tx_byte_internal_7_ to VSS).
# Root cause: optDesign was run after metal fill, so re-routed wires touched
# existing fill shapes.
deleteMetalFill
ecoRoute
# Re-insert metal fill (Route > Metal Fill > Add, same settings as before),
# then re-run signoff_checks.tcl.
