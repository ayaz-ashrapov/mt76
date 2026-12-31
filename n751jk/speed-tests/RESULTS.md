# Speed tuning after the antenna fix, 31 December 2026

Only the antenna fix is installed. Everything below was temporary and restored.
Identical settings vary by 5 Mbps or more between 3 s windows.

| Experiment | Script | Outcome |
|---|---|---|
| Antenna path B/A/B | abtest.sh | -81 to -59 dBm, 12 to 42-47 Mbps. Kept |
| COEXCFG3 bit 1 cleared | tune2.sh | 44.4 vs 43.7 Mbps, noise |
| COEXCFG0 enable cleared | tune2.sh | Traffic stops |
| AGC8 gain 54 vs 64 | abba.sh | +2.2 +- 2.1 Mbps (n=8 pairs), not kept |
| Crystal trim +-6, 12, 20 | freq.sh | No reliable gain over factory 0x73 |
| MCU calibrations | cal.sh, caltest.patch | 45.6-49.5 vs 46.5 Mbps (n=3), noise. No firmware hang |

An earlier coexistence run was discarded: the test server returned HTTP 429.

## Second round

| Experiment | Script | Outcome |
|---|---|---|
| Advertise RX LDPC | ldpc.sh | AP sent no LDPC frames. 50.3 vs 50.9 Mbps (n=8) |
| GRO hold 1 ms, real NAPI work count | mix.sh | ACKs 46 to 36 per 100 RX, -1.1 +- 1.1 Mbps (n=6) |
| Higher AIFS/CWmin for BE | mix.sh | ACKs 46 to 25 per 100 RX, +0.3 +- 2.4 Mbps (n=6) |
| Suspend idle Bluetooth USB device | mix.sh bt | Script stalled, not measured. Do not reuse |

Idle channel busy time was 2%, so neighbouring traffic is not the main limit.
CRC errors track throughput (r = -0.60 to -0.86 in five runs) and signal.
Best windows (50-55 Mbps) occurred at -53 to -56 dBm.
mt76_dma_rx_poll() passes 0 as work done via napi_complete(), which
prevents gro_flush_timeout from taking effect. Fixed in caltest.patch only.
