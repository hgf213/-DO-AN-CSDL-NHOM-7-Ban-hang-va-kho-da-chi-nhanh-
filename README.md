# ĐỒ ÁN CƠ SỞ DỮ LIỆU — NHÓM 7: HỆ THỐNG QUẢN LÝ BÁN HÀNG & KHO ĐA CHI NHÁNH

> **Lộ trình 2 cột mốc chính & Điểm kiểm tra giữa kỳ của Nhóm 7:**
> - **Chặng 1 — Mốc 70% (Hoàn thiện khung cốt lõi):** Hoàn thành & gộp Pull Request Đợt 1 **trước 22h00 Thứ Ba (15/12/2026)** — PR ghi `Part of #<số_issue>` (giữ thẻ **`In Progress`**).
> - **Điểm kiểm tra giữa kỳ (Mốc 85%):** Tăng tốc cuốn chiếu phần kiểm thử, Trigger & đồng bộ API trong tuần **16/12 – 22/12/2026** để đạt **85% tiến độ** phục vụ buổi kiểm tra giữa kỳ với Giảng viên vào **Thứ Tư (23/12/2026)**.
> - **Chặng 2 — Mốc 100% (Chốt dự án trước ngày 27/12/2026):** Hoàn thiện & gộp Pull Request Đợt 2 **trước 22h00 Thứ Bảy (26/12/2026)** — PR ghi `Closes #<số_issue>` để Merge vào `main`, chuyển thẻ Project sang **`Done (100%)`**.
>
> 👉 Xem chi tiết kế hoạch & checklist từng chặng tại: [**TIEN_DO_DU_AN.md**](./TIEN_DO_DU_AN.md)

---

## 📅 Lộ trình 2 Cột mốc chính & Kiểm tra giữa kỳ (13/12/2026 → 26/12/2026)

| Cột mốc | Khoảng thời gian | Hạn chót Merge / Kiểm tra | Quy tắc Pull Request & GitHub Project | Nội dung bàn giao chính |
| :---: | :--- | :--- | :--- | :--- |
| **Chặng 1 (70%)** | 13/12 – 15/12/2026 | **22h00 Thứ Ba 15/12/2026** *(Chốt khung cốt lõi)* | PR Đợt 1 ghi `Part of #<số_issue>` → giữ **`In Progress`** | Tài liệu nghiệp vụ TV1; ERD 26 bảng + DDL/Seed TV2; 8 Migrations + Backend/Frontend TV4; SP/Temporal/Index/Phân quyền TV3; 18 View/4 Function/9 SP TV5 |
| **Kiểm tra Giữa kỳ (85%)** | 16/12 – 22/12/2026 | **22h00 Thứ Ba 22/12/2026** *(Kiểm tra với GV: 23/12)* | Cập nhật cuốn chiếu trên nhánh Đợt 2 & rà soát tích hợp | Hoàn thiện kiểm thử ràng buộc (TV2), 6 Trigger & kiểm thử (TV3), đồng bộ 6 API View/SP (TV4), Test View/Function & đối chiếu báo cáo (TV5) |
| **Chặng 2 (100%)** | 23/12 – 26/12/2026 | **22h00 Thứ Bảy 26/12/2026** *(Trước ngày 27/12/2026)* | PR Đợt 2 ghi `Closes #<số_issue>` → chuyển **`Done (100%)`** | Sửa theo góp ý GV sau 23/12; chốt 5 file SQL cá nhân, `RUN_ALL_DATABASE.sql`, Báo cáo Word & Slide cuối kỳ |

---

## 📊 Tóm tắt phân công, Tỷ lệ % đóng góp & Hạn PR từng thành viên (Tổng = 100%)

| Mã TV | Thành viên | Vai trò chính | Tỷ lệ % | Hạn PR Chặng 1 – 70% (`Part of #...`) | Hạn PR Chặng 2 – 100% (`Closes #...`) |
| :---: | :--- | :--- | :---: | :--- | :--- |
| **TV1** | **Hường** *(Nhóm trưởng)* | Phân tích nghiệp vụ (BR01–BR10), Điều phối, SQL UAT & Tổng hợp | **25%** | Đã khởi tạo `main` (12/12) & chốt duyệt **22h00 T3 15/12** | Rà soát **85%** (**22/12**); duyệt PR & chốt **100%** (**22h00 T7 26/12**) |
| **TV3** | **Huy** | Lập trình CSDL nâng cao (SP, Transaction/Locking, 6 Trigger, Temporal, Index, Phân quyền) | **22%** | **12h00 Trưa Thứ Ba 15/12/2026** | **12h00 Trưa Thứ Bảy 26/12/2026** *(Xong Trigger/Test trước 22/12)* |
| **TV4** | **Hiếu** | Backend Spring Boot, Frontend Next.js & 8 Migrations mở rộng (`001..008`) | **20%** | **21h00 Thứ Hai 14/12/2026** | **20h00 Thứ Sáu 25/12/2026** *(Xong đồng bộ API trước 22/12)* |
| **TV2** | **Phương Linh** | Thiết kế CSDL (ERD 26 bảng chuẩn hóa, 3NF, DDL, Seed Data, Test Constraints) | **17%** | **21h00 Chủ Nhật 13/12/2026** | **12h00 Thứ Sáu 25/12/2026** *(Xong Test Constraints trước 22/12)* |
| **TV5** | **Lan Hương** | SQL Báo cáo/Tra cứu (18 View, 4 Function, 9 SP kiểm soát BR02/BR03 & Test) | **16%** | **17h00 Chiều Thứ Ba 15/12/2026** | **17h00 Chiều Thứ Bảy 26/12/2026** *(Xong Test & đối chiếu trước 22/12)* |

---

## 🗂️ Cấu trúc thư mục chuẩn của dự án

```text
QuanLyBanHangDaChiNhanh/
├── README.md                              # Tổng quan dự án, lộ trình 2 cột mốc (70% & 100%) & mốc kiểm tra giữa kỳ 85% (23/12)
├── TIEN_DO_DU_AN.md                       # Theo dõi chi tiết tiến độ 15/12, 22/12 & 26/12/2026
├── .gitignore                             # Chặn _raw_members/, node_modules/, .next/, target/, .DS_Store
├── docs/
│   ├── BANG_PHAN_CONG_VA_DANH_GIA.md      # Bảng phân công & đánh giá tỷ lệ % đóng góp (100%)
│   ├── TV1_Huong_NghiepVu/                # 4 tài liệu phân tích nghiệp vụ, BR & đặc tả (TV1)
│   ├── TV2_Linh_ThietKeCSDL/              # 4 tài liệu thiết kế 3NF & mô tả bảng (TV2 - PR)
│   └── erd/                               # Sơ đồ ERD chuẩn hóa 26 bảng (TV2 - PR)
├── database/
│   ├── RUN_ALL_DATABASE.sql               # Script Master triển khai 1 lần toàn bộ CSDL (TV1 chốt)
│   ├── 01_schema/                         # DDL chuẩn 24 bảng (TV2) & 8 Migrations 001..008 (TV4)
│   ├── 02_seed_data/                      # Dữ liệu mẫu chuẩn (TV2)
│   └── 03_programmability/                # SP, Function, View, 6 Trigger, Phân quyền & Kiểm thử (TV1/TV2/TV3/TV5)
└── src/
    ├── backend/                           # Java Spring Boot 4.2 (REST API + SQL Server — TV4)
    └── frontend/                          # Next.js 16 + React + TypeScript (20 màn hình — TV4)
```
---

## 🚀 Hướng dẫn triển khai nhanh (sau khi Merge đầy đủ vào `main`)

### 1. Triển khai CSDL SQL Server (1 lệnh duy nhất)
```bash
cd database
sqlcmd -S localhost,1433 -U sa -P "<MAT_KHAU_SA>" -C -I -b -i RUN_ALL_DATABASE.sql
```

### 2. Khởi chạy Backend (Spring Boot — cổng `8080`)
```bash
cd src/backend
DB_USERNAME=sa DB_PASSWORD="<MAT_KHAU_SA>" ./mvnw spring-boot:run
```

### 3. Khởi chạy Frontend (Next.js — cổng `3000`)
```bash
cd src/frontend
npm ci
npm run dev
```

### 4. Tài khoản đăng nhập mẫu (Mật khẩu chung: `hash_pass_123`)
- **Admin (`VT01`)**: `admin_vana`
- **Quản lý chi nhánh (`VT02`)**: `ql_thib` (CN01), `ql_vanh` (CN02), `ql_tdh` (CN03)
- **Nhân viên bán hàng (`VT03`)**: `bh_vanc` (CN01), `bh_thik` (CN02)
- **Nhân viên kho (`VT04`)**: `kho_vane` (Tổng kho K00), `kho_vand` (K01), `kho_dinhq` (K02), `kho_tdh` (K03)
