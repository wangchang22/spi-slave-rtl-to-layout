# SPI Slave: RTL to Layout (Cadence Genus + Innovus, gpdk045)

An 8-bit SPI Mode 0 slave controller written in Verilog and taken through the
full digital flow: RTL design, self-checking simulation, logic synthesis with
Cadence Genus, and place-and-route with Cadence Innovus on the gpdk045
standard-cell library with an I/O pad ring.

Course project for **Digital IC Layout** (Kỹ thuật Layout vi mạch số),
Hanoi University of Industry (HaUI), 2026. Team 06, see [Team](#team).

<p align="center">
  <img src="docs/images/10_innovus_final_layout.jpg" width="560" alt="Final layout of spi_top in Innovus after filler and metal fill">
  <br><em>Final layout of <code>spi_top</code> in Innovus (die 1060 × 1060 µm, I/O pad ring around the core)</em>
</p>

## Results at a glance

| Stage | Tool | Result |
|---|---|---|
| RTL simulation | QuestaSim 10.7c | 10 test scenarios (T0–T9), 20 checks: **19 PASS + 1 intentional FAIL** |
| Logic synthesis | Genus 15.20, gpdk045 (slow corner) | **210 cells** (78 flip-flops), estimated power **≈ 205.4 µW**, worst setup slack **+6.888 ns** at 100 MHz |
| Place and route | Innovus 15.20 | 372 instances, die 1060 × 1060 µm, **WNS +5.894 ns, TNS 0**, clock skew **23 ps** |
| Physical checks | Innovus | `verifyGeometry`, `verifyConnectivity`, `verify_drc`: **0 violations** after fixing two Metal3 shorts |

## Design

`spi_top` holds two blocks that share `clk` and `rst_n` and talk over the four
SPI wires (SCLK, SS_n, MOSI, MISO):

| Instance | Module | Role |
|---|---|---|
| `arduino_inst` | `spi_arduino` = `arduino_cu` + `arduino_dp` | RTL model of an Arduino Uno acting as SPI master (behaves like `SPI.transfer()`). It is a Verilog model, not real Arduino hardware. |
| `slave_inst` | `spi_slave` = `slave_ctrl` + `slave_datapath` | The SPI slave under design |

**Specification**

- SPI Mode 0 (CPOL = 0, CPHA = 0), 8-bit frames, MSB first, full duplex
- System clock 100 MHz; master divider `CLK_DIV = 6`, so SCLK = 100 MHz / (2 × 6) ≈ 8.33 MHz
- Datapath / control unit split: the datapath only executes, every action is commanded by the FSM

<p align="center">
  <img src="docs/images/01_slave_block_diagram.png" width="820" alt="Block diagram of spi_slave">
  <br><em>Inside <code>spi_slave</code> (diagram labels partly in Vietnamese)</em>
</p>

**Slave datapath** (`slave_datapath.v`)

- Two-flip-flop synchronizers on SCLK, MOSI and SS_n, which come from another clock source
- SCLK rising/falling edge detection on the system clock
- `tx_shift`: reply byte, bit 7 drives MISO, shifts on SCLK falling edges
- `rx_shift`: received byte, MOSI enters at the LSB, sampled on SCLK rising edges
- 3-bit bit counter, one-cycle `done` pulse, sticky `frame_err` when SS_n rises before 8 bits

**Slave control unit** (`slave_ctrl.v`): 4-state FSM. Moore outputs `busy`,
`miso_oe`; Mealy outputs `ld_tx`, `clr_cnt`, `sh_rx`, `sh_tx`, `latch_rx`,
`set_err`. The reply byte is loaded in `LOAD`, so its MSB is already on MISO
before the first SCLK rising edge. MISO is driven only while the slave is
selected (`miso = miso_oe & bit`). SS_n going high has the highest priority.

```mermaid
stateDiagram-v2
    [*] --> IDLE : rst_n = 0
    IDLE --> LOAD : ss_act
    LOAD --> SHIFT : ss_act / ld_tx, clr_cnt
    LOAD --> IDLE : !ss_act / ld_tx, clr_cnt
    SHIFT --> SHIFT : sclk_rise and !last_bit / sh_rx, or sclk_fall / sh_tx
    SHIFT --> BYTE_END : sclk_rise and last_bit / sh_rx, latch_rx
    SHIFT --> IDLE : !ss_act / set_err = !cnt_zero
    BYTE_END --> LOAD : sclk_fall and ss_act
    BYTE_END --> IDLE : !ss_act
```

The original FSM drawing with edge labels E0–E10 (matching the comments in
`slave_ctrl.v`) is in [docs/images/02_slave_fsm.png](docs/images/02_slave_fsm.png).

## Verification

`tb/tb_spi.v` is a self-checking testbench. Each check compares both received
bytes (master side and slave side) with the expected values and prints PASS or
FAIL, then a summary line. Messages are in Vietnamese without diacritics
(`KET QUA` = result).

| Test | What it checks | Checks |
|---|---|---|
| T0 | Bus idle after reset | 1 |
| T1 | Master → slave only (0xC5) | 1 |
| T2 | Slave → master only (0x4B) | 1 |
| T3 | Full duplex (0xF0 ↔ 0x0F) | 1 |
| T4 | Bit order, MSB vs LSB (0x81 ↔ 0x7E) | 1 |
| T5 | Walking zero / walking one, every bit position | 8 |
| T6 | Back-to-back frames | 4 |
| T7 | Reset in the middle of a frame, bus returns to idle | 1 |
| T8 | Normal transfer after the mid-frame reset | 1 |
| T9 | Intentional FAIL: wrong expected values, to show the checker catches errors | 1 |
| | **Total** | **20 → PASS = 19, FAIL = 1** |

```
T9_FAIL_DEMO: FAIL M_rx=c3 (exp ff) S_rx=3c (exp 00)
========== KET QUA: PASS=19 FAIL=1 ==========
```

The project used QuestaSim 10.7c. The same testbench also gives
`PASS=19 FAIL=1` on Icarus Verilog 12.0 (`sim/Makefile`).

| Waveform, first 10 µs | QuestaSim transcript |
|---|---|
| ![waveform](docs/images/03_sim_waveform_0_10us.jpg) | ![transcript](docs/images/04_sim_transcript_pass19_fail1.jpg) |

## Logic synthesis (Genus)

Constraints: 10 ns clock (100 MHz), 2 ns input and output delay, 200 ps clock
uncertainty, slow (worst-case) gpdk045 library.

| Metric | Value |
|---|---|
| Cells | 210: 78 sequential, 110 logic, 20 inverters, 2 buffers |
| Cell area | 913.14 (sequential cells are 72.9 % of it); total with net area 1142 |
| Power (estimated) | 205,423.7 nW ≈ 205.4 µW; leakage 35.6 nW (0.017 %) |
| Worst setup path | `start_tx` → `arduino_inst/ctrl/busy_reg/D`, slack **+6888 ps** |
| `check_design` | no unresolved references, undriven ports or multi-driven pins; 4 unloaded sequential pins |

Area and power split almost evenly between the master model and the slave
(total area 585 vs 522).

| Area | Power | Timing |
|---|---|---|
| ![area](docs/images/05_genus_area.jpg) | ![power](docs/images/06_genus_power.jpg) | ![timing](docs/images/07_genus_timing.jpg) |

Post-synthesis top-level schematic: [docs/images/08_genus_schematic.jpg](docs/images/08_genus_schematic.jpg)

## Place and route (Innovus)

Flow, in order:

1. **Import design**: Genus netlist with GPDK_IO pad cells, gpdk045 and GPDK_IO LEF, timing libraries, power nets VDD/VSS
2. **Floorplan**: die 1060 × 1060 µm, core offset sized for the I/O pad ring
3. **Power**: global net connections, power rings, horizontal and vertical stripes, special route
4. **Placement** of standard cells
5. **CTS** with CCOpt (`pnr/setup1.tcl`, `pnr/lib2.tcl`, `pnr/report3.tcl`)
   - Non-default rule for the clock net on M3/M4: width 0.14 µm, spacing 0.21 µm
   - Clock cells BUFX2/4/8 and INVX2/4/8, target skew 150 ps, max transition 0.5 ns
   - `optDesign -postCTS` for setup, then `optDesign -postCTS -hold`
6. **Routing** with NanoRoute
7. **Filler cells** and **metal fill**
8. **Checks and reports** (`pnr/signoff_checks.tcl`)

| Metric | Value |
|---|---|
| Instances | 372 |
| Setup (all / reg2reg / default groups) | WNS 5.894 / 6.976 / 5.894 ns, TNS 0, 0 violating paths |
| Clock tree | 78 flip-flops, 2 inverters, 0 buffers; skew **23 ps** (target 150 ps) |
| Congestion | 4 overflowed gcells, 0.00 % in both directions |
| DRV | no real max_cap / max_tran / max_fanout / max_length violations |
| Std-cell density | 0.548 %: the die is sized by the pad ring, not by the 210-cell core |

| Floorplan with pad ring | Final timing summary |
|---|---|
| ![floorplan](docs/images/09_innovus_floorplan.jpg) | ![timing](docs/images/15_innovus_timing_summary.jpg) |

### Debugging two Metal3 shorts

The first check run reported 4 geometry and 2 DRC violations: two **Metal3
shorts** between two signal nets (`master_tx_byte_internal[7]` and
`FE_PHN88_master_tx_byte_internal_7_`) and the VDD/VSS special wires.

- **Cause**: `optDesign` had been run after metal fill, so re-routed wires landed on existing fill shapes.
- **Fix**: `deleteMetalFill` → `ecoRoute` → insert metal fill again (`pnr/fix_metal_fill_short.tcl`).
- **Result**: `verifyGeometry`, `verifyConnectivity` and `verify_drc` all report 0 violations.
- **Lesson**: finish all optimization before metal fill.

![Metal3 short in the Innovus violation browser](docs/images/11_innovus_metal3_short.jpg)

| verifyGeometry | verifyConnectivity | verify_drc |
|---|---|---|
| ![geometry](docs/images/12_innovus_verify_geometry.jpg) | ![connectivity](docs/images/13_innovus_verify_connectivity.jpg) | ![drc](docs/images/14_innovus_verify_drc.jpg) |

## Limitations and next steps

- LVS and sign-off DRC on an exported GDS were **not** run.
- IR drop on the power grid was not analyzed.
- Hold slack after CTS is very small; the next run should set a larger hold target slack in `optDesign -hold`.
- The testbench does not yet cover SS_n rising in the middle of a byte without a reset, so `frame_err` is only checked by code review.

## Repository layout

```
rtl/    Verilog RTL: slave_ctrl, slave_datapath, spi_slave,
        arduino_cu, arduino_dp, spi_arduino, spi_top
tb/     tb_spi.v, self-checking testbench (T0–T9)
sim/    run_questa.do (QuestaSim), Makefile (Icarus Verilog)
syn/    genus_flow.tcl, spi_top.sdc
pnr/    CTS scripts (setup1/lib2/report3.tcl), signoff_checks.tcl,
        fix_metal_fill_short.tcl
docs/   images: block diagram, FSM, waveforms, Genus/Innovus reports, layout
```

## How to run

**Simulation, QuestaSim**

```sh
cd sim
vsim -do run_questa.do     # runs 10 us for the waveform, then the full testbench
```

**Simulation, Icarus Verilog**

```sh
cd sim
make                       # expected: ========== KET QUA: PASS=19 FAIL=1 ==========
```

**Synthesis, Genus**: set the gpdk045 library path and file in
`syn/genus_flow.tcl`, then:

```sh
cd syn
genus -f genus_flow.tcl    # writes area/power/gates/timing reports, netlist and SDC
```

**Place and route, Innovus**: the floorplan, power, placement, routing and
fill steps were done in the GUI (see the flow above). The CTS and check steps
are scripted. Create `../report` and `../results` first, then in the Innovus
console:

```tcl
source setup1.tcl
source lib2.tcl
source report3.tcl
# ... NanoRoute, add filler, add metal fill ...
source signoff_checks.tcl
```

### Not included

- **Cadence gpdk045 and GPDK_IO** libraries, LEF and technology files. They are licensed and must come from your own Cadence installation.
- Generated netlists, Innovus databases, GDS and full tool logs. Key reports are shown as screenshots in `docs/images`.
- `syn/spi_top.sdc` was rebuilt from the constraint values documented in the project report, because the original file was not kept in the archive.

## Team

Team 06, Digital IC Layout course, Hanoi University of Industry, 2026

- Hoàng Công Tuân
- Đặng Trọng Sơn
- Ngô Quang Hưng

Supervisor: Dr. Đinh Thị Kim Phượng
