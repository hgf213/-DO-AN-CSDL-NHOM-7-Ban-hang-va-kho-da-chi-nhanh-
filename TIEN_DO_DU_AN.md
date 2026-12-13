# THEO DÕI TIẾN ĐỘ ĐỒ ÁN CƠ SỞ DỮ LIỆU — NHÓM 7

- **Đề tài**: Hệ thống Quản lý Bán hàng & Kho Đa Chi Nhánh (`QuanLyBanHangDaChiNhanh`)
- **Lộ trình 3 cột mốc chính (giữ nguyên 2 đợt nộp Pull Request của 4 thành viên)**:
  - **Chặng 1 — Mốc 70% (Chốt nền tảng cốt lõi)**: Hoàn thành & gộp Pull Request Đợt 1 **trước 22h00 Thứ Ba ngày 15/12/2026** (mô tả PR ghi `Part of #<số_issue>`, giữ thẻ Project ở trạng thái **`In Progress`**).
  - **Cột mốc Kiểm tra Giữa kỳ — Mốc 85% (Lịch mới của Giảng viên: Thứ Tư 23/12/2026)**:
    - *Tuần tăng tốc cuốn chiếu (16/12 – 22/12/2026)*: Các thành viên đẩy sớm phần kiểm thử, 6 Trigger, đồng bộ 6 API View/SP và đối chiếu báo cáo lên nhánh Đợt 2.
    - *Chốt rà soát tích hợp Mốc 85%*: **Trước 22h00 Thứ Ba ngày 22/12/2026** (Bùi Thị Thu Hường rà soát tích hợp toàn hệ thống & đóng thẻ `#17`).
    - *Kiểm tra Giữa kỳ với Giảng viên*: **Thứ Tư ngày 23/12/2026** (trình bày hệ thống đạt 85%, ghi nhận góp ý của Giảng viên để hoàn thiện nốt 15% cuối cùng trong ngày 24–26/12).
  - **Chặng 2 — Mốc 100% (Hoàn thiện & Chốt dự án trước ngày 27/12/2026)**: Hoàn thiện & gộp Pull Request Đợt 2 **trước 22h00 Thứ Bảy ngày 26/12/2026** (mô tả PR ghi rõ `Closes #<số_issue>`, Nhóm trưởng kiểm tra & Merge vào `main`, tự động đưa thẻ Project sang trạng thái **`Done (100%)`**).

---

## 1. Bảng lộ trình 3 cột mốc chính (13/12/2026 → 26/12/2026)

| Cột mốc | Thời gian thực hiện | Hạn chót chốt trên `main` | Quy tắc Pull Request & Project Board | Mục tiêu nghiệm thu |
| :---: | :--- | :--- | :--- | :--- |
| **Chặng 1 (70%)** | **13/12 – 15/12/2026** | **Trước 22h00 Thứ Ba 15/12/2026** | PR Đợt 1 ghi `Part of #<số_issue>` → giữ thẻ **`In Progress`** | Khung repo & tài liệu nghiệp vụ (Bùi Thị Thu Hường), ERD 26 bảng + DDL/Seed (Lê Phương Linh), 8 Migrations + Backend/Frontend (Trần Trọng Hiếu), SP/Temporal/Index/Phân quyền (Ngô Văn Huy), 18 View/4 Function/9 SP báo cáo (Nguyễn Lan Hương) |
| **Tăng tốc & Rà soát Mốc 85%** | **16/12 – 22/12/2026** | **Trước 22h00 Thứ Ba 22/12/2026** | Các thành viên đẩy sớm phần kiểm thử/Trigger/API/báo cáo lên nhánh Đợt 2; Bùi Thị Thu Hường rà soát tích hợp & **đóng thẻ `#17`** | Hoàn thiện sớm 6 Trigger, bộ kiểm thử ràng buộc & 111 ca SQL, đồng bộ 6 API gọi View/SP, đối chiếu số liệu báo cáo đạt **85% tiến độ** |
| **Kiểm tra Giữa kỳ (85%)** | **Thứ Tư 23/12/2026** | **23/12/2026** | Báo cáo tiến độ với Giảng viên & ghi nhận góp ý chỉnh sửa | Trình bày hệ thống thực tế đạt **85%**, chốt danh sách tinh chỉnh cho **15% cuối cùng** (24–26/12) |
| **Chặng 2 (100%)** | **24/12 – 26/12/2026** | **Trước 22h00 Thứ Bảy 26/12/2026** *(Trước ngày 27/12/2026)* | PR Đợt 2 ghi rõ `Closes #<số_issue>` → Merge vào `main` chuyển thẻ sang **`Done (100%)`** | Hoàn thiện nốt 15% sau góp ý Giảng viên: đủ 100% file kiểm thử, tối ưu, báo cáo/slide, 5 file SQL cá nhân chốt hạ & chạy kiểm thử toàn hệ thống (`RUN_ALL_DATABASE.sql` + Backend + Frontend) **0 lỗi** trên máy Nhóm trưởng |

---

## 2. Bảng theo dõi phân công & mốc PR từng thành viên

| STT | Mã TV | Họ và tên | Vai trò chính | Hạn PR Chặng 1 – 70%<br>(`Part of #...` → `In Progress`) | Hạn PR Chặng 2 – 100%<br>(`Closes #...` → `Done`) | Trạng thái trên `main` |
| :---: | :---: | :--- | :--- | :--- | :--- | :---: |
| 1 | **TV1** | **Bùi Thị Thu Hường** *(Nhóm trưởng)* | Phân tích nghiệp vụ (BR01–BR10), Điều phối, SQL UAT & Tổng hợp | Đã khởi tạo khung `main` (12/12) & chốt duyệt **22h00 T3 15/12** | Chốt rà soát 85% (**22h00 T3 22/12**, đóng `#17`) & chốt 100% **22h00 T7 26/12** | 🟢 Đã khởi tạo `main` (`In Progress`) |
| 2 | **TV3** | **Ngô Văn Huy** *(Nhóm phó)* | Lập trình CSDL nâng cao (SP, Transaction/Locking, 6 Trigger, Temporal, Index, Phân quyền) | **12h00 Trưa Thứ Ba 15/12/2026** | **12h00 Trưa Thứ Bảy 26/12/2026** *(đẩy sớm cuốn chiếu 16–22/12)* | 🟡 Chờ PR Đợt 1 |
| 3 | **TV2** | **Lê Phương Linh** | Thiết kế CSDL (ERD 26 bảng chuẩn hóa, 3NF, DDL 24 bảng cốt lõi, Seed Data, Test Constraints) | **21h00 Chủ Nhật 13/12/2026** | **12h00 Thứ Sáu 25/12/2026** *(đẩy sớm cuốn chiếu 16–22/12)* | 🟡 Chờ PR Đợt 1 |
| 4 | **TV4** | **Trần Trọng Hiếu** | Full-stack Backend (Spring Boot), Frontend (Next.js) & 8 Migrations mở rộng (`001..008`) | **21h00 Thứ Hai 14/12/2026** | **20h00 Thứ Sáu 25/12/2026** *(đẩy sớm cuốn chiếu 16–22/12)* | 🟡 Chờ PR Đợt 1 |
| 5 | **TV5** | **Nguyễn Lan Hương** | Lập trình SQL Báo cáo/Tra cứu (18 View, 4 Function, 9 SP báo cáo BR02/BR03 & Test) | **17h00 Chiều Thứ Ba 15/12/2026** | **17h00 Chiều Thứ Bảy 26/12/2026** *(đẩy sớm cuốn chiếu 16–22/12)* | 🟡 Chờ PR Đợt 1 |
| | | **TỔNG CỘNG** | **5 Thành viên — Nhóm 7** | **Chốt 70%: 22h00 Thứ Ba 15/12/2026** | **Giữa kỳ 85%: 22–23/12 · Chốt 100%: 22h00 T7 26/12/2026** | **Đang triển khai theo lộ trình** |

---

## 3. Danh sách hạng mục Chặng 1 — Mốc 70% (Trước 22h00 Thứ Ba 15/12/2026)

- [x] **Bùi Thị Thu Hường (TV1 – Nhóm trưởng)**: Khởi tạo khung thư mục chuẩn (`docs/`, `database/`, `src/`, `.gitignore`, `README.md`, `TASKS.md`, `TIEN_DO_DU_AN.md`) và đẩy bộ 4 tài liệu phân tích nghiệp vụ & đặc tả (`docs/TV1_Huong_NghiepVu/`).
- [ ] **Lê Phương Linh (TV2)** *(Hạn PR Đợt 1: 21h00 CN 13/12 — `Part of #<số_issue>`)*: Đẩy Sơ đồ ERD chuẩn hóa 26 bảng (`docs/erd/`), 4 tài liệu thiết kế 3NF (`docs/TV2_Linh_ThietKeCSDL/`), `01_schema_ddl_TV2_Linh.sql` và `02_seed_data_TV2_Linh.sql`.
- [ ] **Trần Trọng Hiếu (TV4)** *(Hạn PR Đợt 1: 21h00 T2 14/12 — `Part of #<số_issue>`)*: Đẩy 8 script Migration đồng bộ (`001..008`), mã nguồn sạch Backend Spring Boot (`src/backend/`) và Frontend Next.js (`src/frontend/`).
- [ ] **Ngô Văn Huy (TV3 – Nhóm phó)** *(Hạn PR Đợt 1: 12h00 T3 15/12 — `Part of #<số_issue>`)*: Đẩy nhóm file lập trình CSDL cốt lõi `01..07B_*_TV3_Huy.sql` (6 Sequence, 8 Table Type, 4 Temporal Table, 15 Index, 16 Function, 7 View, 46 SP và Phân quyền 5 Role).
- [ ] **Nguyễn Lan Hương (TV5)** *(Hạn PR Đợt 1: 17h00 T3 15/12 — `Part of #<số_issue>`)*: Đẩy 3 file báo cáo cốt lõi `view_TV5_LanHuong.sql` (18 View), `function_TV5_LanHuong.sql` (4 Function), `StoredProcedure_TV5_LanHuong.sql` (9 SP BR02/BR03).

---

## 4. Cột mốc Kiểm tra Giữa kỳ — Mốc 85% (16/12 – 23/12/2026)

- [ ] **Tuần tăng tốc cuốn chiếu (16/12 – 22/12/2026)**: Các thành viên đẩy sớm lên nhánh Đợt 2 các hạng mục kiểm thử ràng buộc (`03_test_constraints`), **6 Trigger (`10_Trigger_NghiepVu_TV3_Huy.sql`)**, bộ kiểm thử `08_KiemThu` (111/111 PASS), đồng bộ **6 API gọi trực tiếp View/SP** trên Backend và đối chiếu số liệu báo cáo (`test_TV5_LanHuong.sql`).
- [ ] **Chốt rà soát tích hợp Mốc 85% (Trước 22h00 Thứ Ba 22/12/2026)**: **Bùi Thị Thu Hường (TV1)** kiểm tra tích hợp toàn hệ thống (SQL Server + Backend + Frontend), xác nhận đạt **85% khối lượng** và **đóng thẻ `#17`** trên GitHub Project.
- [ ] **Kiểm tra Giữa kỳ với Giảng viên (Thứ Tư 23/12/2026)**: Trình bày hệ thống đạt **85% tiến độ**, demo thực tế và ghi nhận đầy đủ góp ý của Giảng viên để hoàn thiện nốt **15% cuối cùng** trong 3 ngày 24–26/12/2026.

---

## 5. Danh sách hạng mục Chặng 2 — Hoàn thiện 100% (24/12 – Trước 22h00 Thứ Bảy 26/12/2026)

- [ ] **Lê Phương Linh (TV2)** *(Hạn PR Đợt 2: 12h00 T6 25/12 — `Closes #<số_issue>`)*: Chốt `03_test_constraints_TV2_Linh.sql` (**10/10 PASS**), file SQL cá nhân chốt hạ `TV2_PhuongLinh_ThietKe_DDL_Seed.sql` và cập nhật tài liệu 3NF/ERD theo góp ý sau buổi kiểm tra giữa kỳ 23/12.
- [ ] **Trần Trọng Hiếu (TV4)** *(Hạn PR Đợt 2: 20h00 T6 25/12 — `Closes #<số_issue>`)*: Chốt đồng bộ 6 API gọi trực tiếp View/SP (TV3 + TV5), rà soát bảo mật `application.properties`, kiểm thử hồi quy Backend/Frontend sau góp ý 23/12 và đẩy `TV4_Hieu_Migration_Va_TuongTacApp.sql`.
- [ ] **Ngô Văn Huy (TV3 – Nhóm phó)** *(Hạn PR Đợt 2: 12h00 T7 26/12 — `Closes #<số_issue>`)*: Chốt 6 Trigger toàn vẹn (`10_Trigger_NghiepVu_TV3_Huy.sql`), bộ kiểm thử tự động `08_KiemThu_TV3_Huy.sql` (**111/111 PASS**), kịch bản đồng thời `09_DongThoi_Setup_TV3_Huy.sql` và file SQL cá nhân chốt hạ `TV3_Huy_ThuTuc_Trigger_PhanQuyen.sql`.
- [ ] **Nguyễn Lan Hương (TV5)** *(Hạn PR Đợt 2: 17h00 T7 26/12 — `Closes #<số_issue>`)*: Chốt `test_TV5_LanHuong.sql` (0 lỗi), bảng Test Case Excel + ảnh chụp minh chứng đối chiếu báo cáo trên Web và file SQL cá nhân chốt hạ `TV5_LanHuong_View_Function_BaoCao.sql`.
- [ ] **Bùi Thị Thu Hường (TV1 – Chốt toàn hệ thống)** *(Trước 22h00 T7 26/12 — trước ngày 27/12/2026)*: Merge đủ 100% PR Đợt 2 (chuyển toàn bộ thẻ Project sang **`Done (100%)`**), cập nhật `database/RUN_ALL_DATABASE.sql`, `TV1_Huong_NghiepVu_Va_TongHop.sql` (**8/8 BR + 4/4 UAT PASS**), Báo cáo tổng hợp & Slide thuyết trình cuối kỳ; chạy kiểm thử toàn hệ thống đạt **0 lỗi** trên máy Nhóm trưởng.
