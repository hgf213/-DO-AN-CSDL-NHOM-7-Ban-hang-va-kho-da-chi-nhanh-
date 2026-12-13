# Hệ thống Quản lý Bán hàng và Kho Đa Chi Nhánh (`QuanLyBanHangDaChiNhanh`)

Đồ án môn Cơ sở dữ liệu — Nhóm 7.

## 1. Thành viên nhóm (5 thành viên)
Xem bảng phân công chi tiết tại [`TASKS.md`](TASKS.md).

| STT | Họ và tên | Vai trò |
| :-: | :--- | :--- |
| 1 | Bùi Thị Thu Hường *(Nhóm trưởng)* | Kiến trúc hệ thống, Phân tích nghiệp vụ (UC/BR01–BR10), Script tổng hợp `RUN_ALL_DATABASE.sql`, Kiểm thử UAT & Báo cáo |
| 2 | Ngô Văn Huy *(Nhóm phó)* | Lập trình CSDL nâng cao (Stored Procedures giao dịch, Đồng thời, 6 Trigger, Temporal Table, Index & Phân quyền 4 vai trò) |
| 3 | Lê Phương Linh | Thiết kế CSDL (Mô hình ERD 26 bảng, chuẩn hóa 3NF, DDL, Seed Data & Kiểm thử ràng buộc toàn vẹn) |
| 4 | Trần Trọng Hiếu | Phát triển ứng dụng Full-stack (Backend REST API Spring Boot, Frontend Next.js 20 màn hình & 8 Migrations `001..008`) |
| 5 | Nguyễn Lan Hương | Lập trình truy vấn & báo cáo (18 View, 4 Function, 9 SP báo cáo & Kiểm thử đối chiếu dữ liệu) |

## 2. Công nghệ & Phiên bản sử dụng

| Thành phần | Công nghệ / Thư viện | Phiên bản | Vai trò |
| :--- | :--- | :---: | :--- |
| Hệ QTCSDL chính | Microsoft SQL Server | `2022` | Lưu trữ dữ liệu chuẩn 3NF (26 bảng), ràng buộc toàn vẹn, View, Function, SP, Trigger & Temporal Table |
| Ngôn ngữ & Backend | Java + Spring Boot (`springdoc-openapi`, `mssql-jdbc`) | `Java 17` · `Spring Boot 4.2.0` (`springdoc 3.2.1`) | REST API, bảo mật Spring Security (BCrypt/CSRF), kiểm soát phân quyền và gọi trực tiếp View/Stored Procedure |
| Migration & Khởi tạo | SQL Scripts (`RUN_ALL_DATABASE.sql` & `001..008`) | `SQLCMD` | Quản lý phiên bản DDL, dữ liệu mẫu và kịch bản triển khai đồng bộ 1 lần |
| Frontend Web | Next.js + React + TypeScript | `Next.js 16.4.6` · `React 19.3.0` · `TypeScript 5` | Giao diện nghiệp vụ theo 4 vai trò (`VT01` Admin, `VT02` Quản lý CN, `VT03` NV Bán hàng, `VT04` NV Kho) |
| UI & Styling | Tailwind CSS + Lucide Icons | `Tailwind CSS 4.3.3` · `lucide-react 1.89.0` | Giao diện responsive cho các phân hệ bán hàng POS, kho và báo cáo |
| Hạ tầng & Triển khai | Docker / Docker Compose | `mcr.microsoft.com/mssql/server:2022-latest` | Khởi chạy container SQL Server `mssql:1433` phục vụ phát triển và kiểm thử đồng bộ |

## 3. Cách chạy nhanh hệ thống (≤ 5 lệnh)
Yêu cầu: Đã cài Docker Desktop (container SQL Server `mssql` chạy ở cổng `1433`), JDK 17+, Node.js 20+ và `sqlcmd`. *(Nếu triển khai kèm `docker-compose.yml` trong môi trường riêng, có thể khởi chạy nhanh qua `docker compose up -d --build`)*.

```bash
# 1. Sao chép kho mã nguồn
git clone https://github.com/hgf213/-DO-AN-CSDL-NHOM-7-Ban-hang-va-kho-da-chi-nhanh-.git
cd -DO-AN-CSDL-NHOM-7-Ban-hang-va-kho-da-chi-nhanh-

# 2. Khởi tạo toàn bộ CSDL SQL Server (26 bảng, Seed, 8 Migrations, SP, View, Function, 6 Trigger, Phân quyền)
sqlcmd -S localhost,1433 -U sa -P "<MAT_KHAU_SA>" -C -I -b -i database/RUN_ALL_DATABASE.sql

# 3. Khởi chạy Backend Spring Boot (cổng 8080)
cd src/backend && DB_USERNAME=sa DB_PASSWORD="<MAT_KHAU_SA>" ./mvnw spring-boot:run

# 4. Mở terminal mới, cài gói và khởi chạy Frontend Next.js (cổng 3000)
cd src/frontend && npm ci && npm run dev
```

Truy cập giao diện tại `http://localhost:3000/login` (Backend REST API tại `http://localhost:8080`). Tài khoản mẫu *(mật khẩu chung `hash_pass_123`)*: `admin_vana` (`VT01`), `ql_thib` (`VT02` – CN01), `bh_vanc` (`VT03` – CN01), `kho_vane` (`VT04` – Tổng kho `K00`).

## 4. Kiến trúc mục tiêu & Trọng tâm kỹ thuật của đề tài
- **Cơ sở dữ liệu SQL Server chuẩn ≥ 3NF (26 bảng):** Thiết kế đầy đủ ràng buộc toàn vẹn (`PK`, `FK`, `UNIQUE`, `CHECK`, `NOT NULL`, `DEFAULT`, Filtered Unique Index `UX_ChiMotTongKho`), tách riêng Tổng kho độc lập (`MaChiNhanh IS NULL`) và Kho chi nhánh, quản lý tồn kho đa trạng thái `(MaKho, MaSP, TrangThaiHang)` (`Hàng bán được` / `Hàng hỏng` / `Chờ kiểm tra` / `Hàng hết hạn`) và lưu vết lịch sử thay đổi giá (`LICH_SU_GIA_BAN`).
- **Xử lý giao dịch & Kiểm soát đồng thời (Concurrency Control):** Các Stored Procedure nghiệp vụ cốt lõi (bán hàng, nhập kho, điều chuyển kho, đổi trả, kiểm kê, hủy hàng) bọc trong `BEGIN TRAN ... COMMIT/ROLLBACK` (hỗ trợ `SAVE TRANSACTION`), sử dụng khóa dòng `WITH (UPDLOCK, HOLDLOCK)` và thứ tự khóa theo `MaSP` chống bán âm kho, chống deadlock và chống xác nhận lặp chứng từ.
- **Tự động hóa, Lịch sử biến động & Phân quyền mức CSDL:** Hệ thống 6 Trigger (`10_Trigger_NghiepVu_TV3_Huy.sql`) tự động đồng bộ tổng tiền, trạng thái kho, cập nhật mốc tồn kho và bảo vệ nhật ký biến động bất biến; 4 Temporal Table (`SAN_PHAM`, `TON_KHO`, `NHAN_VIEN`, `KHUYEN_MAI` → `*_LichSu`) lưu vết lịch sử dữ liệu; 15 Index tối ưu truy vấn và phân quyền Ownership Chaining chặt chẽ theo 4 vai trò (`VT01` Admin, `VT02` Quản lý CN, `VT03` NV Bán hàng, `VT04` NV Kho).
- **Truy vấn thống kê & Tích hợp ứng dụng Web:** Hệ thống 18 View, 4 User-Defined Functions và 9 Stored Procedure báo cáo đa chi nhánh kiểm soát phạm vi `BR02/BR03`, kết nối trực tiếp với tầng REST API Spring Boot (`ThongKeController`) và giao diện Next.js.

## 5. Trạng thái hiện tại & Lộ trình bàn giao qua Pull Request
**Đã hoàn thành ở Mốc 1 — Khởi động & Phân tích nghiệp vụ (13/12/2026)**
- `README.md`, `TASKS.md`, `TIEN_DO_DU_AN.md`, `.gitignore` và tài liệu nghiệp vụ tại `docs/TV1_Huong_NghiepVu/` (4 tác nhân, 27 Use Case, 9 quy trình nghiệp vụ và 10 quy tắc nghiệp vụ `BR01–BR10`).

**Lộ trình bàn giao qua nhánh riêng & Pull Request ở các mốc tiếp theo**
- **Chặng 1 — Mốc 70% (Trước 22h00 Thứ Ba, 15/12/2026):** Hoàn thiện & gộp PR Đợt 1 (`Part of #<số_issue>`) gồm `docs/erd/`, `docs/TV2_Linh_ThietKeCSDL/`, `database/01_schema/` (DDL + 8 Migrations), `database/02_seed_data/`, các SP/Temporal/Index/Phân quyền của Ngô Văn Huy (TV3), View/Function/SP của Nguyễn Lan Hương (TV5) và khung Backend/Frontend của Trần Trọng Hiếu (TV4).
- **Mốc Kiểm tra Giữa kỳ — 85% (16/12 – 23/12/2026):** Đẩy cuốn chiếu kiểm thử ràng buộc, 6 Trigger & kiểm thử đồng thời (`111/111 PASS`), đồng bộ 6 API View/SP và đối chiếu báo cáo Web trước `22h00 Thứ Ba, 22/12/2026` để báo cáo tiến độ với Giảng viên vào `Thứ Tư, 23/12/2026`.
- **Chặng 2 — Mốc 100% (24/12 – 26/12/2026):** Chỉnh sửa theo góp ý Giảng viên, hoàn thiện Báo cáo tổng kết và gộp PR Đợt 2 (`Closes #<số_issue>`) trước `22h00 Thứ Bảy, 26/12/2026` để chốt toàn bộ dự án trước ngày `27/12/2026`.
