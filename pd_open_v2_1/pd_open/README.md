# pd_open — GEMM32 V2.1 ở 45nm bằng tool mã nguồn mở

RTL → GDS bằng OpenROAD-flow-scripts (ORFS), không cần license. **Bản chính là `full32`: V2.1 đủ 32×32, SRAM sinh bằng OpenRAM.**

| Khối | Gồm | Kích thước |
|---|---|---|
| **`full32`** | **Cả `GEMM_top` của V2.1, đủ chức năng (M, N tới 128): 32 row cứng + 24 SRAM OpenRAM 64×512** | **32×32, 45nm** |
| `chip4`, `chip8` | Cả chip V2.1: chân 32 bit vào/16 bit ra, AXI, thanh ghi điều khiển, tile, RAM ping-pong, accumulator, mảng PE | 4×4, 8×8 |
| `pe4`, `pe8`, `pe16` | Chỉ mảng PE | 4×4, 8×8, 16×16 |

`chip*` và `pe*` là bản thu nhỏ để thử tool cho nhanh. Không nhân số của chúng lên để suy ra bản 32×32.

## Bản đủ 32×32 ở 45nm (`full32/`)

```bash
./run.sh nangate45 full32
```

Lệnh này tự làm lần lượt và dừng ở bước đầu tiên không đạt:
sinh SRAM → kiểm floorplan → P&R một row → DRC row → mô phỏng netlist row → P&R chip → DRC chip → in `GATE`.
Sau đó mô phỏng netlist cả chip: `full32/sim.sh gls`.

PDK là Nangate45, xây trên FreePDK45 của NCSU. OpenRAM cũng sinh SRAM trên FreePDK45 nên hai bên cùng bộ lớp kim loại.

| Phần | Lấy từ V2.1 thế nào |
|---|---|
| RTL trong `../rtl` | Nguyên bản, đọc thẳng |
| `full32/rtl/PE_array.v` | Bản gốc, chỉ bỏ `#(...)` khi gọi row vì row là khối cứng; giá trị bằng mặc định |
| `full32/rtl/memory.sv` | Cùng chức năng nhánh `SKY130` của `memory.sv` gốc, đổi sang SRAM 45nm 64×512 |
| `full32/tb/regression.sv` | Testbench gốc, chỉ cố định hạt giống ngẫu nhiên để so được từng chu kỳ |

| SRAM (64×512, 1 ghi + 1 đọc) | Số macro |
|---|---:|
| Weight RAM, 256 bit | 4 |
| Feature RAM, 256 bit | 4 |
| Accumulator, 1024 bit | 16 |

**Floorplan** (`full32/plan.tcl`): weight RAM trên mảng, feature RAM bên trái, accumulator dưới mảng. Row chỉ dùng metal1–4; 256 dây weight chạy đè qua mảng bằng metal5 trở lên.
Mảng chia 4 nhóm 8 row, giữa các nhóm có khe để đặt buffer. Die 2,36 × 3,02 mm.

| Diện tích sau tổng hợp (Yosys, chưa P&R) | |
|---|---:|
| Một row (32 PE) | 39.962 µm² |
| Cell ngoài row và SRAM | 118.194 µm² |
| Một SRAM 64×512 | 415,9 × 247,9 µm |

**Giới hạn phải ghi trong báo cáo:**

- Chỉ có corner typical (1,1 V, 25°C). Đây là giới hạn của Nangate45, không phải của flow.
- Timing SRAM là mô hình giải tích của OpenRAM ở 1,0 V (cell là 1,1 V), chưa mô phỏng SPICE.
- Tải tối đa ở ngõ ra SRAM đặt 10 fF trong `full32/sram/fix.py` là **giả định**: OpenRAM chỉ ghi 0,84 fF, nhỏ hơn một chân buffer nên không route được.
- SRAM đưa dữ liệu ra sau sườn xuống của clock, nên đường SRAM → cộng dồn chỉ có nửa chu kỳ (5 ns ở 100 MHz).
- SRAM đã chỉnh so với bản OpenRAM xuất ra (`full32/sram/fix.py`): đổi đơn vị GDS, via2 65 → 70 nm và kim loại bao nó, nới chân ra lưới 5 nm.
- ORFS không có deck LVS cho Nangate45. Chỗ này bù bằng mô phỏng netlist cuối.
- PDK dạy học, không sản xuất được.

## Bản thu nhỏ: tái sử dụng gì từ V2.1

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

`full32` chỉ có ở `nangate45`. Bản thu nhỏ chạy được cả hai; muốn thấy đủ LVS và nhiều corner thì chạy nó trên `ihp-sg13g2`.

## Cài

Xem [SETUP.md](SETUP.md): tool cần có, chỗ tải và từng lệnh tới lúc chạy. Chỗ dễ vấp: [KINHNGHIEM.md](KINHNGHIEM.md). Đưa được cho ChatGPT/Claude làm theo.
Image Docker đã gồm OpenROAD, Yosys, KLayout và cả hai PDK.

## Chạy bản thu nhỏ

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

## Mô phỏng bản thu nhỏ

Bật `GEMM_S=4`, `8`, `16` hoặc `32`; `-o` phải đứng trước tên file.

```bash
iverilog -g2012 -DMAC_MODEL -DGEMM_S=8 -o chip.vvp tb/tb_chip.sv rtl/gemm_io.v rtl/tile.sv rtl/reader.sv rtl/memory.v ../rtl/GEMM_top.v ../rtl/Control_register_file.v ../rtl/*_stream_*.v ../rtl/*_axis.v ../rtl/PE*.v && vvp chip.vvp
```
```bash
iverilog -g2012 -DMAC_MODEL -DN=8 -o pe.vvp tb/tb_pe_top.v rtl/gemm_pe_top.v ../rtl/PE*.v && vvp pe.vvp
```

## Đã kiểm / chưa kiểm

`full32`:

- Đã kiểm: testbench gốc, 3 job, chạy với đúng model SRAM 45nm vừa sinh: PASS, trùng bản gốc từng chu kỳ.
- Đã kiểm: tổng hợp bằng Yosys với cell Nangate45 và lib của SRAM: đủ 32 row, 24 SRAM, 0 lỗi.
- Đã kiểm: netlist cả chip sau tổng hợp (row vẫn là RTL) PASS 3 job, khớp RTL đủ 11.712 chu kỳ; đổi một cổng thì báo FAIL.
- Đã kiểm: netlist một row khớp RTL 1.000 chu kỳ; đảo chân một cell thì báo FAIL.
- Đã kiểm: floorplan (`check.py`) PASS với kích thước SRAM thật.
- Đã kiểm: DRC riêng SRAM bằng deck của ORFS. OpenRAM xuất ra có 143 lỗi; sau `fix.py` chỉ còn 135 `WELL.4`, là lỗi giả (xem dưới).
- Đã chạy thật bằng OpenROAD trên GitHub Actions, 23/12/2026, 10 ns (100 MHz), **chỉ corner typical**:

  | Khối | Diện tích cell và macro | Setup | Hold | DRC | Netlist sau layout = RTL |
  |---|---:|---:|---:|---|---|
  | **`full32`: cả chip 32×32** ([lần chạy](https://github.com/HoangNhan2412-ICD/GEMM32-ASIC-sky130/actions/runs/51169247514)) | 5,06 mm², die 7,12 mm² | +1,02 ns | +0,02 ns | **2.324 lỗi**, đều là viền via2 trong SRAM. Đã sửa trong `fix.py`, chờ kết quả [lần chạy sau](https://github.com/HoangNhan2412-ICD/GEMM32-ASIC-sky130/actions/runs/51173025468) | PASS, 3 job |
  | `row32`: một row 32 PE, dùng trong `full32` | 37.903 µm² | +2,52 ns | +0,04 ns | 0 lỗi | PASS |
  | `pe4`: mảng 4×4 | 16.236 µm² | +7,36 ns | +0,07 ns | 0 lỗi | chưa so |

- `full32`: 56 macro đều có nguồn (`check_pg.tcl`). Công suất 0,11 W là ước lượng với hoạt động mặc định của tool, không phải theo dạng sóng thật.
- **`WELL.4` không tính vào `GATE drc`:** deck báo 174 chỗ trên cả chip, vì tính theo phân cấp nên báo giả ở góc well chữ L. `well.py` tính lại đúng luật đó trên hình phẳng của GDS cuối: 0 lỗi. Nếu khác 0 thì `GATE drc` tính đủ.
- **Chưa kiểm được:** LVS (không có deck), corner slow và fast, SPICE của SRAM, sụt áp nguồn.

Bản thu nhỏ:

- Đã kiểm: RTL chip PASS với S = 4, 8, 16; S = 32 PASS với testbench gốc của `pd45_chip`, không sửa.
- Đã kiểm: netlist chip S = 4 và 8 sau Yosys (cổng logic chung, chưa phải cell 45nm/130nm) PASS cùng testbench.
- Đã kiểm: netlist chip S = 4 map sang cell IHP bằng Yosys PASS qua `gls.sh` (chưa qua P&R); đảo chân một cell thì `gls.sh` báo FAIL.
- Đã kiểm: mảng PE PASS với 4×4, 8×8, 16×16.
- **Chưa kiểm** với `chip4`, `chip8` và mọi khối trên IHP: ORFS, P&R, DRC, LVS, timing. Tên biến cấu hình đối chiếu với commit `4d6cab2e7` của ORFS, đúng commit của image mà `run.sh` dùng.

## Nguồn

RTL V2.1 và `pd45_chip`: [VinhPT-Lab/GEMM_32x32_KV260](https://github.com/VinhPT-Lab/GEMM_32x32_KV260/tree/gemm-opt/GEMM_OPT/GEMM_V2_1), nhánh `gemm-opt`, commit `77aa6116`.
