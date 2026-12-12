# THEO DÕI TIẾN ĐỘ ĐỒ ÁN CƠ SỞ DỮ LIỆU — NHÓM 7

- **Đề tài**: Hệ thống Quản lý Bán hàng & Kho Đa Chi Nhánh (`QuanLyBanHangDaChiNhanh`)
- **Lộ trình 2 cột mốc cứng**:
  - **Chặng 1 — Mốc 70% (Báo cáo giữa kỳ)**: Hoàn thành & gộp Pull Request Đợt 1 **trước 22h00 Thứ Ba ngày 15/12/2026** để báo cáo tiến độ với Giảng viên vào **Thứ Tư ngày 16/12/2026** (mô tả PR ghi `Part of #<số_issue>`, giữ thẻ Project ở trạng thái **`In Progress`**).
  - **Chặng 2 — Mốc 100% (Hoàn thiện & Chốt dự án trước ngày 27/12/2026)**: Hoàn thành & gộp Pull Request Đợt 2 **trước 22h00 Thứ Bảy ngày 26/12/2026** (mô tả PR ghi rõ `Closes #<số_issue>`, Nhóm trưởng kiểm tra & Merge vào `main`, tự động đưa thẻ Project sang trạng thái **`Done (100%)`**).

---

## 1. Bảng lộ trình 2 cột mốc chính (13/12/2026 → 26/12/2026)

| Cột mốc | Thời gian thực hiện | Hạn chót chốt trên `main` | Quy tắc Pull Request & Project Board | Mục tiêu nghiệm thu |
| :---: | :--- | :--- | :--- | :--- |
| **Chặng 1 (70%)** | **13/12 – 15/12/2026** | **Trước 22h00 Thứ Ba 15/12/2026** *(Báo cáo giữa kỳ: Thứ Tư 16/12/2026)* | PR Đợt 1 ghi `Part of #<số_issue>` → giữ thẻ **`In Progress`** | Khung repo & tài liệu nghiệp vụ (TV1), ERD 26 bảng + DDL/Seed (TV2), 8 Migrations + Backend/Frontend (TV4), SP/Temporal/Index/Phân quyền (TV3), 18 View/4 Function/9 SP báo cáo (TV5) |
| **Báo cáo giữa kỳ** | **Thứ Tư 16/12/2026** | **16/12/2026** | Ghi nhận nhận xét của Giảng viên | Báo cáo tiến độ 70% thực tế & chốt danh sách chỉnh sửa cho Chặng 2 |
| **Hoàn thiện Chặng 2** | **17/12 – 24/12/2026** | **24/12/2026** | Phát triển trên nhánh Đợt 2 (`...-chot-100-...`) | Hoàn thiện bộ kiểm thử ràng buộc, 6 Trigger, đồng thời (`09`), đồng bộ 6 API View/SP, bảng Test Case Excel & báo cáo/slide cuối kỳ |
| **Chặng 2 (100%)** | **25/12 – 26/12/2026** | **Trước 22h00 Thứ Bảy 26/12/2026** *(Trước ngày 27/12/2026)* | PR Đợt 2 ghi rõ `Closes #<số_issue>` → Merge vào `main` chuyển thẻ sang **`Done (100%)`** | Đủ 100% file kiểm thử, tối ưu, báo cáo, 5 file SQL cá nhân chốt hạ & chạy kiểm thử toàn hệ thống (`RUN_ALL_DATABASE.sql` + Backend + Frontend) **0 lỗi** trên máy Nhóm trưởng |

---

## 2. Bảng theo dõi phân công, tỷ lệ % đóng góp & mốc PR từng thành viên

| STT | Mã TV | Thành viên | Vai trò chính | Tỷ lệ % đóng góp | Hạn PR Chặng 1 – 70%<br>(`Part of #...` → `In Progress`) | Hạn PR Chặng 2 – 100%<br>(`Closes #...` → `Done`) | Trạng thái trên `main` |
| :---: | :---: | :--- | :--- | :---: | :--- | :--- | :---: |
| 1 | **TV1** | **Hường** *(Nhóm trưởng)* | Phân tích nghiệp vụ (BR01–BR10), Điều phối, SQL UAT & Tổng hợp | **25%** | Đã khởi tạo khung `main` (12/12) & chốt duyệt **22h00 T3 15/12** | Duyệt PR Đợt 2 & chốt toàn hệ thống **22h00 T7 26/12** | 🟢 Đã khởi tạo `main` (`In Progress`) |
| 2 | **TV3** | **Huy** | Lập trình CSDL nâng cao (SP, Transaction/Locking, 6 Trigger, Temporal, Index, Phân quyền) | **22%** | **12h00 Trưa Thứ Ba 15/12/2026** | **12h00 Trưa Thứ Bảy 26/12/2026** | 🟡 Chờ PR Đợt 1 |
| 3 | **TV4** | **Hiếu** | Full-stack Backend (Spring Boot), Frontend (Next.js) & 8 Migrations mở rộng (`001..008`) | **20%** | **21h00 Thứ Hai 14/12/2026** | **20h00 Thứ Sáu 25/12/2026** | 🟡 Chờ PR Đợt 1 |
| 4 | **TV2** | **Phương Linh** | Thiết kế CSDL (ERD 26 bảng chuẩn hóa, 3NF, DDL 24 bảng cốt lõi, Seed Data, Test Constraints) | **17%** | **21h00 Chủ Nhật 13/12/2026** | **12h00 Thứ Sáu 25/12/2026** | 🟡 Chờ PR Đợt 1 |
| 5 | **TV5** | **Lan Hương** | Lập trình SQL Báo cáo/Tra cứu (18 View, 4 Function, 9 SP báo cáo BR02/BR03 & Test) | **16%** | **17h00 Chiều Thứ Ba 15/12/2026** | **17h00 Chiều Thứ Bảy 26/12/2026** | 🟡 Chờ PR Đợt 1 |
| | | **TỔNG CỘNG** | **5 Thành viên** | **100%** | **Chốt 70%: 22h00 Thứ Ba 15/12/2026** | **Chốt 100%: 22h00 Thứ Bảy 26/12/2026** | **Đang triển khai theo lộ trình** |

---

## 3. Danh sách hạng mục Chặng 1 — Mốc 70% (Trước 22h00 Thứ Ba 15/12/2026)

- [x] **TV1 – Hường (Nhóm trưởng)**: Khởi tạo khung thư mục chuẩn (`docs/`, `database/`, `src/`, `.gitignore`, `README.md`, `TIEN_DO_DU_AN.md`), đẩy bộ 4 tài liệu phân tích nghiệp vụ & đặc tả (`docs/TV1_Huong_NghiepVu/`) và bảng phân công tỷ lệ % (`docs/BANG_PHAN_CONG_VA_DANH_GIA.md`).
- [ ] **TV2 – Phương Linh** *(Hạn PR Đợt 1: 21h00 CN 13/12)*: Đẩy Sơ đồ ERD chuẩn hóa 26 bảng (`docs/erd/`), 4 tài liệu thiết kế 3NF (`docs/TV2_Linh_ThietKeCSDL/`), `01_schema_ddl_TV2_Linh.sql` và `02_seed_data_TV2_Linh.sql`.
- [ ] **TV4 – Hiếu** *(Hạn PR Đợt 1: 21h00 T2 14/12)*: Đẩy 8 script Migration đồng bộ (`001..008`), mã nguồn sạch Backend Spring Boot (`src/backend/`) và Frontend Next.js 20 màn hình (`src/frontend/`).
- [ ] **TV3 – Huy** *(Hạn PR Đợt 1: 12h00 T3 15/12)*: Đẩy nhóm file lập trình CSDL cốt lõi `01..07B_*_TV3_Huy.sql` (6 Sequence, 8 Table Type, 4 Temporal Table, 15 Index, 16 Function, 7 View, 46 SP và Phân quyền 5 Role).
- [ ] **TV5 – Lan Hương** *(Hạn PR Đợt 1: 17h00 T3 15/12)*: Đẩy 3 file báo cáo cốt lõi `view_TV5_LanHuong.sql` (18 View), `function_TV5_LanHuong.sql` (4 Function), `StoredProcedure_TV5_LanHuong.sql` (9 SP BR02/BR03).

---

## 4. Danh sách hạng mục Chặng 2 — Hoàn thiện 100% (17/12 → Trước 22h00 Thứ Bảy 26/12/2026)

- [ ] **TV2 – Phương Linh** *(Hạn PR Đợt 2: 12h00 T6 25/12 — `Closes #<số_issue>`)*: Đẩy `03_test_constraints_TV2_Linh.sql` (**10/10 PASS**), file SQL cá nhân chốt hạ `TV2_PhuongLinh_ThietKe_DDL_Seed.sql` và cập nhật tài liệu 3NF/ERD theo góp ý sau buổi báo cáo 16/12.
- [ ] **TV4 – Hiếu** *(Hạn PR Đợt 2: 20h00 T6 25/12 — `Closes #<số_issue>`)*: Hoàn thiện đồng bộ 6 API gọi trực tiếp View/SP (TV3 + TV5), rà soát bảo mật `application.properties`, kiểm thử hồi quy Backend/Frontend và đẩy `TV4_Hieu_Migration_Va_TuongTacApp.sql`.
- [ ] **TV3 – Huy** *(Hạn PR Đợt 2: 12h00 T7 26/12 — `Closes #<số_issue>`)*: Đẩy 6 Trigger toàn vẹn (`10_Trigger_NghiepVu_TV3_Huy.sql`), bộ kiểm thử tự động `08_KiemThu_TV3_Huy.sql` (**111/111 PASS**), kịch bản đồng thời `09_DongThoi_Setup_TV3_Huy.sql` và file SQL cá nhân chốt hạ `TV3_Huy_ThuTuc_Trigger_PhanQuyen.sql`.
- [ ] **TV5 – Lan Hương** *(Hạn PR Đợt 2: 17h00 T7 26/12 — `Closes #<số_issue>`)*: Đẩy `test_TV5_LanHuong.sql` (0 lỗi), bảng Test Case Excel + ảnh chụp minh chứng đối chiếu báo cáo trên Web và file SQL cá nhân chốt hạ `TV5_LanHuong_View_Function_BaoCao.sql`.
- [ ] **TV1 – Hường (Chốt toàn hệ thống)** *(Trước 22h00 T7 26/12 — trước ngày 27/12/2026)*: Merge đủ 100% PR Đợt 2, cập nhật `database/RUN_ALL_DATABASE.sql`, `TV1_Huong_NghiepVu_Va_TongHop.sql` (**8/8 BR + 4/4 UAT PASS**), Báo cáo Word tổng hợp & Slide thuyết trình cuối kỳ; chạy kiểm thử toàn hệ thống từ đầu đến cuối đạt **0 lỗi** trên máy Nhóm trưởng.
