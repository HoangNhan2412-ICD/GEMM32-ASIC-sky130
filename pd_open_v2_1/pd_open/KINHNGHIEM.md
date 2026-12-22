# Kinh nghiệm từ dự án GEMM32 trên SKY130

Rút từ nhật ký các lần chạy trong cùng repo này: `NHATKY.md`, `HUONGDAN.md` (nhánh `main`), `docs/TIEN_DO_SIGNOFF.md`, `tools/eco/README.md` (nhánh `eco-signoff-wip`).
Mọi con số dưới đây là của dự án SKY130 cũ, RTL và tool khác bản này. Dùng để biết trước chỗ dễ hỏng, không dùng làm kết quả của `pd_open`.
PDK lần này là **45nm**, không phải SKY130: chỉ mang kinh nghiệm sang, không mang cell, SRAM hay cấu hình.

## Tool của dự án cũ

| Tool | Phiên bản | Dùng để |
|---|---|---|
| OpenLane | 1.0.2 (`ff5509f6`), Docker | Cả flow RTL → GDS, kiểm cuối |
| OpenROAD của LibreLane | 3.0.16 | Sửa layout sau route mà không route lại cả chip |
| Magic, Netgen, KLayout | trong image OpenLane | DRC, LVS, so hai GDS (XOR) |
| PDK sky130A | `0fe599b2`, cài bằng ciel | Cell và SRAM OpenRAM |
| Icarus Verilog | 13.0 | Mô phỏng RTL và netlist |

`pd_open` thay cả bộ này bằng một image ORFS, xem [SETUP.md](SETUP.md).

## Năm bài học quan trọng nhất

### 1. LVS khớp chưa chắc chip đúng: phải mô phỏng netlist cuối

Tool đổi chân A_N và B của một cell `and2b` khi sửa timing. Cell này không giao hoán nên cột 23 của kết quả sai. LVS vẫn khớp, vì layout khớp với netlist đã sai. Lỗi nằm im qua nhiều lần chạy vì lúc mô phỏng core, phần row vẫn dùng RTL.

**Ở đây:** mọi `config.mk` đã đặt `SKIP_PIN_SWAP = 1`. `full32`: `run.sh` tự so netlist row với RTL trước khi ghép chip, xong chạy thêm `full32/sim.sh gls`. Nangate45 không có LVS nên bước này càng không được bỏ. Bản nhỏ: `./gls.sh <khối>`. Đã thử cố tình đảo chân một cell ở ba chỗ khác nhau, `gls` bắt được cả ba.

### 2. "Timing sạch" phải nói rõ sạch ở corner nào, tính những path nào

Bản `core_v11` từng ghi 100 MHz. Khi kiểm đủ cả path đi qua macro thì chỉ được khoảng 53 MHz ở điều kiện thường. Bản chốt cuối cùng chạy 50 MHz.

**Ở đây:** `full32` có 24 SRAM và 32 row cứng, nên path chết nhiều khả năng nằm ở chỗ qua macro: SRAM ra dữ liệu sau sườn xuống, chỉ còn nửa chu kỳ. Đọc riêng nhóm path đó trong báo cáo. `nangate45` chỉ có typical: ghi rõ "typical 1,1 V 25°C" cạnh mọi con số.
Nếu không đạt 10 ns, đặt `clk_period` là `20.0` (50 MHz) trong file `.sdc` rồi chạy lại. Một kết quả 50 MHz sạch có giá trị hơn 100 MHz còn âm.

### 3. Antenna: route lại cả chip không bao giờ hết

OpenLane 1.0.2 phải route lại cả chip sau mỗi vòng sửa, và mỗi lần lại sinh vi phạm mới: 1136 → 446 → 293 chân, trong đó 266 chân là chân mới. Chỉ về 0 khi dùng OpenROAD mới, route lại đúng những net bị sửa.

**Ở đây:**

- `ihp-sg13g2`: ORFS tự sửa antenna sau route (mặc định 5 vòng), xem `GATE antenna`. Còn vi phạm thì tăng `MAX_REPAIR_ANTENNAS_ITER_DRT` trước khi nghĩ tới sửa tay.
- `nangate45`: LEF không khai luật antenna nên ORFS **không tự sửa gì**, nhưng DRC vẫn kiểm và tính vào `GATE drc`. Lần chạy đầu của `pe4` có đúng 2 lỗi loại này. Deck bỏ qua dây có driver, nên chỉ dây đi từ chân ngõ vào mới lỗi. `antenna.tcl` gắn diode vào các dây đó trước global route.

### 4. Nghẽn dây là lỗi floorplan, không phải do xui

Gom SRAM thành một khối thì global route nghẽn tới mức crash. Khi còn đúng một lỗi short, đổi ba seed khác nhau vẫn ra cùng lỗi ở cùng chỗ.

**Ở đây:** `full32` trải SRAM ra ba phía mảng, không gom một chỗ, và chừa khe giữa mọi SRAM. Lỗi route lặp lại cùng một chỗ thì đừng chạy lại cầu may: nới khe trong `full32/plan.tcl` (`vgap`, `hgap`, `chan`, `band`), hoặc `rh` nếu nghẽn trong row. Bản nhỏ thì giảm `CORE_UTILIZATION` từ 50 xuống 40.

### 5. Đi từ nhỏ lên lớn, mỗi tầng qua rồi mới lên tầng sau

Dự án cũ đi PE (2 phút) → row (27 phút) → array (3 giờ) → core (7 đến 9,5 giờ). Lỗi tìm thấy ở PE mất vài phút, cũng lỗi đó ở core mất cả ngày.

**Ở đây:** `pe4` → SRAM → row → chip `full32`. `run.sh` không cho nhảy tầng.

### Khác SKY130 ở chỗ nào

| | SKY130 cũ | 45nm `full32` |
|---|---|---|
| Lớp kim loại | 5: row chặn hết, 256 dây weight không băng qua mảng được | 10: row dùng metal1–4, dây weight đi metal5 trở lên. Không cần sửa RTL |
| SRAM | 32×512 có sẵn trong PDK | 64×512, tự sinh bằng OpenRAM |
| Hold giữa hai row | Khe hẹp, không đặt được buffer | Sửa ngay trong row: `row.sdc` đặt `-min 0` ở ngõ vào và ngõ ra, clock ngoài trễ bằng cây clock của row |
| Tên chân nguồn SRAM | `vccd1`, `vssd1` | `vdd`, `gnd`; đã nối trong `global_connect.tcl` |

## ECO: sửa layout sau khi đã route

**Dự án cũ phải chuyển tool.** OpenLane 1.0.2 không route tăng dần được, nên đi vòng: DEF của OpenLane → OpenROAD của LibreLane 3.0.16 để sửa và route lại riêng net bị đụng → nhập DEF về OpenLane 1.0.2 để kiểm. Script và cách chạy: `tools/eco/README.md`, nhánh `eco-signoff-wip`.

**Ở đây không phải chuyển.** ORFS dùng một bản OpenROAD mới từ floorplan tới route, dữ liệu giữ nguyên trong file `.odb`. Đừng chép script `tools/eco` sang: chúng gắn với SKY130 và OpenLane.

| Việc | SKY130 cũ | 45nm ở đây |
|---|---|---|
| Antenna | `s4c_round.py`, từng lượt bằng tay | `antenna.tcl` gắn diode cho dây ngõ vào dài trước route. ORFS không tự sửa được vì LEF thiếu luật |
| Setup, hold | Đổi cỡ cell, chèn buffer sau route (`s6*`) | ORFS sửa **trước** detailed route. Còn âm sau route thì tăng nhẹ `SETUP_SLACK_MARGIN` hoặc `HOLD_SLACK_MARGIN` rồi chạy lại từ CTS |
| Kiểm lại | Nhập về OpenLane | `make drc`, rồi `full32/sim.sh row` hoặc `gls` |

Chạy lại từ CTS, giữ nguyên floorplan và place:

```bash
./run.sh nangate45 row32 clean_cts && ./run.sh nangate45 row32 clean_route && ./run.sh nangate45 row32 clean_finish && ./run.sh nangate45 row32
```

Row chạy nhanh nên lỗi ở row thì luôn chạy lại, không ECO tay. Sửa row xong phải chạy lại cả chip, vì chip dùng bản cứng của row.

**ECO tay chỉ dành cho `full32` khi còn vài lỗi mà chạy lại quá lâu.** Phần này chưa làm thử ở 45nm. Bài học mang sang:

- Sao lưu `5_route.odb` trước. Mỗi lượt chỉ sửa một loại lỗi.
- Gỡ filler quanh chỗ cần chèn cell, route xong mới lấp lại.
- Đường clock chỉ dùng họ `CLKBUF`.
- Không chạy OpenRCX trong cùng tiến trình trước detailed route (bản cũ báo lỗi DRT-1010).
- Buffer mới phải nối đúng driver và đủ sink cũ. So netlist trước và sau, rồi chạy DRC và `gls` lại từ đầu.

## Bảng tra nhanh

| Đã gặp | Bài học |
|---|---|
| Tăng hold margin lên 0,7 thì hold sạch nhưng setup từ dương thành −0,06 ns | Đừng tăng `HOLD_SLACK_MARGIN` khi chưa cần, tăng từng chút |
| Điện dung sau route gấp 1,5 đến 2,7 lần ước lượng trước route | Slack trước route phải dư. Vừa đủ 0 thì sau route sẽ âm |
| 435 net vượt giới hạn slew/tải dù setup và hold sạch | Đọc thêm mục max slew, max capacitance trong `runs/reports/`; cần 0 vi phạm |
| Hold ở cổng I/O âm vì SDC coi clock ngoài là lý tưởng | Báo riêng path I/O với path bên trong, không gộp |
| Công suất mặc định 2,89 W, tính theo hoạt động thật còn 1,53 W | Ghi rõ công suất tính kiểu nào. Số `POWER` của `summary.sh` là kiểu mặc định |
| Tool đọc macro bằng bản rút gọn nên báo DRC giả | Kiểm lại trên GDS đầy đủ rồi mới kết luận |
| **45nm:** ghép chip xong DRC báo 3.495.000 lỗi, trong khi chạy riêng SRAM chỉ 143 | GDS của OpenRAM dùng đơn vị 0,5 nm, ORFS ghép ở 0,1 nm mà không quy đổi: SRAM trong GDS bị thu nhỏ 5 lần. `gen.sh` đã đổi đơn vị, `check.py` chặn GDS sai đơn vị. Timing và netlist không báo được lỗi này, chỉ DRC thấy |
| **45nm:** 664 lỗi `METAL4.1` (dây hẹp hơn 140 nm) ngay chỗ dây nối vào SRAM | Đã nới chân trong LEF ra lưới 5 nm mà quên GDS. LEF và GDS của macro phải khớp nhau từng chân. `fix.py` sửa cả hai |
| **45nm:** nới via2 của OpenRAM từ 65 lên 70 nm cho đúng luật thì sinh khoảng 2.300 lỗi viền kim loại | Nới via phải nới cả kim loại bao quanh. Kiểm DRC riêng macro (13 phút) trước khi đưa vào chip |
| **45nm:** deck báo `WELL.4` ở góc well hình chữ L, trong khi mọi well đều rộng hơn 200 nm | Lỗi giả do deck tính theo phân cấp. `well.py` tính lại đúng luật đó trên hình phẳng, ra 0 mới được bỏ qua |
| **45nm:** hold +0 lúc route nhưng −0,042 ns khi trích dây thật | Chừa `HOLD_SLACK_MARGIN = 0.06`: hold thành +0,02 ns, setup không giảm |
| Bộ đệm treo khi đầy đúng độ sâu; ma trận M = 1 ra kết quả sai | Thử cả kích thước biên. Testbench ở đây chưa thử M nhỏ hơn cạnh mảng |

## Khi chạy lâu

- **Đóng terminal là run chết.** Chạy nền rồi xem log:

  ```bash
  nohup ./run.sh ihp-sg13g2 chip8 > chip8_ihp.log 2>&1 &
  ```
  ```bash
  tail -f chip8_ihp.log
  ```

- **Hết ổ đĩa giữa chừng** từng làm hỏng một run. Kiểm trước bằng `df -h .`
- **Log dừng ngang, không báo lỗi** thường là hết RAM. Kiểm bằng `sudo dmesg | grep -i "killed process"`. Core cũ lên tới 13,5 GB ở detailed route.
- **Không chạy hai run lớn cùng lúc.**
- **Ghi nhật ký:** mỗi lần chạy chỉ đổi một thứ, ghi đã đổi gì và ra số gì. Nhờ vậy mới tìm được lỗi cột 23.

## Cỡ của bản thu nhỏ

Tổng hợp bằng Yosys với cell IHP (typical), **chưa P&R**. Cạnh chip tính theo `CORE_UTILIZATION = 50`:

| Khối | Diện tích cell | Flip-flop | Cạnh chip ước lượng |
|---|---|---|---|
| chip4 | 0,74 mm² | 8 783 | khoảng 1,2 mm |
| chip8 | 2,91 mm² | 34 495 | khoảng 2,4 mm |

Phần lớn flip-flop là RAM. Để so: core 32×32 cũ trên SKY130 rộng khoảng 72 mm² (7,06 × 10,24 mm).
