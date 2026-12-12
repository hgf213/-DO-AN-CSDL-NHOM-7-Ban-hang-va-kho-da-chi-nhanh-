# THEO DÕI TIẾN ĐỘ ĐỒ ÁN CƠ SỞ DỮ LIỆU — NHÓM 7

- **Đề tài**: Hệ thống Quản lý Bán hàng & Kho Đa Chi Nhánh (`QuanLyBanHangDaChiNhanh`)
- **Mục tiêu mốc kiểm tra tiến độ**: Hoàn thành tối thiểu **70% khối lượng dự án trước 22h00 Thứ Ba (15/12/2026)** để báo cáo tiến độ với Giảng viên vào **Sáng Thứ Tư (16/12/2026)**.
- **Tiến độ tổng thể hiện tại**: **~75% (Đạt & vượt mốc 70% cốt lõi — toàn bộ CSDL, Backend và Frontend đã tích hợp và chạy kiểm thử 0 lỗi)**.

---

## 1. Bảng theo dõi phân công, tỷ lệ % đóng góp & trạng thái từng thành viên

| STT | Mã TV | Thành viên | Vai trò chính | Tỷ lệ % đóng góp | Trạng thái hiện tại | Hạn push chốt mốc 70% |
| :---: | :---: | :--- | :--- | :---: | :---: | :--- |
| 1 | **TV1** | **Hường** *(Nhóm trưởng)* | Phân tích nghiệp vụ, Quy tắc BR01–BR10, Điều phối, Kiểm thử UAT & Tổng hợp | **25%** | ✅ Đã hoàn thành ~80% | Tối T7 12/12 & Chốt T3 15/12 (22h00) |
| 2 | **TV3** | **Huy** | Lập trình CSDL nâng cao (SP giao dịch, Transaction/Locking, Trigger, Temporal, Index, Phân quyền) | **22%** | ✅ Đã hoàn thành ~85% | Trưa Thứ Ba 15/12 (12h00) |
| 3 | **TV4** | **Hiếu** | Full-stack Backend (Spring Boot), Frontend (Next.js) & 8 Migrations mở rộng | **20%** | ✅ Đã hoàn thành ~85% | Tối Thứ Hai 14/12 (21h00) |
| 4 | **TV2** | **Phương Linh** | Thiết kế CSDL (ERD 26 bảng chuẩn hóa, 3NF, DDL 24 bảng cốt lõi, Seed Data, Test Constraints) | **17%** | ✅ Đã hoàn thành ~85% | Tối Chủ Nhật 13/12 (21h00) |
| 5 | **TV5** | **Lan Hương** | Lập trình SQL Báo cáo/Tra cứu (18 View, 4 Function, 9 SP báo cáo BR02/BR03 & Test) | **16%** | ✅ Đã hoàn thành ~75% | Chiều Thứ Ba 15/12 (17h00) |
| | | **TỔNG CỘNG** | **5 Thành viên** | **100%** | **✅ Đạt mốc >70%** | **Trước 22h00 Thứ Ba 15/12/2026** |

---

## 2. Danh sách hạng mục ĐÃ HOÀN THÀNH (Đủ điều kiện báo cáo mốc 70% ngày 16/12/2026)

### A. Tài liệu Phân tích & Thiết kế (`docs/`)
- [x] **Phân tích nghiệp vụ & Đặc tả (TV1 – Hường)**: Bộ 4 tài liệu đặc tả yêu cầu, quy tắc nghiệp vụ (BR01–BR10), đặc tả chức năng, đặc tả giao diện (`docs/TV1_Huong_NghiepVu/`) và bảng phân công đánh giá tỷ lệ đóng góp (`docs/BANG_PHAN_CONG_VA_DANH_GIA.md` / `.html`).
- [x] **Thiết kế CSDL & Chuẩn hóa 3NF (TV2 – Phương Linh)**: 4 tài liệu thiết kế 3NF/mô tả bảng (`docs/TV2_Linh_ThietKeCSDL/`) và bộ **Sơ đồ ERD chuẩn hóa 26 bảng mới nhất** (`docs/erd/ERD_26_Bang_ChuanHoa.png`, `.svg`, `.html` tương tác).

### B. Cơ sở dữ liệu SQL Server (`database/`)
- [x] **Schema & Dữ liệu mẫu chuẩn (TV2)**: `01_schema_ddl_TV2_Linh.sql` (24 bảng cốt lõi chuẩn 3NF, 0 lỗi thứ tự khóa ngoại, Filtered Index `UX_ChiMotTongKho`), `02_seed_data_TV2_Linh.sql` (đủ 10 NV/10 TK và `HD01..HD08`), `03_test_constraints_TV2_Linh.sql` (**10/10 PASS**).
- [x] **Migrations mở rộng & đồng bộ (TV4)**: 8 script `001..008` trong `database/01_schema/migrations_TV4_Hieu/` (bổ sung `KHACH_HANG`, `LICH_SU_TRANG_THAI_PHIEU_CHUYEN`, băm mật khẩu BCrypt, backfill `NgayThanhToan`, khôi phục đủ 5 `CHK_*_NguoiDuyet`, thống nhất `ThoiDiemXuLyChenhLech` & `HANG_HUY = N'Đã duyệt'`).
- [x] **Lập trình CSDL nâng cao (TV3)**: 11 file `*_TV3_Huy.sql` (6 Sequence, 8 Table Type, 4 Temporal Table + 15 Index, 16 Function + 7 View, 46 SP có `SAVE TRANSACTION` & `UPDLOCK, HOLDLOCK`, **6 Trigger toàn vẹn** `10_Trigger_NghiepVu_TV3_Huy.sql`, Phân quyền 5 Role/User cho cả TV3+TV5, bộ test `08_KiemThu` đạt **111/111 PASS, 0 FAIL**).
- [x] **Báo cáo & Tra cứu SQL (TV5)**: 4 file `*_TV5_LanHuong.sql` (18 View gồm bản chuẩn `VW_SanPhamBanChay` & `VW_BaoCaoNhapXuatTon` kiểm tra `LAG()`, 4 Scalar Function, 9 SP báo cáo tự kiểm soát phạm vi BR02/BR03, `test_TV5_LanHuong.sql` chạy **0 lỗi**).
- [x] **Nghiệm thu nghiệp vụ & Script Master (TV1)**: `TV1_Huong_NghiepVu_Va_TongHop.sql` (**8/8 BR + 4/4 UAT PASS**) và `database/RUN_ALL_DATABASE.sql` chạy 1 lần từ đầu đến cuối đạt **0 lỗi** trên SQL Server.

### C. Ứng dụng Web Full-stack (`src/`)
- [x] **Backend Spring Boot (`src/backend/`)**: 76 file Java (20 Controller, 18 Service), bảo mật BCrypt + CSRF + khóa tài khoản sau 5 lần sai (`N'Bị khóa'`), tích hợp **6 API gọi trực tiếp View/SP của TV3 & TV5** (`ThongKeController`), **23/23 Unit test PASS**, `ddl-auto=validate` **PASS 100%**.
- [x] **Frontend Next.js (`src/frontend/`)**: 20 trang giao diện đầy đủ nghiệp vụ, proxy same-origin `/api/:path*`, build production **20/20 trang (0 lỗi TypeScript)**.

---

## 3. Danh sách hạng mục ĐANG HOÀN THIỆN (~25–30% còn lại sau buổi báo cáo Thứ Tư 16/12)

- [ ] **Báo cáo tổng hợp Word bản nộp cuối kỳ** (gộp đầy đủ các chương Phân tích – ERD 26 bảng – SQL – Ứng dụng – Kiểm thử — TV1 chủ trì cùng cả nhóm).
- [ ] **Slide thuyết trình PowerPoint** phục vụ buổi bảo vệ cuối kỳ (TV1 + cả nhóm).
- [ ] **Kịch bản chạy kiểm thử đồng thời 2 phiên (Bước 2 — PowerShell runner)** cho file `09_DongThoi_Setup_TV3_Huy.sql` (TV3 – Huy).
- [ ] **Bảng Test Case Excel & ảnh chụp minh chứng kiểm thử giao diện/báo cáo** trên Web thực tế (TV5 – Lan Hương phối hợp TV4 – Hiếu).
- [ ] **Hoàn thiện kiểm thử hồi quy Integration Test cuối kỳ** và quay video demo dự phòng trước ngày bảo vệ.
