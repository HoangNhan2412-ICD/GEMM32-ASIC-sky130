# pd_open — GEMM32 V2.1 thu nhỏ bằng tool mã nguồn mở

RTL → GDS bằng OpenROAD-flow-scripts (ORFS), không cần license. Có hai khối để chạy:

| Khối | Gồm | Kích thước |
|---|---|---|
| `chip4`, `chip8` | Cả chip V2.1: chân 32 bit vào/16 bit ra, AXI, thanh ghi điều khiển, tile, RAM ping-pong, accumulator, mảng PE | 4×4, 8×8 |
| `pe4`, `pe8`, `pe16` | Chỉ mảng PE | 4×4, 8×8, 16×16 |

Số liệu là của bản thu nhỏ. Không nhân lên để suy ra bản 32×32.

## Tái sử dụng gì từ V2.1

| Nguồn | Dùng thế nào |
|---|---|
| `rtl/PE*.v`, `GEMM_top.v`, `Control_register_file.v`, các khối stream | Nguyên bản, đọc thẳng từ `../rtl` |
| `pd45_chip/rtl/tile.sv`, `gemm_io.v`, `rtl/reader.sv` | Chép sang, thay hằng số 32/64/128 bằng cạnh mảng `S` |
| `pd45_chip/tb/tb_chip.sv` | Chép sang, kích thước theo `S` |
| `memory` | Viết lại bằng flip-flop, cùng cổng và hành vi |

Không dùng lại được: SRAM SAED32/ASAP7, script ICC2/Innovus, pad SAED32 và giolib045, vì gắn với PDK và tool riêng.

Giới hạn theo `S`: M = S..4S, N = S hoặc 2S, mỗi chunk K = 2S, tối đa 128 chunk. S = 32 trùng với bản `pd45_chip`.

**RAM là flip-flop, không phải SRAM.** Bản 8×8 cần khoảng 28 Kbit, nên phần lớn flip-flop của chip là RAM.
Mẫu IHP trong ORFS chưa nối nguồn cho SRAM macro của IHP; khi cần bản lớn hơn 8×8 thì phải làm phần đó.

## Chọn platform

| | `nangate45` (45nm) | `ihp-sg13g2` (130nm) |
|---|---|---|
| DRC (KLayout) | có | có, bộ luật rút gọn (`minimal`) |
| LVS (KLayout) | **ORFS không có deck** | có |
| Corner timing | chỉ typical | slow (1,08 V, 125°C) và fast (1,32 V, -40°C) |
| Trích RC | OpenRCX | OpenRCX |
| Sản xuất được | không | có |

Cần kết quả signoff thì dùng `ihp-sg13g2`. Cần số liệu ở 45nm thì dùng `nangate45`.

## Cài

Xem [SETUP.md](SETUP.md): tool cần có, chỗ tải và từng lệnh tới lúc chạy. Chỗ dễ vấp: [KINHNGHIEM.md](KINHNGHIEM.md). Đưa được cho ChatGPT/Claude làm theo.
Image Docker đã gồm OpenROAD, Yosys, KLayout và cả hai PDK.

## Chạy

```bash
./run.sh nangate45 chip4      # thử flow trước
```
```bash
./run.sh ihp-sg13g2 chip8     # bản lấy số liệu
```

GDS ở `runs/results/<platform>/gemm32_v2_1/<khối>/6_final.gds`.
Cuối cùng script in `AREA`, `POWER`, `FMAX` và các dòng `GATE setup/hold/drc/antenna/lvs`. Xem lại: `./summary.sh ihp-sg13g2 chip8`.
Sau đó mô phỏng netlist cuối: `./gls.sh chip8`.

`POWER` là ước lượng với hoạt động mặc định của tool, chưa dùng dạng sóng thật. Với IHP, corner mặc định của báo cáo là slow.

Đổi tần số: sửa `clk_period` trong `constraint.sdc` (mặc định 10 ns, giống các bản PD khác), rồi xoá `runs/` và chạy lại.

## Mô phỏng

Bật `GEMM_S=4`, `8`, `16` hoặc `32`; `-o` phải đứng trước tên file.

```bash
iverilog -g2012 -DMAC_MODEL -DGEMM_S=8 -o chip.vvp tb/tb_chip.sv rtl/gemm_io.v rtl/tile.sv rtl/reader.sv rtl/memory.v ../rtl/GEMM_top.v ../rtl/Control_register_file.v ../rtl/*_stream_*.v ../rtl/*_axis.v ../rtl/PE*.v && vvp chip.vvp
```
```bash
iverilog -g2012 -DMAC_MODEL -DN=8 -o pe.vvp tb/tb_pe_top.v rtl/gemm_pe_top.v ../rtl/PE*.v && vvp pe.vvp
```

## Đã kiểm / chưa kiểm

- Đã kiểm: RTL chip PASS với S = 4, 8, 16; S = 32 PASS với testbench gốc của `pd45_chip`, không sửa.
- Đã kiểm: netlist chip S = 4 và 8 sau Yosys (cổng logic chung, chưa phải cell 45nm/130nm) PASS cùng testbench.
- Đã kiểm: netlist chip S = 4 map sang cell IHP bằng Yosys PASS qua `gls.sh` (chưa qua P&R); đảo chân một cell thì `gls.sh` báo FAIL.
- Đã kiểm: mảng PE PASS với 4×4, 8×8, 16×16.
- **Chưa kiểm:** ORFS, P&R, DRC, LVS, timing. Tên biến cấu hình đối chiếu với commit `4d6cab2e7` của ORFS, đúng commit của image mà `run.sh` dùng.

## Nguồn

RTL V2.1 và `pd45_chip`: [VinhPT-Lab/GEMM_32x32_KV260](https://github.com/VinhPT-Lab/GEMM_32x32_KV260/tree/gemm-opt/GEMM_OPT/GEMM_V2_1), nhánh `gemm-opt`, commit `77aa6116`.
