# ADR 001: SRAM Refactoring – FPGA RAM Inference, RAW Hazard Fix, and AHB-Lite Compliance

## 1. Context & Initial Design
The 1 KB AHB-Lite SRAM module (256 words × 32 bits) initially had three main issues in how memory and bus handshakes were written:
* **Combinational read path:** `assign hrdata = mem[haddr_reg[9:2]];`
* **Reset on the memory array:** `mem` was cleared inside an `always_ff` block triggered by `negedge rst_n`.
* **Incomplete protocol handling:** Write-to-read collisions on sub-word transfers and out-of-range addresses were not handled according to the AHB-Lite specification.

```text
Initial Flow:
[ AHB Address Phase ] ──> [ 8,192 Flip-Flops (with reset) ] ──> [ 256:1 Mux ] ──> HRDATA
```

---

## 2. What Went Wrong (Synthesis & Simulation Findings)

* **Vivado inferred Flip-Flops instead of RAM:** FPGA memory primitives (BRAM and Distributed LUTRAM) do not support an asynchronous global reset (`rst_n`) on all storage bits at once. Because `mem` was reset in RTL, Vivado implemented the entire 1 KB array using **8,192 individual Slice Flip-Flops** plus a large **256:1 combinational multiplexer** for `hrdata`.
* **Long combinational delay:** Reading asynchronously through a 256:1 mux added unnecessary propagation delay on the `hrdata` path.
* **Read-After-Write (RAW) bug on partial writes:** If a `BYTE` or `HALF_WORD` write was immediately followed by a read to the same word address, forwarding the full 32-bit `hwdata` directly caused stale/corrupted upper or lower bytes on `hrdata`.
* **Missing 2-cycle AHB error response:** Accessing an address outside the 1 KB range (or violating access rules) did not trigger the standard 2-cycle `HRESP = 1` error sequence required by AHB-Lite.

---

## 3. Changes Made

### 1. Separated Control Registers from the Memory Array
Split the logic into two `always_ff` blocks:
* **Control logic (`always_ff @(posedge clk or negedge rst_n)`):** Resets only the bus pipeline and status registers (`haddr_reg`, `hwrite_reg`, `hsize_reg`, `hready_out`, `hresp`).
* **Memory storage (`always_ff @(posedge clk)`):** Contains no reset signal, allowing Vivado to map the array cleanly onto FPGA RAM primitives.

### 2. Synchronous Read (Matching the AHB-Lite Pipeline)
Since AHB-Lite separates the Address Phase (cycle N) from the Data Phase (cycle N+1), registering `hrdata` on the rising clock edge fits the protocol naturally and removes the combinational mux:
```systemverilog
if (!hwrite && hready_in && hsel && (htrans == HTRANS_NONSEQ || htrans == HTRANS_SEQ) && !error) begin
    hrdata <= mem[haddr[9:2]];
end
```

### 3. Byte-Aware RAW Forwarding & 2-Cycle Error Response
* Updated the write-to-read forwarding path to respect byte lanes (`BYTE` / `HALF_WORD` / `WORD`) so back-to-back writes and reads to the same address return accurate data.
* Added address-range checking to drive the standard 2-cycle `HRESP` / `HREADYOUT` error handshake on invalid transfers.

---

## 4. Synthesis Results (Vivado)

| Metric | Before | After |
| :--- | :--- | :--- |
| **Slice Flip-Flops (SRAM module)** | ~8,250 | 53 |
| **Memory Implementation** | Individual Flip-Flops | 256 × `RAMD64E` (Distributed LUTRAM) |
| **Read Path** | Combinational (256:1 mux) | Registered (1-cycle synchronous read) |
| **AHB-Lite Compliance** | Basic transfers only | Full (2-cycle error + byte-safe RAW) |

Removing the reset from `mem` cut flip-flop usage by **99.3%** (down to just the 53 control/pipeline registers) and eliminated the combinational read bottleneck.
