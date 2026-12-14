package com.qlbh.backend.service;

import com.qlbh.backend.dto.AuthUserResponse;
import com.qlbh.backend.dto.WorkflowRequests.WarehouseRequest;
import lombok.RequiredArgsConstructor;
import org.springframework.dao.EmptyResultDataAccessException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.NoSuchElementException;

@Service
@RequiredArgsConstructor
public class KhoService {

    private final JdbcTemplate jdbcTemplate;
    private final WorkflowSupport support;

    @Transactional(readOnly = true)
    public List<Map<String, Object>> search(String trangThai) {
        StringBuilder sql = new StringBuilder("SELECT * FROM dbo.KHO WHERE 1=1");
        List<Object> args = new ArrayList<>();
        AuthUserResponse user = support.currentUser();
        support.requireAnyRole("VT01", "VT02", "VT04");
        if (!support.isGlobalAdmin(user)) {
            if (support.hasRole(user, "VT02")) {
                sql.append(" AND MaChiNhanh = ?");
                args.add(user.getMaChiNhanh());
            } else {
                sql.append(" AND MaKho = ?");
                args.add(user.getMaKho());
            }
        }
        if (trangThai != null && !trangThai.isBlank()) {
            sql.append(" AND TrangThai = ?");
            args.add(trangThai.trim());
        }
        sql.append(" ORDER BY MaKho");
        return jdbcTemplate.queryForList(sql.toString(), args.toArray());
    }

    @Transactional(readOnly = true)
    public Map<String, Object> getById(String maKho) {
        support.requireAnyRole("VT01", "VT02", "VT04");
        support.requireWarehouseAccess(maKho);
        try {
            return jdbcTemplate.queryForMap("SELECT * FROM dbo.KHO WHERE MaKho = ?", maKho);
        } catch (EmptyResultDataAccessException ex) {
            throw new NoSuchElementException("Không tìm thấy kho: " + maKho);
        }
    }

    @Transactional
    public Map<String, Object> create(WarehouseRequest req) {
        support.requireAnyRole("VT01");
        validate(req);
        support.requireText(req.getMaKho(), "Mã kho", 20);
        if (support.exists("SELECT COUNT(*) FROM dbo.KHO WHERE MaKho = ?", req.getMaKho().trim())) {
            throw new IllegalArgumentException("Mã kho đã tồn tại: " + req.getMaKho());
        }
        String branchId = req.getMaChiNhanh() == null || req.getMaChiNhanh().isBlank()
                ? null : req.getMaChiNhanh().trim();
        if ("Kho chi nhánh".equals(req.getLoaiKho()) && branchId == null) {
            throw new IllegalArgumentException("Kho chi nhánh phải được gán chi nhánh");
        }
        if ("Tổng kho".equals(req.getLoaiKho()) && branchId != null) {
            throw new IllegalArgumentException("Tổng kho không được gán chi nhánh");
        }
        String defaultStatus = branchId == null ? "Đang hoạt động"
                : jdbcTemplate.queryForObject(
                        "SELECT TrangThai FROM dbo.CHI_NHANH WHERE MaChiNhanh = ?",
                        String.class, branchId);
        String warehouseStatus = status(req.getTrangThai(), defaultStatus);
        if ("Tổng kho".equals(req.getLoaiKho())) {
            ensureCentralWarehouseAvailable(null);
        }
        ensureBranchWarehouseAvailable(branchId, null);
        jdbcTemplate.update(
                "INSERT INTO dbo.KHO (MaKho, TenKho, LoaiKho, MaChiNhanh, DiaChiKho, TrangThai) "
                        + "VALUES (?, ?, ?, ?, ?, ?)",
                req.getMaKho().trim(), req.getTenKho().trim(), req.getLoaiKho(), branchId,
                req.getDiaChiKho(), warehouseStatus);
        if (branchId != null && jdbcTemplate.update(
                "UPDATE dbo.CHI_NHANH SET TrangThai = ? WHERE MaChiNhanh = ?",
                warehouseStatus, branchId) != 1) {
            throw new NoSuchElementException("Không tìm thấy chi nhánh: " + branchId);
        }
        return getById(req.getMaKho().trim());
    }

    @Transactional
    public Map<String, Object> update(String maKho, WarehouseRequest req) {
        support.requireAnyRole("VT01");
        Map<String, Object> current = warehouse(maKho);
        validate(req);
        String branchId = req.getMaChiNhanh() == null || req.getMaChiNhanh().isBlank()
                ? null : req.getMaChiNhanh().trim();
        if ("Kho chi nhánh".equals(req.getLoaiKho()) && branchId == null) {
            throw new IllegalArgumentException("Kho chi nhánh phải được gán chi nhánh");
        }
        if ("Tổng kho".equals(req.getLoaiKho()) && branchId != null) {
            throw new IllegalArgumentException("Tổng kho không được gán chi nhánh");
        }
        String warehouseStatus = status(req.getTrangThai(), (String) current.get("TrangThai"));
        if ("Tổng kho".equals(req.getLoaiKho())) {
            ensureCentralWarehouseAvailable(maKho);
        }
        String currentBranchId = (String) current.get("MaChiNhanh");
        if (currentBranchId != null
                && (!"Kho chi nhánh".equals(req.getLoaiKho()) || !currentBranchId.equals(branchId))) {
            throw new IllegalArgumentException(
                    "Không thể chuyển kho chi nhánh sang loại kho khác hoặc gán sang chi nhánh khác");
        }
        ensureBranchWarehouseAvailable(branchId, maKho);
        jdbcTemplate.update(
                "UPDATE dbo.KHO SET TenKho = ?, LoaiKho = ?, MaChiNhanh = ?, DiaChiKho = ?, TrangThai = ? "
                        + "WHERE MaKho = ?",
                req.getTenKho().trim(), req.getLoaiKho(), branchId, req.getDiaChiKho(),
                warehouseStatus, maKho);
        if (branchId != null && jdbcTemplate.update(
                "UPDATE dbo.CHI_NHANH SET TrangThai = ? WHERE MaChiNhanh = ?",
                warehouseStatus, branchId) != 1) {
            throw new NoSuchElementException("Không tìm thấy chi nhánh: " + branchId);
        }
        return warehouse(maKho);
    }

    @Transactional
    public void delete(String maKho) {
        support.requireAnyRole("VT01");
        Map<String, Object> current = warehouse(maKho);
        if (current.get("MaChiNhanh") != null) {
            throw new IllegalArgumentException(
                    "Không thể xóa kho chi nhánh; hãy ngừng hoạt động kho để giữ ràng buộc với chi nhánh");
        }
        jdbcTemplate.update("DELETE FROM dbo.KHO WHERE MaKho = ?", maKho);
    }

    private void ensureBranchWarehouseAvailable(String branchId, String currentWarehouseId) {
        if (branchId == null) {
            return;
        }
        if (!support.exists(
                "SELECT COUNT(*) FROM dbo.CHI_NHANH WITH (UPDLOCK, HOLDLOCK) WHERE MaChiNhanh = ?",
                branchId)) {
            throw new NoSuchElementException("Không tìm thấy chi nhánh: " + branchId);
        }
        String sql = "SELECT COUNT(*) FROM dbo.KHO WITH (UPDLOCK, HOLDLOCK) WHERE MaChiNhanh = ?";
        if (currentWarehouseId != null) {
            sql += " AND MaKho <> ?";
            if (support.exists(sql, branchId, currentWarehouseId)) {
                throw new IllegalArgumentException("Chi nhánh đã có kho: " + branchId);
            }
        } else if (support.exists(sql, branchId)) {
            throw new IllegalArgumentException("Chi nhánh đã có kho: " + branchId);
        }
    }

    private void ensureCentralWarehouseAvailable(String currentWarehouseId) {
        String sql = "SELECT COUNT(*) FROM dbo.KHO WITH (UPDLOCK, HOLDLOCK) "
                + "WHERE LoaiKho = N'Tổng kho'";
        boolean anotherCentralWarehouse = currentWarehouseId == null
                ? support.exists(sql)
                : support.exists(sql + " AND MaKho <> ?", currentWarehouseId);
        if (anotherCentralWarehouse) {
            throw new IllegalArgumentException("Chỉ được có một Tổng kho");
        }
    }

    private Map<String, Object> warehouse(String maKho) {
        try {
            return jdbcTemplate.queryForMap("SELECT * FROM dbo.KHO WHERE MaKho = ?", maKho);
        } catch (EmptyResultDataAccessException ex) {
            throw new NoSuchElementException("Không tìm thấy kho: " + maKho);
        }
    }

    private void validate(WarehouseRequest req) {
        support.requireText(req.getTenKho(), "Tên kho", 200);
        if (!List.of("Tổng kho", "Kho chi nhánh").contains(req.getLoaiKho())) {
            throw new IllegalArgumentException("Loại kho không hợp lệ");
        }
        if (req.getMaChiNhanh() != null && !req.getMaChiNhanh().isBlank()
                && !support.exists("SELECT COUNT(*) FROM dbo.CHI_NHANH WHERE MaChiNhanh = ?",
                req.getMaChiNhanh().trim())) {
            throw new NoSuchElementException("Không tìm thấy chi nhánh: " + req.getMaChiNhanh());
        }
    }

    private String status(String requestedStatus, String defaultStatus) {
        String value = requestedStatus == null || requestedStatus.isBlank()
                ? defaultStatus : requestedStatus.trim();
        if (!List.of("Đang hoạt động", "Ngừng hoạt động").contains(value)) {
            throw new IllegalArgumentException("Trạng thái kho không hợp lệ");
        }
        return value;
    }
}
