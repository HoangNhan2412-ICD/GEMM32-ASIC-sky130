# Cài đặt từ đầu (Windows 10/11 → chạy ra GDS)

Có thể đưa nguyên file này cho ChatGPT/Claude và nói: *"Hướng dẫn tôi làm từng bước theo file này"*.

## Dành cho AI đọc file này

- Đi lần lượt từng bước. Mỗi bước đưa lệnh, chờ người dùng dán kết quả, so với phần **Đúng khi** rồi mới sang bước sau.
- Lệnh ghi *PowerShell* chạy trên Windows. Lệnh ghi *Ubuntu* chạy trong cửa sổ Ubuntu (WSL).
- Không đổi phiên bản image Docker, không sửa RTL trong `rtl/` và `pd_open/rtl/`.
- Flow P&R của thiết kế này **chưa từng chạy thật**. Có lỗi thì đọc log thật, đừng đoán, và đừng báo PASS khi chưa thấy dòng `GATE ... PASS`.
- Không xoá file nào ngoài thư mục `pd_open/runs/`.

## Phải tải những gì

| Thứ | Để làm gì | Dung lượng tải | Lấy ở |
|---|---|---|---|
| WSL2 + Ubuntu 24.04 | Chạy Linux trong Windows | tuỳ bản | lệnh ở bước 1 |
| Docker (`docker.io`) | Chạy image chứa tool | tuỳ bản | `apt`, bước 2 |
| git | Lấy code | nhỏ | `apt`, bước 2 |
| Image `openroad/orfs:26Q4-833-g4d6cab2e7` | Toàn bộ tool và PDK | **1,09 GB** (nén) | Docker Hub, bước 3 |
| Repo này, nhánh `pd-open-v2.1` | RTL và cấu hình | khoảng 60 MB cả lịch sử, ít hơn với `--depth 1` | GitHub, bước 4 |
| iverilog *(không bắt buộc)* | Mô phỏng RTL | nhỏ | `apt`, bước 6 |
| KLayout *(không bắt buộc)* | Mở xem GDS | tuỳ bản | `apt`, bước 6 |

**Không cần tải riêng:** OpenROAD, Yosys, OpenSTA, OpenRCX, OpenROAD-flow-scripts, PDK Nangate45, PDK IHP SG13G2, bộ luật DRC/LVS. Tất cả nằm trong image.
**Không cần:** Vivado, Synopsys, Cadence, license.

Máy: chip Intel/AMD 64-bit (image chỉ có bản amd64), Windows 10 bản 19041 trở lên hoặc Windows 11.
Nên có RAM 16 GB và trống 30 GB ổ đĩa (con số ước lượng, chưa đo).

## Bước 1 — WSL2 và Ubuntu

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

## Bước 2 — Docker và git

*Ubuntu:*

```bash
sudo apt update && sudo apt install -y docker.io git
```
```bash
sudo usermod -aG docker $USER
```

Quyền mới chỉ có hiệu lực khi mở lại Ubuntu. *PowerShell* (lệnh này tắt mọi cửa sổ WSL đang mở):

```powershell
wsl --shutdown
```

Mở lại Ubuntu rồi chạy:

```bash
docker run --rm hello-world
```

**Đúng khi:** thấy `Hello from Docker!`, không cần `sudo`.

Đã có Docker Desktop thì bỏ `docker.io`, chỉ cần bật *Settings → Resources → WSL integration → Ubuntu-24.04*.

## Bước 3 — Tải tool và PDK

*Ubuntu:*

```bash
docker pull openroad/orfs:26Q4-833-g4d6cab2e7
```
```bash
docker run --rm openroad/orfs:26Q4-833-g4d6cab2e7 bash -c '. ./env.sh && openroad -version && yosys -V && python3 -c "import klayout.db; print(\"klayout ok\")" && ls flow/platforms'
```

**Đúng khi:** hiện phiên bản OpenROAD và Yosys, dòng `klayout ok`, và danh sách có `ihp-sg13g2` và `nangate45`.

## Bước 4 — Lấy code

Đặt trong thư mục nhà của Ubuntu. **Đừng** đặt ở `/mnt/c/...` hay OneDrive: rất chậm và dễ lỗi quyền file.

*Ubuntu:*

```bash
cd ~ && git clone --depth 1 -b pd-open-v2.1 https://github.com/HoangNhan2412-ICD/GEMM32-ASIC-sky130.git
```
```bash
cd ~/GEMM32-ASIC-sky130/pd_open_v2_1/pd_open && ls
```

**Đúng khi:** thấy `run.sh`, `summary.sh`, `config.mk`, `constraint.sdc`, `rtl`, `tb`.

## Bước 5 — Chạy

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

**Đúng khi:** cuối log có `AREA ...` và các dòng `GATE setup / hold / drc / lvs`, tất cả là `PASS`.
Riêng `nangate45` thì `lvs` là `SKIP`, vì ORFS không có bộ luật LVS cho PDK này.

Lấy số liệu báo cáo từ lần chạy `ihp-sg13g2 chip8`. Xem lại số bất cứ lúc nào: `./summary.sh ihp-sg13g2 chip8`.
Máy tắt giữa chừng thì gõ lại đúng lệnh cũ, flow chạy tiếp từ bước còn dở.

Kết quả ở `runs/results/<platform>/gemm32_v2_1/<khối>/`: `6_final.gds` (layout), `6_final.v` (netlist), `6_final.spef` (RC).

## Bước 6 — Không bắt buộc

Mô phỏng RTL (đã thử với Icarus Verilog 13; bản trong `apt` có thể cũ hơn):

```bash
sudo apt install -y iverilog
```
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
| `permission denied ... docker.sock` | Chưa chạy `wsl --shutdown` sau `usermod` ở bước 2 |
| `Cannot connect to the Docker daemon` | `sudo service docker start` |
| `Killed`, `exit 137`, hoặc máy treo | Thiếu RAM. Chạy `NUM_CORES=4 ./run.sh ...`. WSL mặc định chỉ lấy 50% RAM; muốn tăng thì tạo `C:\Users\<tên>\.wslconfig` gồm hai dòng `[wsl2]` và `memory=12GB`, rồi `wsl --shutdown` |
| `$'\r': command not found` | Code bị Windows đổi xuống dòng. Clone lại bên trong Ubuntu |
| `GATE setup FAIL` | Tăng `clk_period` trong `constraint.sdc`, xoá thư mục `runs/`, chạy lại |
| Lỗi khác | Gửi 50 dòng cuối của file `.log` và tên bước đang chạy |
