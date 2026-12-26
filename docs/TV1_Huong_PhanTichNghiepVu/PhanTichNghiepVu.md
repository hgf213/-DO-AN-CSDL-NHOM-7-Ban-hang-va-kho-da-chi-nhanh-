# PHÂN TÍCH NGHIỆP VỤ VÀ QUY TẮC NGHIỆP VỤ HỆ THỐNG

- **Đề tài:** Xây dựng Hệ thống Quản lý Bán hàng và Kho Đa Chi Nhánh (`QuanLyBanHangDaChiNhanh`)
- **Học phần:** Đồ án Cơ sở dữ liệu — **Nhóm 7**
- **Hệ QTCSDL & Nền tảng:** Microsoft SQL Server 2022 · Java 17 / Spring Boot 4.2 · Next.js 16 / TypeScript
- **Quy mô CSDL đồng bộ:** 26 bảng thực thể chuẩn 3NF (65 khóa ngoại) · 6 Trigger · 4 Temporal Table · 15 Index · 25 View · 20 Function · 55 Stored Procedure · 5 Database Role/Login

---

## MỤC LỤC TỔNG QUAN

1. **I. Định hướng và Phạm vi hệ thống**
2. **II. Phân tích các đối tượng sử dụng hệ thống (4 vai trò)**
3. **III. Xác định chức năng, Ma trận phân quyền và Phạm vi dữ liệu**
4. **IV. Sơ đồ phân rã chức năng hệ thống (BFD)**
5. **V. Danh sách Use Case (26 UC) và Đặc tả chi tiết**
6. **VI. Mô tả chi tiết 9 Quy trình nghiệp vụ và Báo cáo đầu ra**
7. **VII. Phân tích và Xác định 10 Quy tắc nghiệp vụ (`BR01 – BR10`)**
8. **VIII. Tổng hợp ảnh hưởng đến Thiết kế CSDL (26 bảng 3NF), Trigger, Đồng thời & Yêu cầu kỹ thuật**
9. **Kết luận**

---

## I. ĐỊNH HƯỚNG VÀ PHẠM VI HỆ THỐNG

### 1. Mô hình hoạt động của hệ thống

Hệ thống Quản lý Bán hàng và Kho Đa Chi Nhánh (`QuanLyBanHangDaChiNhanh`) được xây dựng nhằm hỗ trợ doanh nghiệp bán lẻ chuỗi quản lý tập trung toàn bộ hoạt động kinh doanh, tồn kho, nhân sự, giá bán, khuyến mãi và doanh thu trên nhiều chi nhánh.

Hệ thống tổ chức theo mô hình **01 Tổng kho trung tâm độc lập** kết hợp **nhiều Chi nhánh bán hàng**, trong đó mỗi chi nhánh gắn trực tiếp 1–1 với **01 Kho chi nhánh riêng**:

- **Tổng kho (`K00`):** Là kho độc lập (`LoaiKho = N'Tổng kho'`, `MaChiNhanh IS NULL`), không trực thuộc bất kỳ chi nhánh bán lẻ nào. Tổng kho có nhiệm vụ nhập hàng tập trung từ nhà cung cấp và điều phối hàng xuống các kho chi nhánh thông qua nghiệp vụ chuyển kho. Toàn hệ thống chỉ cho phép tồn tại **duy nhất 01 Tổng kho**.
- **Kho chi nhánh (`K01..K07`, `KCN08`):** Mỗi chi nhánh (`CN01..CN08`) gắn duy nhất 01 kho chi nhánh (`LoaiKho = N'Kho chi nhánh'`, `MaChiNhanh NOT NULL`) phục vụ bán lẻ tại quầy, đổi/trả hàng, kiểm kê và nhận/chuyển hàng giữa các chi nhánh.
- **Quản lý tồn kho đa trạng thái:** Số lượng hàng hóa không lưu trên bảng sản phẩm (`SAN_PHAM`) mà được quản lý tách biệt trong bảng `TON_KHO` theo từng `(MaKho, MaSP, TrangThaiHang)` với **4 trạng thái hàng**: `Hàng bán được`, `Hàng hỏng`, `Chờ kiểm tra`, `Hàng hết hạn`. Chỉ riêng nhóm `Hàng bán được` mới được tính là tồn khả dụng để bán hoặc xuất chuyển kho.
- **Kiến trúc một CSDL tập trung:** Toàn bộ chi nhánh và kho dùng chung 01 cơ sở dữ liệu `QuanLyBanHangDaChiNhanh` trên SQL Server 2022; dữ liệu giữa các đơn vị được phân tách logic thông qua `MaChiNhanh`, `MaKho` và kiểm soát chặt bằng phân quyền 2 lớp (Database Role + Stored Procedure/Backend).

### 2. Phạm vi nghiệp vụ hệ thống

| STT | Nhóm nghiệp vụ | Phạm vi quản lý trong hệ thống |
| :-: | :--- | :--- |
| 1 | **Tài khoản và phân quyền** | Đăng nhập (khóa 2 giai đoạn 5 lần/24h và 3 lần sau mở khóa), đăng xuất, tạo/khóa/mở khóa/đặt lại mật khẩu tài khoản, phân quyền 4 vai trò. |
| 2 | **Chi nhánh** | Quản lý danh sách chi nhánh (`CHI_NHANH`), thông tin địa chỉ và trạng thái hoạt động (tự động đồng bộ trạng thái kho chi nhánh). |
| 3 | **Nhân viên** | Quản lý hồ sơ nhân sự (`NHAN_VIEN`), phân công chức vụ và đơn vị làm việc (chi nhánh hoặc kho theo đúng quy định từng vai trò). |
| 4 | **Kho hàng** | Quản lý Tổng kho và các kho chi nhánh (`KHO`), thông tin địa chỉ và trạng thái hoạt động. |
| 5 | **Danh mục & Sản phẩm** | Quản lý danh mục hàng hóa (`DANH_MUC`), thông tin sản phẩm (`SAN_PHAM`) dùng chung tập trung toàn hệ thống và tra cứu tồn khả dụng. |
| 6 | **Giá bán** | Quản lý giá bán hiện hành và lưu vết toàn bộ lịch sử điều chỉnh giá theo thời điểm áp dụng (`LICH_SU_GIA_BAN`). |
| 7 | **Khuyến mãi** | Quản lý chương trình khuyến mãi (`KHUYEN_MAI`), mức giảm (`Phần trăm` hoặc `Tiền mặt`) theo từng sản phẩm (`CHI_TIET_KHUYEN_MAI`) và tự động chọn mức giảm tối ưu khi bán. |
| 8 | **Nhà cung cấp & Khách hàng** | Quản lý danh sách nhà cung cấp (`NHA_CUNG_CAP`, kèm trạng thái hoạt động) và hồ sơ khách hàng (`KHACH_HANG`) gắn với hóa đơn bán lẻ. |
| 9 | **Nhập hàng** | Lập phiếu nhập (`PHIEU_NHAP`), kiểm đếm số lượng thực nhận kèm phân loại 3 nhóm chất lượng hàng về và phê duyệt cập nhật tồn kho. |
| 10 | **Bán hàng (POS)** | Tra cứu sản phẩm/giá/khuyến mãi, lập hóa đơn (`HOA_DON`, `CT_HOA_DON`), tính tiền, ghi nhận thanh toán (`Tiền mặt` / `Chuyển khoản thủ công`) và trừ tồn nguyên tử. |
| 11 | **Đổi / Trả hàng** | Tiếp nhận yêu cầu đổi/trả trong thời hạn 3 ngày từ hóa đơn gốc, phân loại tình trạng hàng trả và xử lý theo 3 hình thức (`Đổi sản phẩm`, `Nhập lại kho`, `Hủy/Loại bỏ`). |
| 12 | **Chuyển kho liên chi nhánh** | Lập phiếu chuyển (`PHIEU_CHUYEN`), phê duyệt, xuất kho gửi (theo dõi hàng đang vận chuyển), nhận hàng nhiều đợt, xử lý chênh lệch và lưu lịch sử chuyển trạng thái (`LICH_SU_TRANG_THAI_PHIEU_CHUYEN`). |
| 13 | **Kiểm kê & Điều chỉnh tồn** | Mở đợt kiểm kê (`PHIEU_KIEM_KE`), chụp tồn hệ thống, tạm dừng biến động kho trong lúc kiểm kê, nhập số đếm thực tế kèm nguyên nhân và phê duyệt điều chỉnh tồn. |
| 14 | **Hủy hàng** | Lập phiếu đề xuất tiêu hủy hàng `Hàng hỏng` hoặc `Hàng hết hạn` (`HANG_HUY`), phê duyệt và trừ khỏi tồn kho tương ứng. |
| 15 | **Thống kê & Báo cáo** | Báo cáo doanh thu, Top sản phẩm bán chạy, báo cáo nhập hàng, tồn kho đa trạng thái & cảnh báo tồn, báo cáo Nhập – Xuất – Tồn, kiểm kê, đổi/trả, chuyển kho và nhật ký biến động bất biến (`LICH_SU_BIEN_DONG_TON_KHO`). |

### 3. Các nghiệp vụ nằm ngoài phạm vi hệ thống

Để tập trung chiều sâu vào thiết kế CSDL chuẩn 3NF, ràng buộc toàn vẹn, giao dịch đồng thời và phân quyền, phiên bản hiện tại chủ động **không triển khai** các nghiệp vụ sau:

- Quản lý kế toán tổng hợp, công nợ phải thu/phải trả và lập báo cáo thuế.
- Quản lý chấm công, tính lương và thưởng nhân viên.
- Quản lý đơn vị giao nhận, vận tải bên thứ ba (3PL).
- Tích hợp trực tiếp cổng thanh toán trực tuyến hoặc đối soát tự động với ngân hàng (hệ thống ghi nhận phương thức `Tiền mặt` hoặc `Chuyển khoản thủ công`).
- Quản lý quy trình sản xuất, lắp ráp hoặc gia công sản phẩm.
- Quản lý nhiều kho vật lý trực thuộc cùng một chi nhánh (mô hình thống nhất mỗi chi nhánh có đúng 01 kho riêng).
- Bộ quy tắc điều kiện đổi/trả định tính theo cảm quan sản phẩm (hệ thống kiểm tra tự động các điều kiện định lượng: hóa đơn gốc hợp lệ, đúng chi nhánh mua, trong thời hạn 3 ngày, không vượt số lượng đã mua còn lại và đủ tồn hàng đổi).

---

## II. PHÂN TÍCH CÁC ĐỐI TƯỢNG SỬ DỤNG HỆ THỐNG

Hệ thống có **04 nhóm người dùng chính** lưu trong bảng `VAI_TRO`, phân tách rõ theo vai trò quản trị, điều hành chi nhánh, bán hàng tại quầy và tác nghiệp kho.

### 1. Quản trị viên — Admin (`VT01` · `role_Admin`)
- **Vai trò & Phạm vi:** Quản trị và kiểm soát toàn bộ hệ thống; trực tiếp quản lý và phê duyệt nghiệp vụ của **Tổng kho (`K00`)**. Không gắn chi nhánh hay kho cố định (`MaChiNhanh IS NULL`, `MaKho IS NULL`).
- **Chức năng chính:**
  - Đăng nhập, đăng xuất hệ thống.
  - Quản lý danh sách chi nhánh (`CHI_NHANH`) và thông tin kho (`KHO` — cả Tổng kho và kho chi nhánh).
  - Quản lý tài khoản người dùng toàn hệ thống (`TAI_KHOAN`): tạo tài khoản, khóa/mở khóa, ngừng hoạt động, đặt lại mật khẩu (không được tự khóa/ngừng tài khoản của chính mình).
  - Quản lý danh sách nhân viên toàn hệ thống (`NHAN_VIEN`), bao gồm điều chuyển chức vụ và đơn vị công tác.
  - Quản lý tập trung dữ liệu dùng chung: danh mục (`DANH_MUC`), sản phẩm (`SAN_PHAM`), lịch sử giá bán (`LICH_SU_GIA_BAN`), chương trình khuyến mãi (`KHUYEN_MAI`), nhà cung cấp (`NHA_CUNG_CAP`).
  - Phê duyệt hoặc từ chối/hủy phiếu nhập hàng, tạo và phê duyệt đợt kiểm kê, phê duyệt phiếu hủy hàng tại **Tổng kho (`K00`)**.
  - Phê duyệt, từ chối và xử lý chênh lệch đối với **mọi phiếu chuyển kho trên toàn hệ thống**.
  - Tra cứu và xem toàn bộ báo cáo doanh thu, sản phẩm bán chạy, nhập hàng, tồn kho, Nhập – Xuất – Tồn, lịch sử biến động và chứng từ chờ xử lý trên toàn hệ thống.
- **Giới hạn:** Không trực tiếp lập hóa đơn bán lẻ tại quầy (`sp_LapHoaDon`) hoặc lập phiếu trả hàng (`sp_TaoPhieuTraHang`).

### 2. Quản lý chi nhánh — Branch Manager (`VT02` · `role_QuanLyChiNhanh`)
- **Vai trò & Phạm vi:** Điều hành hoạt động bán hàng và quản lý kho tại **đúng 01 Chi nhánh được phân công** (`MaChiNhanh NOT NULL`, `MaKho IS NULL`; mỗi chi nhánh chỉ có tối đa 01 Quản lý chi nhánh đang hoạt động).
- **Chức năng chính:**
  - Đăng nhập, đăng xuất; xem thông tin chi nhánh và kho chi nhánh mình phụ trách.
  - Quản lý nhân viên bán hàng (`VT03`) và nhân viên kho (`VT04`) thuộc chi nhánh mình (thêm mới, cập nhật họ tên, đánh dấu nghỉ việc; không được cấp tài khoản hay đổi vai trò/đơn vị).
  - Theo dõi hoạt động bán hàng, tra cứu hóa đơn và **xác nhận hoặc từ chối phiếu trả hàng** của chi nhánh mình.
  - Lập phiếu nhập hàng và **phê duyệt / hủy phiếu nhập hàng** tại kho chi nhánh mình.
  - Tạo đợt kiểm kê và **phê duyệt / từ chối điều chỉnh tồn kho sau kiểm kê** tại kho chi nhánh mình.
  - **Phê duyệt / từ chối phiếu hủy hàng** (hàng hỏng, hàng hết hạn) tại kho chi nhánh mình.
  - Lập, **phê duyệt / từ chối và xử lý chênh lệch phiếu chuyển kho** liên quan đến kho chi nhánh mình (cả chiều nhận từ Tổng kho lẫn điều chuyển giữa các kho chi nhánh).
  - Xem toàn bộ báo cáo doanh thu, sản phẩm bán chạy, nhập hàng, tồn kho, Nhập – Xuất – Tồn và kiểm kê trong phạm vi chi nhánh/kho mình.
- **Giới hạn:** Không xem hoặc thao tác dữ liệu chi nhánh khác hay Tổng kho `K00`; không thay đổi danh mục dùng chung, giá bán, khuyến mãi hay nhà cung cấp.

### 3. Nhân viên bán hàng — Sales Staff (`VT03` · `role_NVBanHang`)
- **Vai trò & Phạm vi:** Thực hiện nghiệp vụ bán hàng, thu ngân và tiếp nhận đổi/trả tại quầy thuộc **đúng 01 Chi nhánh được phân công** (`MaChiNhanh NOT NULL`, `MaKho IS NULL`).
- **Chức năng chính:**
  - Đăng nhập, đăng xuất hệ thống.
  - Tra cứu thông tin sản phẩm, giá bán hiện hành, chương trình khuyến mãi đang hiệu lực và tồn kho khả dụng (`Hàng bán được`) tại kho chi nhánh mình.
  - Quản lý, chọn thông tin khách hàng (`KHACH_HANG`) khi lập hóa đơn.
  - Lập và hoàn tất hóa đơn bán hàng (`sp_LapHoaDon`), ghi nhận phương thức thanh toán (`Tiền mặt` hoặc `Chuyển khoản thủ công`), tự động tính tiền thừa nếu thanh toán tiền mặt và trừ tồn kho chi nhánh.
  - Tra cứu hóa đơn đã lập trong phạm vi chi nhánh mình (`SP_TraCuuHoaDon`, `sp_ChiTietHoaDonDeTra`).
  - Tiếp nhận yêu cầu đổi/trả hàng, kiểm tra hóa đơn gốc và lập phiếu trả hàng (`sp_TaoPhieuTraHang`).
- **Giới hạn:** Không được tự xác nhận phiếu trả hàng; không sửa/xóa hóa đơn đã lập; không lập/duyệt phiếu nhập, chuyển kho, kiểm kê hay hủy hàng; không xem báo cáo doanh thu tổng hợp hay dữ liệu chi nhánh khác.

### 4. Nhân viên kho — Warehouse Staff (`VT04` · `role_NVKho`)
- **Vai trò & Phạm vi:** Trực tiếp quản lý hàng hóa vật lý và tác nghiệp xuất – nhập – kiểm đếm tại **đúng 01 Kho được phân công** (`MaKho NOT NULL`, `MaChiNhanh IS NULL`, có thể là Tổng kho `K00` hoặc một kho chi nhánh).
- **Chức năng chính:**
  - Đăng nhập, đăng xuất; tra cứu sản phẩm, tồn kho đa trạng thái và cảnh báo tồn tại kho phụ trách.
  - Lập phiếu nhập hàng (`sp_TaoPhieuNhap`), kiểm đếm hàng về và **ghi nhận số lượng thực nhận** (`sp_GhiNhanThucNhan`) kèm phân loại chất lượng (`Hàng bán được`, `Hàng hỏng`, `Chờ kiểm tra`).
  - Lập phiếu chuyển kho từ kho mình (`sp_TaoPhieuChuyen`), **xác nhận xuất hàng chuyển** khi là kho gửi (`sp_XuatKhoPhieuChuyen`) và **xác nhận nhận hàng chuyển** (một phần hoặc toàn bộ) khi là kho nhận (`sp_NhanHangPhieuChuyen`).
  - Thực hiện kiểm đếm thực tế, ghi nguyên nhân chênh lệch và gửi kết quả kiểm kê (`sp_GuiKetQuaKiemKe`).
  - Lập phiếu đề xuất hủy hàng đối với `Hàng hỏng` hoặc `Hàng hết hạn` (`sp_LapPhieuHuy`).
  - Xem thống kê tồn kho, cảnh báo tồn, lịch sử/báo cáo nhập hàng, chuyển kho, kiểm kê và báo cáo Nhập – Xuất – Tồn tại kho được phân công.
- **Giới hạn:** **Tuyệt đối không có quyền tự phê duyệt** phiếu nhập, phiếu chuyển kho, điều chỉnh kiểm kê hay phiếu hủy hàng; không bán hàng và không xem báo cáo doanh thu bán hàng.

---

## III. XÁC ĐỊNH CHỨC NĂNG, MA TRẬN PHÂN QUYỀN VÀ PHẠM VI DỮ LIỆU

### 1. Ma trận phân quyền tổng hợp (đồng bộ 100% với `07_PhanQuyen_TV3_Huy.sql`)

**Quy ước ký hiệu:**
- **`✓`**: Được phép thực hiện đầy đủ theo chức năng.
- **`○`**: Chỉ được xem hoặc thực hiện trong **phạm vi hạn chế** (đúng chi nhánh hoặc đúng kho được phân công).
- **`–`**: Không được phép thực hiện.

| STT | Chức năng nghiệp vụ | Admin (`VT01`) | Quản lý CN (`VT02`) | NV bán hàng (`VT03`) | NV kho (`VT04`) |
| :-: | :--- | :-: | :-: | :-: | :-: |
| 1 | Đăng nhập / Đăng xuất (`sp_DangNhap`) | ✓ | ✓ | ✓ | ✓ |
| 2 | Quản lý thông tin chi nhánh (`CHI_NHANH`) | ✓ | ○ *(xem CN mình)* | – | – |
| 3 | Quản lý thông tin kho (`KHO`) | ✓ | ○ *(xem kho CN)* | – | ○ *(xem kho mình)* |
| 4 | Quản lý tài khoản (`TAI_KHOAN`) | ✓ | – | – | – |
| 5 | Quản lý nhân viên (`NHAN_VIEN`) | ✓ | ○ *(NV thuộc CN)* | – | – |
| 6 | Quản lý danh mục & sản phẩm (`DANH_MUC`, `SAN_PHAM`) | ✓ | ○ *(chỉ xem)* | ○ *(chỉ xem)* | ○ *(chỉ xem)* |
| 7 | Quản lý giá bán & lịch sử giá (`LICH_SU_GIA_BAN`) | ✓ | ○ *(chỉ xem)* | ○ *(chỉ xem)* | ○ *(chỉ xem)* |
| 8 | Quản lý khuyến mãi (`KHUYEN_MAI`) | ✓ | ○ *(chỉ xem)* | ○ *(chỉ xem)* | – |
| 9 | Quản lý nhà cung cấp (`NHA_CUNG_CAP`) | ✓ | ○ *(chỉ xem)* | – | ○ *(chỉ xem)* |
| 10 | Quản lý khách hàng (`KHACH_HANG`) | ✓ | ✓ | ✓ | – |
| 11 | Tra cứu sản phẩm & giá hiện hành (`sp_TraCuuSanPham`) | ✓ | ○ *(phạm vi CN)* | ○ *(phạm vi CN)* | ○ *(phạm vi kho)* |
| 12 | Lập phiếu nhập hàng (`sp_TaoPhieuNhap`) | – | ○ *(kho CN mình)* | – | ○ *(kho mình)* |
| 13 | Ghi nhận số lượng thực nhận (`sp_GhiNhanThucNhan`) | – | – | – | ○ *(kho mình)* |
| 14 | Phê duyệt / Hủy phiếu nhập (`sp_DuyetPhieuNhap`) | ○ *(Tổng kho `K00`)* | ○ *(kho CN mình)* | – | – |
| 15 | Lập và hoàn tất hóa đơn bán hàng (`sp_LapHoaDon`) | – | – | ○ *(CN mình)* | – |
| 16 | Tra cứu hóa đơn (`SP_TraCuuHoaDon`) | ✓ | ○ *(CN mình)* | ○ *(CN mình)* | – |
| 17 | Tiếp nhận & lập phiếu trả hàng (`sp_TaoPhieuTraHang`) | – | – | ○ *(CN mình)* | – |
| 18 | Xác nhận / Từ chối phiếu trả hàng (`sp_XacNhanPhieuTraHang`) | – | ○ *(CN mình)* | – | – |
| 19 | Tra cứu tồn kho (`sp_TraCuuTonKho`) | ✓ | ○ *(kho CN mình)* | ○ *(kho CN mình)* | ○ *(kho mình)* |
| 20 | Tạo đợt kiểm kê (`sp_TaoPhieuKiemKe`) | ○ *(Tổng kho `K00`)* | ○ *(kho CN mình)* | – | – |
| 21 | Thực hiện kiểm đếm & gửi kết quả (`sp_GuiKetQuaKiemKe`) | – | – | – | ○ *(kho mình)* |
| 22 | Phê duyệt điều chỉnh tồn kho (`sp_DuyetKiemKe`) | ○ *(Tổng kho `K00`)* | ○ *(kho CN mình)* | – | – |
| 23 | Lập phiếu chuyển kho (`sp_TaoPhieuChuyen`) | – | ○ *(liên quan CN)* | – | ○ *(từ kho mình)* |
| 24 | Phê duyệt & xử lý chênh lệch chuyển kho (`sp_DuyetPhieuChuyen`) | ✓ *(toàn hệ thống)* | ○ *(liên quan CN)* | – | – |
| 25 | Xác nhận xuất hàng chuyển (`sp_XuatKhoPhieuChuyen`) | – | – | – | ○ *(kho gửi)* |
| 26 | Xác nhận nhận hàng chuyển (`sp_NhanHangPhieuChuyen`) | – | – | – | ○ *(kho nhận)* |
| 27 | Lập phiếu hủy hàng (`sp_LapPhieuHuy`) | – | – | – | ○ *(kho mình)* |
| 28 | Phê duyệt phiếu hủy hàng (`sp_DuyetPhieuHuy`) | ○ *(Tổng kho `K00`)* | ○ *(kho CN mình)* | – | – |
| 29 | Xem báo cáo doanh thu & sản phẩm bán chạy | ✓ | ○ *(CN mình)* | – | – |
| 30 | Xem báo cáo nhập hàng, tồn kho & Nhập – Xuất – Tồn | ✓ | ○ *(kho CN mình)* | – | ○ *(kho mình)* |

### 2. Cơ chế thực thi phân quyền 2 lớp (CSDL + Backend)

- **Lớp 1 — Tầng SQL Server (`07_PhanQuyen_TV3_Huy.sql` & `07B_TaoLogin_TV3_Huy.sql`):**
  - Thiết lập **5 Database Role** (`role_DangNhap`, `role_Admin`, `role_QuanLyChiNhanh`, `role_NVBanHang`, `role_NVKho`) gắn với 5 User/Login tương ứng (`lg_tv3_dangnhap`, `lg_tv3_admin`, `lg_tv3_quanly`, `lg_tv3_banhang`, `lg_tv3_kho`).
  - Áp dụng lệnh **`DENY SELECT, INSERT, UPDATE, DELETE`** trên **toàn bộ các bảng thực thể `dbo.*`** (kể cả `TAI_KHOAN` chứa mật khẩu băm BCrypt) đối với cả 5 role. Người dùng chỉ được phép `EXECUTE` đúng các Stored Procedure và `SELECT` đúng các View theo vai trò (nhờ cơ chế *Ownership Chaining* cùng chủ sở hữu `dbo`).
  - Riêng `sp_CapNhatTonKho` là thủ tục nội bộ, **không cấp quyền `EXECUTE` cho bất kỳ role nào** nhằm ngăn chặn sửa tồn kho trái phép.
- **Lớp 2 — Kiểm tra phạm vi bên trong Stored Procedure & Backend:**
  - Mọi Stored Procedure nghiệp vụ và báo cáo đều nhận danh tính người dùng (`@NguoiThucHien`, `@NguoiDung` hoặc `@TenDangNhap`) **lấy trực tiếp từ phiên đăng nhập đã xác thực ở Backend**, tuyệt đối không tin `MaChiNhanh` hoặc `MaKho` do client tự truyền lên.
  - Các hàm kiểm tra thẩm quyền (`fn_VaiTro`, `fn_ChiNhanhCuaNV`, `fn_KhoMacDinh`, `fn_PhamViKho`, `fn_LaNhanVienKho`, `fn_QuanLyKho`, `fn_QuanLyChiNhanh`, `fn_NguoiDuyetKho`, `fn_NguoiDuyetChuyenKho`) tự động chặn và ném lỗi nghiệp vụ (`THROW 50001` / `50010–50013`) nếu tài khoản bị ngừng hoạt động hoặc vượt quá phạm vi đơn vị.

### 3. Quy định về phạm vi dữ liệu (`BR03`)

- **Dữ liệu dùng chung tập trung:** `DANH_MUC`, `SAN_PHAM`, `LICH_SU_GIA_BAN`, `NHA_CUNG_CAP`, `KHUYEN_MAI`, `CHI_TIET_KHUYEN_MAI`, `VAI_TRO` do Admin quản lý thống nhất cho toàn chuỗi.
- **Dữ liệu cô lập theo đơn vị:** `NHAN_VIEN`, `TON_KHO`, `PHIEU_NHAP`, `HOA_DON`, `PHIEU_TRA_HANG`, `PHIEU_KIEM_KE`, `HANG_HUY`, `LICH_SU_BIEN_DONG_TON_KHO` luôn gắn chặt với `MaChiNhanh` hoặc `MaKho`.
- **Trường hợp liên kho đặc biệt (`PHIEU_CHUYEN`):** Nhân viên kho gửi chỉ thấy và xuất các phiếu có `KhoGui = MaKho` của mình; nhân viên kho nhận chỉ thấy và xác nhận nhận hàng các phiếu có `KhoNhan = MaKho` của mình; Quản lý chi nhánh xem/duyệt được phiếu có kho chi nhánh mình là `KhoGui` hoặc `KhoNhan`.

---

## IV. SƠ ĐỒ PHÂN RÃ CHỨC NĂNG HỆ THỐNG (BFD)

Hệ thống được phân rã phân cấp thành **10 phân hệ chức năng chính** từ tổng quát đến chi tiết:

| Phân hệ (Cấp 1) | Các chức năng chi tiết (Cấp 2) |
| :--- | :--- |
| **1. Tài khoản & Bảo mật** | 1.1 Đăng nhập (kiểm tra trạng thái & khóa 2 giai đoạn) · 1.2 Đăng xuất · 1.3 Tạo / Cập nhật / Khóa / Mở khóa / Đặt lại mật khẩu tài khoản · 1.4 Phân quyền 4 vai trò. |
| **2. Quản lý Nhân sự** | 2.1 Thêm hồ sơ nhân viên · 2.2 Cập nhật thông tin nhân viên · 2.3 Phân công / điều chuyển chức vụ, chi nhánh hoặc kho · 2.4 Chuyển trạng thái nghỉ việc (ngừng tài khoản). |
| **3. Chi nhánh & Kho** | 3.1 Thêm chi nhánh mới (tạo đồng thời 1 kho chi nhánh tương ứng) · 3.2 Cập nhật thông tin & trạng thái chi nhánh (tự đồng bộ trạng thái kho) · 3.3 Quản lý Tổng kho & kho chi nhánh · 3.4 Tra cứu thông tin kho. |
| **4. Sản phẩm, Giá & Đối tác** | 4.1 Quản lý danh mục · 4.2 Quản lý sản phẩm & giá khởi tạo · 4.3 Cập nhật giá bán & lưu lịch sử giá · 4.4 Tra cứu sản phẩm, giá & tồn khả dụng · 4.5 Quản lý Nhà cung cấp · 4.6 Quản lý Khách hàng. |
| **5. Quản lý Khuyến mãi** | 5.1 Tạo chương trình khuyến mãi · 5.2 Thiết lập sản phẩm & mức giảm (`Phần trăm` / `Tiền mặt`) · 5.3 Cập nhật thời hạn & danh sách áp dụng · 5.4 Tự động chọn khuyến mãi tốt nhất khi bán. |
| **6. Quản lý Nhập hàng** | 6.1 Lập phiếu nhập hàng dự kiến · 6.2 Kiểm đếm thực tế & ghi nhận thực nhận (phân loại 3 tình trạng chất lượng) · 6.3 Phê duyệt / Từ chối / Hủy phiếu nhập · 6.4 Cộng tồn kho & ghi nhật ký. |
| **7. Quản lý Bán hàng (POS)** | 7.1 Chọn sản phẩm, khách hàng & kiểm tra tồn khả dụng · 7.2 Tự động áp giá hiện hành & khuyến mãi · 7.3 Ghi nhận phương thức thanh toán (`Tiền mặt` / `Chuyển khoản thủ công`) · 7.4 Lưu hóa đơn, trừ tồn nguyên tử & tra cứu hóa đơn. |
| **8. Quản lý Đổi / Trả hàng** | 8.1 Tra cứu hóa đơn gốc & kiểm tra hạn 3 ngày · 8.2 Lập phiếu trả hàng (phân loại 4 tình trạng hàng & 3 cách xử lý) · 8.3 Phê duyệt / Từ chối phiếu trả hàng · 8.4 Xuất hàng đổi / nhập lại kho & ghi nhật ký. |
| **9. Quản lý Kho hàng** | 9.1 Theo dõi tồn kho đa trạng thái & cảnh báo tồn · 9.2 Tạo đợt kiểm kê (tạm khóa biến động kho), kiểm đếm & duyệt điều chỉnh tồn · 9.3 Chuyển kho (lập, duyệt, xuất, nhận nhiều đợt, xử lý chênh lệch) · 9.4 Lập & duyệt phiếu hủy hàng (`Hàng hỏng`/`Hàng hết hạn`) · 9.5 Tra cứu sổ nhật ký biến động bất biến. |
| **10. Thống kê & Báo cáo** | 10.1 Báo cáo doanh thu (ngày/tháng/năm/chi nhánh/PTTT) · 10.2 Báo cáo Top sản phẩm bán chạy · 10.3 Báo cáo nhập hàng & tỷ lệ chênh lệch NCC · 10.4 Báo cáo tồn kho & cảnh báo · 10.5 Báo cáo Nhập – Xuất – Tồn · 10.6 Báo cáo kết quả kiểm kê, đổi/trả, chuyển kho & chứng từ chờ duyệt. |

---

## V. DANH SÁCH USE CASE VÀ ĐẶC TẢ CHI TIẾT

### 1. Danh sách Use Case tổng hợp (26 Use Case đồng bộ với SQL)

| Mã UC | Tên Use Case | Tác nhân chính | Stored Procedure / Đối tượng SQL tương ứng |
| :---: | :--- | :--- | :--- |
| `UC01` | Đăng nhập hệ thống | Tất cả (4 vai trò) | `sp_DangNhap` (`role_DangNhap`) |
| `UC02` | Đăng xuất hệ thống | Tất cả (4 vai trò) | Phiên đăng nhập Backend / Frontend |
| `UC03` | Quản lý tài khoản | Admin (`VT01`) | `sp_TaoTaiKhoan`, `sp_CapNhatTaiKhoan`, `sp_MoKhoaTaiKhoan`, `sp_DatLaiMatKhau` |
| `UC04` | Quản lý nhân viên | Admin (`VT01`), Quản lý CN (`VT02`) | `sp_ThemNhanVien`, `sp_CapNhatNhanVien` |
| `UC05` | Quản lý chi nhánh | Admin (`VT01`) | `sp_ThemChiNhanh`, `sp_CapNhatChiNhanh` |
| `UC06` | Quản lý danh mục sản phẩm | Admin (`VT01`) | `sp_ThemDanhMuc`, `sp_CapNhatDanhMuc`, `sp_XoaDanhMuc` |
| `UC07` | Quản lý sản phẩm & lịch sử giá bán | Admin (`VT01`) | `sp_ThemSanPham`, `sp_CapNhatSanPham`, `sp_CapNhatGiaBan` |
| `UC08` | Quản lý chương trình khuyến mãi | Admin (`VT01`) | `sp_ThemKhuyenMai`, `sp_CapNhatKhuyenMai` |
| `UC09` | Quản lý nhà cung cấp | Admin (`VT01`) | `sp_ThemNhaCungCap`, `sp_CapNhatNhaCungCap` |
| `UC10` | Lập phiếu nhập hàng | Quản lý CN (`VT02`), NV kho (`VT04`) | `sp_TaoPhieuNhap` |
| `UC11` | Ghi nhận thực nhận & phê duyệt nhập hàng | NV kho (`VT04`), Admin (`VT01`), Quản lý CN (`VT02`) | `sp_GhiNhanThucNhan`, `sp_DuyetPhieuNhap` |
| `UC12` | Lập và hoàn tất hóa đơn bán hàng | NV bán hàng (`VT03`) | `sp_LapHoaDon` |
| `UC13` | Đổi / Trả hàng | NV bán hàng (`VT03`), Quản lý CN (`VT02`) | `sp_ChiTietHoaDonDeTra`, `sp_TaoPhieuTraHang`, `sp_XacNhanPhieuTraHang` |
| `UC14` | Tra cứu sản phẩm & tồn kho | Tất cả (4 vai trò) | `sp_TraCuuSanPham`, `sp_TraCuuTonKho` |
| `UC15` | Tạo và quản lý đợt kiểm kê | Admin (`VT01`), Quản lý CN (`VT02`) | `sp_TaoPhieuKiemKe` |
| `UC16` | Thực hiện kiểm kê kho | NV kho (`VT04`) | `sp_GuiKetQuaKiemKe` |
| `UC17` | Phê duyệt điều chỉnh tồn kho | Admin (`VT01`), Quản lý CN (`VT02`) | `sp_DuyetKiemKe` |
| `UC18` | Tạo phiếu chuyển kho | Quản lý CN (`VT02`), NV kho (`VT04`) | `sp_TaoPhieuChuyen` |
| `UC19` | Phê duyệt & xác nhận xuất hàng chuyển | Admin (`VT01`), Quản lý CN (`VT02`), NV kho gửi (`VT04`) | `sp_DuyetPhieuChuyen`, `sp_XuatKhoPhieuChuyen` |
| `UC20` | Xác nhận nhận hàng chuyển & xử lý chênh lệch | NV kho nhận (`VT04`), Admin (`VT01`), Quản lý CN (`VT02`) | `sp_NhanHangPhieuChuyen`, `sp_XuLyChenhLechPhieuChuyen` |
| `UC21` | Thống kê doanh thu & sản phẩm bán chạy | Admin (`VT01`), Quản lý CN (`VT02`) | `sp_ThongKeDoanhThu`, `sp_TopSanPhamBanChay`, `SP_ThongKeDoanhThuChiNhanh`, `SP_ThongKeDoanhThuThoiGian`, `SP_ThongKeSanPhamBanChay` |
| `UC22` | Thống kê & tra cứu nhập hàng | Admin (`VT01`), Quản lý CN (`VT02`), NV kho (`VT04`) | `sp_ThongKeNhapHang`, `SP_TraCuuLichSuNhapHang` |
| `UC23` | Thống kê tồn kho, Nhập – Xuất – Tồn & kiểm kê | Admin (`VT01`), Quản lý CN (`VT02`), NV kho (`VT04`) | `sp_ThongKeTonKho`, `sp_BaoCaoXuatNhapTon`, `SP_ThongKeNhapXuatTon`, `SP_ThongKeKetQuaKiemKe`, `sp_TraCuuLichSuTonKho` |
| `UC24` | Lập & phê duyệt phiếu hủy hàng | NV kho (`VT04`), Admin (`VT01`), Quản lý CN (`VT02`) | `sp_LapPhieuHuy`, `sp_DuyetPhieuHuy` |
| `UC25` | Quản lý thông tin kho | Admin (`VT01`) | `sp_CapNhatKho` |
| `UC26` | Quản lý thông tin khách hàng | Admin (`VT01`), Quản lý CN (`VT02`), NV bán hàng (`VT03`) | Bảng `KHACH_HANG` (Migration `001`) & API Khách hàng |

---

### 2. Đặc tả chi tiết các Use Case cốt lõi

#### UC01 — Đăng nhập hệ thống (`sp_DangNhap`)

| Thành phần | Mô tả chi tiết |
| :--- | :--- |
| **Tác nhân** | Tất cả người dùng (`VT01`, `VT02`, `VT03`, `VT04`). |
| **Mục đích** | Xác thực danh tính, bảo vệ tài khoản khỏi dò mật khẩu và xác định phạm vi đơn vị làm việc. |
| **Tiền điều kiện** | Người dùng có bản ghi hợp lệ trong `TAI_KHOAN` liên kết với `NHAN_VIEN`. |
| **Hậu điều kiện** | Trả về thông tin phiên (`MaNV`, `HoTen`, `MaVaiTro`, `TenVaiTro`, `MaChiNhanh`, `MaKho`) và đặt lại bộ đếm sai về `0`. |

- **Luồng chính:**
  1. Người dùng nhập `TenDangNhap` và `MatKhau` (mật khẩu đã băm BCrypt ở Backend).
  2. Hệ thống khóa dòng tài khoản (`WITH (UPDLOCK)`), kiểm tra sự tồn tại và `TrangThaiHoatDong`.
  3. Nếu tài khoản đang `Bị khóa` tạm nhưng đã quá 24 giờ kể từ `ThoiDiemKhoa` (và `SoLanSaiSauMoKhoa < 3`), hệ thống tự động mở lại `Đang hoạt động` và reset `SoLanDangNhapSai = 0` (giữ `ThoiDiemKhoa` để theo dõi giai đoạn 2).
  4. So khớp mật khẩu (phân biệt hoa/thường `Latin1_General_100_BIN2`).
  5. Nếu khớp: đặt `SoLanDangNhapSai = 0`, `SoLanSaiSauMoKhoa = 0`, `ThoiDiemKhoa = NULL` và trả về thông tin vai trò, chi nhánh/kho để điều hướng giao diện.
- **Luồng ngoại lệ:**
  - Sai tên đăng nhập hoặc mật khẩu ở giai đoạn 1 (`ThoiDiemKhoa IS NULL`): tăng `SoLanDangNhapSai`; đạt **5 lần** → chuyển `Bị khóa`, lưu `ThoiDiemKhoa = SYSDATETIME()` (khóa tạm **24 giờ**).
  - Đang trong 24 giờ khóa tạm: từ chối đăng nhập và thông báo số phút còn lại.
  - Sai mật khẩu ở giai đoạn 2 (sau khi tự mở khóa tạm): tăng `SoLanSaiSauMoKhoa`; đạt **3 lần** → chuyển `Bị khóa` vĩnh viễn, chỉ Admin mở được bằng `sp_MoKhoaTaiKhoan`.
  - Tài khoản bị Admin khóa tay (`TrangThaiHoatDong = N'Bị khóa'` và `ThoiDiemKhoa IS NULL`) hoặc `Ngừng hoạt động`: từ chối đăng nhập.

---

#### UC10 — Lập phiếu nhập hàng (`sp_TaoPhieuNhap`)

| Thành phần | Mô tả chi tiết |
| :--- | :--- |
| **Tác nhân** | Nhân viên kho (`VT04`) hoặc Quản lý chi nhánh (`VT02`) của kho nhận. |
| **Mục đích** | Tạo chứng từ đề xuất nhập hàng từ nhà cung cấp vào kho. |
| **Tiền điều kiện** | Kho nhận và nhà cung cấp đang tồn tại và hoạt động; người lập có thẩm quyền trên kho nhận. |
| **Hậu điều kiện** | Phiếu nhập lưu ở trạng thái `Chờ xác nhận` (`TongTien = 0`), sinh mã tự động qua `seq_PN`; **tồn kho chưa thay đổi**. |

- **Luồng chính:** Chọn kho nhận trong phạm vi → chọn `MaNCC` → thêm danh sách `(MaSP, SoLuongDuKien, DonGiaNhap)` → hệ thống kiểm tra không trùng `MaSP`, số lượng dự kiến và đơn giá nhập `> 0` → lưu `PHIEU_NHAP` (`Chờ xác nhận`) và `CHI_TIET_PHIEU_NHAP` (`SoLuongThucNhan = NULL`).
- **Luồng ngoại lệ:** Kho/NCC không tồn tại hoặc ngừng hoạt động; người lập không thuộc kho nhận; danh sách rỗng, trùng mã SP hoặc số lượng/đơn giá `<= 0` → `ROLLBACK` và báo lỗi.

---

#### UC11 — Ghi nhận thực nhận và phê duyệt nhập hàng (`sp_GhiNhanThucNhan`, `sp_DuyetPhieuNhap`)

| Thành phần | Mô tả chi tiết |
| :--- | :--- |
| **Tác nhân** | Nhân viên kho (`VT04`) ghi nhận thực nhận; Admin (`VT01` – Tổng kho `K00`) hoặc Quản lý CN (`VT02` – kho CN mình) phê duyệt. |
| **Mục đích** | Ghi nhận đúng số lượng hàng thực tế về kho theo chất lượng và cập nhật tồn kho sau khi được phê duyệt. |
| **Tiền điều kiện** | Phiếu nhập đang ở trạng thái `Chờ xác nhận`. |
| **Hậu điều kiện** | Nếu duyệt: chuyển `Đã xác nhận`, tính `TongTien` theo thực nhận, cộng `TON_KHO` và ghi `LICH_SU_BIEN_DONG_TON_KHO` (`Nhập hàng`). Nếu từ chối/hủy: chuyển `Đã hủy` hoặc `Từ chối`, không cộng tồn. |

- **Luồng chính:**
  1. **Bước ghi nhận thực nhận:** NV kho kiểm đếm thực tế, nhập `SoLuongThucNhan` cho đầy đủ các sản phẩm trên phiếu (và phân loại 3 cột `SoLuongHangBanDuoc`, `SoLuongHangHong`, `SoLuongChoKiemTra` thỏa `CHK_CTPN_ReceiptStateSum`, lưu `NguoiNhan`, `ThoiDiemNhan`).
  2. **Bước phê duyệt:** Admin (với Tổng kho `K00`) hoặc Quản lý CN (với kho chi nhánh mình) khóa phiếu (`WITH (UPDLOCK, HOLDLOCK)`), kiểm tra đã có đủ `SoLuongThucNhan`.
  3. Khi chấp nhận: lặp từng `MaSP` theo thứ tự `ORDER BY MaSP`, gọi `sp_CapNhatTonKho` cộng tồn theo đúng trạng thái hàng, ghi bút toán `Nhập hàng`, cập nhật `PHIEU_NHAP.TrangThai = N'Đã xác nhận'`, `NguoiDuyet`, và `TongTien = SUM(SoLuongThucNhan * DonGiaNhap)` (đồng thời Trigger `trg_CTPN_DongBoTongTienPhieuNhap` bảo vệ tính nhất quán).
- **Luồng ngoại lệ:** Phiếu đã được duyệt/hủy bởi phiên khác (chống duyệt lặp); chưa ghi nhận đủ `SoLuongThucNhan`; tổng 3 cột phân loại chất lượng không bằng `SoLuongThucNhan`; kho đang kiểm kê (`fn_KhoDangKiemKe = 1`) → `ROLLBACK`.

---

#### UC12 — Lập và hoàn tất hóa đơn bán hàng (`sp_LapHoaDon`)

| Thành phần | Mô tả chi tiết |
| :--- | :--- |
| **Tác nhân** | Nhân viên bán hàng (`VT03`). |
| **Mục đích** | Lập hóa đơn bán lẻ, tự động áp giá & khuyến mãi tốt nhất, ghi nhận thanh toán và trừ tồn kho chi nhánh trong cùng 1 transaction. |
| **Tiền điều kiện** | NV bán hàng thuộc chi nhánh đang hoạt động; kho chi nhánh đang hoạt động và không đang kiểm kê; sản phẩm đã có giá bán hiệu lực. |
| **Hậu điều kiện** | Lưu `HOA_DON` (`Đã thanh toán`, `NgayThanhToan = NgayLap`) và `CT_HOA_DON`; trừ `TON_KHO` (`Hàng bán được`); ghi `LICH_SU_BIEN_DONG_TON_KHO` (`Bán hàng`). |

- **Luồng chính:**
  1. NV bán hàng chọn danh sách `(MaSP, SoLuong)`, khách hàng (`MaKH`, tùy chọn) và `PhuongThucThanhToan` (`Tiền mặt` hoặc `Chuyển khoản thủ công`).
  2. Hệ thống gộp dòng trùng mã, sắp xếp `ORDER BY MaSP` để tránh deadlock.
  3. Tra giá hiệu lực tại thời điểm lập từ `LICH_SU_GIA_BAN` qua `fn_GiaBanHienTai`; tìm khuyến mãi có mức giảm quy ra tiền trên 1 đơn vị lớn nhất qua `fn_KhuyenMaiTotNhat` (khống chế không vượt quá `DonGia`).
  4. Tính `GiaBanSauGiam = DonGia - MucGiamGia`, `ThanhTien = SoLuong * GiaBanSauGiam` và `TongTien`. Nếu thanh toán `Tiền mặt` và có `@TienKhachDua`, kiểm tra đủ tiền và tính `@TienThua`.
  5. Sinh mã qua `seq_HD`, lưu `HOA_DON` và `CT_HOA_DON` (Trigger `trg_CT_HOA_DON_KiemTraVaDongBoTongTien` kiểm tra công thức thành tiền).
  6. Gọi `sp_CapNhatTonKho` khóa từng dòng `TON_KHO WITH (UPDLOCK, HOLDLOCK)` để trừ `Hàng bán được` và ghi nhật ký `Bán hàng`. Commit transaction.
- **Luồng ngoại lệ:** Thiếu tồn ở bất kỳ mặt hàng nào; sản phẩm chưa có giá bán; tiền khách đưa ít hơn tổng tiền; kho đang kiểm kê hoặc ngừng hoạt động → **ROLLBACK toàn bộ hóa đơn**.

---

#### UC13 — Đổi / Trả hàng (`sp_ChiTietHoaDonDeTra`, `sp_TaoPhieuTraHang`, `sp_XacNhanPhieuTraHang`)

| Thành phần | Mô tả chi tiết |
| :--- | :--- |
| **Tác nhân** | Nhân viên bán hàng (`VT03`) lập phiếu; Quản lý chi nhánh (`VT02`) xác nhận. |
| **Mục đích** | Tiếp nhận hàng khách trả từ hóa đơn đã thanh toán, phân loại tình trạng và xử lý tồn kho mà **không xóa hóa đơn gốc**. |
| **Tiền điều kiện** | Hóa đơn gốc tồn tại (`Đã thanh toán`), lập tại đúng chi nhánh tiếp nhận, còn trong thời hạn **3 ngày** (`fn_SoNgayDoiTra()`). |
| **Hậu điều kiện** | Phiếu chuyển `Đã xác nhận` (hoặc `Từ chối`); tồn kho được cập nhật theo đúng `TinhTrangHang` và `CachXuLy`; ghi nhật ký `Đổi hàng` / `Trả hàng`. |

- **Luồng chính:**
  1. NV bán hàng tra cứu hóa đơn qua `sp_ChiTietHoaDonDeTra` để xem số lượng đã mua, đã trả trước đó, còn được trả và danh sách sản phẩm đổi hợp lệ (cùng `MaDanhMuc`, còn tồn `Hàng bán được`).
  2. NV bán hàng lập phiếu (`sp_TaoPhieuTraHang`) ghi rõ `SoLuongTra`, `LyDoTra`, `TinhTrangHang` (1 trong 4 trạng thái) và `CachXuLy` (`Đổi sản phẩm`, `Nhập lại kho`, hoặc `Hủy/Loại bỏ`). Nếu `Đổi sản phẩm`: bắt buộc có `MaSPDoi` cùng danh mục và `SoLuongDoi = SoLuongTra` (thỏa `CHK_CTPTH_DoiHang`). Phiếu ở trạng thái `Chờ xác nhận`.
  3. Quản lý CN gọi `sp_XacNhanPhieuTraHang`: hệ thống khóa phiếu trả, khóa đồng thời **`HOA_DON` và `CT_HOA_DON` bằng `WITH (UPDLOCK, HOLDLOCK)`** (tuần tự hóa các phiếu trả của cùng 1 hóa đơn).
  4. Kiểm tra lại hạn mức còn được trả và tồn `Hàng bán được` của sản phẩm đổi → xuất tồn sản phẩm đổi (`Đổi hàng`) nếu `Đổi sản phẩm` → cộng hàng trả vào đúng `TinhTrangHang` (`Trả hàng`) nếu `Đổi sản phẩm` hoặc `Nhập lại kho` → cập nhật `TrangThai = N'Đã xác nhận'`, `NguoiXacNhan`.
- **Luồng ngoại lệ:** Hóa đơn quá 3 ngày; khác chi nhánh mua; tổng lượng trả vượt lượng mua (kể cả khi 2 phiếu trả cùng hóa đơn xác nhận đồng thời); sản phẩm đổi khác danh mục hoặc thiếu tồn bán được → từ chối và `ROLLBACK`.

---

#### UC15, UC16, UC17 — Kiểm kê và điều chỉnh tồn kho (`sp_TaoPhieuKiemKe`, `sp_GuiKetQuaKiemKe`, `sp_DuyetKiemKe`)

| Thành phần | Mô tả chi tiết |
| :--- | :--- |
| **Tác nhân** | `UC15` & `UC17`: Admin (`VT01` – Tổng kho `K00`) hoặc Quản lý CN (`VT02` – kho CN mình). `UC16`: Nhân viên kho (`VT04`). |
| **Mục đích** | Đối chiếu số liệu tồn kho hệ thống với số lượng kiểm đếm vật lý theo từng trạng thái hàng và điều chỉnh tồn minh bạch. |
| **Tiền điều kiện** | Kho đang hoạt động; người tạo/duyệt và người kiểm đếm đúng thẩm quyền trên kho. |
| **Hậu điều kiện** | Sau khi duyệt (`Đã phê duyệt`), tồn kho cập nhật bằng `SoLuongThucTe` cho các dòng có chênh lệch, ghi bút toán `Điều chỉnh kiểm kê` và gỡ trạng thái khóa kiểm kê của kho. |

- **Luồng chính:**
  1. **`UC15` — Tạo đợt kiểm kê (`sp_TaoPhieuKiemKe`):** Admin/Quản lý mở phiếu (`Đang kiểm kê`, sinh mã từ `seq_PKK`, ghi `NguoiLap`), hệ thống chụp toàn bộ `(MaSP, TrangThaiHang, SoLuongTon)` vào `CHI_TIET_KIEM_KE.SoLuongHeThong` (`WITH (HOLDLOCK)`). **Từ thời điểm này, `fn_KhoDangKiemKe = 1` tự động tạm dừng mọi nghiệp vụ làm thay đổi tồn khác trên kho đó.**
  2. **`UC16` — Kiểm đếm thực tế (`sp_GuiKetQuaKiemKe`):** NV kho đếm vật lý và nhập `SoLuongThucTe` cho đủ mọi dòng (có thể bổ sung hàng phát hiện ngoài snapshot với `SoLuongHeThong = 0`). Mọi dòng có `SoLuongThucTe <> SoLuongHeThong` **bắt buộc nhập `NguyenNhan`**. Phiếu chuyển sang `Chờ phê duyệt` và lưu `NguoiKiemKe`.
  3. **`UC17` — Phê duyệt điều chỉnh (`sp_DuyetKiemKe`):** Admin/Quản lý khóa phiếu (`WITH (UPDLOCK, HOLDLOCK)`). Nếu chấp nhận: với mỗi dòng chênh lệch (`ORDER BY MaSP, TrangThaiHang`), tính `@Delta = SoLuongThucTe - SoLuongTonHienTai`, gọi `sp_CapNhatTonKho` ghi `Điều chỉnh kiểm kê` và chuyển phiếu sang `Đã phê duyệt`. Nếu từ chối: chuyển `Từ chối`, tồn kho giữ nguyên.

---

#### UC18, UC19, UC20 — Quy trình Chuyển kho liên chi nhánh (`sp_TaoPhieuChuyen` .. `sp_XuLyChenhLechPhieuChuyen`)

| Thành phần | Mô tả chi tiết |
| :--- | :--- |
| **Tác nhân** | `UC18`: NV kho gửi (`VT04`) hoặc Quản lý CN (`VT02`). `UC19`: Admin (`VT01`) / Quản lý CN (`VT02`) duyệt; NV kho gửi (`VT04`) xuất hàng. `UC20`: NV kho nhận (`VT04`) nhận hàng; Admin (`VT01`) / Quản lý CN (`VT02`) xử lý chênh lệch. |
| **Mục đích** | Điều phối hàng bán được từ Tổng kho về kho chi nhánh hoặc giữa các kho chi nhánh, kiểm soát chặt hàng đang vận chuyển và chênh lệch. |
| **Tiền điều kiện** | `KhoGui <> KhoNhan`, cả 2 kho đều `Đang hoạt động`, `KhoNhan` **không phải Tổng kho**, `KhoGui` đủ tồn `Hàng bán được`. |
| **Hậu điều kiện** | Tồn kho gửi giảm đúng `SoLuongXuat`; kho nhận tăng đúng `SoLuongNhan`; chênh lệch (nếu có) được chốt xử lý trước khi `Đã hoàn tất`; toàn bộ chuyển trạng thái ghi vào `LICH_SU_TRANG_THAI_PHIEU_CHUYEN`. |

- **Luồng chính:**
  1. **`UC18` — Lập phiếu (`sp_TaoPhieuChuyen`):** Kiểm tra tuyến hợp lệ (cả SP lẫn Trigger `trg_PHIEU_CHUYEN_KiemTraKhoHopLe` chặn chuyển về Tổng kho), kiểm tra đủ tồn khả dụng tại `KhoGui`, lưu phiếu `Chờ duyệt` (`seq_PC`).
  2. **`UC19a` — Phê duyệt (`sp_DuyetPhieuChuyen`):** Admin hoặc Quản lý CN của `KhoGui`/`KhoNhan` (chỉ cần 01 người) khóa phiếu (`WITH (UPDLOCK, HOLDLOCK)`), kiểm tra lại tồn kho gửi và duyệt sang `Đã duyệt` (hoặc `Từ chối`).
  3. **`UC19b` — Xuất hàng (`sp_XuatKhoPhieuChuyen`):** NV kho gửi xác nhận xuất → trừ tồn `Hàng bán được` tại `KhoGui` (`Xuất chuyển kho`), đặt `SoLuongDangVanChuyen = SoLuongXuat`, `SoLuongNhan = 0`, chuyển `Đang vận chuyển`.
  4. **`UC20a` — Nhận hàng (`sp_NhanHangPhieuChuyen`):** NV kho nhận nhập `SoLuongNhanLanNay` (hỗ trợ nhiều đợt, không vượt phần còn lại) → cộng tồn `Hàng bán được` tại `KhoNhan` (`Nhận chuyển kho`), cộng dồn `SoLuongNhan`:
     - Nếu nhận đủ (`@ConLai = 0`): `SoLuongDangVanChuyen = 0`, `SoLuongChenhLech = 0`, chuyển `Đã hoàn tất`.
     - Nếu còn đợt giao tiếp (`@LaDotCuoi = 0`): cập nhật `SoLuongDangVanChuyen = SoLuongXuat - SoLuongNhan`, chuyển `Nhận một phần`.
     - Nếu là đợt cuối (`@LaDotCuoi = 1`) mà vẫn thiếu: đặt `SoLuongChenhLech = SoLuongXuat - SoLuongNhan`, `SoLuongDangVanChuyen = 0`, chuyển `Chờ xử lý chênh lệch`.
  5. **`UC20b` — Xử lý chênh lệch (`sp_XuLyChenhLechPhieuChuyen`):** Admin hoặc Quản lý CN liên quan nhập bắt buộc `NoiDungXuLyChenhLech`, ghi `NguoiXuLyChenhLech`, `ThoiDiemXuLyChenhLech` và chốt `Đã hoàn tất`.

---

#### UC24 — Lập và phê duyệt phiếu hủy hàng (`sp_LapPhieuHuy`, `sp_DuyetPhieuHuy`)

| Thành phần | Mô tả chi tiết |
| :--- | :--- |
| **Tác nhân** | NV kho (`VT04`) lập phiếu; Admin (`VT01` – Tổng kho `K00`) hoặc Quản lý CN (`VT02` – kho CN mình) phê duyệt. |
| **Mục đích** | Loại bỏ khỏi tồn kho các sản phẩm đã phân loại `Hàng hỏng` hoặc `Hàng hết hạn` có kiểm soát phê duyệt. |
| **Tiền điều kiện** | Kho hoạt động; sản phẩm có đủ tồn ở đúng `TrangThaiHangGoc` (`Hàng hỏng` hoặc `Hàng hết hạn`); có lý do hủy. |
| **Hậu điều kiện** | Khi duyệt (`Đã duyệt`): trừ tồn kho ở đúng `TrangThaiHangGoc` và ghi `LICH_SU_BIEN_DONG_TON_KHO` (`Hủy hàng`). |

---

### 3. Bảng quan hệ giữa các Use Case (`include` / `extend`)

| Use Case chính | Quan hệ | Use Case / Hành vi liên quan | Giải thích |
| :--- | :---: | :--- | :--- |
| Lập và hoàn tất hóa đơn (`UC12`) | `include` | Tra cứu sản phẩm & tồn kho (`UC14`) | Bắt buộc kiểm tra tồn `Hàng bán được` và giá hiện hành trước khi bán. |
| Lập và hoàn tất hóa đơn (`UC12`) | `include` | Kiểm tra khuyến mãi & Cập nhật tồn kho | Tự động chọn khuyến mãi tối ưu và trừ tồn trong cùng 1 transaction. |
| Đổi / Trả hàng (`UC13`) | `include` | Kiểm tra hóa đơn gốc & lượng còn được trả | Chỉ cho phép trả hóa đơn đã thanh toán trong 3 ngày, đúng chi nhánh. |
| Đổi / Trả hàng (`UC13`) | `extend` | Lập phiếu hủy hàng (`UC24`) | Khi hàng khách trả thuộc loại `Hàng hỏng` / `Hàng hết hạn` và cần tiêu hủy. |
| Ghi nhận & duyệt nhập hàng (`UC11`) | `include` | Cập nhật tồn kho & Ghi nhật ký | Chỉ thực hiện cộng tồn khi phiếu được duyệt `Đã xác nhận`. |
| Tạo phiếu chuyển kho (`UC18`) | `include` | Kiểm tra tồn kho gửi & tuyến hợp lệ | Bắt buộc kiểm tra đủ `Hàng bán được` và cấm chuyển về Tổng kho. |
| Xác nhận nhận hàng chuyển (`UC20`) | `extend` | Xử lý chênh lệch chuyển kho | Chỉ phát sinh khi kết thúc đợt giao cuối mà `SoLuongNhan < SoLuongXuat`. |
| Phê duyệt điều chỉnh kiểm kê (`UC17`) | `include` | Cập nhật tồn kho & Ghi nhật ký | Tự động bù trừ `SoLuongThucTe - SoLuongHeThong` khi có chênh lệch. |

---

## VI. MÔ TẢ CHI TIẾT 9 QUY TRÌNH NGHIỆP VỤ VÀ BÁO CÁO ĐẦU RA

### 1. Quy trình đăng nhập và phân quyền
**Trình tự:** Nhập tài khoản & mật khẩu → Khóa dòng `TAI_KHOAN` → Kiểm tra trạng thái & thời hạn khóa 24h → So khớp mật khẩu BCrypt → Xác định vai trò & chi nhánh/kho → Cấp phiên giao diện theo quyền.
- Hệ thống không cho phép người dùng đã `Ngừng hoạt động` (nghỉ việc) hoặc đang `Bị khóa` đăng nhập; đồng thời mọi truy vấn sau đăng nhập đều đi qua kiểm soát vai trò và phạm vi đơn vị.

### 2. Quy trình quản lý chi nhánh, nhân viên và tài khoản
- **Quản lý chi nhánh:** Admin thêm chi nhánh mới (`sp_ThemChiNhanh`) sẽ **tạo nguyên tử đồng thời 01 `CHI_NHANH` và 01 `KHO` chi nhánh** gắn 1–1. Khi Admin đổi trạng thái chi nhánh sang `Ngừng hoạt động` (`sp_CapNhatChiNhanh`), hệ thống kiểm tra `fn_KhoConPhieuChoXuLy` (chặn nếu còn chứng từ chưa hoàn tất), sau đó Trigger `trg_CHI_NHANH_DongBoTrangThaiKho` tự động đồng bộ `KHO.TrangThai`.
- **Quản lý nhân viên:** Admin quản lý toàn bộ nhân sự và được phép điều chuyển chức vụ/đơn vị (`@DoiPhanCong = 1`); Quản lý CN chỉ được thêm/sửa NV bán hàng và NV kho thuộc chi nhánh mình. Mỗi chi nhánh tối đa **01 Quản lý chi nhánh (`VT02`)**. Nhân viên nghỉ việc được chuyển `TAI_KHOAN.TrangThaiHoatDong = N'Ngừng hoạt động'` thay vì xóa cứng để bảo toàn lịch sử chứng từ.
- **Quản lý tài khoản:** Admin cấp duy nhất 01 tài khoản cho mỗi nhân viên (`UNIQUE` trên `MaNV`), có quyền khóa/mở khóa và đặt lại mật khẩu, nhưng không được tự khóa chính mình.

### 3. Quy trình quản lý kho, sản phẩm, giá bán, đối tác và khuyến mãi
- **Kho:** Chỉ Admin cập nhật thông tin/trạng thái kho (`sp_CapNhatKho`); không được ngừng hoạt động kho còn chứng từ treo hoặc đang vận chuyển.
- **Sản phẩm & Giá bán:** Khi thêm sản phẩm mới (`sp_ThemSanPham`), bắt buộc nhập `@GiaKhoiTao > 0` để khởi tạo ngay dòng đầu tiên trong `LICH_SU_GIA_BAN` (`GiaCu = 0, GiaMoi = @GiaKhoiTao`). Khi điều chỉnh giá (`sp_CapNhatGiaBan`), `NgayBatDauApDung` phải từ hiện tại trở đi, `GiaCu` tự lấy từ mức giá hiệu lực liền kề và **không làm thay đổi giá các hóa đơn cũ đã lập**.
- **Khuyến mãi:** Admin tạo chương trình (`sp_ThemKhuyenMai`) với `NgayKetThuc > NgayBatDau`, chọn hình thức `Phần trăm` (`0 < MucGiam <= 100`) hoặc `Tiền mặt` (`0 < MucGiam <= Giá bán tại ngày bắt đầu`). Khi bán, hệ thống tự động chọn mức giảm thực tế lớn nhất trên từng sản phẩm.
- **Nhà cung cấp & Khách hàng:** Admin quản lý `NHA_CUNG_CAP` (kèm trạng thái `Đang hoạt động`/`Ngừng hoạt động` ở Migration `008`); Admin, Quản lý CN và NV bán hàng quản lý hồ sơ `KHACH_HANG` để gắn `MaKH` vào hóa đơn.

### 4. Quy trình nhập hàng từ nhà cung cấp
**Trình tự:** Lập phiếu dự kiến (`Chờ xác nhận`) → Hàng về kho → NV kho kiểm đếm & ghi nhận thực nhận + phân loại 3 trạng thái chất lượng → Admin (`K00`) / Quản lý CN (kho CN) phê duyệt (`Đã xác nhận`) → Cộng tồn kho & tính `TongTien` theo thực nhận → Ghi nhật ký `Nhập hàng`.

- **Quy tắc bắt buộc:** Mỗi lần nhập lập 01 phiếu riêng; lập phiếu chưa cộng tồn; chỉ NV kho ghi nhận thực nhận; chỉ người có thẩm quyền phê duyệt; số lượng cộng kho và tính tiền luôn căn cứ trên `SoLuongThucNhan`, không dùng `SoLuongDuKien`.
- **Ví dụ minh họa:** Phiếu `PN05` dự kiến nhập 100 sản phẩm `SP01` với đơn giá 20.000đ. Hàng về thực tế 95 sản phẩm (gồm 90 `Hàng bán được`, 3 `Hàng hỏng`, 2 `Chờ kiểm tra`). Khi Quản lý duyệt: tồn kho được cộng đúng 95 sản phẩm vào đúng 3 trạng thái tương ứng và `TongTien = 95 × 20.000 = 1.900.000đ` (không cộng 100).

### 5. Quy trình bán hàng và ghi nhận thanh toán
**Trình tự:** Chọn sản phẩm & số lượng → Khóa & kiểm tra tồn `Hàng bán được` tại kho chi nhánh → Tự động tra `LICH_SU_GIA_BAN` và `KHUYEN_MAI` tốt nhất → Tính thành tiền từng dòng & tổng hóa đơn → Ghi nhận thanh toán (`Tiền mặt` / `Chuyển khoản thủ công`) → Lưu `HOA_DON`/`CT_HOA_DON` & trừ tồn trong cùng 01 transaction → Ghi nhật ký `Bán hàng`.

- **Công thức tính tiền:**
  - Khuyến mãi `Phần trăm`: `MucGiamGia = DonGia × (MucGiam / 100)`
  - Khuyến mãi `Tiền mặt`: `MucGiamGia = MIN(MucGiam, DonGia)`
  - Giá bán sau giảm: `GiaBanSauGiam = DonGia - MucGiamGia` (luôn `>= 0`)
  - Thành tiền dòng: `ThanhTien = SoLuong × GiaBanSauGiam`
  - Tổng tiền hóa đơn: `TongTien = SUM(ThanhTien)`
- **Ví dụ minh họa:** Khách mua 2 sản phẩm `SP01` (đơn giá 100.000đ, giảm 10% → 90.000đ/SP → 180.000đ) và 1 sản phẩm `SP02` (đơn giá 50.000đ, không KM → 50.000đ). Tổng tiền hóa đơn = **230.000đ**; toàn bộ `DonGia`, `MaKM`, `MucGiamGia`, `GiaBanSauGiam`, `ThanhTien` được lưu cố định trên `CT_HOA_DON`.

### 6. Quy trình đổi/trả hàng và luồng xử lý hàng hủy
**Trình tự đổi/trả:** Khách mang hóa đơn gốc trong vòng **3 ngày** đến đúng chi nhánh đã mua → NV bán hàng kiểm tra số lượng còn được phép trả → Phân loại tình trạng hàng & chọn cách xử lý (`Đổi sản phẩm`, `Nhập lại kho` hoặc `Hủy/Loại bỏ`) → Lập `PHIEU_TRA_HANG` (`Chờ xác nhận`) → Quản lý CN xác nhận (`Đã xác nhận`) → Cập nhật `TON_KHO` & ghi nhật ký (`Đổi hàng` / `Trả hàng`).

**Bảng phân loại tình trạng hàng trả và hướng xử lý kho:**

| Tình trạng hàng (`TinhTrangHang`) | Xử lý trên `TON_KHO` khi xác nhận phiếu trả | Luồng tiếp theo (nếu có) |
| :--- | :--- | :--- |
| **`Hàng bán được`** | Cộng lại vào tồn kho `Hàng bán được` (nếu `Đổi sản phẩm` hoặc `Nhập lại kho`). | Có thể tiếp tục bán bình thường. |
| **`Chờ kiểm tra`** | Cộng vào tồn kho `Chờ kiểm tra` (không tính vào tồn bán được). | Chờ kiểm tra kỹ thuật / kiểm kê để phân loại lại. |
| **`Hàng hỏng`** | Cộng vào tồn kho `Hàng hỏng` (hoặc loại bỏ ngay nếu `Hủy/Loại bỏ`). | NV kho lập phiếu `HANG_HUY` (`Chờ duyệt`) → Quản lý CN / Admin duyệt (`Đã duyệt`) → trừ tồn `Hàng hỏng` & ghi `Hủy hàng`. |
| **`Hàng hết hạn`** | Cộng vào tồn kho `Hàng hết hạn` (hoặc loại bỏ ngay nếu `Hủy/Loại bỏ`). | NV kho lập phiếu `HANG_HUY` (`Chờ duyệt`) → Quản lý CN / Admin duyệt (`Đã duyệt`) → trừ tồn `Hàng hết hạn` & ghi `Hủy hàng`. |

**Bảng xử lý các trường hợp ngoại lệ trong đổi/trả và hủy hàng:**

| Trường hợp ngoại lệ | Cách hệ thống xử lý |
| :--- | :--- |
| Hóa đơn không tồn tại hoặc quá 3 ngày (`fn_SoNgayDoiTra()`) | Từ chối lập phiếu trả hàng (`THROW 50001`). |
| Khách đổi/trả tại chi nhánh khác nơi mua ban đầu | Chặn lập phiếu, yêu cầu xử lý tại đúng chi nhánh đã lập hóa đơn. |
| Tổng số lượng trả (lần trước + lần này) vượt số lượng mua | Chặn ngay khi lập và khóa `HOA_DON`/`CT_HOA_DON` để kiểm tra lại khi xác nhận (chống 2 phiếu xác nhận cùng lúc). |
| Sản phẩm đổi khác danh mục hoặc kho không đủ `Hàng bán được` | Từ chối xác nhận đổi hàng cho tới khi chọn đúng sản phẩm cùng danh mục còn đủ tồn. |
| Phiếu trả hàng hoặc phiếu hủy hàng bị Quản lý/Admin `Từ chối` | Không làm thay đổi tồn kho; hàng hỏng/hết hạn giữ nguyên trạng thái trong `TON_KHO`. |

### 7. Quy trình kiểm kê kho định kỳ
**Trình tự:** Admin (`K00`) hoặc Quản lý CN (kho CN) mở đợt kiểm kê (`Đang kiểm kê`) → Chụp snapshot `SoLuongHeThong` từ `TON_KHO` và **tạm khóa mọi biến động tồn kho khác** trên kho này (`fn_KhoDangKiemKe = 1`) → NV kho kiểm đếm từng `(MaSP, TrangThaiHang)`, nhập `SoLuongThucTe` & bắt buộc nhập `NguyenNhan` nếu lệch → Gửi duyệt (`Chờ phê duyệt`) → Admin/Quản lý duyệt (`Đã phê duyệt`) → Tự động điều chỉnh tồn theo chênh lệch `SoLuongThucTe - SoLuongHeThong` (ghi `Điều chỉnh kiểm kê`) và mở khóa kho.

- **Ví dụ minh họa:** Tại kho `K03`, `SP06` (`Hàng bán được`) có `SoLuongHeThong = 100`, NV kho đếm thực tế `95` (chênh lệch `-5`, ghi rõ nguyên nhân thất thoát). Khi Quản lý `NV10` phê duyệt, tồn `K03/SP06` giảm từ `100` xuống `95` và nhật ký ghi `SoLuongTruoc = 100, SoLuongThayDoi = -5, SoLuongSau = 95, LoaiNghiepVu = N'Điều chỉnh kiểm kê'`. Nếu khớp (`100 = 100`), không tạo dòng điều chỉnh tồn.

### 8. Quy trình chuyển kho giữa các chi nhánh
**Phạm vi tuyến hợp lệ:** Hỗ trợ **Tổng kho `K00` → Kho chi nhánh** và **Kho chi nhánh A → Kho chi nhánh B**. **Cấm chuyển hàng ngược về Tổng kho** (chặn ở cả SP lẫn Trigger `trg_PHIEU_CHUYEN_KiemTraKhoHopLe`).

**Quy định phê duyệt và xử lý chênh lệch (đồng bộ với `fn_NguoiDuyetChuyenKho`):**

| Tuyến chuyển kho | Người có thẩm quyền phê duyệt / xử lý chênh lệch | Nguyên tắc |
| :--- | :--- | :--- |
| Tổng kho `K00` → Kho chi nhánh | **Admin (`VT01`)** hoặc **Quản lý CN của kho nhận (`VT02`)** | Chỉ cần **01 người** có thẩm quyền duyệt (khóa phiếu bằng `UPDLOCK, HOLDLOCK` chống duyệt trùng). |
| Kho chi nhánh A → Kho chi nhánh B | **Admin (`VT01`)** hoặc **Quản lý CN của kho gửi / kho nhận (`VT02`)** | Chỉ cần **01 người** có thẩm quyền duyệt; không yêu cầu duyệt kép. |

- **Ví dụ minh họa:** Kho `K00` xuất chuyển 50 sản phẩm `SP03` sang `K02`. Sau khi xuất: tồn `K00` giảm 50, `SoLuongDangVanChuyen = 50` (không tính là tồn bán được ở cả 2 kho). Đợt 1 `K02` nhận 30 sản phẩm → tồn `K02` tăng 30, phiếu sang `Nhận một phần`, `SoLuongDangVanChuyen = 20`. Đợt cuối `K02` chỉ nhận thêm 18 sản phẩm (`@LaDotCuoi = 1`) → tồn `K02` tăng 18 (tổng nhận 48), `SoLuongChenhLech = 2`, phiếu sang `Chờ xử lý chênh lệch`. Sau khi Admin/Quản lý xác minh và ghi `NoiDungXuLyChenhLech`, phiếu mới được chốt `Đã hoàn tất`.

### 9. Quy trình thống kê và Hệ thống Báo cáo đầu ra

Mọi báo cáo đều kiểm soát phạm vi dữ liệu `BR02/BR03` theo tài khoản đăng nhập (`VT01` xem toàn hệ thống; `VT02` xem chi nhánh/kho mình; `VT04` chỉ xem các báo cáo kho thuộc kho được phân công).

| STT | Nhóm báo cáo đầu ra | View / Function / SP thực tế trong repo | Ý nghĩa & cách tổng hợp dữ liệu |
| :-: | :--- | :--- | :--- |
| 1 | **Báo cáo Nhập – Xuất – Tồn theo kỳ** | `VW_BaoCaoNhapXuatTon`, `SP_ThongKeNhapXuatTon`, `sp_BaoCaoXuatNhapTon` | Tính `TonDau`, `TongNhap`, `TongXuat`, `DieuChinhVaBienDongKhac`, `TonCuoi` theo kho/SP/trạng thái. `SP_ThongKeNhapXuatTon` dùng hàm cửa sổ `LAG()` kiểm tra đứt chuỗi nhật ký (`KetQuaKiemTra`); `sp_BaoCaoXuatNhapTon` neo tồn hiện tại trừ ngược biến động sau kỳ. |
| 2 | **Báo cáo Doanh thu (ngày, tháng, năm, chi nhánh, PTTT)** | `VW_DoanhThuTheoNgay`, `VW_DoanhThuTheoThang`, `VW_DoanhThuTheoChiNhanh`, `vw_DoanhThuThang`, `SP_ThongKeDoanhThuChiNhanh`, `SP_ThongKeDoanhThuThoiGian`, `sp_ThongKeDoanhThu`, `FN_TinhDoanhThu` | Chỉ tính `HOA_DON.TrangThai = N'Đã thanh toán'`, gom chi tiết giảm giá theo `MaHD` trước khi nối để không nhân bản `TongTien`; giữ cả chi nhánh chưa có hóa đơn (`LEFT JOIN`); thống kê cơ cấu `Tiền mặt` vs `Chuyển khoản thủ công`. *(Lưu ý: Doanh thu bán hàng không đồng nhất với lợi nhuận).* |
| 3 | **Báo cáo Top Sản phẩm bán chạy** | `VW_SanPhamBanChay`, `SP_ThongKeSanPhamBanChay`, `sp_TopSanPhamBanChay`, `FN_TongSoLuongSanPhamBan` | Tổng hợp số lượng bán gộp và doanh thu từ `CT_HOA_DON` – `HOA_DON` (`Đã thanh toán`), xếp hạng bằng `DENSE_RANK()`, hỗ trợ sắp theo `SO_LUONG` hoặc `DOANH_THU`. |
| 4 | **Báo cáo Tồn kho đa trạng thái & Cảnh báo tồn** | `VW_TonKhoTheoChiNhanh`, `VW_BaoCaoTonKhoTheoTrangThai`, `vw_TonKhoChiTiet`, `vw_TonKhoTongHop`, `vw_CanhBaoTonKho`, `sp_TraCuuTonKho`, `sp_ThongKeTonKho`, `FN_TinhSoLuongTonKho` | Tách rõ 4 trạng thái trong `TON_KHO` kết hợp `DangChuyenDi`/`DangChuyenDen` từ `CHI_TIET_PHIEU_CHUYEN`; cảnh báo sớm khi `HangBanDuoc <= 10` hoặc có hàng hỏng/hết hạn/chờ kiểm tra tồn đọng. |
| 5 | **Báo cáo Nhập hàng & Chênh lệch NCC** | `VW_LichSuNhapHang`, `VW_BaoCaoNhapHang`, `SP_TraCuuLichSuNhapHang`, `sp_ThongKeNhapHang` | Tổng hợp giá trị nhập từ phiếu `Đã xác nhận` theo kho/NCC/sản phẩm và tính tỷ lệ chênh lệch giữa dự kiến và thực nhận (`TyLeChenhLechPct`). |
| 6 | **Báo cáo Chuyển kho & Hàng đang vận chuyển** | `VW_LichSuChuyenKho`, `VW_HangDangVanChuyen`, `SP_TraCuuLichSuChuyenKho` | Theo dõi toàn bộ tiến trình lập/duyệt/xuất/nhận/chênh lệch và liệt kê các lô hàng đang đi đường (`SoLuongDangVanChuyen > 0`). |
| 7 | **Báo cáo Kiểm kê, Đổi/Trả, Hủy hàng, Hóa đơn & Nhật ký** | `VW_KetQuaKiemKe` (`SP_ThongKeKetQuaKiemKe`), `VW_LichSuTraHang` (`SP_TraCuuLichSuTraHang`), `VW_DanhSachHoaDon` (`SP_TraCuuHoaDon`), `VW_HangHuy`, `VW_NhatKyBienDongTonKho` (`sp_TraCuuLichSuTonKho`), `vw_ChungTuChoXuLy` | Tính động chênh lệch kiểm kê (`Thừa hàng`/`Thiếu hàng`/`Khớp`), tra cứu lịch sử đổi/trả, hủy hàng, kiểm toán toàn bộ nhật ký biến động và gom 5 loại chứng từ chờ duyệt trong `vw_ChungTuChoXuLy`. |

---

## VII. PHÂN TÍCH VÀ XÁC ĐỊNH 10 QUY TẮC NGHIỆP VỤ (`BR01 – BR10`)

### `BR01` — Quy định phân công nhân viên và tổ chức kho
- Mỗi nhân viên có duy nhất 01 vai trò (`VAI_TRO`) và liên kết 1–1 với tối đa 01 tài khoản (`TAI_KHOAN.MaNV` là `UNIQUE`).
- `VT01` (Admin): `MaChiNhanh IS NULL` và `MaKho IS NULL`.
- `VT02` (Quản lý CN) & `VT03` (NV bán hàng): gắn đúng 01 chi nhánh (`MaChiNhanh NOT NULL`, `MaKho IS NULL`); mỗi chi nhánh tối đa 01 Quản lý chi nhánh đang hoạt động (`UX_NHAN_VIEN_OneBranchManager`).
- `VT04` (NV kho): gắn đúng 01 kho (`MaKho NOT NULL`, `MaChiNhanh IS NULL`, có thể là Tổng kho `K00` hoặc kho chi nhánh).
- Toàn hệ thống có duy nhất 01 Tổng kho (`UX_ChiMotTongKho`, `MaChiNhanh IS NULL`) và mỗi chi nhánh gắn đúng 01 kho chi nhánh (`UQ_Kho_MaChiNhanh`, `UX_KHO_OneWarehousePerBranch`).

**Ví dụ khớp dữ liệu mẫu thực tế trong CSDL (`02_seed_data_TV2_Linh.sql`):**

| Mã NV | Tài khoản | Vai trò | `MaChiNhanh` | `MaKho` | Ghi chú |
| :---: | :--- | :--- | :---: | :---: | :--- |
| `NV01` | `admin_vana` | `VT01` — Admin | `NULL` | `NULL` | Quản trị toàn hệ thống & duyệt Tổng kho `K00` |
| `NV02` | `ql_thib` | `VT02` — Quản lý CN | `CN01` | `NULL` | Quản lý chi nhánh Triều Khúc (kho `K01`) |
| `NV03` | `bh_vanc` | `VT03` — NV bán hàng | `CN01` | `NULL` | Bán hàng tại chi nhánh `CN01` |
| `NV04` | `kho_vand` | `VT04` — NV kho | `NULL` | `K01` | Phụ trách kho chi nhánh Triều Khúc (`K01`) |
| `NV05` | `kho_vane` | `VT04` — NV kho | `NULL` | `K00` | Phụ trách Tổng kho Hà Nội (`K00`) |

### `BR02` — Quy định phân quyền
- Admin quản trị toàn hệ thống, duyệt nhập/kiểm kê/hủy tại Tổng kho `K00` và duyệt mọi phiếu chuyển kho.
- Quản lý chi nhánh duyệt nghiệp vụ nhập/kiểm kê/hủy tại kho chi nhánh mình, xác nhận phiếu trả hàng chi nhánh mình và duyệt chuyển kho liên quan kho mình.
- Nhân viên bán hàng chỉ lập hóa đơn và phiếu trả hàng tại chi nhánh mình; Nhân viên kho chỉ tác nghiệp tại kho mình và **không được tự duyệt** chứng từ.
- Quyền được kiểm tra bắt buộc ở cả **tầng SQL Server** (5 Role + `DENY` bảng + SP) và **tầng Backend**, không chỉ ẩn nút trên giao diện.

### `BR03` — Quy định phân tách dữ liệu
- Dữ liệu danh mục (`DANH_MUC`, `SAN_PHAM`, `LICH_SU_GIA_BAN`, `NHA_CUNG_CAP`, `KHUYEN_MAI`) dùng chung tập trung; dữ liệu giao dịch (`TON_KHO`, `HOA_DON`, `PHIEU_NHAP`, `PHIEU_TRA_HANG`, `PHIEU_KIEM_KE`, `HANG_HUY`) cô lập theo `MaChiNhanh`/`MaKho`.
- Cấm người dùng giả mạo `MaChiNhanh`/`MaKho` trong request; mọi SP đều xác định lại đơn vị quyền hạn từ phiên đăng nhập thực tế.

### `BR04` — Quy định trạng thái chứng từ và tài khoản
Mọi chứng từ và tài khoản chỉ được mang các giá trị trạng thái hợp lệ được khóa bằng ràng buộc `CHECK` (đồng bộ sau Migrations `006` & `007`), đi theo vòng đời một chiều (không đảo ngược từ trạng thái kết thúc) và bắt buộc có người duyệt khi chuyển sang trạng thái đã xử lý:

| Đối tượng / Bảng | Các giá trị trạng thái hợp lệ trong SQL (`CHECK`) | Ràng buộc nghiệp vụ đi kèm |
| :--- | :--- | :--- |
| **`TAI_KHOAN`** | `Đang hoạt động`, `Bị khóa`, `Ngừng hoạt động` | Sai 5 lần → khóa tạm 24h (`ThoiDiemKhoa`); sai tiếp 3 lần sau tự mở → khóa vĩnh viễn. |
| **`HOA_DON`** | `Đã thanh toán` | Hoàn tất bán hàng = đã thanh toán; không xóa hoặc sửa trực tiếp hóa đơn đã lập. |
| **`PHIEU_NHAP`** | `Chờ xác nhận`, `Nhận một phần`, `Đã xác nhận`, `Từ chối`, `Đã hủy` | `CHK_PhieuNhap_NguoiDuyet`: chờ xác nhận thì `NguoiDuyet IS NULL`; đã xác nhận thì `NguoiDuyet IS NOT NULL`. |
| **`PHIEU_CHUYEN`** | `Chờ duyệt`, `Đã duyệt`, `Đang vận chuyển`, `Nhận một phần`, `Chờ xử lý chênh lệch`, `Đã hoàn tất`, `Từ chối`, `Đã hủy` | `CHK_PhieuChuyen_TrangThai_NghiepVu` & `CHK_PhieuChuyen_MocThoiGian` (`NgayLap <= NgayDuyet <= NgayXuat <= NgayNhan <= ThoiDiemXuLyChenhLech`); mọi đổi trạng thái ghi vào `LICH_SU_TRANG_THAI_PHIEU_CHUYEN`. |
| **`PHIEU_TRA_HANG`** | `Chờ xác nhận`, `Đã xác nhận`, `Từ chối`, `Đã hủy` | `CHK_PTH_NguoiXacNhan`: chỉ khi `Đã xác nhận` mới có `NguoiXacNhan` và cập nhật tồn kho. |
| **`PHIEU_KIEM_KE`** | `Đang kiểm kê`, `Chờ phê duyệt`, `Đã phê duyệt`, `Từ chối`, `Đã hủy` | `CHK_PKK_NguoiDuyet`: chỉ khi `Đã phê duyệt` mới điều chỉnh tồn kho. |
| **`HANG_HUY`** | `Chờ duyệt`, `Đã duyệt`, `Từ chối`, `Đã hủy`, `Đã hủy phiếu` | `CHK_HangHuy_NguoiDuyet`: trạng thái phê duyệt chuẩn là **`Đã duyệt`** (thống nhất ở Migration `007` & `sp_DuyetPhieuHuy`). |

### `BR05` — Quy định nhập kho
- Phiếu nhập phải có kho nhận đang hoạt động, NCC hợp lệ, ít nhất 1 sản phẩm với `SoLuongDuKien > 0` và `DonGiaNhap > 0`.
- Lập phiếu không làm tăng tồn; NV kho ghi nhận `SoLuongThucNhan >= 0` thỏa `SoLuongThucNhan = SoLuongHangBanDuoc + SoLuongHangHong + SoLuongChoKiemTra` (`CHK_CTPN_ReceiptStateSum`).
- Chỉ khi Admin (`K00`) hoặc Quản lý CN (kho CN) phê duyệt `Đã xác nhận` mới cộng tồn kho và tính `TongTien` theo `SoLuongThucNhan`. Không duyệt lặp phiếu đã xử lý.

### `BR06` — Quy định lập hóa đơn và thanh toán
- Chỉ `VT03` lập hóa đơn cho chi nhánh mình; phương thức thanh toán là `Tiền mặt` hoặc `Chuyển khoản thủ công`.
- Không cho phép bán vượt tồn `Hàng bán được` tại kho chi nhánh; thiếu tồn bất kỳ dòng nào phải `ROLLBACK` toàn bộ hóa đơn.
- Lưu hóa đơn và trừ tồn phải thực hiện trong cùng 01 Transaction; snapshot `DonGia`, `MaKM`, `MucGiamGia`, `GiaBanSauGiam`, `ThanhTien` lưu cố định trên `CT_HOA_DON`.

### `BR07` — Quy định chuyển hàng giữa các kho
- `KhoGui <> KhoNhan` (`CHK_KhoGui_KhoNhan`), cả 2 kho đều `Đang hoạt động` và **cấm chuyển hàng về Tổng kho** (`trg_PHIEU_CHUYEN_KiemTraKhoHopLe`).
- Chỉ chuyển hàng `Hàng bán được`; trừ tồn kho gửi khi xuất (`Xuất chuyển kho`), theo dõi riêng `SoLuongDangVanChuyen`, cộng tồn kho nhận theo `SoLuongNhan` thực tế từng đợt (`Nhận chuyển kho`).
- Nếu đợt cuối nhận thiếu phải ghi `SoLuongChenhLech`, chuyển `Chờ xử lý chênh lệch` và chỉ được `Đã hoàn tất` sau khi người có thẩm quyền ghi `NoiDungXuLyChenhLech`.

### `BR08` — Quy định đổi/trả hàng và xử lý hàng hủy
- Chỉ nhận đổi/trả từ hóa đơn `Đã thanh toán`, tại đúng chi nhánh mua ban đầu, trong thời hạn cố định **3 ngày** (`fn_SoNgayDoiTra()`).
- Tổng lượng trả qua nhiều phiếu `Đã xác nhận` không được vượt quá `CT_HOA_DON.SoLuong`; tuyệt đối **không xóa hóa đơn gốc**.
- Hỗ trợ 3 cách xử lý (`Đổi sản phẩm`, `Nhập lại kho`, `Hủy/Loại bỏ`). Với `Đổi sản phẩm`: sản phẩm đổi phải cùng danh mục (`MaDanhMuc`), đổi 1–1 (`SoLuongDoi = SoLuongTra`) và kho chi nhánh còn đủ `Hàng bán được`.
- Hàng hỏng/hết hạn chỉ bị loại khỏi `TON_KHO` sau khi phiếu `HANG_HUY` được phê duyệt sang `Đã duyệt`.

### `BR09` — Quy định kiểm kê và điều chỉnh tồn kho
- Kiểm kê theo từng kho và từng `(MaSP, TrangThaiHang)`; chụp `SoLuongHeThong` tại thời điểm mở đợt.
- Trong suốt thời gian phiếu ở trạng thái `Đang kiểm kê` / `Chờ phê duyệt`, **tạm dừng toàn bộ nghiệp vụ làm biến động tồn kho khác** trên kho đó (`fn_KhoDangKiemKe`).
- Dòng có chênh lệch (`SoLuongThucTe <> SoLuongHeThong`) bắt buộc có `NguyenNhan`; NV kho không tự duyệt điều chỉnh; mọi điều chỉnh sau duyệt đều ghi `SoLuongTruoc`, `SoLuongThayDoi`, `SoLuongSau` vào `LICH_SU_BIEN_DONG_TON_KHO`.

### `BR10` — Quy định khuyến mãi
- Chương trình khuyến mãi bắt buộc `NgayKetThuc > NgayBatDau` (`CHK_KhuyenMai_Ngay`), áp dụng riêng theo từng sản phẩm (`CHI_TIET_KHUYEN_MAI`), hình thức `Phần trăm` (`0 < MucGiam <= 100`) hoặc `Tiền mặt` (`0 < MucGiam <= Giá bán`).
- Khi một sản phẩm trùng nhiều khuyến mãi còn hiệu lực tại thời điểm bán, hệ thống tự chọn chương trình có mức giảm quy ra tiền lớn nhất (`fn_KhuyenMaiTotNhat`), đảm bảo `GiaBanSauGiam >= 0` và không hồi tố hóa đơn đã lập.

---

## VIII. TỔNG HỢP ẢNH HƯỞNG ĐẾN THIẾT KẾ CSDL (26 BẢNG 3NF) & YÊU CẦU KỸ THUẬT

### 1. Thiết kế các bảng xương sống trọng tâm

#### a. Bảng `KHO` (Quản lý Tổng kho độc lập và Kho chi nhánh 1–1)

| Thuộc tính | Kiểu dữ liệu | Khóa / Ràng buộc | Ý nghĩa |
| :--- | :--- | :--- | :--- |
| `MaKho` | `VARCHAR(20)` | `PK` | Mã kho (`K00`, `K01..K07`, `KCN08`). |
| `TenKho` | `NVARCHAR(200)` | `NOT NULL` | Tên kho hàng. |
| `LoaiKho` | `NVARCHAR(50)` | `CHK_Kho_LoaiKho`, `UX_ChiMotTongKho` | `Tổng kho` hoặc `Kho chi nhánh`; Filtered Unique Index chặn Tổng kho thứ 2. |
| `MaChiNhanh` | `VARCHAR(20)` | `FK → CHI_NHANH`, `UQ_Kho_MaChiNhanh`, `UX_KHO_OneWarehousePerBranch`, `CHK_Logic_LoaiKho` | `NULL` nếu là Tổng kho; `NOT NULL` và duy nhất nếu là Kho chi nhánh. |
| `DiaChiKho` | `NVARCHAR(500)` | `NULL` | Địa chỉ vật lý của kho. |
| `TrangThai` | `NVARCHAR(50)` | `DEFAULT N'Đang hoạt động'`, `CHK_Kho_TrangThai` | `Đang hoạt động` hoặc `Ngừng hoạt động` (đồng bộ từ `CHI_NHANH` qua Trigger). |

#### b. Bảng `TON_KHO` (Quản lý tồn kho theo từng kho và 4 trạng thái hàng)

| Thuộc tính | Kiểu dữ liệu | Khóa / Ràng buộc | Ý nghĩa |
| :--- | :--- | :--- | :--- |
| `MaKho` | `VARCHAR(20)` | `PK, FK → KHO` | Mã kho lưu trữ. |
| `MaSP` | `VARCHAR(20)` | `PK, FK → SAN_PHAM` | Mã sản phẩm. |
| `TrangThaiHang` | `NVARCHAR(50)` | `PK`, `CHECK` (4 trạng thái) | `Hàng bán được`, `Hàng hỏng`, `Chờ kiểm tra`, `Hàng hết hạn`. |
| `SoLuongTon` | `INT` | `NOT NULL DEFAULT 0`, `CHECK (>= 0)` | Số lượng tồn của đúng trạng thái hàng đó, tuyệt đối không âm. |
| `NgayCapNhat` | `DATETIME2` | `NOT NULL DEFAULT SYSDATETIME()` | Thời điểm cập nhật gần nhất (tự đồng bộ bởi Trigger #1). |

**Ví dụ minh họa phân tách tồn kho trên `TON_KHO`:**

| `MaKho` | `MaSP` | `TrangThaiHang` | `SoLuongTon` | Ý nghĩa tính toán |
| :---: | :---: | :--- | :---: | :--- |
| `K01` | `SP01` | `Hàng bán được` | `80` | **Tồn khả dụng để bán / chuyển kho = 80** |
| `K01` | `SP01` | `Chờ kiểm tra` | `10` | Không tính vào tồn bán được |
| `K01` | `SP01` | `Hàng hỏng` | `5` | Chờ lập & duyệt `HANG_HUY` |
| `K01` | `SP01` | `Hàng hết hạn` | `2` | Chờ lập & duyệt `HANG_HUY` |
| — | — | **Tổng tồn thực tế tại kho `K01`** | **97** | `80 + 10 + 5 + 2 = 97` *(chưa gồm hàng `Đang vận chuyển` ở `CHI_TIET_PHIEU_CHUYEN`)* |

#### c. Bảng `LICH_SU_GIA_BAN` (Lưu vết lịch sử giá theo thời điểm áp dụng)

| Thuộc tính | Kiểu dữ liệu | Khóa / Ràng buộc | Ý nghĩa |
| :--- | :--- | :--- | :--- |
| `MaSP` | `VARCHAR(20)` | `PK, FK → SAN_PHAM` | Mã sản phẩm. |
| `NgayBatDauApDung` | `DATETIME2` | `PK` | Thời điểm mức giá mới bắt đầu có hiệu lực (không trùng trên cùng `MaSP`). |
| `GiaCu` | `DECIMAL(18,2)` | `NOT NULL`, `CHECK (>= 0)` | Giá bán trước thời điểm thay đổi (`0` khi khởi tạo sản phẩm mới). |
| `GiaMoi` | `DECIMAL(18,2)` | `NOT NULL`, `CHECK (>= 0)` | Giá bán mới được áp dụng cho các hóa đơn lập từ mốc thời gian này. |

#### d. Bảng `LICH_SU_BIEN_DONG_TON_KHO` (Sổ nhật ký tồn kho bất biến)
- Lưu đầy đủ: `MaBD` (`IDENTITY`), `MaKho`, `MaSP`, `LoaiNghiepVu` (`Nhập hàng`, `Bán hàng`, `Trả hàng`, `Đổi hàng`, `Xuất chuyển kho`, `Nhận chuyển kho`, `Điều chỉnh kiểm kê`, `Hủy hàng`), `SoLuongTruoc`, `SoLuongThayDoi`, `SoLuongSau`, `TrangThaiHang`, `MaChungTu`, `ThoiGian`, `NguoiThucHien`.
- Bảo vệ cứng bằng `CHK_LSBD_TinhToan` (`SoLuongTruoc + SoLuongThayDoi = SoLuongSau`) và Trigger `trg_LSBD_BaoVeNhatKyTonKho` (cấm `UPDATE`/`DELETE` và cấm `SoLuongThayDoi = 0`).

### 2. Danh mục đầy đủ 26 bảng thực thể chuẩn 3NF (khớp 100% SQL + Migrations `001..008`)

| Nhóm nghiệp vụ | Danh sách bảng thực thể (đúng tên SQL `UPPER_SNAKE_CASE`) | Khóa chính (PK) & Ghi chú chuẩn hóa 3NF |
| :--- | :--- | :--- |
| **1. Tổ chức & Bảo mật (5)** | `CHI_NHANH`, `VAI_TRO`, `KHO`, `NHAN_VIEN`, `TAI_KHOAN` | Tách `VAI_TRO`, `KHO`, `TAI_KHOAN` khỏi `NHAN_VIEN`/`CHI_NHANH` → triệt tiêu phụ thuộc bắc cầu. `NHAN_VIEN` bật Temporal (`NHAN_VIEN_LichSu`). |
| **2. Danh mục, Giá & Đối tác (5)** | `DANH_MUC`, `SAN_PHAM`, `LICH_SU_GIA_BAN`, `NHA_CUNG_CAP`, `KHACH_HANG` | Tách `DANH_MUC`, `LICH_SU_GIA_BAN` khỏi `SAN_PHAM`; thêm `KHACH_HANG` (Migration `001`) tránh lặp thông tin khách trên hóa đơn. `SAN_PHAM` bật Temporal (`SAN_PHAM_LichSu`). |
| **3. Khuyến mãi (2)** | `KHUYEN_MAI`, `CHI_TIET_KHUYEN_MAI` | Giải quyết quan hệ `N–N` qua PK tổ hợp `(MaKM, MaSP)`. `KHUYEN_MAI` bật Temporal (`KHUYEN_MAI_LichSu`). |
| **4. Tồn kho & Nhật ký (2)** | `TON_KHO`, `LICH_SU_BIEN_DONG_TON_KHO` | PK tổ hợp `(MaKho, MaSP, TrangThaiHang)` đạt 2NF/3NF; `TON_KHO` bật Temporal (`TON_KHO_LichSu`). |
| **5. Nhập hàng (2)** | `PHIEU_NHAP`, `CHI_TIET_PHIEU_NHAP` | Tách cha – con đạt 1NF/2NF; bổ sung `NguoiNhan`, `ThoiDiemNhan` (`003`) và 3 cột phân loại chất lượng (`006`). |
| **6. Bán hàng & Đổi/Trả (4)** | `HOA_DON`, `CT_HOA_DON`, `PHIEU_TRA_HANG`, `CHI_TIET_PHIEU_TRA_HANG` | `HOA_DON` thêm `MaKH`, `NgayThanhToan` (`002`); `CT_HOA_DON` lưu snapshot giá/KM có Trigger bảo vệ; `PHIEU_TRA_HANG` thêm `TongTienHoan` (`002`). |
| **7. Chuyển kho, Kiểm kê & Hủy (6)** | `PHIEU_CHUYEN`, `CHI_TIET_PHIEU_CHUYEN`, `LICH_SU_TRANG_THAI_PHIEU_CHUYEN`, `PHIEU_KIEM_KE`, `CHI_TIET_KIEM_KE`, `HANG_HUY` | Tách lịch sử trạng thái phiếu chuyển sang `LICH_SU_TRANG_THAI_PHIEU_CHUYEN` (`008`); `PHIEU_KIEM_KE` tách `NguoiLap`/`NguoiKiemKe` (`004`); `CHI_TIET_KIEM_KE` không lưu cột dư `ChenhLech`. |

**Giải trình 4 vị trí phi chuẩn hóa có kiểm soát (được ràng buộc tự động):**
1. Snapshot giá & thành tiền trên `CT_HOA_DON` (`DonGia`, `MucGiamGia`, `GiaBanSauGiam`, `ThanhTien`) — bảo toàn chứng từ bán lẻ khi bảng giá thay đổi; kiểm tra bởi `trg_CT_HOA_DON_KiemTraVaDongBoTongTien`.
2. Cột tổng tiền trên bảng cha (`HOA_DON.TongTien`, `PHIEU_NHAP.TongTien`, `PHIEU_TRA_HANG.TongTienHoan`) — tăng tốc báo cáo doanh thu/nhập hàng; đồng bộ bởi SP và Trigger #2, #3.
3. `SoLuongTruoc`, `SoLuongSau` trên `LICH_SU_BIEN_DONG_TON_KHO` — hỗ trợ kiểm tra đứt chuỗi nhanh bằng `LAG()`; bảo vệ bởi `CHK_LSBD_TinhToan` và Trigger #6.
4. `SoLuongThucNhan` song song với 3 cột phân loại chất lượng trên `CHI_TIET_PHIEU_NHAP` — khóa cân bằng tuyệt đối bởi `CHK_CTPN_ReceiptStateSum`.

### 3. Bảng tổng hợp ánh xạ `BR01 – BR10` vào các cơ chế cài đặt trong SQL Server

| Quy tắc | Bảng dữ liệu liên quan | Ràng buộc, Trigger & Stored Procedure cài đặt thực tế |
| :---: | :--- | :--- |
| **`BR01`** | `VAI_TRO`, `NHAN_VIEN`, `TAI_KHOAN`, `CHI_NHANH`, `KHO` | `CHK_NhanVien_VaiTro_DonVi`, `UX_NHAN_VIEN_OneBranchManager`, `UNIQUE(MaNV)`, `CHK_Logic_LoaiKho`, `UX_ChiMotTongKho`, `UX_KHO_OneWarehousePerBranch`. |
| **`BR02`** | `VAI_TRO`, `TAI_KHOAN`, toàn bộ bảng chứng từ | 5 DB Role/Login (`07_PhanQuyen`, `07B_TaoLogin`), `DENY` bảng trực tiếp, hàm `fn_VaiTro`, `fn_NguoiDuyetKho`, `fn_NguoiDuyetChuyenKho`, `fn_QuanLyChiNhanh`. |
| **`BR03`** | `CHI_NHANH`, `KHO`, `TON_KHO`, `HOA_DON`, `PHIEU_NHAP`, `PHIEU_CHUYEN` | Kiểm soát phạm vi bắt buộc trong 46 SP (TV3) và 9 SP báo cáo (TV5) qua `fn_ChiNhanhCuaNV`, `fn_PhamViKho`, `fn_KhoMacDinh`. |
| **`BR04`** | `TAI_KHOAN`, `HOA_DON`, `PHIEU_NHAP`, `PHIEU_CHUYEN`, `PHIEU_TRA_HANG`, `PHIEU_KIEM_KE`, `HANG_HUY`, `LICH_SU_TRANG_THAI_PHIEU_CHUYEN` | Các `CHECK` trạng thái, 5 ràng buộc `CHK_*_NguoiDuyet`, `CHK_PhieuChuyen_MocThoiGian`, `sp_DangNhap`, `trg_CHI_NHANH_DongBoTrangThaiKho`. |
| **`BR05`** | `PHIEU_NHAP`, `CHI_TIET_PHIEU_NHAP`, `TON_KHO`, `LICH_SU_BIEN_DONG_TON_KHO` | `CHK_CTPN_ReceiptStateSum`, `sp_TaoPhieuNhap` → `sp_GhiNhanThucNhan` → `sp_DuyetPhieuNhap`, `trg_CTPN_DongBoTongTienPhieuNhap`. |
| **`BR06`** | `HOA_DON`, `CT_HOA_DON`, `LICH_SU_GIA_BAN`, `KHACH_HANG`, `TON_KHO` | `sp_LapHoaDon` + `sp_CapNhatTonKho` (`UPDLOCK, HOLDLOCK`, `ORDER BY MaSP`), `SoLuongTon >= 0`, `trg_CT_HOA_DON_KiemTraVaDongBoTongTien`. |
| **`BR07`** | `PHIEU_CHUYEN`, `CHI_TIET_PHIEU_CHUYEN`, `LICH_SU_TRANG_THAI_PHIEU_CHUYEN`, `TON_KHO` | `CHK_KhoGui_KhoNhan`, `trg_PHIEU_CHUYEN_KiemTraKhoHopLe`, 5 SP điều chuyển (`sp_TaoPhieuChuyen` .. `sp_XuLyChenhLechPhieuChuyen`). |
| **`BR08`** | `PHIEU_TRA_HANG`, `CHI_TIET_PHIEU_TRA_HANG`, `HANG_HUY`, `HOA_DON`, `TON_KHO` | `fn_SoNgayDoiTra()` (3 ngày), `CHK_CTPTH_DoiHang`, `sp_TaoPhieuTraHang`, `sp_XacNhanPhieuTraHang` (khóa `HOA_DON`/`CT_HOA_DON`), `sp_LapPhieuHuy`, `sp_DuyetPhieuHuy`. |
| **`BR09`** | `PHIEU_KIEM_KE`, `CHI_TIET_KIEM_KE`, `TON_KHO`, `LICH_SU_BIEN_DONG_TON_KHO` | `fn_KhoDangKiemKe`, `sp_TaoPhieuKiemKe` → `sp_GuiKetQuaKiemKe` → `sp_DuyetKiemKe`, `CHK_LSBD_TinhToan`, `trg_LSBD_BaoVeNhatKyTonKho`. |
| **`BR10`** | `KHUYEN_MAI`, `CHI_TIET_KHUYEN_MAI`, `CT_HOA_DON` | `CHK_KhuyenMai_Ngay`, `fn_KhuyenMaiTotNhat`, `sp_ThemKhuyenMai`, `sp_CapNhatKhuyenMai`, snapshot khuyến mãi trên `CT_HOA_DON`. |

### 4. Hệ thống 6 Trigger nghiệp vụ (`10_Trigger_NghiepVu_TV3_Huy.sql`)

| STT | Tên Trigger | Bảng tác động | Nhiệm vụ bảo vệ dữ liệu |
| :-: | :--- | :--- | :--- |
| 1 | `trg_TON_KHO_CapNhatNgayVaBaoVe` | `TON_KHO` | Chặn biến động tồn tại kho `Ngừng hoạt động` (`THROW 51001`) và tự động cập nhật `NgayCapNhat`. |
| 2 | `trg_CT_HOA_DON_KiemTraVaDongBoTongTien` | `CT_HOA_DON` | Kiểm tra `ThanhTien = SoLuong * GiaBanSauGiam` (`THROW 51002`) và đồng bộ `HOA_DON.TongTien`. |
| 3 | `trg_CTPN_DongBoTongTienPhieuNhap` | `CHI_TIET_PHIEU_NHAP` | Tự động đồng bộ `PHIEU_NHAP.TongTien` theo số lượng thực nhận cho phiếu `Đã xác nhận`. |
| 4 | `trg_CHI_NHANH_DongBoTrangThaiKho` | `CHI_NHANH` | Tự động đồng bộ `KHO.TrangThai` khi chi nhánh thay đổi trạng thái hoạt động. |
| 5 | `trg_PHIEU_CHUYEN_KiemTraKhoHopLe` | `PHIEU_CHUYEN` | Chặn lập phiếu chuyển hàng về Tổng kho (`THROW 51003`) hoặc có kho ngừng hoạt động (`THROW 51004`). |
| 6 | `trg_LSBD_BaoVeNhatKyTonKho` | `LICH_SU_BIEN_DONG_TON_KHO` | Đảm bảo nhật ký bất biến (cấm `UPDATE`/`DELETE`, `THROW 51005`) và cấm ghi `SoLuongThayDoi = 0` (`THROW 51006`). |

### 5. Các yêu cầu kỹ thuật bắt buộc rút ra từ nghiệp vụ (đã kiểm chứng)

- **Giao dịch nguyên tử (ACID):** Mọi nghiệp vụ lập hóa đơn, duyệt nhập/chuyển/trả/kiểm kê/hủy đều bọc trong `BEGIN TRAN ... COMMIT/ROLLBACK` (hỗ trợ `SAVE TRANSACTION`), lỗi bất kỳ bước nào đều hoàn tác sạch.
- **Kiểm soát đồng thời & chống Deadlock:** Sử dụng khóa dòng `WITH (UPDLOCK, HOLDLOCK)` kết hợp thứ tự khóa cố định `ORDER BY MaSP`; kiểm chứng qua **7 kịch bản đồng thời 2 phiên độc lập `S1..S7`** (`09_DongThoi_Setup_TV3_Huy.sql`): bán đồng thời khi tồn còn 1 (`S1`), duyệt trùng phiếu nhập/chuyển/trả/hủy/kiểm kê (`S2, S3, S4, S6, S7`) và 2 phiếu trả khác nhau của cùng 1 hóa đơn xác nhận cùng lúc (`S5`).
- **Tối ưu hiệu năng & Lưu vết dữ liệu:** Bật **4 Temporal Table** (`SAN_PHAM`, `TON_KHO`, `NHAN_VIEN`, `KHUYEN_MAI` → `*_LichSu`) và tạo **15 Index** (`02_Temporal_Index_TV3_Huy.sql`) cho các truy vấn hóa đơn, nhật ký tồn kho, chứng từ chờ duyệt và khuyến mãi.
- **An toàn xác thực & Toàn vẹn lịch sử:** Mật khẩu lưu dạng băm BCrypt (Migration `005`); không xóa cứng nhân viên, hóa đơn hay nhật ký tồn kho; mọi thao tác xác nhận quan trọng đều lưu rõ người thực hiện và mốc thời gian.

---

## KẾT LUẬN

Bản Phân tích Nghiệp vụ và Quy tắc Nghiệp vụ này tổng hợp đầy đủ, nhất quán toàn bộ yêu cầu nghiệp vụ, ma trận phân quyền, 26 Use Case, 9 quy trình tác nghiệp, 10 quy tắc nghiệp vụ (`BR01–BR10`), cấu trúc 26 bảng chuẩn hóa 3NF, 6 Trigger, cơ chế xử lý đồng thời và hệ thống báo cáo đầu ra của dự án **Quản lý Bán hàng và Kho Đa Chi Nhánh (`QuanLyBanHangDaChiNhanh`)**. Mọi tên bảng, cột, trạng thái, ràng buộc, Trigger, View, Function và Stored Procedure trong tài liệu đều khớp hoàn toàn với mã nguồn CSDL thực tế trong kho lưu trữ, làm cơ sở chuẩn để kiểm tra tiến độ, kiểm thử tích hợp và bảo vệ đồ án.
