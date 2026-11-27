# dds_sin_uvm

A direct digital synthesis (DDS) sine generator in SystemVerilog with a UVM testbench that checks the
output frequency. Written in 2021 for Cadence Incisive; updated in 2026 to run on Vivado xsim and to fix
the problems listed below.

## Design (`rtl/dds_sin.sv`)

```
freq_i ──► freq_i_r ──► × K1 ──► phase accumulator (44 bit) ──► acc[43:32] ──► sine ROM 4096 × 14 bit ──► sin_o
                                                                                                │
                                                                                 min detect ──► sin_v (one pulse per period)
```

- `freq_i` sets the output frequency in units of 0.01 Hz (for example `1_000_000` = 10 kHz), written with
  `freq_we`.
- Every clock the accumulator adds `freq_i × K1`. With a 44-bit accumulator,
  `f_out = K1 × freq_i × CLK_HZ / 2^44`, so `K1 = 2^44 / (100 × CLK_HZ)` (3518 for 50 MHz).
- The top 12 bits of the accumulator address a 4096-entry, 14-bit sine table (`rtl/sin_4096_h.txt`,
  offset binary, mid-scale 0x2000).
- `sin_v` marks the bottom of each period, which the testbench uses to measure the frequency.

## Testbench (`bench/`)

Standard UVM structure: sequence item, sequence, sequencer, driver, monitor, scoreboard, agent and test.

- The sequence sends 100 random items: either a new frequency between 10 kHz and 50 kHz or an idle step
  of 500 µs.
- The monitor reports frequency writes and `sin_v` pulses.
- The scoreboard measures the time between two `sin_v` pulses that both come after the last frequency
  write, converts it to a frequency and compares it with the written value (tolerance 0.25 %).
  It fails the test if no period was measured.

Result on Vivado 2024.2 xsim:

```
[FREQ] 654 periods checked, 0 errors, max difference 0.093 %
UVM_ERROR :    0
```

## Running

Vivado xsim (UVM 1.2 is built in):

```
sim\xsim\run_xsim.bat
```

The original `Makefile` targets Cadence Incisive (`irun`) and needs `UVM_HOME` set for your installation.

## Changes in 2026

The 2021 code is kept in the history; the fixes are separate commits.

| Problem | Effect | Fix |
|---|---|---|
| `freq_i_r` had no reset | If no frequency was written before reset release, the accumulator became X and stayed X, so there was no output at all. Whether this happened depended on the random seed. | Reset value, same as the default frequency |
| `K1 = 3502` (exact value 3518.4) | Every output frequency was 0.47 % low. The 1 % tolerance hid it. | `K1` computed from `CLK_HZ` |
| Scoreboard reported mismatches with `uvm_info` | The test could not fail, also not with zero measurements. | `uvm_error`, summary and a check that periods were measured |
| A period spanning a frequency change was compared with the new value | False mismatches right after a write | Measure only between two marks after the last write |
| Monitor sent a transaction every clock | Slow simulation | Send only on a write or a `sin_v` pulse |
| UVM macros included from an absolute install path | Did not compile anywhere else | Plain `` `include "uvm_macros.svh" `` |

## License

GPL-3.0, see `LICENSE`.
