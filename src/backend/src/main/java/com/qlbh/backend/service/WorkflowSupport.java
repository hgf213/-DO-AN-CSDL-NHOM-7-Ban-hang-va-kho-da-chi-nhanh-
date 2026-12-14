package com.qlbh.backend.service;

import com.qlbh.backend.dto.AuthUserResponse;
import com.qlbh.backend.entity.NhanVien;
import jakarta.servlet.http.HttpServletRequest;
import lombok.RequiredArgsConstructor;
import org.springframework.dao.EmptyResultDataAccessException;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.stereotype.Component;
import org.springframework.jdbc.core.JdbcTemplate;

import java.util.List;
import java.util.NoSuchElementException;

@Component
@RequiredArgsConstructor
public class WorkflowSupport {

    static final String SELLABLE = "Hàng bán được";
    static final List<String> STOCK_STATES = List.of(
            "Hàng bán được", "Hàng hỏng", "Hàng hết hạn", "Chờ kiểm tra");

    private final JdbcTemplate jdbcTemplate;
    private final HttpServletRequest request;

    AuthUserResponse currentUser() {
        var session = request.getSession(false);
        if (session == null) {
            throw new AccessDeniedException("Chưa đăng nhập");
        }
        Object value = session.getAttribute("AUTH_USER");
        if (!(value instanceof AuthUserResponse user) || user.getMaNV() == null) {
            throw new AccessDeniedException("Phiên đăng nhập không hợp lệ");
        }
        return user;
    }

    boolean isGlobalAdmin(AuthUserResponse user) {
        String roleCode = user.getMaVaiTro() == null ? "" : user.getMaVaiTro().toUpperCase();
        String roleName = user.getTenVaiTro() == null ? "" : user.getTenVaiTro().toLowerCase();
        return "ADMIN".equals(roleCode) || "VT01".equals(roleCode)
                || roleName.contains("quản trị") || roleName.contains("admin");
    }

    boolean hasRole(AuthUserResponse user, String roleCode) {
        return roleCode.equalsIgnoreCase(user.getMaVaiTro());
    }

    void requireAnyRole(String... roleCodes) {
        AuthUserResponse user = currentUser();
        for (String roleCode : roleCodes) {
            if (hasRole(user, roleCode) || ("VT01".equals(roleCode) && isGlobalAdmin(user))) {
                return;
            }
        }
        throw new AccessDeniedException("Không có quyền thực hiện nghiệp vụ này");
    }

    void requireAdminOrBranchManager(String maChiNhanh) {
        AuthUserResponse user = currentUser();
        if (isGlobalAdmin(user)) {
            return;
        }
        if (!hasRole(user, "VT02")) {
            throw new AccessDeniedException("Chỉ Admin hoặc Quản lý chi nhánh mới được thực hiện thao tác này");
        }
        if (maChiNhanh == null || maChiNhanh.isBlank()) {
            throw new AccessDeniedException("Quản lý chi nhánh không được duyệt nghiệp vụ tại tổng kho");
        }
        requireBranchAccess(maChiNhanh);
    }

    void requireSameBranchEmployee(NhanVien employee) {
        AuthUserResponse user = currentUser();
        if (isGlobalAdmin(user)) {
            return;
        }
        if (!hasRole(user, "VT02") || !belongsToBranchEmployee(employee, user.getMaChiNhanh())) {
            throw new AccessDeniedException("Chỉ được quản lý nhân viên thuộc chi nhánh của mình");
        }
    }

    void requireEmployeeRoleAllowedForCurrentUser(String roleCode) {
        AuthUserResponse user = currentUser();
        if (!isGlobalAdmin(user)
                && (!hasRole(user, "VT02") || !List.of("VT03", "VT04").contains(roleCode))) {
            throw new AccessDeniedException("Quản lý chi nhánh chỉ được quản lý nhân viên bán hàng hoặc nhân viên kho");
        }
    }

    boolean belongsToBranchEmployee(NhanVien employee, String branchId) {
        if (branchId == null) {
            return false;
        }
        if (employee.getChiNhanh() != null
                && branchId.equals(employee.getChiNhanh().getMaChiNhanh())) {
            return true;
        }
        return employee.getKho() != null
                && employee.getKho().getChiNhanh() != null
                && branchId.equals(employee.getKho().getChiNhanh().getMaChiNhanh());
    }

    void requireWarehouseAccess(String maKho) {
        String branchId;
        try {
            branchId = jdbcTemplate.queryForObject(
                    "SELECT MaChiNhanh FROM dbo.KHO WHERE MaKho = ?", String.class, maKho);
        } catch (EmptyResultDataAccessException ex) {
            throw new NoSuchElementException("Không tìm thấy kho: " + maKho);
        }
        AuthUserResponse user = currentUser();
        if (isGlobalAdmin(user)) {
            return;
        }
        boolean warehouseEmployeeAccess = hasRole(user, "VT04") && maKho.equals(user.getMaKho());
        boolean branchManagerAccess = hasRole(user, "VT02")
                && branchId != null && branchId.equals(user.getMaChiNhanh());
        if (!warehouseEmployeeAccess && !branchManagerAccess) {
            throw new AccessDeniedException("Không được truy cập kho này");
        }
    }

    void requireActiveBranch(String maChiNhanh) {
        if (!exists(
                "SELECT COUNT(*) FROM dbo.CHI_NHANH WHERE MaChiNhanh = ? "
                        + "AND TrangThai = N'Đang hoạt động'",
                maChiNhanh)) {
            throw new IllegalArgumentException("Chi nhánh không hoạt động: " + maChiNhanh);
        }
    }

    void requireActiveWarehouse(String maKho) {
        List<MapRow> warehouses = jdbcTemplate.query(
                "SELECT k.TrangThai AS TrangThaiKho, k.MaChiNhanh, b.TrangThai AS TrangThaiChiNhanh "
                        + "FROM dbo.KHO k LEFT JOIN dbo.CHI_NHANH b ON b.MaChiNhanh = k.MaChiNhanh "
                        + "WHERE k.MaKho = ?",
                (resultSet, rowNumber) -> new MapRow(
                        resultSet.getString("TrangThaiKho"),
                        resultSet.getString("MaChiNhanh"),
                        resultSet.getString("TrangThaiChiNhanh")),
                maKho);
        if (warehouses.isEmpty()) {
            throw new NoSuchElementException("Không tìm thấy kho: " + maKho);
        }
        MapRow warehouse = warehouses.get(0);
        if (!"Đang hoạt động".equals(warehouse.warehouseStatus())) {
            throw new IllegalArgumentException("Kho không hoạt động: " + maKho);
        }
        if (warehouse.branchId() != null
                && !"Đang hoạt động".equals(warehouse.branchStatus())) {
            throw new IllegalArgumentException(
                    "Chi nhánh của kho không hoạt động: " + maKho);
        }
    }

    void requireWarehouseReadAccess(String maKho) {
        AuthUserResponse user = currentUser();
        if (hasRole(user, "VT03")) {
            if (!exists("SELECT COUNT(*) FROM dbo.KHO WHERE MaKho = ? AND MaChiNhanh = ?",
                    maKho, user.getMaChiNhanh())) {
                throw new AccessDeniedException("Không được truy cập tồn kho này");
            }
            return;
        }
        requireWarehouseAccess(maKho);
    }

    void requireBranchAccess(String maChiNhanh) {
        if (!exists("SELECT COUNT(*) FROM dbo.CHI_NHANH WHERE MaChiNhanh = ?", maChiNhanh)) {
            throw new NoSuchElementException("Không tìm thấy chi nhánh: " + maChiNhanh);
        }
        AuthUserResponse user = currentUser();
        if (!isGlobalAdmin(user)
                && ((!hasRole(user, "VT02") && !hasRole(user, "VT03"))
                || !maChiNhanh.equals(user.getMaChiNhanh()))) {
            throw new AccessDeniedException("Không được truy cập chi nhánh này");
        }
    }

    void requireProduct(String maSP) {
        if (!exists("SELECT COUNT(*) FROM dbo.SAN_PHAM WHERE MaSP = ?", maSP)) {
            throw new NoSuchElementException("Không tìm thấy sản phẩm: " + maSP);
        }
    }

    void requireEmployee(String maNV) {
        if (!exists("SELECT COUNT(*) FROM dbo.NHAN_VIEN WHERE MaNV = ?", maNV)) {
            throw new NoSuchElementException("Không tìm thấy nhân viên: " + maNV);
        }
    }

    void requireText(String value, String field, int maxLength) {
        if (value == null || value.isBlank()) {
            throw new IllegalArgumentException(field + " không được để trống");
        }
        if (value.trim().length() > maxLength) {
            throw new IllegalArgumentException(field + " tối đa " + maxLength + " ký tự");
        }
    }

    void requirePositive(Integer value, String field) {
        if (value == null || value <= 0) {
            throw new IllegalArgumentException(field + " phải lớn hơn 0");
        }
    }

    void requireNonNegative(Integer value, String field) {
        if (value == null || value < 0) {
            throw new IllegalArgumentException(field + " không được âm");
        }
    }

    void requireDistinct(List<String> values, String field) {
        if (values == null || values.isEmpty()) {
            throw new IllegalArgumentException(field + " không được để trống");
        }
        if (values.stream().anyMatch(value -> value == null || value.isBlank())
                || values.stream().map(String::trim).distinct().count() != values.size()) {
            throw new IllegalArgumentException(field + " chứa giá trị trống hoặc trùng lặp");
        }
    }

    boolean exists(String sql, Object... args) {
        Integer count = jdbcTemplate.queryForObject(sql, Integer.class, args);
        return count != null && count > 0;
    }

    int currentStock(String maKho, String maSP, String state) {
        try {
            Integer count = jdbcTemplate.queryForObject(
                    "SELECT SoLuongTon FROM dbo.TON_KHO WITH (UPDLOCK, HOLDLOCK) "
                            + "WHERE MaKho = ? AND MaSP = ? AND TrangThaiHang = ?",
                    Integer.class, maKho, maSP, state);
            return count == null ? 0 : count;
        } catch (EmptyResultDataAccessException ex) {
            return 0;
        }
    }

    void changeStock(
            String maKho, String maSP, String state, int delta,
            String loaiNghiepVu, String maChungTu) {
        requireText(loaiNghiepVu, "Loại nghiệp vụ", 100);
        requireText(maChungTu, "Mã chứng từ", 20);
        List<Integer> rows = jdbcTemplate.query(
                "SELECT SoLuongTon FROM dbo.TON_KHO WITH (UPDLOCK, HOLDLOCK) "
                        + "WHERE MaKho = ? AND MaSP = ? AND TrangThaiHang = ?",
                (resultSet, rowNumber) -> resultSet.getInt(1), maKho, maSP, state);
        int current = rows.isEmpty() ? 0 : rows.get(0);
        long updated = (long) current + delta;
        if (updated < 0) {
            throw new IllegalArgumentException("Không đủ tồn kho cho sản phẩm " + maSP
                    + " ở trạng thái " + state);
        }
        if (updated > Integer.MAX_VALUE) {
            throw new IllegalArgumentException("Số lượng tồn vượt giới hạn cho sản phẩm " + maSP);
        }
        if (rows.isEmpty()) {
            if (delta == 0) {
                return;
            }
            jdbcTemplate.update(
                    "INSERT INTO dbo.TON_KHO (MaKho, MaSP, TrangThaiHang, SoLuongTon, NgayCapNhat) "
                            + "VALUES (?, ?, ?, ?, GETDATE())",
                    maKho, maSP, state, (int) updated);
        } else {
            jdbcTemplate.update(
                    "UPDATE dbo.TON_KHO SET SoLuongTon = ?, NgayCapNhat = GETDATE() "
                            + "WHERE MaKho = ? AND MaSP = ? AND TrangThaiHang = ?",
                    (int) updated, maKho, maSP, state);
        }
        if (delta != 0) {
            jdbcTemplate.update(
                    "INSERT INTO dbo.LICH_SU_BIEN_DONG_TON_KHO "
                            + "(MaKho, MaSP, LoaiNghiepVu, SoLuongTruoc, SoLuongThayDoi, SoLuongSau, "
                            + "TrangThaiHang, MaChungTu, ThoiGian, NguoiThucHien) "
                            + "VALUES (?, ?, ?, ?, ?, ?, ?, ?, GETDATE(), ?)",
                    maKho, maSP, loaiNghiepVu, current, delta, (int) updated, state,
                    maChungTu, currentUser().getMaNV());
        }
    }

    <T> T queryOne(String sql, Class<T> type, Object... args) {
        try {
            return jdbcTemplate.queryForObject(sql, type, args);
        } catch (EmptyResultDataAccessException ex) {
            throw new NoSuchElementException("Không tìm thấy dữ liệu");
        }
    }

    private record MapRow(String warehouseStatus, String branchId, String branchStatus) {
    }
}
