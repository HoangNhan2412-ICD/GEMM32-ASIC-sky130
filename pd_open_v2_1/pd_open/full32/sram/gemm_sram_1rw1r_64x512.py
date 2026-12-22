# OpenRAM 1.2.48, FreePDK45: 512 từ x 64 bit, cổng 0 đọc/ghi, cổng 1 đọc
word_size = 64
num_words = 512
num_rw_ports = 1
num_r_ports = 1
num_w_ports = 0
tech_name = "freepdk45"
# corner nominal của OpenRAM freepdk45: TT, 1,0 V, 25 C (cell Nangate45 là 1,1 V, nên SRAM chậm hơn một chút: an toàn)
nominal_corner_only = True
route_supplies = "ring"
# không có Calibre và SPICE: OpenRAM không tự DRC/LVS macro, timing là mô hình giải tích
check_lvsdrc = False
analytical_delay = True
use_conda = False
output_name = "gemm_sram_1rw1r_64x512"
output_path = "out"
