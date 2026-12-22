# Cài tool để chạy pd_open

Có thể đưa nguyên file này cho ChatGPT/Claude và nói: *"Hướng dẫn tôi làm từng bước theo file này"*.

Chạy xong hoặc gặp lỗi thì đọc thêm [KINHNGHIEM.md](KINHNGHIEM.md): những chỗ dự án SKY130 cũ đã vấp.

## Dành cho AI đọc file này

- Đi lần lượt từng bước. Mỗi bước đưa lệnh, chờ người dùng dán kết quả, so với phần **Đúng khi** rồi mới sang bước sau.
- Hệ điều hành nào cũng được, miễn chạy được Docker và bash. Windows chưa có Linux thì làm phụ lục cuối file trước.
- Không đổi phiên bản image Docker, không sửa RTL trong `rtl/` và `pd_open/rtl/`.
- Flow P&R của thiết kế này **chưa từng chạy thật**. Có lỗi thì đọc log thật, đừng đoán, và đừng báo PASS khi chưa thấy dòng `GATE ... PASS`.
- Không xoá file nào ngoài thư mục `pd_open/runs/`.

## Tool cần có

| Tool | Làm bước nào |
|---|---|
| Yosys (kèm ABC) | Tổng hợp RTL ra netlist |
| OpenROAD | Floorplan, lưới nguồn, place, CTS, route, sửa timing |
| OpenRCX (trong OpenROAD) | Trích RC ra SPEF |
| OpenSTA (trong OpenROAD) | Timing setup/hold, công suất |
| KLayout (module Python) | Ghép GDS, DRC, LVS |
| OpenROAD-flow-scripts (ORFS) | Script nối các tool trên thành một flow |
| PDK Nangate45, IHP SG13G2 | Cell, LEF, lib, GDS, bộ luật DRC/LVS |

**Tất cả nằm trong một image Docker 1,09 GB:** `openroad/orfs:26Q4-833-g4d6cab2e7`. Tải image là đủ, không phải cài từng tool.
Ngoài ra chỉ cần **Docker** và **git**. Không cần Vivado, Synopsys, Cadence hay license.

Thêm **Icarus Verilog** (`iverilog`) và `curl` để mô phỏng netlist cuối. **KLayout bản có giao diện** thì không bắt buộc, chỉ để mở xem GDS.

Máy: chip Intel/AMD 64-bit (image chỉ có bản amd64). Nên có RAM 16 GB và trống 30 GB ổ đĩa (con số ước lượng, chưa đo).

## Bước 1 — Tải tool

Cài Docker và git (Ubuntu/Debian; hệ khác xem https://docs.docker.com/engine/install). Đã có thì bỏ qua:

```bash
sudo apt update && sudo apt install -y docker.io git iverilog curl
```
```bash
sudo usermod -aG docker $USER
```

Đăng xuất rồi đăng nhập lại để quyền có hiệu lực. Tải image chứa toàn bộ tool và PDK:

```bash
docker pull openroad/orfs:26Q4-833-g4d6cab2e7
```

Kiểm tra từng tool:

```bash
docker run --rm openroad/orfs:26Q4-833-g4d6cab2e7 bash -c '. ./env.sh && openroad -version && yosys -V && python3 -c "import klayout.db; print(\"klayout ok\")" && ls flow/platforms'
```

**Đúng khi:** hiện phiên bản OpenROAD và Yosys, dòng `klayout ok`, và danh sách có `ihp-sg13g2` và `nangate45`.

### Không dùng Docker thì cài từng tool

| Tool | Tải ở |
|---|---|
| OpenROAD (gồm OpenSTA, OpenRCX) | https://vaultlink.precisioninno.com, file `.deb` cho Ubuntu 24.04 hoặc 26.04 |
| Yosys 0.68 trở lên | https://github.com/YosysHQ/oss-cad-suite-build |
| KLayout | `pip install klayout` |
| ORFS và PDK | https://github.com/The-OpenROAD-Project/OpenROAD-flow-scripts, commit `4d6cab2e7` |

`run.sh` chỉ chạy qua Docker. Cài riêng thì gọi `make` trong thư mục `flow` của ORFS (đổi `finish` thành `drc`, `lvs` cho hai bước sau):

```bash
export OPENROAD_EXE=$(command -v openroad) YOSYS_EXE=$(command -v yosys) P=~/GEMM32-ASIC-sky130/pd_open_v2_1/pd_open
```
```bash
make DESIGN_CONFIG=$P/config.mk WORK_HOME=$P/runs PLATFORM=nangate45 GEMM_BLOCK=chip ARRAY_SIZE=4 finish
```

## Bước 2 — Lấy code

```bash
cd ~ && git clone --depth 1 -b pd-open-v2.1 https://github.com/HoangNhan2412-ICD/GEMM32-ASIC-sky130.git
```
```bash
cd ~/GEMM32-ASIC-sky130/pd_open_v2_1/pd_open && ls
```

**Đúng khi:** thấy `run.sh`, `summary.sh`, `config.mk`, `constraint.sdc`, `rtl`, `tb`.

## Bước 3 — Chạy

Luôn chạy trong `~/GEMM32-ASIC-sky130/pd_open_v2_1/pd_open`. Đi từ nhỏ tới lớn:

```bash
./run.sh nangate45 pe4 synth 2>&1 | tee pe4_synth.log
```
```bash
./run.sh nangate45 chip4 2>&1 | tee chip4_nangate45.log
```
```bash
./run.sh ihp-sg13g2 chip4 2>&1 | tee chip4_ihp.log
```
```bash
./run.sh ihp-sg13g2 chip8 2>&1 | tee chip8_ihp.log
```

**Đúng khi:** cuối log có `AREA ...` và các dòng `GATE setup / hold / drc / antenna / lvs`, tất cả là `PASS`.
Riêng `nangate45` thì `antenna` và `lvs` là `SKIP`, vì PDK này không có bộ luật tương ứng trong ORFS.

Bước cuối, mô phỏng netlist sau layout (chỉ `ihp-sg13g2`). LVS không thấy được lỗi logic, bước này thấy:

```bash
./gls.sh chip4
```
```bash
./gls.sh chip8
```

**Đúng khi:** dòng cuối là `GATE gls PASS`. `chip4` mất khoảng 1 phút, `chip8` lâu hơn nhiều.

Lấy số liệu báo cáo từ lần chạy `ihp-sg13g2 chip8`. Xem lại số bất cứ lúc nào: `./summary.sh ihp-sg13g2 chip8`.
Máy tắt giữa chừng thì gõ lại đúng lệnh cũ, flow chạy tiếp từ bước còn dở.

Kết quả ở `runs/results/<platform>/gemm32_v2_1/<khối>/`: `6_final.gds` (layout), `6_final.v` (netlist), `6_final.spef` (RC).

## Bước 4 — Không bắt buộc

Mô phỏng RTL (đã thử với Icarus Verilog 13; bản trong `apt` có thể cũ hơn):

```bash
iverilog -g2012 -DMAC_MODEL -DGEMM_S=4 -o chip.vvp tb/tb_chip.sv rtl/gemm_io.v rtl/tile.sv rtl/reader.sv rtl/memory.v ../rtl/GEMM_top.v ../rtl/Control_register_file.v ../rtl/*_stream_*.v ../rtl/*_axis.v ../rtl/PE*.v && vvp chip.vvp
```

**Đúng khi:** dòng cuối là `TB PASS S=4`.

Xem layout:

```bash
sudo apt install -y klayout
```
```bash
klayout runs/results/ihp-sg13g2/gemm32_v2_1/chip8/6_final.gds
```

## Lỗi hay gặp

| Hiện tượng | Cách xử lý |
|---|---|
| `wsl --install` báo lỗi ảo hoá | Bật *Virtualization* (Intel VT-x / AMD SVM) trong BIOS |
| `wsl --install` đứng ở 0.0% | `wsl --install --web-download -d Ubuntu-24.04` |
| `permission denied ... docker.sock` | Đăng xuất rồi đăng nhập lại sau lệnh `usermod` (WSL: `wsl --shutdown`) |
| `Cannot connect to the Docker daemon` | `sudo service docker start` |
| `Killed`, `exit 137`, hoặc máy treo | Thiếu RAM. Chạy `NUM_CORES=4 ./run.sh ...`. WSL mặc định chỉ lấy 50% RAM; muốn tăng thì tạo `C:\Users\<tên>\.wslconfig` gồm hai dòng `[wsl2]` và `memory=12GB`, rồi `wsl --shutdown` |
| `$'\r': command not found` | Code bị Windows đổi xuống dòng. Clone lại bên trong Ubuntu |
| `GATE setup FAIL` | Tăng `clk_period` trong `constraint.sdc`, xoá thư mục `runs/`, chạy lại |
| Lỗi khác | Gửi 50 dòng cuối của file `.log` và tên bước đang chạy |

## Phụ lục — Chỉ dành cho máy Windows chưa có Linux

*PowerShell, mở bằng Run as administrator:*

```powershell
wsl --install -d Ubuntu-24.04
```

Khởi động lại máy. Mở **Ubuntu 24.04** trong Start Menu, đặt tên người dùng và mật khẩu (gõ mật khẩu sẽ không hiện chữ).

*PowerShell:*

```powershell
wsl -l -v
```

**Đúng khi:** có dòng `Ubuntu-24.04` với `VERSION` là `2`.

Từ đây làm bước 1 trong cửa sổ Ubuntu. Chỗ "đăng xuất rồi đăng nhập lại" thì chạy `wsl --shutdown` trong PowerShell (tắt mọi cửa sổ WSL đang mở) rồi mở lại Ubuntu.
Để code trong thư mục nhà của Ubuntu, đừng để ở `/mnt/c/...` hay OneDrive: rất chậm và dễ lỗi quyền file.
