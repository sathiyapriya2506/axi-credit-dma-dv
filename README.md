# AXI-Lite Credit-Flow DMA Verification Engine

A beginner-friendly **SystemVerilog Design Verification (DV)** project that implements and verifies a **Credit-Flow DMA** block using **Icarus Verilog (`iverilog` / `vvp`)** and **GTKWave** on Windows.

## What This Project Does
To prevent data loss when a receiver is busy, the DMA uses a **token (credit) system**:
- Starts with `MAX_CREDITS = 4` free credits after reset.
- Accepts input data only when **`s_valid && s_ready`** (standard valid/ready handshake).
- Drives **`s_ready = 0`** (backpressure) when `credit_count` reaches `0`.
- Increments credits when **`credits_in = 1`** (clamped safely at `4` — no overflow).
- Keeps `credit_count` unchanged when a transfer and a credit return happen on the same clock cycle.

## Project Folder Structure
```text
axi-credit-dma-dv/
├── rtl/
│   └── axi_credit_dma.sv   # Hardware design (RTL) written in SystemVerilog
├── tb/
│   ├── bus_if.sv           # SystemVerilog interface bundling DUT signals
│   └── tb_dma.sv           # Self-checking testbench + VCD waveform dump
├── sim/
│   ├── run_sim.bat         # One-click Windows script (compile, run, GTKWave)
│   └── waveform.png        # GTKWave verification proof screenshot
└── README.md               # Project overview & instructions
```

## Verification Scenarios Tested
All checks run automatically inside `tb/tb_dma.sv`:
1. **Reset check:** `credit_count = 4` and `s_ready = 1`.
2. **Credit exhaustion & backpressure:** Sending 4 packets drops `credit_count` from `4 -> 0` and lowers `s_ready = 0`.
3. **Blocked write when full:** Sending `32'h0000_BAD0` while `s_ready = 0` is blocked (`m_valid = 0`, not forwarded).
4. **Credit recovery:** Pulsing `credits_in = 1` restores `credit_count = 1` and raises `s_ready = 1`.
5. **Simultaneous transfer + return:** Sending `32'h0000_C001` while `credits_in = 1` keeps `credit_count = 1`.
6. **Overflow protection:** Holding `credits_in = 1` clamps `credit_count` at `MAX_CREDITS = 4`.

## Waveform Proof (GTKWave)
![AXI Credit-Flow DMA Waveform](sim/waveform.png)

## How to Run (Windows)
1. Install **Icarus Verilog** (with **GTKWave** included).
2. Open the `sim/` folder and double-click **`run_sim.bat`**.
3. The script compiles with `iverilog -g2012`, runs the simulation with `vvp`, prints `[PASS]`/`[FAIL]` results, and opens `dma.vcd` in GTKWave.

## Key DV Concepts Practiced
- Separating **RTL (`rtl/`)** from **Testbench (`tb/`)**
- Valid/ready handshakes and **credit-based backpressure**
- Using a SystemVerilog **`interface`** (`bus_if.sv`) to organize connections
- Building a **self-checking testbench** and reading timing proofs in **GTKWave**