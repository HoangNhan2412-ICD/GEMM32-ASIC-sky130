# Báo cáo tối ưu PE row trên Cadence Genus/Innovus

02/12/2026 · Phạm Võ Hoàng Nhân

## Tóm tắt

Khi bật từng kỹ thuật tối ưu của Cadence trên khối PE row, năng lượng cho mỗi phép nhân-cộng giảm nhiều nhất 7,6% với thư viện 180 nm và 4,7% với thư viện 45 nm. Cả 9 lần chạy của bộ sửa (\_am\_hu) đều đạt timing, không có lỗi DRC và không có lỗi antenna.

- **Hiệu quả nhất:** tối ưu theo mức hoạt động thật của mạch. Năng lượng giảm 7,6% (180 nm) và 4,7% (45 nm). Clock gating cũng giảm 4,7% trên 45 nm.
- **Tiết kiệm diện tích:** xếp cell dày hơn (mật độ 0,55 lên 0,70) làm diện tích core giảm 21,4%, còn năng lượng gần như không đổi.
- **Hai bộ số:** bộ theo OpenLane (\_am) giữ đúng ràng buộc của OpenLane. Bộ sửa (\_am\_hu) chỉ đổi một điểm: sau khi dựng cây clock, biên an toàn cho hold giảm từ 0,25 ns xuống 0,10 ns. Nhờ vậy, hai lần chạy bị lỗi hold ở bộ theo OpenLane (clock gating và mật độ cao, trên 45 nm) đều đạt ở bộ sửa.
- **So với OpenLane SKY130:** chỉ dùng để tham khảo, vì khác công nghệ, khác công cụ và khác cách đo hoạt động.

## Thiết kế và cách thí nghiệm

PE row là một hàng gồm 32 bộ xử lý (PE) của bộ tăng tốc nhân ma trận 32×32 số nguyên 8 bit. Đây đúng là row trong chip nộp hồ sơ cuộc thi (row\_v1, RTL lấy từ nhánh ho-so-cuoc-thi, commit 60b226c). RTL được giữ nguyên, chỉ thay đổi các bước thiết kế vật lý trên Cadence Genus (tổng hợp) và Innovus (đặt cell, dựng clock, đi dây).

- **Xung clock:** 10 ns, tức 100 MHz.
- **Hai thư viện cell:** tsmc18 (công nghệ 180 nm) và GPDK045 (công nghệ 45 nm, bộ thư viện mẫu của Cadence).
- **Cách so sánh:** mỗi lần chỉ bật một kỹ thuật, rồi so với bản gốc (base) trên cùng thư viện, tính theo %.
- **Lúc lấy số liệu:** ở bước signoff, tức lần kiểm tra cuối cùng sau khi thiết kế đã hoàn tất.
- **Thước đo chính:** năng lượng cho mỗi phép nhân-cộng (pJ/MAC) = công suất × chu kỳ clock ÷ 32 phép nhân-cộng mỗi chu kỳ. Số càng nhỏ thì càng tiết kiệm.

### Các bộ số liệu

Tên mỗi lần chạy có dạng `<kỹ thuật>_<hậu tố>`, ví dụ `cg_am_hu`. Hậu tố cho biết lần chạy thuộc bộ số liệu nào.

| Tên trong log | Gọi trong báo cáo | Khác gì | Dùng được không |
| --- | --- | --- | --- |
| không hậu tố | Bộ cũ | Chỉ khoảng 45% flip-flop nhận được dữ liệu hoạt động, nên công suất tính sai | Đã bỏ |
| `_am` | **Bộ theo OpenLane** | Dữ liệu hoạt động lấy từ mô phỏng RTL, đủ 100% flip-flop. Biên an toàn clock 0,25 ns ở mọi bước, giống ràng buộc của OpenLane | Có, nhưng 2 lần chạy trên 45 nm bị lỗi hold |
| `_am_hu` | **Bộ sửa** (bộ số chính) | Giống bộ theo OpenLane. Riêng sau khi dựng cây clock, biên an toàn cho hold giảm còn 0,10 ns | Có, cả 9 lần chạy đều đạt |

`am` là viết tắt của *activity map*, nghĩa là dữ liệu hoạt động được gắn đúng vào từng flip-flop. `hu` là viết tắt của *hold uncertainty*, nghĩa là biên an toàn cho hold.

Vì sao bộ sửa giảm biên hold: con số 0,25 ns được chép từ OpenLane để dự phòng cho lệch clock khi chưa có cây clock thật. Sau khi dựng cây clock, lệch clock đo được chỉ khoảng 28 ps. Giữ 0,25 ns lúc này buộc công cụ chèn thêm rất nhiều buffer để sửa hold. Biên setup vẫn giữ 0,25 ns ở cả hai bộ.

## Các kỹ thuật đã thử

Có 4 kỹ thuật, mỗi kỹ thuật được bật riêng trên nền base. Base là flow chuẩn của Cadence, không bật thêm tối ưu nào.

| Tên trong log | Kỹ thuật | Làm gì | Thư viện |
| --- | --- | --- | --- |
| `cg` | Clock gating tự động | Genus chèn cell cổng clock (ICG) để ngắt clock của nhóm flip-flop khi dữ liệu không đổi, nhờ đó giảm công suất clock. Ở đây có 2 ICG, mỗi cái điều khiển 256 flip-flop giữ trọng số | Chỉ 45 nm |
| `cts` | Dựng clock có useful skew | Cho phép clock đến các flip-flop lệch nhau có chủ đích để có thêm thời gian cho đường chậm. Cây clock dùng inverter thay buffer | Cả hai |
| `act` | Tối ưu theo hoạt động | Đưa dữ liệu hoạt động thật từ mô phỏng vào công cụ, để công cụ ưu tiên giảm công suất ở các net chuyển trạng thái nhiều | Cả hai |
| `dens` | Tăng mật độ cell | Xếp cell dày hơn: mật độ core 0,70 thay cho 0,55, nên chip nhỏ hơn và dây ngắn hơn | Cả hai |

Flow chung (base) gồm các bước: đọc netlist, floorplan, lưới nguồn, đặt cell, dựng clock, đi dây, tối ưu sau đi dây, hoàn thiện (via nhiều lỗ, giãn dây, filler, metal fill) và signoff.

## Kết quả từng kỹ thuật

Với bộ số chính (bộ sửa), tối ưu theo hoạt động giảm năng lượng nhiều nhất ở cả hai thư viện. Tăng mật độ chỉ có lợi về diện tích. Useful skew có lợi ở 180 nm nhưng hơi bất lợi ở 45 nm.

### Bản gốc (base) dùng làm mốc so sánh

| Thư viện | Công suất (mW) | pJ/MAC | Diện tích core (µm²) | Dư setup, góc chậm (ns) | Dư hold, góc nhanh (ns) |
| --- | --- | --- | --- | --- | --- |
| tsmc18 (180 nm) | 46,91 | 14,66 | 607.733 | +1,190 | +0,133 |
| GPDK045 (45 nm) | 8,128 | 2,540 | 65.370 | +4,322 | +0,081 |

### Thay đổi so với base (bộ sửa)

Số âm là giảm, tức là tốt hơn. Cột hold là giá trị dư thật; dương nghĩa là đạt.

| Thư viện | Kỹ thuật | pJ/MAC | Công suất clock | Diện tích core | Dư hold (ns) |
| --- | --- | --- | --- | --- | --- |
| tsmc18 | act (theo hoạt động) | **−7,6%** | −14,6% | +7,8% | +0,196 |
| tsmc18 | cts (useful skew) | −2,1% | **−33,4%** | 0% | +0,103 |
| tsmc18 | dens (mật độ 0,70) | −0,5% | −3,6% | **−21,4%** | +0,164 |
| GPDK045 | cg (clock gating) | **−4,7%** | −9,1% | −2,6% | +0,074 |
| GPDK045 | act (theo hoạt động) | **−4,7%** | +1,3% | +1,7% | +0,037 |
| GPDK045 | cts (useful skew) | +1,3% | −1,8% | 0% | +0,077 |
| GPDK045 | dens (mật độ 0,70) | −0,1% | −0,2% | **−21,4%** | +0,084 |

Cả 9 lần chạy đều không có lỗi DRC và lỗi antenna. Riêng act trên 45 nm chỉ dư hold 0,037 ns. Con số này vẫn đạt nhưng thấp hơn mức dư 0,10 ns mà flow đặt ra.

### Bộ sửa khác bộ theo OpenLane thế nào

- **180 nm:** hai bộ gần như trùng nhau, vì hold vốn đã dư nhiều.
- **45 nm, bản base:** bộ theo OpenLane tốn 9,371 mW và 55.190 µm² diện tích cell. Bộ sửa chỉ tốn 8,128 mW (−13%) và 41.930 µm² (−24%), vì không phải chèn nhiều buffer để sửa hold.
- **45 nm, lỗi hold ở bộ theo OpenLane:** cg thiếu 0,022 ns và dens thiếu 0,116 ns. Ở bộ sửa cả hai đều đạt.
- **Kết quả −5,5% của dens ở bộ theo OpenLane là không thật.** Công cụ không chèn được buffer sửa hold nên công suất trông thấp hơn. Khi hold được sửa xong, dens gần như không đổi năng lượng (−0,1%).

Hình 1 so sánh hai bộ số. Cột gạch chéo là bộ theo OpenLane, cột tô đặc là bộ sửa. Dấu \* là lần chạy bị lỗi hold.

![Hình 1. Hiệu quả từng kỹ thuật: % pJ/MAC và % diện tích core so với base](hinh/hieu_qua_ky_thuat.png)

## So với OpenLane SKY130

Bản OpenLane (row\_v1, công nghệ SKY130) không đạt setup ở ràng buộc 10 ns, thiếu 1,092 ns. Cả 4 bản base trên Cadence đều đạt ở 10 ns. Chip trong hồ sơ chạy ở 20 ns (50 MHz), nên ở tần số thật row\_v1 vẫn dư setup. Mức 10 ns là ràng buộc khi làm row, chặt hơn tần số chạy thật.

| Bản | Đo công suất ở | Dư setup, góc chậm (ns) | Diện tích core (µm²) | Diện tích cell (µm²) | Tổng chiều dài dây (µm) | Công suất (mW) | pJ/MAC |
| --- | --- | --- | --- | --- | --- | --- | --- |
| OpenLane SKY130 | 50 MHz | −1,092 | 391.100 | 259.100 | 723.256 | 22,133 | 13,83 |
| tsmc18, theo OpenLane | 100 MHz | +1,062 | 607.733 | 341.555 | 467.556 | 46,99 | 14,68 |
| tsmc18, bản sửa | 100 MHz | +1,190 | 607.733 | 336.831 | 466.364 | 46,91 | 14,66 |
| GPDK045, theo OpenLane | 100 MHz | +2,951 | 65.370 | 55.190 | 216.622 | 9,371 | 2,928 |
| GPDK045, bản sửa | 100 MHz | +4,322 | 65.370 | 41.930 | 160.099 | 8,128 | 2,540 |

![Hình 2. Bản base: OpenLane SKY130 so với Genus/Innovus tsmc18 và GPDK045](hinh/so_sanh_openlane_tsmc18_gpdk045.png)

Các số này chỉ để tham khảo, không dùng để kết luận công cụ nào tốt hơn, vì:

- Ba công nghệ khác nhau (130, 180 và 45 nm), nên diện tích và công suất khác nhau ngay từ thư viện cell.
- Công suất OpenLane đo ở 50 MHz với dữ liệu hoạt động ngẫu nhiên. Bản Cadence đo ở 100 MHz với dữ liệu từ mô phỏng thật. pJ/MAC đã quy về cùng một phép nhân-cộng nên so gần đúng hơn công suất.
- OpenLane dùng công cụ mã nguồn mở (Yosys, OpenROAD, OpenSTA), còn bản này dùng Genus, Innovus và bộ kiểm tra timing của Cadence.

## Đánh giá từng bản so với OpenLane

Điểm hơn rõ nhất là timing: mọi bản chạy trên Cadence đều đạt ở 10 ns, còn OpenLane thiếu 1,092 ns. Kết quả này không phụ thuộc vào công nghệ. Diện tích và năng lượng thì phải đọc kèm công nghệ. tsmc18 (180 nm) có transistor to hơn SKY130 (130 nm) nên vốn đã tốn diện tích hơn. GPDK045 (45 nm) nhỏ hơn nhiều nên chỉ số nào cũng thấp hơn hẳn.

Bảng dưới dùng bộ sửa. Mọi % đều so với OpenLane SKY130 (core 391.100 µm², dây 723.256 µm, 13,83 pJ/MAC). OpenLane không có số hold riêng cho row nên không so được hold.

| Bản chạy | Hơn OpenLane | Yếu hơn OpenLane |
| --- | --- | --- |
| tsmc18 base | Đạt timing, dư 1,19 ns. Dây ngắn hơn 36% | Core lớn hơn 55%. Năng lượng cao hơn 6,0% |
| tsmc18 cts | Đạt timing. Dây ngắn hơn 36%. Công suất clock thấp nhất trong các bản 180 nm | Core lớn hơn 55%. Năng lượng vẫn cao hơn 3,8% |
| tsmc18 act | Là bản 180 nm duy nhất tốn ít năng lượng hơn OpenLane (−2,0%). Dây ngắn hơn 32% | Core lớn nhất (+68%). Dư setup chỉ còn 0,37 ns |
| tsmc18 dens | Core gần OpenLane nhất (+22%). Dây ngắn nhất trong các bản 180 nm (−41%) | Năng lượng cao hơn 5,4%. Dư setup còn 0,42 ns |
| GPDK045 base | Đạt timing, dư 4,32 ns. Core nhỏ hơn 83%. Năng lượng thấp hơn 82% | Không yếu hơn ở chỉ số nào, nhưng phần lớn mức chênh là do công nghệ 45 nm chứ không phải do công cụ |
| GPDK045 cg | Năng lượng thấp nhất trong cả 9 bản (2,420 pJ/MAC, −82,5%) | Dư hold 0,074 ns, thấp hơn base một chút |
| GPDK045 cts | Dư setup nhiều nhất (4,41 ns) | Tốn năng lượng nhất trong các bản 45 nm (2,574 pJ/MAC). Useful skew không có tác dụng ở đây |
| GPDK045 act | Năng lượng gần bằng cg (2,422 pJ/MAC) | Dư hold chỉ 0,037 ns, mỏng nhất trong 9 bản |
| GPDK045 dens | Core nhỏ nhất (−87%), dây ngắn nhất (−79%) | Năng lượng gần như bằng base, không có lợi thêm |

Ở 180 nm, bộ theo OpenLane cho kết luận y hệt. Ở 45 nm có hai khác biệt: cg và dens bị lỗi hold nên chưa dùng được, và bản base tốn hơn bộ sửa 13% công suất vì phải chèn nhiều buffer sửa hold.

Nếu chọn một bản cho mỗi thư viện: ở 180 nm chọn act để tiết kiệm năng lượng, hoặc dens nếu ưu tiên diện tích. Ở 45 nm chọn cg, vì năng lượng thấp nhất mà hold vẫn dư 0,074 ns.

## Giới hạn và việc chưa làm

Kết quả trên chỉ đúng cho một tần số (100 MHz) và cho các bước flow đã chạy. Những việc dưới đây chưa làm hoặc chưa được kiểm chứng.

**Kỹ thuật chưa chạy**

- Gộp nhiều flip-flop vào một cell (mbff) và dùng cell có nhiều mức điện áp ngưỡng (mvt): không làm được với GPDK045, vì thư viện không có flip-flop nhiều bit và chỉ có một mức ngưỡng (đã kiểm trong file lib). tsmc18 chưa kiểm.
- Chèn tụ decap tại các điểm sụt áp nguồn (cần phân tích IR bằng Voltus): chưa lần chạy nào làm bước này.
- Làm to dây (WIRE\_WIDEN): bước này có trong flow nhưng bị bỏ qua vì chưa có lệnh từ lab 10. Log ghi rõ "bỏ qua bước làm to dây".
- Chạy thêm tần số khác (ví dụ 8 ns, 6 ns). Cả 24 lần chạy hiện có đều ở 10 ns.

**So với flow mẫu của lab**

- Chưa có bước tối ưu công suất và diện tích sau khi đi dây (POSTROUTE\_POWER, POSTROUTE\_AREA).
- Chưa có bước sửa nhiễu xuyên âm (SI) riêng. SI được bật ngay sau khi đi dây, nên các bước sửa setup/hold sau đó đã tính cả độ trễ do nhiễu xuyên âm, nhưng chưa sửa riêng lỗi glitch.

**Vấn đề còn ảnh hưởng tới kết quả**

- GPDK045 không có file QRC, nên điện trở và điện dung của dây chỉ được ước lượng, kém chính xác hơn.

**Chưa xuất file layout cuối**

- Chưa lần chạy nào xuất được file GDS. Kit GPDK045 không có GDS và bộ luật DRC/LVS. Thư mục gốc của kit tsmc18 cũng không có file GDS hay bảng ánh xạ lớp. Vì vậy "DRC 0" trong báo cáo là kết quả lệnh check\_drc của Innovus, chỉ kiểm các luật vẽ có trong file LEF. Đây chưa phải DRC/LVS signoff đầy đủ theo bộ luật của nhà máy.

## Thuật ngữ

| Thuật ngữ | Nghĩa |
| --- | --- |
| RTL | Mã mô tả phần cứng (Verilog) trước khi tổng hợp. Báo cáo này không sửa RTL |
| Signoff | Lần kiểm tra cuối cùng (timing, công suất, DRC) sau khi layout hoàn tất |
| Setup / hold slack | Thời gian còn dư để dữ liệu đến flip-flop không quá muộn (setup) và không quá sớm (hold). Dương là đạt, âm là lỗi |
| Góc chậm / nhanh (SS / FF) | Điều kiện linh kiện chậy chậm nhất và nhanh nhất. Setup kiểm ở góc chậm, hold kiểm ở góc nhanh |
| Clock uncertainty | Biên an toàn trừ bớt khỏi thời gian cho phép, để dự phòng clock đến lệch hoặc rung |
| CTS | Bước dựng cây clock: chèn buffer hoặc inverter để clock đến mọi flip-flop gần như cùng lúc |
| Skew | Độ lệch thời điểm clock đến giữa các flip-flop |
| Useful skew | Cố ý làm lệch clock để cho đường chậm có thêm thời gian |
| ICG | Cell cổng clock, dùng để ngắt clock cho một nhóm flip-flop khi không cần |
| Activity, VCD, SAIF | Mức chuyển trạng thái của từng tín hiệu. VCD là file ghi từ mô phỏng; SAIF là bản tóm tắt đưa vào công cụ để tính công suất |
| pJ/MAC | Năng lượng (picojoule) cho một phép nhân-cộng |
| Diện tích core / cell | Core là vùng dành để đặt cell; cell là tổng diện tích các cell đã đặt. Mật độ = cell ÷ core |
| DRC | Kiểm tra luật vẽ layout (khoảng cách, độ rộng dây). 0 là sạch |
| Antenna | Lỗi dây kim loại dài tích điện trong lúc sản xuất, có thể làm hỏng cổng transistor. 0 là sạch |
| Buffer sửa hold | Cell trễ được chèn vào đường quá nhanh để đạt hold. Chèn nhiều thì tốn thêm diện tích và công suất |
