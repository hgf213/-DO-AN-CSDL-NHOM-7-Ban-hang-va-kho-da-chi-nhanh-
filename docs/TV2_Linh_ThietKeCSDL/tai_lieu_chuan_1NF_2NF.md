# TÀI LIỆU CHỨNG MINH CHUẨN HÓA CSDL ĐẠT 1NF & 2NF (26 BẢNG)

- **Đề tài:** Hệ thống Quản lý Bán hàng & Kho Đa Chi Nhánh (`QuanLyBanHangDaChiNhanh`) — **Nhóm 7**
- **Học phần:** Đồ án Cơ sở dữ liệu
- **Thành viên phụ trách:** **TV2 – Lê Phương Linh** *(Thiết kế CSDL, ERD 26 bảng, Chuẩn hóa 1NF–2NF–3NF, DDL & Seed Data)*
- **Nguồn mã SQL đối chiếu trực tiếp:**
  - `database/01_schema/01_schema_ddl_TV2_Linh.sql` *(24 bảng cốt lõi)*
  - `database/01_schema/migrations_TV4_Hieu/001..008_*.sql` *(+2 bảng mở rộng `KHACH_HANG`, `LICH_SU_TRANG_THAI_PHIEU_CHUYEN` và các cột audit)*
  - `database/RUN_ALL_DATABASE.sql` *(Kịch bản triển khai tổng hợp 26 bảng)*

---

## 1. Tổng quan về chuẩn hóa & Danh sách 26 bảng trong hệ thống

### 1.1. Mục tiêu của quá trình chuẩn hóa
Chuẩn hóa lược đồ quan hệ trong thiết kế CSDL `QuanLyBanHangDaChiNhanh` nhằm đảm bảo:
- **Loại bỏ dư thừa dữ liệu (Data Redundancy):** Không lưu lặp lại thông tin chi nhánh, kho, sản phẩm, khách hàng hay tên vai trò trên từng dòng chứng từ.
- **Ngăn chặn 3 dị thường dữ liệu (Anomalies):**
  - *Dị thường thêm (Insertion Anomaly):* Có thể thêm mới sản phẩm, khách hàng, danh mục hay nhà cung cấp mà không cần phát sinh hóa đơn/phiếu nhập.
  - *Dị thường sửa (Update Anomaly):* Khi đổi tên sản phẩm, địa chỉ chi nhánh hay tên vai trò chỉ cần cập nhật tại đúng 1 dòng duy nhất, không lo lệch dữ liệu.
  - *Dị thường xóa (Deletion Anomaly):* Xóa một chứng từ nháp không làm mất thông tin danh mục sản phẩm hay kho hàng.
- **Cơ sở vững chắc cho chuẩn 3NF:** Chứng minh rõ lược đồ đạt chuẩn **1NF** và **2NF** trước khi loại bỏ phụ thuộc hàm bắc cầu ở **3NF**.

### 1.2. Danh sách tổng hợp toàn bộ 26 bảng hiện có trong SQL Server

| STT | Tên bảng | Nhóm nghiệp vụ | Khóa chính (PK) & Kiểu dữ liệu | Khóa ngoại (FK) chính |
| :-: | :--- | :--- | :--- | :--- |
| 1 | **`CHI_NHANH`** | Tổ chức & Nhân sự | **`MaChiNhanh`** `VARCHAR(20)` | — |
| 2 | **`VAI_TRO`** | Tổ chức & Nhân sự | **`MaVaiTro`** `VARCHAR(20)` | — |
| 3 | **`KHO`** | Tổ chức & Nhân sự | **`MaKho`** `VARCHAR(20)` | **`MaChiNhanh`** → `CHI_NHANH` *(NULL với Tổng kho)* |
| 4 | **`NHAN_VIEN`** | Tổ chức & Nhân sự | **`MaNV`** `VARCHAR(20)` | **`MaVaiTro`** → `VAI_TRO`, **`MaChiNhanh`** → `CHI_NHANH`, **`MaKho`** → `KHO` |
| 5 | **`TAI_KHOAN`** | Tổ chức & Nhân sự | **`TenDangNhap`** `VARCHAR(50)` | **`MaNV`** *(UNIQUE)* → `NHAN_VIEN` |
| 6 | **`DANH_MUC`** | Sản phẩm, Giá & Đối tác | **`MaDanhMuc`** `VARCHAR(20)` | — |
| 7 | **`SAN_PHAM`** | Sản phẩm, Giá & Đối tác | **`MaSP`** `VARCHAR(20)` | **`MaDanhMuc`** → `DANH_MUC` |
| 8 | **`LICH_SU_GIA_BAN`** | Sản phẩm, Giá & Đối tác | **(`MaSP`, `NgayBatDauApDung`)** `VARCHAR(20), DATETIME2` | **`MaSP`** → `SAN_PHAM` |
| 9 | **`NHA_CUNG_CAP`** | Sản phẩm, Giá & Đối tác | **`MaNCC`** `VARCHAR(20)` | — |
| 10 | **`KHACH_HANG`** *(M001)* | Sản phẩm, Giá & Đối tác | **`MaKH`** `VARCHAR(20)` | — |
| 11 | **`KHUYEN_MAI`** | Sản phẩm, Giá & Đối tác | **`MaKM`** `VARCHAR(20)` | — |
| 12 | **`CHI_TIET_KHUYEN_MAI`** | Sản phẩm, Giá & Đối tác | **(`MaKM`, `MaSP`)** `VARCHAR(20), VARCHAR(20)` | **`MaKM`** → `KHUYEN_MAI`, **`MaSP`** → `SAN_PHAM` |
| 13 | **`TON_KHO`** | Tồn kho & Nhật ký | **(`MaKho`, `MaSP`, `TrangThaiHang`)** `VARCHAR(20), VARCHAR(20), NVARCHAR(50)` | **`MaKho`** → `KHO`, **`MaSP`** → `SAN_PHAM` |
| 14 | **`LICH_SU_BIEN_DONG_TON_KHO`** | Tồn kho & Nhật ký | **`MaBD`** `INT IDENTITY(1,1)` | **`MaKho`** → `KHO`, **`MaSP`** → `SAN_PHAM`, **`NguoiThucHien`** → `NHAN_VIEN` |
| 15 | **`PHIEU_NHAP`** | Nhập hàng NCC | **`MaPN`** `VARCHAR(20)` | **`MaKho`** → `KHO`, **`MaNCC`** → `NHA_CUNG_CAP`, **`NguoiTao/Duyet/Nhan/TuChoi/Huy`** → `NHAN_VIEN` |
| 16 | **`CHI_TIET_PHIEU_NHAP`** | Nhập hàng NCC | **(`MaPN`, `MaSP`)** `VARCHAR(20), VARCHAR(20)` | **`MaPN`** → `PHIEU_NHAP`, **`MaSP`** → `SAN_PHAM` |
| 17 | **`HOA_DON`** | Bán hàng & Đổi trả | **`MaHD`** `VARCHAR(20)` | **`MaChiNhanh`** → `CHI_NHANH`, **`MaNV`** → `NHAN_VIEN`, **`MaKH`** *(M002)* → `KHACH_HANG` |
| 18 | **`CT_HOA_DON`** | Bán hàng & Đổi trả | **(`MaHD`, `MaSP`)** `VARCHAR(20), VARCHAR(20)` | **`MaHD`** → `HOA_DON`, **`MaSP`** → `SAN_PHAM`, **`MaKM`** → `KHUYEN_MAI` |
| 19 | **`PHIEU_TRA_HANG`** | Bán hàng & Đổi trả | **`MaPTH`** `VARCHAR(20)` | **`MaHD`** → `HOA_DON`, **`MaChiNhanh`** → `CHI_NHANH`, **`MaNV/NguoiXacNhan/TuChoi/Huy`** → `NHAN_VIEN` |
| 20 | **`CHI_TIET_PHIEU_TRA_HANG`** | Bán hàng & Đổi trả | **(`MaPTH`, `MaSP`)** `VARCHAR(20), VARCHAR(20)` | **`MaPTH`** → `PHIEU_TRA_HANG`, **`MaSP`**, **`MaSPDoi`** → `SAN_PHAM` |
| 21 | **`HANG_HUY`** | Hủy hàng, Kiểm kê & Chuyển kho | **`MaHH`** `VARCHAR(20)` | **`MaKho`** → `KHO`, **`MaSP`** → `SAN_PHAM`, **`NguoiLap/Duyet/TuChoi/Huy`** → `NHAN_VIEN` |
| 22 | **`PHIEU_KIEM_KE`** | Hủy hàng, Kiểm kê & Chuyển kho | **`MaPKK`** `VARCHAR(20)` | **`MaKho`** → `KHO`, **`NguoiLap/KiemKe/Duyet/TuChoi/Huy`** → `NHAN_VIEN` |
| 23 | **`CHI_TIET_KIEM_KE`** | Hủy hàng, Kiểm kê & Chuyển kho | **(`MaPKK`, `MaSP`, `TrangThaiHang`)** `VARCHAR(20), VARCHAR(20), NVARCHAR(50)` | **`MaPKK`** → `PHIEU_KIEM_KE`, **`MaSP`** → `SAN_PHAM` |
| 24 | **`PHIEU_CHUYEN`** | Hủy hàng, Kiểm kê & Chuyển kho | **`MaPC`** `VARCHAR(20)` | **`KhoGui`**, **`KhoNhan`** → `KHO`, **`NguoiLap/Duyet/Xuat/Nhan/XuLyChenhLech/TuChoi/Huy`** → `NHAN_VIEN` |
| 25 | **`CHI_TIET_PHIEU_CHUYEN`** | Hủy hàng, Kiểm kê & Chuyển kho | **(`MaPC`, `MaSP`)** `VARCHAR(20), VARCHAR(20)` | **`MaPC`** → `PHIEU_CHUYEN`, **`MaSP`** → `SAN_PHAM` |
| 26 | **`LICH_SU_TRANG_THAI_PHIEU_CHUYEN`** *(M008)* | Hủy hàng, Kiểm kê & Chuyển kho | **`MaLSTT`** `BIGINT IDENTITY(1,1)` | **`MaPC`** → `PHIEU_CHUYEN`, **`NguoiThucHien`** → `NHAN_VIEN` |

---

## 2. Đánh giá & Chứng minh đạt Chuẩn 1 (1NF – First Normal Form)

### 2.1. Tiêu chí đạt chuẩn 1NF
Một bảng quan hệ đạt **chuẩn 1NF** khi thỏa mãn đồng thời 3 điều kiện:
1. **Thuộc tính nguyên tử (Atomic):** Mỗi ô dữ liệu tại giao điểm hàng – cột chỉ chứa đúng **một giá trị đơn**, không chứa danh sách ngăn cách bởi dấu phẩy hay cấu trúc lồng nhau.
2. **Không có nhóm thuộc tính lặp (No Repeating Groups):** Không lặp lại các cột cùng bản chất (như `MaSP_1, SoLuong_1, MaSP_2, SoLuong_2...`).
3. **Có khóa chính (Primary Key):** Mỗi bảng có khóa chính xác định duy nhất từng bản ghi (không tồn tại hai dòng trùng nhau hoàn toàn).

### 2.2. Ví dụ minh họa thực tế từ đề tài (Chưa chuẩn 0NF → Đạt 1NF)

#### Ví dụ 1: Tách hóa đơn bán hàng (Header & Detail)
Trên thực tế một hóa đơn bán lẻ tại chi nhánh có thể mua nhiều sản phẩm khác nhau. Nếu lưu gộp vào một bảng duy nhất:

- **Dạng chưa chuẩn (0NF — vi phạm 1NF do thuộc tính đa trị / nhóm lặp):**

| MaHD | MaChiNhanh | MaNV | DanhSachSanPham *(đa trị)* | DanhSachSoLuong *(đa trị)* | TongTien |
| :--- | :--- | :--- | :--- | :--- | --: |
| `HD02` | `CN01` | `NV03` | `SP02, SP05` | `2, 1` | `616000` |

- **Sau khi chuẩn hóa đạt 1NF (tách thành 2 bảng thực tế trong SQL):**
  - Bảng Header **`HOA_DON`** (`PK: MaHD`): lưu thông tin chung của hóa đơn (`MaChiNhanh`, `MaNV`, `MaKH`, `NgayLap`, `NgayThanhToan`, `PhuongThucThanhToan`, `TongTien`, `TrangThai`).
  - Bảng Detail **`CT_HOA_DON`** (`PK: (MaHD, MaSP)`): mỗi dòng lưu duy nhất 1 sản phẩm (`SoLuong`, `DonGia`, `MaKM`, `MucGiamGia`, `GiaBanSauGiam`, `ThanhTien`).

#### Ví dụ 2: Tách phiếu nhập kho & Tách lịch sử trạng thái phiếu chuyển
- Tương tự hóa đơn, một phiếu nhập hàng từ nhà cung cấp gồm nhiều sản phẩm với đơn giá và số lượng kiểm đếm khác nhau → tách thành **`PHIEU_NHAP`** (`PK: MaPN`) và **`CHI_TIET_PHIEU_NHAP`** (`PK: (MaPN, MaSP)`).
- Một phiếu điều chuyển kho đi qua nhiều mốc chuyển trạng thái (`Chờ duyệt` → `Đã duyệt` → `Đang vận chuyển` → `Nhận một phần` → `Đã hoàn tất`). Thay vì ghép chuỗi lịch sử vào một cột văn bản trên **`PHIEU_CHUYEN`**, Migration `008` tách riêng thành bảng **`LICH_SU_TRANG_THAI_PHIEU_CHUYEN`** (`PK: MaLSTT`), mỗi dòng ghi nhận 1 bước chuyển trạng thái nguyên tử (`TrangThaiCu`, `TrangThaiMoi`, `NguoiThucHien`, `ThoiDiem`).

### 2.3. Rà soát toàn bộ 26 bảng đối với tiêu chí 1NF

| Nhóm bảng trong `QuanLyBanHangDaChiNhanh` | Cách đảm bảo 1NF trong mã nguồn SQL thực tế | Kết luận |
| :--- | :--- | :---: |
| **6 cặp bảng chứng từ Header – Detail (12 bảng):**<br>• `HOA_DON` ↔ `CT_HOA_DON`<br>• `PHIEU_NHAP` ↔ `CHI_TIET_PHIEU_NHAP`<br>• `PHIEU_CHUYEN` ↔ `CHI_TIET_PHIEU_CHUYEN`<br>• `PHIEU_TRA_HANG` ↔ `CHI_TIET_PHIEU_TRA_HANG`<br>• `PHIEU_KIEM_KE` ↔ `CHI_TIET_KIEM_KE`<br>• `KHUYEN_MAI` ↔ `CHI_TIET_KHUYEN_MAI` | Tách triệt để nhóm lặp sản phẩm ra bảng chi tiết có khóa tổ hợp `(MaPhieu, MaSP)` (hoặc `(MaPKK, MaSP, TrangThaiHang)`). Mỗi dòng đại diện đúng 1 sản phẩm; mọi cột số lượng/đơn giá đều là giá trị vô hướng (`INT`, `DECIMAL(18,2)`). | **Đạt 1NF** |
| **Bảng tồn kho đa trạng thái & lịch sử (4 bảng):**<br>• `TON_KHO`, `LICH_SU_GIA_BAN`<br>• `LICH_SU_BIEN_DONG_TON_KHO`<br>• `LICH_SU_TRANG_THAI_PHIEU_CHUYEN` | Không nhồi nhiều trạng thái tồn hoặc nhiều mốc giá vào 1 cột. `TON_KHO` tách mỗi trạng thái hàng thành 1 dòng riêng qua `TrangThaiHang` (`CHECK` 4 giá trị đơn); `LICH_SU_GIA_BAN` tách mỗi mốc áp dụng giá thành 1 dòng riêng theo `NgayBatDauApDung`; 2 bảng lịch sử có khóa tự tăng `IDENTITY`. | **Đạt 1NF** |
| **Bảng danh mục, đối tác, tổ chức & hủy hàng (10 bảng):**<br>• `CHI_NHANH`, `VAI_TRO`, `KHO`, `NHAN_VIEN`, `TAI_KHOAN`<br>• `DANH_MUC`, `SAN_PHAM`, `NHA_CUNG_CAP`, `KHACH_HANG`, `HANG_HUY` | Tất cả 10 bảng đều có khóa chính đơn (`PRIMARY KEY`), mọi cột đều lưu giá trị đơn nguyên tử (`VARCHAR`, `NVARCHAR`, `INT`, `DATETIME2`). Không có cột đa trị (ví dụ mỗi nhân viên chỉ có 1 vai trò `MaVaiTro`, mỗi tài khoản gắn 1 nhân viên `MaNV UNIQUE`, mỗi dòng `HANG_HUY` gắn đúng 1 sản phẩm và 1 trạng thái hàng gốc). | **Đạt 1NF** |

> **Kết luận Mục 2:** Toàn bộ **26/26 bảng** trong `QuanLyBanHangDaChiNhanh` đều có khóa chính rõ ràng, không chứa thuộc tính đa trị và không còn nhóm lặp → **Đạt chuẩn 1NF 100%**.

---

## 3. Đánh giá & Chứng minh đạt Chuẩn 2 (2NF – Second Normal Form)

### 3.1. Tiêu chí đạt chuẩn 2NF
Một bảng quan hệ đạt **chuẩn 2NF** khi thỏa mãn 2 điều kiện:
1. Đã đạt chuẩn **1NF**.
2. **Không tồn tại phụ thuộc hàm bộ phận (No Partial Dependency):** Mọi thuộc tính không khóa đều phải **phụ thuộc hàm đầy đủ** vào **toàn bộ** khóa chính (không có thuộc tính không khóa nào chỉ phụ thuộc vào một bộ phận/tập con thực sự của khóa chính).

### 3.2. Nhóm 18 bảng có Khóa chính đơn (1 cột) — Đương nhiên đạt 2NF
Trong 26 bảng của hệ thống, có **18 bảng có khóa chính chỉ gồm đúng 1 thuộc tính**:
- `CHI_NHANH` (`MaChiNhanh`), `VAI_TRO` (`MaVaiTro`), `KHO` (`MaKho`), `NHAN_VIEN` (`MaNV`), `TAI_KHOAN` (`TenDangNhap`), `DANH_MUC` (`MaDanhMuc`), `SAN_PHAM` (`MaSP`), `NHA_CUNG_CAP` (`MaNCC`), `KHACH_HANG` (`MaKH`), `KHUYEN_MAI` (`MaKM`), `PHIEU_NHAP` (`MaPN`), `HOA_DON` (`MaHD`), `PHIEU_TRA_HANG` (`MaPTH`), `HANG_HUY` (`MaHH`), `PHIEU_KIEM_KE` (`MaPKK`), `PHIEU_CHUYEN` (`MaPC`), `LICH_SU_TRANG_THAI_PHIEU_CHUYEN` (`MaLSTT`), `LICH_SU_BIEN_DONG_TON_KHO` (`MaBD`).

**Chứng minh:** Vì khóa chính chỉ có **1 cột** (nên không tồn tại tập con thực sự khác rỗng của khóa chính), bất kỳ thuộc tính không khóa nào phụ thuộc vào khóa chính đều tự động là **phụ thuộc hàm đầy đủ**.
- *Lưu ý thêm với bảng `TAI_KHOAN` và `KHO`:* Bảng `TAI_KHOAN` có thêm khóa dự tuyển `MaNV UNIQUE`, bảng `KHO` có thêm `MaChiNhanh UNIQUE` (với kho chi nhánh) — các khóa dự tuyển này cũng đều là **khóa đơn 1 cột**, nên vẫn tuyệt đối không thể phát sinh phụ thuộc hàm bộ phận.
- Do đó, cả **18/18 bảng khóa chính đơn** đã đạt 1NF đều **đương nhiên đạt chuẩn 2NF**.

### 3.3. Chứng minh chi tiết 8 bảng có Khóa chính tổ hợp (Composite PK)

Đây là **8 bảng trọng tâm** cần kiểm tra chặt chẽ phụ thuộc hàm bộ phận theo đúng DDL thực tế (`01_schema_ddl_TV2_Linh.sql` + Migration `006`):

#### 1. Bảng `LICH_SU_GIA_BAN`
- **Khóa chính tổ hợp (2 cột):** **`(MaSP, NgayBatDauApDung)`**
- **Thuộc tính không khóa:** `GiaCu`, `GiaMoi`
- **Phụ thuộc hàm:**
  - `{MaSP, NgayBatDauApDung} -> {GiaCu, GiaMoi}`
- **Chứng minh không có phụ thuộc bộ phận:**
  - Chỉ biết `MaSP` không xác định được `GiaCu`/`GiaMoi` vì một sản phẩm thay đổi giá nhiều lần theo thời gian.
  - Chỉ biết `NgayBatDauApDung` không xác định được giá vì cùng một ngày có thể điều chỉnh giá cho nhiều sản phẩm khác nhau.
  - Các thuộc tính chỉ phụ thuộc `MaSP` như `TenSP`, `DonViTinh`, `MaDanhMuc` đã được tách giữ ở `SAN_PHAM`. → **Đạt 2NF**.

#### 2. Bảng `TON_KHO`
- **Khóa chính tổ hợp (3 cột):** **`(MaKho, MaSP, TrangThaiHang)`**
- **Thuộc tính không khóa:** `SoLuongTon`, `NgayCapNhat`
- **Phụ thuộc hàm:**
  - `{MaKho, MaSP, TrangThaiHang} -> {SoLuongTon, NgayCapNhat}`
- **Chứng minh không có phụ thuộc bộ phận:**
  - Một sản phẩm `SP01` tại kho `K00` có thể đồng thời có nhiều dòng tồn khác nhau tùy theo `TrangThaiHang` (`Hàng bán được`, `Hàng hỏng`, `Chờ kiểm tra`, `Hàng hết hạn`).
  - Thiếu bất kỳ cột nào trong 3 cột `{MaKho, MaSP, TrangThaiHang}` đều không xác định duy nhất được `SoLuongTon` và `NgayCapNhat`.
  - Thông tin `TenKho`, `DiaChiKho` nằm ở `KHO`; `TenSP`, `DonViTinh` nằm ở `SAN_PHAM`. → **Đạt 2NF**.

#### 3. Bảng `CHI_TIET_KHUYEN_MAI`
- **Khóa chính tổ hợp (2 cột):** **`(MaKM, MaSP)`**
- **Thuộc tính không khóa:** `MucGiam`
- **Phụ thuộc hàm:**
  - `{MaKM, MaSP} -> {MucGiam}`
- **Chứng minh không có phụ thuộc bộ phận:**
  - Cùng một chương trình `MaKM` có thể áp `MucGiam` khác nhau cho từng `MaSP`; ngược lại một `MaSP` có thể tham gia nhiều chương trình `MaKM` khác nhau.
  - Các thuộc tính chỉ phụ thuộc `MaKM` (`TenKM`, `NgayBatDau`, `NgayKetThuc`, `HinhThucGiamGia`) đã giữ ở `KHUYEN_MAI`. → **Đạt 2NF**.

#### 4. Bảng `CHI_TIET_PHIEU_NHAP`
- **Khóa chính tổ hợp (2 cột):** **`(MaPN, MaSP)`**
- **Thuộc tính không khóa:** `SoLuongDuKien`, `SoLuongThucNhan`, `DonGiaNhap`, `SoLuongHangBanDuoc` *(M006)*, `SoLuongHangHong` *(M006)*, `SoLuongChoKiemTra` *(M006)*
- **Phụ thuộc hàm:**
  - `{MaPN, MaSP} -> {SoLuongDuKien, SoLuongThucNhan, DonGiaNhap, SoLuongHangBanDuoc, SoLuongHangHong, SoLuongChoKiemTra}`
- **Chứng minh không có phụ thuộc bộ phận:**
  - Toàn bộ số lượng đặt nhập, số thực nhận, số lượng phân loại theo 3 nhóm chất lượng và đơn giá nhập tại lô đó đều phụ thuộc cụ thể vào **cả phiếu nhập `MaPN` lẫn sản phẩm `MaSP`** (đơn giá nhập có thể thay đổi theo từng lần nhập/NCC).
  - Các thuộc tính chỉ phụ thuộc `MaPN` (`MaKho`, `MaNCC`, `NgayTao`, `NguoiTao`, `TrangThai`) nằm ở `PHIEU_NHAP`; tên SP nằm ở `SAN_PHAM`. → **Đạt 2NF**.

#### 5. Bảng `CT_HOA_DON`
- **Khóa chính tổ hợp (2 cột):** **`(MaHD, MaSP)`**
- **Thuộc tính không khóa:** `SoLuong`, `DonGia`, `MaKM`, `MucGiamGia`, `GiaBanSauGiam`, `ThanhTien`
- **Phụ thuộc hàm:**
  - `{MaHD, MaSP} -> {SoLuong, DonGia, MaKM, MucGiamGia, GiaBanSauGiam, ThanhTien}`
- **Chứng minh không có phụ thuộc bộ phận:**
  - `SoLuong` mua, giá bán sao chụp tại thời điểm xuất hóa đơn (`DonGia`), mã khuyến mãi áp dụng cho dòng hàng đó (`MaKM`), số tiền giảm (`MucGiamGia`), `GiaBanSauGiam` và `ThanhTien` đều gắn với từng sản phẩm cụ thể trên từng hóa đơn cụ thể (cùng một `MaSP` nhưng bán ở hai hóa đơn ở hai thời điểm khác nhau sẽ có `DonGia` và `MaKM` khác nhau).
  - Thông tin chỉ phụ thuộc `MaHD` (`MaChiNhanh`, `MaNV`, `MaKH`, `NgayLap`, `PhuongThucThanhToan`) nằm ở `HOA_DON`. → **Đạt 2NF**.

#### 6. Bảng `CHI_TIET_PHIEU_TRA_HANG`
- **Khóa chính tổ hợp (2 cột):** **`(MaPTH, MaSP)`**
- **Thuộc tính không khóa:** `SoLuongTra`, `LyDoTra`, `TinhTrangHang`, `CachXuLy`, `MaSPDoi`, `SoLuongDoi`
- **Phụ thuộc hàm:**
  - `{MaPTH, MaSP} -> {SoLuongTra, LyDoTra, TinhTrangHang, CachXuLy, MaSPDoi, SoLuongDoi}`
- **Chứng minh không có phụ thuộc bộ phận:**
  - Mỗi dòng ghi nhận cụ thể sản phẩm `MaSP` nào trong phiếu trả `MaPTH` bị trả bao nhiêu, lý do gì, tình trạng hàng ra sao, xử lý theo hình thức nào (`Đổi sản phẩm`, `Nhập lại kho`, `Hủy/Loại bỏ`) và đổi sang `MaSPDoi` với `SoLuongDoi` bao nhiêu. Không cột nào chỉ phụ thuộc riêng `MaPTH` hay riêng `MaSP`.
  - Thông tin chỉ phụ thuộc `MaPTH` (`MaHD`, `MaChiNhanh`, `MaNV`, `NguoiXacNhan`, `NgayTra`, `TrangThai`) đã tách sang `PHIEU_TRA_HANG`. → **Đạt 2NF**.

#### 7. Bảng `CHI_TIET_KIEM_KE`
- **Khóa chính tổ hợp (3 cột):** **`(MaPKK, MaSP, TrangThaiHang)`**
- **Thuộc tính không khóa:** `SoLuongHeThong`, `SoLuongThucTe`, `NguyenNhan`
- **Phụ thuộc hàm:**
  - `{MaPKK, MaSP, TrangThaiHang} -> {SoLuongHeThong, SoLuongThucTe, NguyenNhan}`
- **Chứng minh không có phụ thuộc bộ phận:**
  - Trong cùng một đợt kiểm kê `MaPKK`, một sản phẩm `MaSP` được kiểm đếm tách bạch theo từng `TrangThaiHang` (`Hàng bán được`, `Hàng hỏng`, `Chờ kiểm tra`, `Hàng hết hạn`). Do đó số tồn chụp từ hệ thống (`SoLuongHeThong`), số đếm thực tế (`SoLuongThucTe`) và `NguyenNhan` chênh lệch chỉ xác định duy nhất khi có đủ cả 3 cột khóa.
  - Thông tin `MaKho`, `NgayKiemKe`, `NguoiLap`, `NguoiKiemKe`, `NguoiDuyet` nằm ở `PHIEU_KIEM_KE`. → **Đạt 2NF**.

#### 8. Bảng `CHI_TIET_PHIEU_CHUYEN`
- **Khóa chính tổ hợp (2 cột):** **`(MaPC, MaSP)`**
- **Thuộc tính không khóa:** `SoLuongXuat`, `SoLuongDangVanChuyen`, `SoLuongNhan`, `SoLuongChenhLech`
- **Phụ thuộc hàm:**
  - `{MaPC, MaSP} -> {SoLuongXuat, SoLuongDangVanChuyen, SoLuongNhan, SoLuongChenhLech}`
- **Chứng minh không có phụ thuộc bộ phận:**
  - Số lượng xuất khỏi kho gửi, số đang trên đường vận chuyển, số thực nhận tại kho nhận và số chênh lệch phụ thuộc đồng thời vào cả mã phiếu chuyển `MaPC` và mã sản phẩm `MaSP`.
  - Các thuộc tính chỉ phụ thuộc `MaPC` (`KhoGui`, `KhoNhan`, `TrangThai`, `NgayLap`, `NgayXuat`, `NgayNhan`) nằm ở `PHIEU_CHUYEN`. → **Đạt 2NF**.

---

### 3.4. Hai ví dụ tách bảng điển hình (Vi phạm 2NF → Đạt 2NF)

#### Ví dụ 1: Tách bảng Chi tiết hóa đơn khỏi thông tin Hóa đơn & Sản phẩm
- **Thiết kế ban đầu (Vi phạm 2NF):**
  `HOA_DON_GOP(MaHD, MaSP, NgayLap, MaChiNhanh, MaNV, TenSP, DonViTinh, SoLuong, DonGia, ThanhTien)` với khóa chính tổ hợp **`(MaHD, MaSP)`**.
  - *Phụ thuộc hàm bộ phận gây vi phạm 2NF:*
    - `MaHD -> {NgayLap, MaChiNhanh, MaNV}` *(chỉ phụ thuộc một phần khóa là `MaHD`)*
    - `MaSP -> {TenSP, DonViTinh}` *(chỉ phụ thuộc một phần khóa là `MaSP`)*
  - *Hệ quả:* Lặp lại `TenSP`, `DonViTinh` trên hàng nghìn dòng bán hàng; nếu đổi tên sản phẩm phải sửa toàn bộ lịch sử hóa đơn.
- **Tách thành 3 bảng đạt 2NF (như trong DDL hiện hành):**
  1. **`HOA_DON`** (`PK: MaHD`) — giữ `MaChiNhanh`, `MaNV`, `MaKH`, `NgayLap`, `NgayThanhToan`, `PhuongThucThanhToan`, `TongTien`, `TrangThai`.
  2. **`SAN_PHAM`** (`PK: MaSP`) — giữ `TenSP`, `MaDanhMuc`, `DonViTinh`.
  3. **`CT_HOA_DON`** (`PK: (MaHD, MaSP)`) — chỉ giữ các thuộc tính phụ thuộc đầy đủ vào cặp `(MaHD, MaSP)`: `SoLuong`, `DonGia`, `MaKM`, `MucGiamGia`, `GiaBanSauGiam`, `ThanhTien`.

#### Ví dụ 2: Tách bảng Tồn kho khỏi thông tin Kho & Sản phẩm
- **Thiết kế ban đầu (Vi phạm 2NF):**
  `TON_KHO_GOP(MaKho, MaSP, TrangThaiHang, TenKho, LoaiKho, DiaChiKho, TenSP, DonViTinh, SoLuongTon, NgayCapNhat)` với khóa chính tổ hợp **`(MaKho, MaSP, TrangThaiHang)`**.
  - *Phụ thuộc hàm bộ phận gây vi phạm 2NF:*
    - `MaKho -> {TenKho, LoaiKho, DiaChiKho}` *(chỉ phụ thuộc riêng `MaKho`)*
    - `MaSP -> {TenSP, DonViTinh}` *(chỉ phụ thuộc riêng `MaSP`)*
- **Tách thành 3 bảng đạt 2NF (như trong DDL hiện hành):**
  1. **`KHO`** (`PK: MaKho`) — giữ `TenKho`, `LoaiKho`, `MaChiNhanh`, `DiaChiKho`, `TrangThai`.
  2. **`SAN_PHAM`** (`PK: MaSP`) — giữ `TenSP`, `MaDanhMuc`, `DonViTinh`.
  3. **`TON_KHO`** (`PK: (MaKho, MaSP, TrangThaiHang)`) — chỉ giữ `SoLuongTon`, `NgayCapNhat` phụ thuộc đầy đủ vào đủ 3 thành phần khóa.

---

## 4. Bảng tổng kết nghiệm thu 1NF & 2NF cho toàn bộ 26 bảng

| STT | Tên bảng | Khóa chính (PK) | Đạt 1NF | Đạt 2NF | Ghi chú ngắn |
| :-: | :--- | :--- | :-: | :-: | :--- |
| 1 | **`CHI_NHANH`** | `MaChiNhanh` | ✅ | ✅ | Thuộc tính nguyên tử, khóa chính đơn |
| 2 | **`VAI_TRO`** | `MaVaiTro` | ✅ | ✅ | Thuộc tính nguyên tử, khóa chính đơn |
| 3 | **`KHO`** | `MaKho` | ✅ | ✅ | Khóa đơn (`MaChiNhanh` UNIQUE với kho CN) |
| 4 | **`NHAN_VIEN`** | `MaNV` | ✅ | ✅ | Thuộc tính nguyên tử, khóa chính đơn |
| 5 | **`TAI_KHOAN`** | `TenDangNhap` | ✅ | ✅ | Khóa đơn (`MaNV` là khóa dự tuyển đơn) |
| 6 | **`DANH_MUC`** | `MaDanhMuc` | ✅ | ✅ | Thuộc tính nguyên tử, khóa chính đơn |
| 7 | **`SAN_PHAM`** | `MaSP` | ✅ | ✅ | Thuộc tính nguyên tử, khóa chính đơn |
| 8 | **`LICH_SU_GIA_BAN`** | `(MaSP, NgayBatDauApDung)` | ✅ | ✅ | Khóa tổ hợp 2 cột; `GiaCu`, `GiaMoi` phụ thuộc đầy đủ |
| 9 | **`NHA_CUNG_CAP`** | `MaNCC` | ✅ | ✅ | Thuộc tính nguyên tử, khóa chính đơn |
| 10 | **`KHACH_HANG`** | `MaKH` | ✅ | ✅ | Bảng mở rộng (M001), khóa chính đơn |
| 11 | **`KHUYEN_MAI`** | `MaKM` | ✅ | ✅ | Header chương trình KM, khóa chính đơn |
| 12 | **`CHI_TIET_KHUYEN_MAI`** | `(MaKM, MaSP)` | ✅ | ✅ | Khóa tổ hợp 2 cột; `MucGiam` phụ thuộc đầy đủ |
| 13 | **`TON_KHO`** | `(MaKho, MaSP, TrangThaiHang)` | ✅ | ✅ | Khóa tổ hợp 3 cột; `SoLuongTon`, `NgayCapNhat` phụ thuộc đầy đủ |
| 14 | **`LICH_SU_BIEN_DONG_TON_KHO`** | `MaBD` *(IDENTITY)* | ✅ | ✅ | Nhật ký từng bút toán nguyên tử, khóa đơn |
| 15 | **`PHIEU_NHAP`** | `MaPN` | ✅ | ✅ | Header phiếu nhập, khóa chính đơn |
| 16 | **`CHI_TIET_PHIEU_NHAP`** | `(MaPN, MaSP)` | ✅ | ✅ | Khóa tổ hợp 2 cột; SL & `DonGiaNhap` phụ thuộc đầy đủ |
| 17 | **`HOA_DON`** | `MaHD` | ✅ | ✅ | Header hóa đơn bán lẻ, khóa chính đơn |
| 18 | **`CT_HOA_DON`** | `(MaHD, MaSP)` | ✅ | ✅ | Khóa tổ hợp 2 cột; SL, giá snapshot & `ThanhTien` phụ thuộc đầy đủ |
| 19 | **`PHIEU_TRA_HANG`** | `MaPTH` | ✅ | ✅ | Header phiếu đổi/trả, khóa chính đơn |
| 20 | **`CHI_TIET_PHIEU_TRA_HANG`** | `(MaPTH, MaSP)` | ✅ | ✅ | Khóa tổ hợp 2 cột; thông tin trả/đổi phụ thuộc đầy đủ |
| 21 | **`HANG_HUY`** | `MaHH` | ✅ | ✅ | Mỗi phiếu hủy 1 dòng SP nguyên tử, khóa đơn |
| 22 | **`PHIEU_KIEM_KE`** | `MaPKK` | ✅ | ✅ | Header đợt kiểm kê, khóa chính đơn |
| 23 | **`CHI_TIET_KIEM_KE`** | `(MaPKK, MaSP, TrangThaiHang)` | ✅ | ✅ | Khóa tổ hợp 3 cột; SL hệ thống/thực tế phụ thuộc đầy đủ |
| 24 | **`PHIEU_CHUYEN`** | `MaPC` | ✅ | ✅ | Header phiếu chuyển kho, khóa chính đơn |
| 25 | **`CHI_TIET_PHIEU_CHUYEN`** | `(MaPC, MaSP)` | ✅ | ✅ | Khóa tổ hợp 2 cột; SL xuất/vận chuyển/nhận phụ thuộc đầy đủ |
| 26 | **`LICH_SU_TRANG_THAI_PHIEU_CHUYEN`** | `MaLSTT` *(IDENTITY)* | ✅ | ✅ | Bảng lịch sử mở rộng (M008), khóa đơn |

---

## 5. Liên kết tiếp nối sang tài liệu Chuẩn hóa 3NF & Bộ tài liệu TV2

Sau khi chứng minh toàn bộ **26/26 bảng** đạt chuẩn **1NF** (nguyên tử, không nhóm lặp) và **2NF** (không còn phụ thuộc hàm bộ phận trên cả 18 bảng khóa đơn và 8 bảng khóa tổ hợp), bước loại bỏ **phụ thuộc hàm bắc cầu** để hoàn thiện **chuẩn 3NF** (cùng giải trình 4 điểm phi chuẩn hóa có kiểm soát bằng `CHECK` & Trigger) được trình bày liên hoàn tại:

- **Tài liệu chứng minh Chuẩn hóa 3NF (26 bảng):** [`tai_lieu_chuan_3NF.md`](./tai_lieu_chuan_3NF.md) *(bản Word: [`tai_lieu_chuan_3NF.docx`](./tai_lieu_chuan_3NF.docx))*
- **Từ điển dữ liệu chi tiết 26 bảng:** [`tai_lieu_mo_ta.md`](./tai_lieu_mo_ta.md)
- **Phân tích toàn vẹn & kết quả test 10/10 ràng buộc:** [`phan_tich_va_danh_gia.md`](./phan_tich_va_danh_gia.md)
- **Tóm tắt cấu trúc & hướng dẫn bàn giao CSDL:** [`tom_tat.md`](./tom_tat.md)
