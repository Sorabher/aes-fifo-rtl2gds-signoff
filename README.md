# RTL-to-GDSII Physical Implementation & Signoff of Multi-Clock AES-128 Subsystem (`aes_fifo_top`)

> **Foundry PDK & IP Compliance Notice (工艺库合规声明)**  
> In strict accordance with semiconductor foundry NDA and IP guidelines, **no proprietary TSMC 90nm PDK files** (`.db`, `.lib`, `.lef`, `.tf`, `FRAM/CEL` views) or binary layout deliverables (`.mw`, `.gds`, `.spef`, `.sdf`) are uploaded to this public repository. Only original RTL/Testbench, hand-written SDC constraints, modular EDA Tcl scripts, synthetic `.itf/.map` stackup templates, and text-based QoR/timing reports are included.

---

## 1. Project Overview | 项目概览

This repository presents a complete, Zero-Copy-Paste **ASIC Digital Backend (RTL-to-GDSII + Dual-Corner Signoff + Gate-Level SDF Post-Sim)** implementation of a **~23K-gate (`13,139` standard cells, `1,496` flip-flops)** 3-clock-domain cryptographic subsystem (`aes_fifo_top`) targeting a **9-metal-layer 90nm CMOS** process (`1P9M_2Thick`).

本项目完整实现了多时钟域 **AES-128 加密缓冲子系统（`aes_fifo_top`）** 从手写 SDC、逻辑综合、物理规划、三层电源网设计、拥塞疏导、自编译 `TLUPlus` 时钟树综合、防串扰绕线，到 **PrimeTime-SI 双角（SS/FF）`±5%` OCV + CRPR 静态时序签核、18 颗单元原位微创 ECO、Formality 两阶段形式验证及 VCS 门级 SDF 后仿真** 的全闭环物理设计。

| Metric / 指标 | Specification / 实测结果 |
| :--- | :--- |
| **Process & Metal Stack** | 90nm CMOS `1P9M` (7 Thin Routing Layers `M1–M7` + 2 Top Thick Power Layers `M8–M9`) |
| **EDA Toolchain** | Synopsys **DC** (`K-2015.06`), **ICC** (`L-2016.03`), **StarRC `grdgenxo`** (`2015.12`), **PrimeTime-SI** (`K-2015.06`), **Formality** (`L-2016.03`), **VCS** (`2014.03`) |
| **Design Scale** | **`13,139`** Physical Leaf Cells (**`1,496`** Sequential DFFs), Post-Route Area **`68,740.97 um²`** (~**`23,032`** equiv. `NAND2X1` gates) |
| **Clock Domains (3 Clocks)** | `clk_in`: **`100 MHz (10.0 ns)`** Async FIFO Write Domain<br>`clk_core`: **`250 MHz (4.0 ns)`** AES-128 Core Master Clock<br>`clk_div2`: **`125 MHz (8.0 ns)`** Divide-by-2 Generated Output Clock |
| **Floorplan & Die Size** | Core **`304.64 × 302.40 um`** (**`70.6%`** Utilization, 120 Rows); Die **`334.64 × 332.40 um`** (`15 um` PG Ring Margin) |
| **Clock Tree QoR (`2W2S` NDR)** | `57` Symmetric `CLKINV/CLKBUF` cells; Master `342 ps` vs. Generated `312 ps` (**Global Skew = `30 ps`**) |
| **Routing & Physical DRC/LVS** | **`384,818 um` (`38.48 cm`)** Routed Wirelength, **`130,902`** Vias (`84` Redundant Double Vias); **`DRC = 0`**, **`LVS = 0`** |
| **PrimeTime-SI Signoff & ECO** | `100%` Coupled-SPEF Annotation (`13,210` nets); Slow/Fast + SI Crosstalk + `±5%` OCV + CRPR: **`0 Setup / 0 Hold / 0 Max_Trans / 0 Max_Cap`** after 18-cell surgical `size_cell` ECO (`+3.53 um²` / `+0.005%` area) |
| **Formal & Post-Layout Sim** | **Formality LEC**: `1531/1531` Passing Points (`RTL vs. Syn` & `Syn vs. Post-ECO PR`); **VCS SDF Sim**: FIPS-197 Vector `PASS` at `270,155 ps` |

---

## 2. Multi-Clock Architecture | 三时钟域系统架构

```mermaid
flowchart LR
    subgraph EXT_IN ["Async Write Domain (clk_in: 100MHz / 10ns)"]
        PORTS_IN["clk_in, rst_n\ndin_valid, din[31:0]\ndin_ready (Side 1 Left, M5)"]
    end

    subgraph CORE_DOM ["Core Master Domain (clk_core: 250MHz / 4ns)"]
        FIFO["u_in_fifo\n32b×16 Async FIFO\n(Gray Code + 2-FF Sync)"]
        KEY["key_reg & pt_buf\n(Side 2 Top, M6)"]
        AES["u_aes_core\n16 Parallel S-Boxes +\nOn-the-fly Key Expand"]
        DIV["u_clk_div\nDivide-by-2 FF"]
    end

    subgraph OUT_DOM ["Generated Clock Domain (clk_div2: 125MHz / 8ns)"]
        SER["out_shift_div2\n128b-to-32b×4 Serializer\n(Side 3 Right, M5)"]
    end

    PORTS_IN <--> FIFO
    FIFO -->|32b×4 Assemble| AES
    KEY -->|128b Key| AES
    AES -->|128b Ciphertext| SER
    DIV -->|Generated clk_div2| SER
```

---

## 3. Physical Layout Gallery | 物理版图演进实拍

| Dataflow-Driven Placement (`04_place`) | Dual-Macro `15um` Narrow Channel Experiment (`04_exp3`) |
| :---: | :---: |
| ![Dataflow Placement](docs/images/02_placement_dataflow.jpg) | ![Narrow Channel Congestion](docs/images/03_exp3_narrow_channel.jpg) |
| *Left Green: `u_in_fifo` \| Top Blue: `key_reg` \| Center Yellow: `u_aes_core` \| Right Red: Output Serializer* | *Two `50×150um` Hard + `M1–M5` Routing Blockages with `60%` Partial Placement Blockage in `15um` Channel* |

| Full-Chip 9-Metal Routed Layout (`06_route` / `08_eco`) | Microscopic View: `M8/M9` PDN + `FILLCAP` + Signal Wires |
| :---: | :---: |
| ![Full Chip Routed](docs/images/04_full_chip_routed.jpg) | ![Microscopic Fillcap and Routing](docs/images/05_zoom_fillcap_wires.jpg) |
| *`38.48 cm` 9-Layer Wirelength, `130,902` Vias, `DRC = 0`, `LVS = 0`* | *`M8/M9` Straps, `FILLCAP64/32/16` Decaps, `FILL8..1` N-Well Continuity & Multi-Layer Vias* |

---

## 4. End-to-End PPA Evolution | 全流程各阶段 PPA 演进总表

| Flow Stage | Leaf Cells | Cell Area (`um²`) | `clk_core` Logic Levels | Setup WNS / TNS (`ns`) | Hold WNS / TNS (`ns`) | Key Physical & Signoff Metrics |
| :--- | :---: | :---: | :---: | :---: | :---: | :--- |
| **1. DC Synthesis (`4.0ns`)** | 12,993 | 65,006.22 | 23 | `+0.06 / 0.00` (0) | Ideal Clock | Wireload estimation; `1,496` DFFs; `Max Trans/Cap = 0` |
| **2. Floorplan & PDN (`03_power`)** | 12,993 | 65,006.22 | 23 | `+0.06 / 0.00` (0) | `-0.01 / -0.07` (6) | `70.6%` util; `22.7um` corner keepout; `M8/M9` Ring + `10%` Mesh (`0` floating) |
| **3. Placement (`04_place`)** | 12,864 | 64,914.00 | 21 | `+0.04 / 0.00` (0) | `-0.01 / -0.11` (11) | Released `rst_n` HFNS; `372,237 um` net length; `Overflow = 14 (0.03%)` |
| **4. CTS & Hold Fix (`05_cts`)** | 13,137 | 68,666.00 | 22 | `+0.15 / 0.00` (0) | `0.00 / 0.00` (0) | `57` CT Buf/Inv; `342ps` vs `312ps` (**Skew = `30ps`**); `+11` Hold buffers |
| **5. Route Pass 1 (`route_opt`)** | 13,139 | 68,730.38 | 22 | `-0.07 / -0.19` (5) | `0.00 / 0.00` (0) | RealRC + SI Crosstalk delta delays consumed `~220ps` margin; `DRC/LVS = 0` |
| **6. Route Incremental (`06_route`)** | 13,139 | 68,737.44 | 22 | `0.00 / 0.00` (0) | `0.00 / 0.00` (0) | `route_opt -incremental` (`+7.06 um²`) prior to `FILLCAP/FILL`; `384,818 um` wire |
| **7. PT Signoff (Pre-ECO)** | 13,139 | 68,737.44 | 22 | `-0.03 / -0.16` (10) | `0.00 / 0.00` (0) | `100%` SPEF (`13,210` nets); `±5%` OCV + CRPR + SI exposed 10 Setup & 79 `max_trans` |
| **8. PT + ICC Surgical ECO (`08_eco`)** | **13,139** | **68,740.97** | **22** | **`MET (0 viol)`** | **`MET (0 viol)`** | **18 in-place `size_cell` swaps (`+3.53 um²` / `+0.005%`)**; Dual-corner 0 violations; Formality `1531/1531` PASS; VCS SDF Sim `PASS` |

---

## 5. Five Engineering Intervention Experiments | 五大人工干预对比实验

### Experiment 1: Synthesis Frequency Pushing & `group_path` Isolation (`DC`)
- Explored `250 MHz (4.0ns)`, `500 MHz (2.0ns)`, and `667 MHz (1.5ns)` synthesis trade-offs (`scripts/dc_exp1.tcl`).
- At `2.0 ns (500 MHz)`, DC compressed critical S-Box + Key-Expand depth from **23 to 17 levels** (`WNS = 0.00 ns`) at **`+12.1%` area** (`72,892 um²`).
- At `1.5 ns (667 MHz)`, default compilation hit `OPT-1721` infeasible IO paths (`clk_div2 = -1.06 ns`) and `clk_core TNS = -56.81 ns` (`99,119 um²`). Isolating `in2reg/reg2out` via `group_path` and focusing `-weight 5.0 -critical_range 0.5` on `clk_core` recovered `clk_div2` to `+0.04 ns` (0 violations), **reduced core TNS by `28.5%` (`-40.64 ns`)**, and reclaimed `1,000 um²` area.

### Experiment 2: Dataflow IO Planning & `.tf`-Driven 3-Tier PDN (`ICC Floorplan & Power`)
- Aligned 106 IO pins to system dataflow (`Left M5` Async FIFO, `Top M6` Key/Control, `Right M5` Ciphertext Out) and resolved corner pin crowding (`1.70 um → 22.70 um` clearance) via `-corner_keepout_num_wiretracks 80 -pin_spacing 8`.
- Audited `.tf` physical parameters: top thick metals `M8/M9` offer **`1/3` sheet resistance** (`2.75e-5` vs. `8.06e-5 kohm/sq`) and **`2.8×` electromigration capacity** (`72` vs. `26`). Designed `3 um` dual rings (`-offsets absolute` at `2.0 / 7.0 um` inside `15 um` margin) and a `2 um`-wide / `40 um`-step `M8/M9` mesh (**`10%` track utilization**, `0` floating shapes):
  ![PDN Vias](docs/images/01_powerplan_grid_vias.png)

### Experiment 3: Dual-Macro `15 um` Narrow-Channel Congestion Mitigation (`ICC Placement`)
- Observed that pure `Placement Blockages` allow `M6` overhead detouring (`M6` wirelength spiked `3.3×` from `5,461` to `17,880 um`) without reproducing real macro channel congestion.
- Modeled two `50 × 150 um` hard macros with **`metal1Blockage–metal5Blockage`** routing obstructions separated by a **`15 um` channel (`x = 145..160`)** (`scripts/icc_exp3.tcl`). Applying `-type partial -blocked_percentage 60` inside the narrow channel prevented `M2` vertical pin-access starvation, cutting peak vertical track utilization from **`166.67%` down to `133.33%`**.

### Experiment 4: Custom `TLUPlus` Compilation, `2W2S` NDR CTS & Fast-Corner Hold Closure (`StarRC & ICC CTS`)
- Resolved educational PDK missing-TLUPlus (`RCEX-207`) by authoring `tech/tsmc090_9lm_2thick.itf` and `tech/tsmc090_9lm.map`, compiling `tsmc090_9lm.tluplus` via **`grdgenxo -itf2TLUPlus`** and passing all 3 ICC consistency checks.
- Configured symmetric `CLKINV/CLKBUF` references and **`2W2S` NDR** (`clk_ndr_2w2s`) on `M4–M7` with **`-use_default_routing_for_sinks 1`** (reverting leaf nets to `1W1S` for clean `M1` DFF pin access), achieving **`30 ps` global skew** across master `clk_core` (`342 ps`) and generated `clk_div2` (`312 ps`), and clearing all 11 post-CTS fast-corner hold violations.

### Experiment 5: PrimeTime-SI Dual-Corner OCV Signoff & 18-Cell Surgical ECO (`PT & ICC`)
- Verified `100%` coupled-SPEF annotation (`13,210/13,210` nets) in **PrimeTime-SI** under Slow (`.spef.max`) and Fast (`.spef.min`) corners with **`±5%` OCV derate (`0.95/1.05`)** and **CRPR**.
- Fixed **79 `max_transition` pin violations** by upsizing **4 source drivers (`+1.41 um²`)** via `fix_eco_drc`, then fixed **10 `-0.03 ns` Setup endpoints** by upsizing **14 critical `XL/X1` cells (`+2.12 um²`)** via `fix_eco_timing` (`scripts/icc_eco_changes.tcl`).
- Applied surgical ECO in ICC (`scripts/icc_eco.tcl`: strip fillers → 18 `size_cell` swaps → `legalize_placement -incremental` → re-insert `FILLCAP/FILL` + PG connect → incremental route & RC extraction), achieving **0 Setup / 0 Hold / 0 Max_Trans / 0 Max_Cap** across both corners with only **`+3.53 um²` (`0.005%`)** area overhead.

---

## 6. Repository Structure | 仓库目录结构

```text
.
├── rtl/                        # Synthesizable Verilog RTL (3-clock AES-128 + Async FIFO + Clk Div2)
│   ├── aes_fifo_top.v
│   ├── async_fifo.v
│   ├── clk_div2.v
│   ├── aes_core.v
│   ├── aes_key_expand.v
│   └── aes_sbox.v
├── tb/                         # Self-checking Testbench (NIST FIPS-197 Appendix B Test Vector)
│   └── tb_aes_fifo_top.v
├── constraints/                # Hand-written Corner-Agnostic Multi-Clock SDC
│   ├── aes_fifo_top.sdc        # Primary 250MHz / 125MHz / 100MHz Signoff-compatible SDC
│   └── aes_fifo_top_2ns.sdc    # 500MHz Frequency-Pushing Experiment SDC
├── tech/                       # Synthetic Interconnect Stackup & Layer Map for grdgenxo TLUPlus
│   ├── tsmc090_9lm_2thick.itf
│   └── tsmc090_9lm.map
├── scripts/                    # Modular Zero-Copy-Paste EDA Tcl Scripts
│   ├── dc_syn.tcl              # DC Logic Synthesis (250MHz Baseline)
│   ├── dc_exp1.tcl             # DC Experiment 1 (667MHz group_path & critical_range)
│   ├── fm_syn.tcl              # Formality LEC #1 (RTL vs. DC Netlist with SVF)
│   ├── icc_init.tcl            # ICC Milkyway Init, TLUPlus & Dual-Corner Setup
│   ├── icc_floorplan.tcl       # ICC Dataflow IO Pin Constraints & 80-Track Corner Keepout
│   ├── icc_powerplan.tcl       # ICC M8/M9 Dual Ring (-offsets absolute) + 10% Mesh + M1 Rails
│   ├── icc_place.tcl           # ICC High-Effort Congestion-Driven Placement & HFNS
│   ├── icc_exp3.tcl            # ICC Experiment 3 (Dual-Macro 15um Narrow Channel Sandbox)
│   ├── icc_cts.tcl             # ICC 2W2S NDR CTS, Post-CTS Hold Fix & Priority Clock Route
│   ├── icc_route.tcl           # ICC SI Crosstalk Route, Incremental Opt & FILLCAP/FILL Finishing
│   ├── icc_export.tcl          # ICC Coupled-SPEF, Physical-Excluded Netlist, SDF & GDS Stream-Out
│   ├── fm_pr.tcl               # Formality LEC #2 (DC Netlist vs. Post-Route/ECO Netlist)
│   ├── pt_setup.tcl            # PrimeTime-SI Slow-Corner Signoff (SI + ±5% OCV + CRPR)
│   ├── pt_hold.tcl             # PrimeTime-SI Fast-Corner Signoff (SI + ±5% OCV + CRPR)
│   ├── pt_eco_gen.tcl          # PrimeTime Surgical DRC & Setup ECO Prescription Generator
│   ├── icc_eco_changes.tcl     # 18-Cell In-Place size_cell Change List Exported by PrimeTime
│   └── icc_eco.tcl             # ICC Physical ECO Patching & Final Signoff Deliverable Export
├── reports/                    # Authentic Stage-by-Stage QoR, Timing, DRC/LVS, LEC & Post-Sim Logs
└── docs/images/                # ICC Layout, PDN, Congestion Heatmap & Filler Screenshots
```

---

## 7. Quick Reproduction Guide | 复现运行顺序

> Prerequisite: Configure licensed 90nm standard-cell `.db`, `FRAM` reference library, and `.tf` paths at the top of `scripts/*.tcl`, and compile `tech/tsmc090_9lm.tluplus` via `grdgenxo -itf2TLUPlus -i tech/tsmc090_9lm_2thick.itf -o tech/tsmc090_9lm.tluplus`.

```bash
# 1. Logic Synthesis & RTL-to-Gate Formal Verification
cd work/dc  && dc_shell -f ../../scripts/dc_syn.tcl | tee dc_syn.log
cd ../fm    && fm_shell -f ../../scripts/fm_syn.tcl | tee fm_syn.log

# 2. Physical Implementation (ICC: Init -> Floorplan -> PDN -> Place -> CTS -> Route -> Export)
cd ../icc
icc_shell -f ../../scripts/icc_init.tcl
icc_shell -f ../../scripts/icc_floorplan.tcl
icc_shell -f ../../scripts/icc_powerplan.tcl
icc_shell -f ../../scripts/icc_place.tcl
icc_shell -f ../../scripts/icc_cts.tcl
icc_shell -f ../../scripts/icc_route.tcl
icc_shell -f ../../scripts/icc_export.tcl

# 3. Dual-Corner PrimeTime-SI OCV Signoff, Surgical ECO & Post-Route Formal Verification
cd ../pt
pt_shell -f ../../scripts/pt_eco_gen.tcl
cd ../icc   && icc_shell -f ../../scripts/icc_eco.tcl
cd ../pt    && pt_shell -f ../../scripts/pt_setup.tcl && pt_shell -f ../../scripts/pt_hold.tcl
cd ../fm    && fm_shell -f ../../scripts/fm_pr.tcl | tee fm_pr.log

# 4. Post-Layout Gate-Level Simulation with Back-Annotated 7.9MB SDF
cd ../vcs_post
vcs -full64 +v2k -timescale=1ns/1ps +neg_tchk -negdelay \
    -sdf max:tb_aes_fifo_top.u_dut:../../output/aes_fifo_top_pr.sdf \
    ../../tb/tb_aes_fifo_top.v ../../output/aes_fifo_top_pr.v \
    /path/to/tsmc090_neg.v && ./simv
```
