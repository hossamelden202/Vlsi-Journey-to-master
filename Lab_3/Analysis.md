# Optimization Strategy: Registers are used for enabling to prevent changing when there is no computation to save dynamic power and also the inputs become zero when there is no computation. The timing setup reduced and design die area increased

Impact of Matrix Size (N): When increasing N number of multipliers, registers and wires increases, total power increases, timing setup decreases and design die area increases

Flags:

-DUSE_POWER_PINS prevents port mismatches between netlist instances and cell definitions

-I fixes “cannot open include file” errors.

-DFUNCTIONAL prevents 'X' propagation and simulation freeze caused by unknown   timing checks or uninitialized nodes.

-DUNIT_DELAY=#1 keeps the logic timing correct (in order) but avoids extremely long or undefined delays from timing-annotated cells.


## Tables

| Optimized Power | N3_W8 | N2_W8 | N4_W8 | N5_W8 | N3_W16 | N3_W32 |
| --- | --- | --- | --- | --- | --- | --- |
| Power | 0.00146803108509629 | 0.001811 | 0.002231 | 0.00478 | 0.003787 | 0.01251 |
| Timing Setup ws | 13.9542639171178 | 14.73719 | 11.32123 | 6.541971 | 5.703527 | -2.78444 |
| Area | 20053 | 14466.2 | 28119.7 | 58274 | 45538.6 | 190224 |


| Baseline | N3_W8 | N2_W8 | N4_W8 | N5_W8 | N3_W16 | N3_W32 |
| --- | --- | --- | --- | --- | --- | --- |
| Power | 0.002173 | 0.001839 | 0.002653 | 0.006707 | 0.008422 | 0.043215 |
| Timing Setup ws | 14.1458 | 15.1795 | 11.07466 | 9.499159 | 7.407417 | 2.136257 |
| Area | 19710.1 | 13842.2 | 27176.5 | 58274 | 58274 | 181938 |

