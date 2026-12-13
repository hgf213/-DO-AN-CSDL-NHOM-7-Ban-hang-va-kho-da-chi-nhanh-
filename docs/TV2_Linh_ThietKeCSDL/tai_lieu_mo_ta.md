# Tài Liệu Mô Tả Cơ Sở Dữ Liệu: `QuanLyBanHangDaChiNhanh`

Tài liệu này mô tả chi tiết cấu trúc 24 bảng, các ràng buộc toàn vẹn (`PRIMARY KEY`, `FOREIGN KEY`, `CHECK`, `UNIQUE`, `DEFAULT`), chỉ mục (`INDEX`) và `TRIGGER` trong hệ thống **Quản Lý Bán Hàng Đa Chi Nhánh**.

---

## 1. Phân Hệ Tổ Chức & Nhân Sự

### 1.1. `CHI_NHANH`
Lưu trữ thông tin các chi nhánh bán hàng.

| Tên cột | Kiểu dữ liệu | Ràng buộc | Mô tả |
| :--- | :--- | :--- | :--- |
| `MaChiNhanh` | `VARCHAR(20)` | `PRIMARY KEY` | Mã định danh chi nhánh |
| `TenChiNhanh` | `NVARCHAR(200)` | `NOT NULL` | Tên chi nhánh |
| `DiaChi` | `NVARCHAR(500)` | `NULL` | Địa chỉ chi nhánh |
| `TrangThai` | `NVARCHAR(50)` | `DEFAULT N'Đang hoạt động'` | Trạng thái hoạt động của chi nhánh |

---

### 1.2. `VAI_TRO`
Danh mục vai trò/chức vụ của nhân viên trong hệ thống.

| Tên cột | Kiểu dữ liệu | Ràng buộc | Mô tả |
| :--- | :--- | :--- | :--- |
| `MaVaiTro` | `VARCHAR(20)` | `PRIMARY KEY` | Mã vai trò (`VT01`: Admin, `VT02`: Quản lý chi nhánh, `VT03`: NV bán hàng, `VT04`: NV kho) |
| `TenVaiTro` | `NVARCHAR(100)` | `NOT NULL` | Tên vai trò |

---

### 1.3. `KHO`
Lưu trữ thông tin Tổng kho và các Kho chi nhánh.

| Tên cột | Kiểu dữ liệu | Ràng buộc | Mô tả |
| :--- | :--- | :--- | :--- |
| `MaKho` | `VARCHAR(20)` | `PRIMARY KEY` | Mã định danh kho |
| `TenKho` | `NVARCHAR(200)` | `NOT NULL` | Tên kho |
| `LoaiKho` | `NVARCHAR(50)` | `NOT NULL`, `CHECK` | Chỉ nhận `N'Tổng kho'` hoặc `N'Kho chi nhánh'` |
| `MaChiNhanh` | `VARCHAR(20)` | `UNIQUE NULL`, `FK` -> `CHI_NHANH(MaChiNhanh)` | Mã chi nhánh sở hữu kho (mỗi chi nhánh tối đa 1 kho) |
| `DiaChiKho` | `NVARCHAR(500)` | `NULL` | Địa chỉ kho |
| `TrangThai` | `NVARCHAR(50)` | `DEFAULT N'Đang hoạt động'` | Trạng thái hoạt động của kho |

> [!NOTE]
> - **Ràng buộc `CHK_Logic_LoaiKho`**: Nếu là `N'Tổng kho'` thì `MaChiNhanh` phải `NULL`; nếu là `N'Kho chi nhánh'` thì `MaChiNhanh` phải `NOT NULL`.
> - **Chỉ mục `UX_ChiMotTongKho`**: Unique Filtered Index trên `KHO(LoaiKho) WHERE LoaiKho = N'Tổng kho'` đảm bảo toàn hệ thống chỉ có duy nhất 1 Tổng kho.

---

### 1.4. `NHAN_VIEN`
Lưu trữ thông tin nhân viên và phạm vi công tác theo vai trò.

| Tên cột | Kiểu dữ liệu | Ràng buộc | Mô tả |
| :--- | :--- | :--- | :--- |
| `MaNV` | `VARCHAR(20)` | `PRIMARY KEY` | Mã nhân viên |
| `HoTen` | `NVARCHAR(100)` | `NOT NULL` | Họ và tên nhân viên |
| `MaVaiTro` | `VARCHAR(20)` | `NOT NULL`, `FK` -> `VAI_TRO(MaVaiTro)` | Mã vai trò |
| `MaChiNhanh` | `VARCHAR(20)` | `NULL`, `FK` -> `CHI_NHANH(MaChiNhanh)` | Chi nhánh làm việc (áp dụng cho `VT02`, `VT03`) |
| `MaKho` | `VARCHAR(20)` | `NULL`, `FK` -> `KHO(MaKho)` | Kho làm việc (áp dụng cho `VT04`) |

> [!NOTE]
> **Ràng buộc `CHK_NhanVien_VaiTro_Phieu`**:
> - `VT01` (Admin): `MaChiNhanh IS NULL` và `MaKho IS NULL`.
> - `VT02` (QL Chi nhánh) & `VT03` (NV Bán hàng): `MaChiNhanh IS NOT NULL` và `MaKho IS NULL`.
> - `VT04` (NV Kho): `MaChiNhanh IS NULL` và `MaKho IS NOT NULL`.

---

### 1.5. `TAI_KHOAN`
Quản lý tài khoản đăng nhập của nhân viên.

| Tên cột | Kiểu dữ liệu | Ràng buộc | Mô tả |
| :--- | :--- | :--- | :--- |
| `TenDangNhap` | `VARCHAR(50)` | `PRIMARY KEY` | Tên đăng nhập |
| `MatKhau` | `VARCHAR(255)` | `NOT NULL` | Mật khẩu (đã băm/hash) |
| `MaNV` | `VARCHAR(20)` | `UNIQUE NOT NULL`, `FK` -> `NHAN_VIEN(MaNV)` | Nhân viên sở hữu tài khoản (1-1) |
| `TrangThaiHoatDong` | `NVARCHAR(50)` | `DEFAULT N'Đang hoạt động'` | Trạng thái tài khoản |
| `SoLanDangNhapSai` | `INT` | `DEFAULT 0` | Số lần nhập sai mật khẩu |
| `SoLanSaiSauMoKhoa` | `INT` | `DEFAULT 0` | Số lần nhập sai sau khi được mở khóa |
| `ThoiDiemKhoa` | `DATETIME2` | `NULL` | Thời điểm tài khoản bị khóa |

---

## 2. Phân Hệ Sản Phẩm, Giá & Khuyến Mãi

### 2.1. `DANH_MUC`
Danh mục phân loại sản phẩm.

| Tên cột | Kiểu dữ liệu | Ràng buộc | Mô tả |
| :--- | :--- | :--- | :--- |
| `MaDanhMuc` | `VARCHAR(20)` | `PRIMARY KEY` | Mã danh mục |
| `TenDanhMuc` | `NVARCHAR(200)` | `NOT NULL` | Tên danh mục |

---

### 2.2. `SAN_PHAM`
Thông tin sản phẩm kinh doanh.

| Tên cột | Kiểu dữ liệu | Ràng buộc | Mô tả |
| :--- | :--- | :--- | :--- |
| `MaSP` | `VARCHAR(20)` | `PRIMARY KEY` | Mã sản phẩm |
| `TenSP` | `NVARCHAR(255)` | `NOT NULL` | Tên sản phẩm |
| `MaDanhMuc` | `VARCHAR(20)` | `NOT NULL`, `FK` -> `DANH_MUC(MaDanhMuc)` | Mã danh mục |
| `DonViTinh` | `NVARCHAR(50)` | `NULL` | Đơn vị tính (Cái, Sợi, Hộp, Bộ...) |

---

### 2.3. `LICH_SU_GIA_BAN`
Lưu lịch sử thay đổi giá bán của từng sản phẩm theo thời gian.

| Tên cột | Kiểu dữ liệu | Ràng buộc | Mô tả |
| :--- | :--- | :--- | :--- |
| `MaSP` | `VARCHAR(20)` | `PRIMARY KEY`, `NOT NULL`, `FK` -> `SAN_PHAM(MaSP)` | Mã sản phẩm |
| `NgayBatDauApDung` | `DATETIME2` | `PRIMARY KEY`, `NOT NULL` | Thời điểm bắt đầu áp dụng giá mới |
| `GiaCu` | `DECIMAL(18,2)` | `NOT NULL` | Giá bán trước đó |
| `GiaMoi` | `DECIMAL(18,2)` | `NOT NULL` | Giá bán mới áp dụng |

---

### 2.4. `KHUYEN_MAI`
Thông tin các chương trình khuyến mãi.

| Tên cột | Kiểu dữ liệu | Ràng buộc | Mô tả |
| :--- | :--- | :--- | :--- |
| `MaKM` | `VARCHAR(20)` | `PRIMARY KEY` | Mã khuyến mãi |
| `TenKM` | `NVARCHAR(255)` | `NOT NULL` | Tên chương trình khuyến mãi |
| `NgayBatDau` | `DATETIME` | `NOT NULL` | Ngày bắt đầu |
| `NgayKetThuc` | `DATETIME` | `NOT NULL` | Ngày kết thúc |
| `HinhThucGiamGia` | `NVARCHAR(50)` | `NOT NULL`, `CHECK` | Chỉ nhận `N'Phần trăm'` hoặc `N'Tiền mặt'` |

> [!NOTE]
> **Ràng buộc `CHK_KhuyenMai_Ngay`**: `NgayKetThuc > NgayBatDau`.

---

### 2.5. `CHI_TIET_KHUYEN_MAI`
Chi tiết mức giảm giá áp dụng cho từng sản phẩm trong chương trình khuyến mãi.

| Tên cột | Kiểu dữ liệu | Ràng buộc | Mô tả |
| :--- | :--- | :--- | :--- |
| `MaKM` | `VARCHAR(20)` | `PRIMARY KEY`, `NOT NULL`, `FK` -> `KHUYEN_MAI(MaKM)` | Mã khuyến mãi |
| `MaSP` | `VARCHAR(20)` | `PRIMARY KEY`, `NOT NULL`, `FK` -> `SAN_PHAM(MaSP)` | Mã sản phẩm |
| `MucGiam` | `DECIMAL(18,2)` | `NOT NULL`, `CHECK (MucGiam > 0)` | Mức giảm (% hoặc số tiền) |

> [!IMPORTANT]
> **Trigger `TRG_Check_MucGiam`** (`AFTER INSERT, UPDATE`):
> - Nếu `HinhThucGiamGia = N'Phần trăm'` thì `MucGiam` không được vượt quá `100`.
> - Nếu `HinhThucGiamGia = N'Tiền mặt'` thì `MucGiam` không được vượt quá giá bán (`GiaMoi`) của sản phẩm tại thời điểm bắt đầu khuyến mãi.

---

## 3. Phân Hệ Kho & Tồn Kho

### 3.1. `TON_KHO`
Theo dõi số lượng tồn kho của từng sản phẩm tại từng kho theo trạng thái hàng.

| Tên cột | Kiểu dữ liệu | Ràng buộc | Mô tả |
| :--- | :--- | :--- | :--- |
| `MaKho` | `VARCHAR(20)` | `PRIMARY KEY`, `NOT NULL`, `FK` -> `KHO(MaKho)` | Mã kho |
| `MaSP` | `VARCHAR(20)` | `PRIMARY KEY`, `NOT NULL`, `FK` -> `SAN_PHAM(MaSP)` | Mã sản phẩm |
| `TrangThaiHang` | `NVARCHAR(50)` | `PRIMARY KEY`, `NOT NULL`, `CHECK` | `N'Hàng hỏng'`, `N'Hàng bán được'`, `N'Chờ kiểm tra'`, `N'Hàng hết hạn'` |
| `SoLuongTon` | `INT` | `NOT NULL`, `DEFAULT 0`, `CHECK (SoLuongTon >= 0)` | Số lượng tồn hiện tại |
| `NgayCapNhat` | `DATETIME` | `DEFAULT GETDATE()` | Thời điểm cập nhật gần nhất |

---

### 3.2. `LICH_SU_BIEN_DONG_TON_KHO`
Nhật ký ghi nhận mọi biến động tăng/giảm tồn kho kèm chứng từ tham chiếu.

| Tên cột | Kiểu dữ liệu | Ràng buộc | Mô tả |
| :--- | :--- | :--- | :--- |
| `MaBD` | `INT` | `IDENTITY(1,1)`, `PRIMARY KEY` | Mã biến động tự tăng |
| `MaKho` | `VARCHAR(20)` | `NOT NULL`, `FK` -> `KHO(MaKho)` | Mã kho phát sinh |
| `MaSP` | `VARCHAR(20)` | `NOT NULL`, `FK` -> `SAN_PHAM(MaSP)` | Mã sản phẩm |
| `LoaiNghiepVu` | `NVARCHAR(100)` | `NOT NULL` | Loại nghiệp vụ (Nhập hàng, Bán hàng, Trả hàng, Hủy hàng, Xuất/Nhận chuyển kho...) |
| `SoLuongTruoc` | `INT` | `NOT NULL` | Số lượng tồn trước biến động |
| `SoLuongThayDoi` | `INT` | `NOT NULL` | Số lượng thay đổi (dương hoặc âm) |
| `SoLuongSau` | `INT` | `NOT NULL` | Số lượng tồn sau biến động |
| `TrangThaiHang` | `NVARCHAR(50)` | `NOT NULL` | Trạng thái hàng bị tác động |
| `MaChungTu` | `VARCHAR(20)` | `NOT NULL` | Mã chứng từ liên quan (`PN`, `HD`, `PTH`, `HH`, `PC`...) |
| `ThoiGian` | `DATETIME` | `DEFAULT GETDATE()` | Thời gian ghi nhận |
| `NguoiThucHien` | `VARCHAR(20)` | `NOT NULL`, `FK` -> `NHAN_VIEN(MaNV)` | Nhân viên thực hiện |

---

## 4. Phân Hệ Nhập Hàng

### 4.1. `NHA_CUNG_CAP`
Danh mục nhà cung cấp hàng hóa.

| Tên cột | Kiểu dữ liệu | Ràng buộc | Mô tả |
| :--- | :--- | :--- | :--- |
| `MaNCC` | `VARCHAR(20)` | `PRIMARY KEY` | Mã nhà cung cấp |
| `TenNCC` | `NVARCHAR(255)` | `NOT NULL` | Tên nhà cung cấp |
| `SoDienThoai` | `VARCHAR(20)` | `NULL` | Số điện thoại liên hệ |
| `DiaChi` | `NVARCHAR(500)` | `NULL` | Địa chỉ nhà cung cấp |

---

### 4.2. `PHIEU_NHAP`
Thông tin phiếu nhập hàng từ nhà cung cấp vào kho.

| Tên cột | Kiểu dữ liệu | Ràng buộc | Mô tả |
| :--- | :--- | :--- | :--- |
| `MaPN` | `VARCHAR(20)` | `PRIMARY KEY` | Mã phiếu nhập |
| `MaKho` | `VARCHAR(20)` | `NOT NULL`, `FK` -> `KHO(MaKho)` | Kho nhập hàng |
| `MaNCC` | `VARCHAR(20)` | `NOT NULL`, `FK` -> `NHA_CUNG_CAP(MaNCC)` | Nhà cung cấp |
| `NgayTao` | `DATETIME` | `DEFAULT GETDATE()` | Ngày tạo phiếu |
| `NguoiTao` | `VARCHAR(20)` | `NOT NULL`, `FK` -> `NHAN_VIEN(MaNV)` | Nhân viên tạo phiếu |
| `NguoiDuyet` | `VARCHAR(20)` | `NULL`, `FK` -> `NHAN_VIEN(MaNV)` | Nhân viên duyệt phiếu |
| `TrangThai` | `NVARCHAR(50)` | `DEFAULT N'Chờ xác nhận'`, `CHECK` | `N'Chờ xác nhận'`, `N'Đã xác nhận'`, `N'Đã hủy'` |
| `TongTien` | `DECIMAL(18,2)` | `DEFAULT 0` | Tổng giá trị phiếu nhập |

---

### 4.3. `CHI_TIET_PHIEU_NHAP`
Chi tiết từng sản phẩm trong phiếu nhập.

| Tên cột | Kiểu dữ liệu | Ràng buộc | Mô tả |
| :--- | :--- | :--- | :--- |
| `MaPN` | `VARCHAR(20)` | `PRIMARY KEY`, `NOT NULL`, `FK` -> `PHIEU_NHAP(MaPN)` | Mã phiếu nhập |
| `MaSP` | `VARCHAR(20)` | `PRIMARY KEY`, `NOT NULL`, `FK` -> `SAN_PHAM(MaSP)` | Mã sản phẩm |
| `SoLuongDuKien` | `INT` | `NOT NULL`, `CHECK (SoLuongDuKien > 0)` | Số lượng dự kiến nhập |
| `SoLuongThucNhan` | `INT` | `NULL`, `CHECK (SoLuongThucNhan >= 0)` | Số lượng thực tế nhận được |
| `DonGiaNhap` | `DECIMAL(18,2)` | `NOT NULL`, `CHECK (DonGiaNhap > 0)` | Đơn giá nhập |

---

## 5. Phân Hệ Bán Hàng & Trả Hàng

### 5.1. `HOA_DON`
Lưu thông tin hóa đơn bán hàng tại chi nhánh.

| Tên cột | Kiểu dữ liệu | Ràng buộc | Mô tả |
| :--- | :--- | :--- | :--- |
| `MaHD` | `VARCHAR(20)` | `PRIMARY KEY` | Mã hóa đơn |
| `MaChiNhanh` | `VARCHAR(20)` | `NOT NULL`, `FK` -> `CHI_NHANH(MaChiNhanh)` | Chi nhánh lập hóa đơn |
| `MaNV` | `VARCHAR(20)` | `NOT NULL`, `FK` -> `NHAN_VIEN(MaNV)` | Nhân viên bán hàng |
| `NgayLap` | `DATETIME` | `DEFAULT GETDATE()` | Thời điểm lập hóa đơn |
| `PhuongThucThanhToan` | `NVARCHAR(50)` | `NOT NULL`, `CHECK` | `N'Tiền mặt'` hoặc `N'Chuyển khoản thủ công'` |
| `TongTien` | `DECIMAL(18,2)` | `NOT NULL` | Tổng tiền thanh toán |
| `TrangThai` | `NVARCHAR(50)` | `NOT NULL`, `DEFAULT N'Đã thanh toán'`, `CHECK` | Chỉ nhận `N'Đã thanh toán'` |

---

### 5.2. `CT_HOA_DON`
Chi tiết các sản phẩm trong hóa đơn bán hàng.

| Tên cột | Kiểu dữ liệu | Ràng buộc | Mô tả |
| :--- | :--- | :--- | :--- |
| `MaHD` | `VARCHAR(20)` | `PRIMARY KEY`, `NOT NULL`, `FK` -> `HOA_DON(MaHD)` | Mã hóa đơn |
| `MaSP` | `VARCHAR(20)` | `PRIMARY KEY`, `NOT NULL`, `FK` -> `SAN_PHAM(MaSP)` | Mã sản phẩm |
| `SoLuong` | `INT` | `NOT NULL`, `CHECK (SoLuong > 0)` | Số lượng bán |
| `DonGia` | `DECIMAL(18,2)` | `NOT NULL` | Đơn giá gốc tại thời điểm bán |
| `MaKM` | `VARCHAR(20)` | `NULL`, `FK` -> `KHUYEN_MAI(MaKM)` | Mã khuyến mãi áp dụng (nếu có) |
| `MucGiamGia` | `DECIMAL(18,2)` | `DEFAULT 0` | Số tiền được giảm trên đơn vị sản phẩm |
| `GiaBanSauGiam` | `DECIMAL(18,2)` | `NOT NULL`, `CHECK (GiaBanSauGiam >= 0)` | Đơn giá sau khi trừ khuyến mãi |
| `ThanhTien` | `DECIMAL(18,2)` | `NOT NULL` | Thành tiền của dòng sản phẩm |

---

### 5.3. `PHIEU_TRA_HANG`
Quản lý yêu cầu trả/đổi hàng từ hóa đơn đã mua.

| Tên cột | Kiểu dữ liệu | Ràng buộc | Mô tả |
| :--- | :--- | :--- | :--- |
| `MaPTH` | `VARCHAR(20)` | `PRIMARY KEY` | Mã phiếu trả hàng |
| `MaHD` | `VARCHAR(20)` | `NOT NULL`, `FK` -> `HOA_DON(MaHD)` | Hóa đơn gốc |
| `MaChiNhanh` | `VARCHAR(20)` | `NOT NULL`, `FK` -> `CHI_NHANH(MaChiNhanh)` | Chi nhánh tiếp nhận trả hàng |
| `MaNV` | `VARCHAR(20)` | `NOT NULL`, `FK` -> `NHAN_VIEN(MaNV)` | Nhân viên lập phiếu |
| `NguoiXacNhan` | `VARCHAR(20)` | `NULL`, `FK` -> `NHAN_VIEN(MaNV)` | Người xác nhận phiếu |
| `NgayTra` | `DATETIME` | `DEFAULT GETDATE()` | Ngày lập phiếu trả |
| `TrangThai` | `NVARCHAR(50)` | `DEFAULT N'Chờ xác nhận'`, `CHECK` | `N'Chờ xác nhận'`, `N'Đã xác nhận'`, `N'Từ chối'` |

---

### 5.4. `CHI_TIET_PHIEU_TRA_HANG`
Chi tiết sản phẩm trả và thông tin đổi sản phẩm tương ứng.

| Tên cột | Kiểu dữ liệu | Ràng buộc | Mô tả |
| :--- | :--- | :--- | :--- |
| `MaPTH` | `VARCHAR(20)` | `PRIMARY KEY`, `NOT NULL`, `FK` -> `PHIEU_TRA_HANG(MaPTH)` | Mã phiếu trả hàng |
| `MaSP` | `VARCHAR(20)` | `PRIMARY KEY`, `NOT NULL`, `FK` -> `SAN_PHAM(MaSP)` | Mã sản phẩm trả lại |
| `SoLuongTra` | `INT` | `NOT NULL`, `CHECK (SoLuongTra > 0)` | Số lượng trả |
| `LyDoTra` | `NVARCHAR(500)` | `NULL` | Lý do trả hàng |
| `TinhTrangHang` | `NVARCHAR(100)` | `CHECK` | `N'Hàng bán được'`, `N'Hàng hỏng'`, `N'Chờ kiểm tra'`, `N'Hàng hết hạn'` |
| `CachXuLy` | `NVARCHAR(100)` | `CHECK (CachXuLy <> N'Hoàn tiền')` | Hình thức xử lý (không hỗ trợ hoàn tiền) |
| `MaSPDoi` | `VARCHAR(20)` | `NULL`, `FK` -> `SAN_PHAM(MaSP)` | Mã sản phẩm đổi mới |
| `SoLuongDoi` | `INT` | `NULL`, `CHECK (SoLuongDoi IS NULL OR SoLuongDoi > 0)` | Số lượng sản phẩm đổi |

> [!IMPORTANT]
> - **Ràng buộc `CHK_CTPTH_DoiHang`**: Nếu `CachXuLy = N'Đổi sản phẩm'` thì bắt buộc phải có `MaSPDoi` và `SoLuongDoi > 0`; ngược lại cả hai phải `NULL`.
> - **Trigger `TRG_Check_SanPhamDoi_CungDanhMuc`**: Đảm bảo sản phẩm đổi (`MaSPDoi`) phải thuộc cùng danh mục (`MaDanhMuc`) với sản phẩm trả (`MaSP`).

---

## 6. Phân Hệ Chuyển Kho, Kiểm Kê & Hủy Hàng

### 6.1. `PHIEU_CHUYEN`
Quản lý phiếu điều chuyển hàng hóa giữa các kho.

| Tên cột | Kiểu dữ liệu | Ràng buộc | Mô tả |
| :--- | :--- | :--- | :--- |
| `MaPC` | `VARCHAR(20)` | `PRIMARY KEY` | Mã phiếu chuyển |
| `KhoGui` | `VARCHAR(20)` | `NOT NULL`, `FK` -> `KHO(MaKho)` | Kho xuất hàng |
| `KhoNhan` | `VARCHAR(20)` | `NOT NULL`, `FK` -> `KHO(MaKho)` | Kho nhận hàng |
| `NguoiLap` | `VARCHAR(20)` | `NOT NULL`, `FK` -> `NHAN_VIEN(MaNV)` | Người lập phiếu |
| `NguoiDuyet` | `VARCHAR(20)` | `NULL`, `FK` -> `NHAN_VIEN(MaNV)` | Người duyệt phiếu |
| `NguoiXuat` | `VARCHAR(20)` | `NULL`, `FK` -> `NHAN_VIEN(MaNV)` | Người xuất kho |
| `NguoiNhan` | `VARCHAR(20)` | `NULL`, `FK` -> `NHAN_VIEN(MaNV)` | Người nhận kho |
| `TrangThai` | `NVARCHAR(50)` | `DEFAULT N'Chờ duyệt'`, `CHECK` | `N'Chờ duyệt'`, `N'Đã duyệt'`, `N'Đang vận chuyển'`, `N'Đã hoàn tất'`, `N'Chờ xử lý chênh lệch'`, `N'Từ chối'`, `N'Đã hủy'` |
| `NgayLap` | `DATETIME` | `DEFAULT GETDATE()` | Ngày lập phiếu |
| `NgayDuyet` | `DATETIME2` | `NULL` | Thời điểm duyệt |
| `NgayXuat` | `DATETIME2` | `NULL` | Thời điểm xuất kho |
| `NgayNhan` | `DATETIME2` | `NULL` | Thời điểm nhận hàng |

> [!IMPORTANT]
> - **Ràng buộc `CHK_KhoGui_KhoNhan`**: `KhoGui <> KhoNhan`.
> - **Trigger `TRG_Check_TuyenChuyenKho`**: Chỉ cho phép chuyển từ **Tổng kho → Kho chi nhánh** hoặc **Kho chi nhánh → Kho chi nhánh**. Chặn luồng Tổng kho → Tổng kho và Kho chi nhánh → Tổng kho.

---

### 6.2. `CHI_TIET_PHIEU_CHUYEN`
Chi tiết số lượng xuất, đang vận chuyển, thực nhận và chênh lệch của từng sản phẩm trong phiếu chuyển.

| Tên cột | Kiểu dữ liệu | Ràng buộc | Mô tả |
| :--- | :--- | :--- | :--- |
| `MaPC` | `VARCHAR(20)` | `PRIMARY KEY`, `NOT NULL`, `FK` -> `PHIEU_CHUYEN(MaPC)` | Mã phiếu chuyển |
| `MaSP` | `VARCHAR(20)` | `PRIMARY KEY`, `NOT NULL`, `FK` -> `SAN_PHAM(MaSP)` | Mã sản phẩm |
| `SoLuongXuat` | `INT` | `NOT NULL`, `CHECK (SoLuongXuat > 0)` | Số lượng xuất từ kho gửi |
| `SoLuongDangVanChuyen` | `INT` | `NULL`, `CHECK (>= 0)` | Số lượng đang trên đường vận chuyển |
| `SoLuongNhan` | `INT` | `NULL`, `CHECK (>= 0)` | Số lượng thực tế kho nhận xác nhận |
| `SoLuongChenhLech` | `INT` | `NULL`, `CHECK (>= 0)` | Số lượng chênh lệch (nếu có) |

---

### 6.3. `PHIEU_KIEM_KE`
Quản lý đợt kiểm kê tồn kho tại một kho cụ thể.

| Tên cột | Kiểu dữ liệu | Ràng buộc | Mô tả |
| :--- | :--- | :--- | :--- |
| `MaPKK` | `VARCHAR(20)` | `PRIMARY KEY` | Mã phiếu kiểm kê |
| `MaKho` | `VARCHAR(20)` | `NOT NULL`, `FK` -> `KHO(MaKho)` | Kho được kiểm kê |
| `NgayKiemKe` | `DATETIME` | `DEFAULT GETDATE()` | Thời điểm kiểm kê |
| `NguoiKiemKe` | `VARCHAR(20)` | `NULL`, `FK` -> `NHAN_VIEN(MaNV)` | Nhân viên thực hiện kiểm kê |
| `NguoiDuyet` | `VARCHAR(20)` | `NULL`, `FK` -> `NHAN_VIEN(MaNV)` | Người phê duyệt kết quả |
| `TrangThai` | `NVARCHAR(50)` | `DEFAULT N'Đang kiểm kê'`, `CHECK` | `N'Đang kiểm kê'`, `N'Chờ phê duyệt'`, `N'Đã phê duyệt'`, `N'Từ chối'` |

---

### 6.4. `CHI_TIET_KIEM_KE`
So sánh số lượng hệ thống và số lượng thực tế khi kiểm kê.

| Tên cột | Kiểu dữ liệu | Ràng buộc | Mô tả |
| :--- | :--- | :--- | :--- |
| `MaPKK` | `VARCHAR(20)` | `PRIMARY KEY`, `NOT NULL`, `FK` -> `PHIEU_KIEM_KE(MaPKK)` | Mã phiếu kiểm kê |
| `MaSP` | `VARCHAR(20)` | `PRIMARY KEY`, `NOT NULL`, `FK` -> `SAN_PHAM(MaSP)` | Mã sản phẩm |
| `TrangThaiHang` | `NVARCHAR(50)` | `PRIMARY KEY`, `NOT NULL`, `CHECK` | `N'Hàng bán được'`, `N'Hàng hỏng'`, `N'Chờ kiểm tra'`, `N'Hàng hết hạn'` |
| `SoLuongHeThong` | `INT` | `NOT NULL` | Số lượng ghi nhận trên hệ thống |
| `SoLuongThucTe` | `INT` | `NULL` | Số lượng đếm thực tế |
| `NguyenNhan` | `NVARCHAR(500)` | `NULL` | Nguyên nhân chênh lệch (nếu có) |

---

### 6.5. `HANG_HUY`
Quản lý phiếu đề xuất và phê duyệt hủy hàng hỏng / hàng hết hạn.

| Tên cột | Kiểu dữ liệu | Ràng buộc | Mô tả |
| :--- | :--- | :--- | :--- |
| `MaHH` | `VARCHAR(20)` | `PRIMARY KEY` | Mã phiếu hủy hàng |
| `MaKho` | `VARCHAR(20)` | `NOT NULL`, `FK` -> `KHO(MaKho)` | Kho có hàng cần hủy |
| `MaSP` | `VARCHAR(20)` | `NOT NULL`, `FK` -> `SAN_PHAM(MaSP)` | Mã sản phẩm |
| `TrangThaiHangGoc` | `NVARCHAR(50)` | `NOT NULL`, `CHECK` | `N'Hàng hỏng'` hoặc `N'Hàng hết hạn'` |
| `SoLuong` | `INT` | `NOT NULL`, `CHECK (SoLuong > 0)` | Số lượng hủy |
| `LyDo` | `NVARCHAR(500)` | `NULL` | Lý do hủy hàng |
| `NgayHuy` | `DATETIME` | `DEFAULT GETDATE()` | Ngày lập phiếu hủy |
| `NguoiLap` | `VARCHAR(20)` | `NOT NULL`, `FK` -> `NHAN_VIEN(MaNV)` | Nhân viên lập phiếu |
| `NguoiDuyet` | `VARCHAR(20)` | `NULL`, `FK` -> `NHAN_VIEN(MaNV)` | Người duyệt phiếu |
| `TrangThai` | `NVARCHAR(50)` | `DEFAULT N'Chờ duyệt'`, `CHECK` | `N'Chờ duyệt'`, `N'Đã duyệt'`, `N'Đã hủy'` |
