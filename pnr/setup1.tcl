# CTS step 1/3: non-default routing rule (NDR) for the clock net
# Wider wires and spacing on M3/M4 to reduce clock-net resistance and coupling.
add_ndr \
  -name clock_ndr \
  -width {M3 0.14 M4 0.14} \
  -spacing {M3 0.21 M4 0.21} \
  -generate_via

create_route_type \
  -name clock_rt \
  -non_default_rule clock_ndr \
  -top_preferred_layer M4 \
  -bottom_preferred_layer M3

set_ccopt_property -net_type trunk route_type clock_rt
set_ccopt_property -net_type leaf route_type clock_rt
