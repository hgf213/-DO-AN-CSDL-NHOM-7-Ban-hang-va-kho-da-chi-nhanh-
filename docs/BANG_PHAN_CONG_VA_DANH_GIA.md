# BẢNG PHÂN CÔNG & ĐÁNH GIÁ TỶ LỆ ĐÓNG GÓP THÀNH VIÊN (NHÓM 7)

- **Đề tài**: Hệ thống Quản lý Bán hàng & Kho Đa Chi Nhánh (`QuanLyBanHangDaChiNhanh`)
- **Môn học**: Cơ sở dữ liệu
- **Thời điểm chốt đánh giá**: 12/12/2026 (sau khi chuẩn hóa toàn bộ cây thư mục, hòa giải xung đột schema/code và chạy kiểm thử thành công trên SQL Server, Spring Boot và Next.js)

---

## 1. Bảng tổng hợp phân công & tỷ lệ % đóng góp (Tổng = 100%)

| STT | Mã TV | Họ tên / Thành viên | Vai trò chính | Sản phẩm thực tế đã bàn giao sau chuẩn hóa | Tỷ lệ đóng góp | Xếp hạng |
| :---: | :---: | :--- | :--- | :--- | :---: | :---: |
| 1 | **TV1** | **Hường** | **Trưởng nhóm** – Phân tích nghiệp vụ, Quy tắc nghiệp vụ (BR), Điều phối & Tổng hợp nghiệm thu | - 4 tài liệu phân tích/đặc tả (`Nhiem_vu_cua_moi_thanh_vien.docx`, `Phan_tich_nghiep_vu_va_quy_tac_nghiep_vu.docx`, `Tai_lieu_dac_ta_chi_tiet_chuc_nang.docx`, `Tai_lieu_dac_ta_chi_tiet_giao_dien.docx`)<br>- Điều phối chuẩn hóa cấu trúc dự án (`docs/`, `database/`, `src/`), kiểm toán xung đột (`AUDIT_REPORT.md`)<br>- Xây dựng kịch bản SQL kiểm tra tuân thủ quy tắc nghiệp vụ & UAT (`TV1_Huong_NghiepVu_Va_TongHop.sql`)<br>- Lập lịch điều phối đẩy GitHub & tổng hợp báo cáo tiến độ | **25%** | 1 |
| 2 | **TV3** | **Huy** | Lập trình CSDL nâng cao (Transaction, SP nghiệp vụ, Trigger, Temporal Table, Phân quyền, Kiểm thử) | - 11 script SQL chuyên sâu: Sequence & Table Type (`01`), Temporal Table 4 bảng + 15 Index (`02`), 16 Function + 7 View (`03`), 21 SP Hệ thống (`04`), 18 SP Nghiệp vụ có Transaction & khóa dòng `UPDLOCK/HOLDLOCK` (`05`), 7 SP Báo cáo (`06`), 6 Trigger toàn vẹn (`10`), Phân quyền 5 Role/User/Login (`07`, `07B`)<br>- Bộ kiểm thử tự động `08_KiemThu` (**111/111 PASS, 0 FAIL**) và chuẩn bị kiểm thử đồng thời (`09_DongThoi_Setup`) | **22%** | 2 |
| 3 | **TV4** | **Hiếu** | Phát triển Full-stack (Backend Spring Boot + Frontend Next.js) & Migration CSDL | - Trọn bộ Backend Spring Boot 76 file Java (20 Controller, 18 Service, JPA Entity, BCrypt + CSRF Security, 23 unit test PASS, schema validation PASS)<br>- Trọn bộ Frontend Next.js 20 trang giao diện hoàn chỉnh (đã gánh luôn phần màn hình CRUD/Báo cáo của TV5)<br>- 8 file migration mở rộng (`001..008`) & tích hợp 6 API gọi trực tiếp View/SP của TV3 & TV5 | **20%** | 3 |
| 4 | **TV2** | **Phương Linh** | Thiết kế & xây dựng CSDL nền tảng (ERD, chuẩn hóa 3NF, DDL, Seed Data) | - 2 sơ đồ ERD chuẩn (`.svg`, `.png`) và 4 tài liệu thiết kế (`tai_lieu_chuan_3NF.docx`, `tai_lieu_mo_ta.docx`, `phan_tich_va_danh_gia.docx`, `tom_tat.docx`)<br>- Script DDL 24 bảng đạt chuẩn 3NF với thứ tự PK/FK không lỗi (`01_schema_ddl_TV2_Linh.sql`), Filtered Unique Index (`UX_ChiMotTongKho`)<br>- Dữ liệu mẫu đồng bộ (`02_seed_data_TV2_Linh.sql`) và kiểm thử ràng buộc (`03_test_constraints_TV2_Linh.sql`: **10/10 PASS**) | **17%** | 4 |
| 5 | **TV5** | **Lan Hương** | Lập trình SQL Báo cáo/Tra cứu (View, Function, SP báo cáo) & Kiểm thử báo cáo | - 18 View báo cáo/tra cứu chuẩn hóa (gồm bản chuẩn `VW_SanPhamBanChay` có lọc hóa đơn đã thanh toán và `VW_BaoCaoNhapXuatTon` kiểm tra tính liên tục nhật ký)<br>- 4 Scalar Function tính toán doanh thu/tồn kho (`function_TV5_LanHuong.sql`)<br>- 9 SP báo cáo/tra cứu có kiểm soát phạm vi dữ liệu theo tài khoản BR02/BR03 (`StoredProcedure_TV5_LanHuong.sql`) & file test riêng (`test_TV5_LanHuong.sql`) | **16%** | 5 |
| | | **TỔNG CỘNG** | | **5 thành viên — Đủ toàn bộ các lớp Nghiệp vụ → Thiết kế → SQL nâng cao → Báo cáo → Ứng dụng Web** | **100%** | |

---

## 2. Nhận xét chi tiết từng thành viên (dùng đưa vào Biên bản họp nhóm)

### TV1 – Hường (Trưởng nhóm) — **25%**
- **Điểm mạnh**: Nắm chắc nghiệp vụ bán hàng & kho đa chi nhánh; bộ 4 tài liệu phân tích nghiệp vụ, quy tắc nghiệp vụ (BR01–BR10), đặc tả chức năng và giao diện rất chi tiết, làm khung tham chiếu xuyên suốt cho cả 4 thành viên còn lại. Chủ động rà soát, phát hiện và điều phối xử lý toàn bộ xung đột giữa 4 nhóm bài làm (schema, tên cột, trạng thái, mật khẩu, phân quyền, Trigger) để tích hợp thành hệ thống chạy thực tế.
- **Điểm cần lưu ý**: Tiếp tục đôn đốc tiến độ push GitHub theo đúng thứ tự (tránh conflict), theo sát mốc 70% vào tối Thứ Ba 15/12/2026 và chốt slide/báo cáo tổng hợp cho buổi bảo vệ.

### TV3 – Huy — **22%**
- **Điểm mạnh**: Chất lượng lập trình T-SQL rất cao, tư duy DBA rõ ràng: xử lý transaction lồng (`SAVE TRANSACTION`), chống race condition bằng `UPDLOCK, HOLDLOCK`, cấu hình Temporal Table cho 4 bảng trọng yếu, đánh 15 Index tối ưu, thiết kế phân quyền chặt chẽ (`DENY` bảng, chỉ cấp quyền qua SP/View theo ownership chaining) và tự viết bộ kiểm thử `08_KiemThu` đạt **111/111 PASS**.
- **Điểm cần khắc phục đã xử lý**: Ban đầu bỏ sót tầng Trigger do hiểu nhầm ghi chú ở file DDL và viết chồng một phần báo cáo của TV5; sau rà soát đã bổ sung đầy đủ 6 Trigger (`10_Trigger_NghiepVu_TV3_Huy.sql`), hợp nhất `VW_SanPhamBanChay` và mở rộng `07_PhanQuyen` cho toàn bộ đối tượng TV5. Cần bổ sung thêm kịch bản chạy đồng thời bước 2 (PowerShell/2 session) cho file `09_DongThoi_Setup`.

### TV4 – Hiếu — **20%**
- **Điểm mạnh**: Năng lực phát triển phần mềm tốt, hoàn thiện trọn vẹn cả Backend Spring Boot (bảo mật BCrypt + CSRF + phân quyền vai trò) và toàn bộ 20 màn hình Frontend Next.js (gánh cả phần giao diện CRUD/báo cáo ban đầu phân cho TV5), giúp nhóm có sản phẩm chạy demo trực tiếp trên web.
- **Điểm cần khắc phục đã xử lý**: Giai đoạn đầu làm việc độc lập với tầng SQL của TV2/TV3/TV5 (tự thêm 8 migration làm đổi tên cột `NgayXuLyChenhLech`, đổi trạng thái `HANG_HUY` sang `Đã hủy`, ghi `"Đã khóa"` sai `CHECK` `N'Bị khóa'`, chưa gọi SP/View). Sau hòa giải đã đồng bộ hoàn toàn với schema chuẩn, sửa 2 lỗi tính toán trong `ThongKeService` và tích hợp 6 endpoint gọi trực tiếp View/SP của TV3 & TV5.

### TV2 – Phương Linh — **17%**
- **Điểm mạnh**: Thiết kế CSDL bài bản, 24 bảng đạt chuẩn 3NF, thứ tự khóa ngoại (PK/FK) trong DDL và dữ liệu mẫu chính xác 100% không có vòng lặp; thiết kế tốt các ràng buộc nghiệp vụ khó như `UX_ChiMotTongKho` (chỉ có đúng 1 Tổng kho), `CHK_NhanVien_VaiTro_DonVi`, `CHK_LSBD_TinhToan` và bộ tài liệu 3NF/ERD rõ ràng.
- **Điểm cần khắc phục đã xử lý**: Trước khi gộp có 2 phiên bản SQL khác nhau giữa nhánh `design-database` (cũ, thiếu `Nhận một phần` và `NV09/NV10`) và nhánh `main` (mới), cùng lỗi đặt tên đuôi file `.đã sửasql.sql`. Đã chốt lại bản chuẩn duy nhất, bổ sung tài khoản cho `NV09`/`NV10` và gán ngày lập hóa đơn mẫu khớp thời hạn khuyến mãi.

### TV5 – Lan Hương — **16%**
- **Điểm mạnh**: Bộ 18 View, 4 Function và 9 Stored Procedure báo cáo/tra cứu được viết rất cẩn thận; đặc biệt `VW_BaoCaoNhapXuatTon` có kiểm tra độ liên tục nhật ký (`SoLoiLienTuc`, `SoLoiPhepTinh`) và toàn bộ 9 SP đều tự kiểm tra phạm vi chi nhánh/kho theo tài khoản đăng nhập (chống truy cập vượt quyền BR02/BR03).
- **Điểm cần khắc phục đã xử lý**: Chưa đóng góp mã nguồn Frontend như phân công ban đầu (TV4 đã đảm nhiệm), để lẫn lệnh `SELECT`/`EXEC` kiểm thử vào cuối 3 file triển khai và trùng tên `VW_SanPhamBanChay` với TV3. Sau chuẩn hóa đã tách riêng `test_TV5_LanHuong.sql`, hợp nhất `VW_SanPhamBanChay` và cấp quyền đầy đủ trong `07_PhanQuyen`. Cần chuẩn bị kỹ phần trình bày báo cáo & kiểm thử truy vấn khi bảo vệ.

---

## 3. Xác nhận thống nhất của nhóm

| Thành viên | Tỷ lệ (%) | Chữ ký / Xác nhận |
| :--- | :---: | :--- |
| TV1 – Hường (Trưởng nhóm) | 25% | ________________________ |
| TV3 – Huy | 22% | ________________________ |
| TV4 – Hiếu | 20% | ________________________ |
| TV2 – Phương Linh | 17% | ________________________ |
| TV5 – Lan Hương | 16% | ________________________ |
| **Tổng cộng** | **100%** | |
