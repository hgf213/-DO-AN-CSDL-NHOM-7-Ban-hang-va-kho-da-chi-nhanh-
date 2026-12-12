# ĐỒ ÁN CƠ SỞ DỮ LIỆU — NHÓM 7: HỆ THỐNG QUẢN LÝ BÁN HÀNG & KHO ĐA CHI NHÁNH

> **Mục tiêu mốc kiểm tra tiến độ**: Hoàn thành tối thiểu **70% khối lượng trước 22h00 Thứ Ba (15/12/2026)** để báo cáo tiến độ với Giảng viên vào **Sáng Thứ Tư (16/12/2026)**.
> **Trạng thái hiện tại**: **✅ Đạt ~75% khối lượng** — Toàn bộ CSDL (26 bảng + 4 Temporal + 6 Trigger + 55 SP + 25 View + 20 Function), Backend Spring Boot và Frontend Next.js đã được chuẩn hóa, tích hợp và kiểm thử thực tế **0 lỗi**.
> 👉 Xem chi tiết đầy đủ tại: [**TIEN_DO_DU_AN.md**](./TIEN_DO_DU_AN.md)

---

## 📊 Tóm tắt phân công & Tiến độ thành viên (Tổng = 100%)

| Mã TV | Thành viên | Vai trò chính | Tỷ lệ % | Trạng thái mốc 70% (15/12/2026) |
| :---: | :--- | :--- | :---: | :--- |
| **TV1** | **Hường** *(Nhóm trưởng)* | Phân tích nghiệp vụ (BR01–BR10), Điều phối, SQL UAT & Tổng hợp | **25%** | ✅ Hoàn thành (~80%) — 4 tài liệu `.docx`, `TV1_Huong_NghiepVu_Va_TongHop.sql` (8/8 BR PASS) |
| **TV3** | **Huy** | Lập trình CSDL nâng cao (SP, Transaction/Locking, Trigger, Temporal, Index, Phân quyền) | **22%** | ✅ Hoàn thành (~85%) — 11 file `*_TV3_Huy.sql` (6 Trigger mới), `08_KiemThu` **111/111 PASS** |
| **TV4** | **Hiếu** | Backend Spring Boot, Frontend Next.js & 8 Migrations mở rộng (`001..008`) | **20%** | ✅ Hoàn thành (~85%) — Backend (23 unit test PASS + gọi 6 View/SP), Frontend 20/20 trang PASS |
| **TV2** | **Phương Linh** | Thiết kế CSDL (ERD 26 bảng chuẩn hóa, 3NF, DDL, Seed Data, Test Constraints) | **17%** | ✅ Hoàn thành (~85%) — ERD 26 bảng mới, DDL + Seed chuẩn, `03_test_constraints` **10/10 PASS** |
| **TV5** | **Lan Hương** | SQL Báo cáo/Tra cứu (18 View, 4 Function, 9 SP kiểm soát BR02/BR03) | **16%** | ✅ Hoàn thành (~75%) — 4 file `*_TV5_LanHuong.sql` (bản chuẩn `VW_SanPhamBanChay`), test **0 lỗi** |

- **Đã hoàn thành (~75%)**: Phân tích nghiệp vụ & BR; ERD chuẩn hóa 26 bảng; Schema DDL + Seed + 8 Migrations; 46 SP TV3 + 6 Trigger + Temporal + 15 Index + Phân quyền 5 Role; 18 View + 4 Function + 9 SP TV5; Master script `RUN_ALL_DATABASE.sql` (0 lỗi); Backend Spring Boot tích hợp 6 API gọi trực tiếp View/SP + Frontend Next.js 20 màn hình chạy thực tế.
- **Đang hoàn thiện (~25% sau báo cáo 16/12)**: Báo cáo Word tổng hợp bản nộp cuối kỳ, Slide thuyết trình, script runner bước 2 cho kiểm thử đồng thời (`09`), bộ Test Case Excel & ảnh chụp kiểm thử giao diện.

---

## 🗂️ Cấu trúc thư mục dự án

```text
QuanLyBanHangDaChiNhanh/
├── README.md                              # Tổng quan dự án & bảng tiến độ nhóm
├── TIEN_DO_DU_AN.md                       # Theo dõi chi tiết mốc 70% & danh sách hạng mục
├── docs/
│   ├── BANG_PHAN_CONG_VA_DANH_GIA.md      # Bảng phân công & đánh giá tỷ lệ % đóng góp (100%)
│   ├── BANG_PHAN_CONG_VA_DANH_GIA.html    # Bản HTML xem trực tiếp trên trình duyệt
│   ├── erd/
│   │   ├── ERD_26_Bang_ChuanHoa.png       # Sơ đồ ERD 26 bảng chuẩn hóa mới nhất
│   │   ├── ERD_26_Bang_ChuanHoa.svg
│   │   └── ERD_26_Bang_ChuanHoa.html      # ERD tương tác (zoom + từ điển 26 bảng)
│   ├── TV1_Huong_NghiepVu/                # 4 tài liệu nghiệp vụ, BR & đặc tả (TV1)
│   └── TV2_Linh_ThietKeCSDL/              # 4 tài liệu thiết kế 3NF & mô tả bảng (TV2)
├── database/
│   ├── RUN_ALL_DATABASE.sql               # Script Master triển khai 1 lần toàn bộ CSDL (0 lỗi)
│   ├── 01_schema/
│   │   ├── 01_schema_ddl_TV2_Linh.sql     # DDL chuẩn 24 bảng 3NF (TV2)
│   │   └── migrations_TV4_Hieu/           # 8 file migration mở rộng 001..008 (TV4)
│   ├── 02_seed_data/
│   │   └── 02_seed_data_TV2_Linh.sql      # Dữ liệu mẫu chuẩn (10 NV/TK, HD01..HD08)
│   └── 03_programmability/                # Toàn bộ SP, Function, View, Trigger, Phân quyền & Test
│       ├── TV1_Huong_NghiepVu_Va_TongHop.sql
│       ├── 03_test_constraints_TV2_Linh.sql
│       ├── 01..10_*_TV3_Huy.sql
│       └── view/function/StoredProcedure/test_TV5_LanHuong.sql
└── src/
    ├── backend/                           # Java Spring Boot 4.2 (REST API + SQL Server)
    └── frontend/                          # Next.js 16 + React + TypeScript (20 màn hình)
```

---

## 🚀 Hướng dẫn triển khai nhanh

### 1. Triển khai CSDL SQL Server (1 lệnh duy nhất)
Chạy từ thư mục `database/` bằng `sqlcmd` (hoặc SSMS bật chế độ SQLCMD Mode):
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
