package com.qlbh.backend.service;

import com.qlbh.backend.dto.AuthUserResponse;
import com.qlbh.backend.dto.WorkflowRequests.DamagedGoodsRequest;
import com.qlbh.backend.dto.WorkflowRequests.RejectionRequest;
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
public class HangHuyService {

    private static final List<String> DISPOSABLE_STATES = List.of("Hàng hỏng", "Hàng hết hạn");

    private final JdbcTemplate jdbcTemplate;
    private final WorkflowSupport support;

    @Transactional(readOnly = true)
    public List<Map<String, Object>> search(String maKho, String trangThai) {
        StringBuilder sql = new StringBuilder("SELECT * FROM dbo.HANG_HUY WHERE 1=1");
        List<Object> args = new ArrayList<>();
        AuthUserResponse user = support.currentUser();
        support.requireAnyRole("VT01", "VT02", "VT04");
        if (maKho != null && !maKho.isBlank()) {
            support.requireWarehouseAccess(maKho.trim());
            sql.append(" AND MaKho = ?");
            args.add(maKho.trim());
        } else if (!support.isGlobalAdmin(user)) {
            if (support.hasRole(user, "VT02")) {
                sql.append(" AND MaKho IN (SELECT MaKho FROM dbo.KHO WHERE MaChiNhanh = ?)");
                args.add(user.getMaChiNhanh());
            } else {
                support.requireWarehouseAccess(user.getMaKho());
                sql.append(" AND MaKho = ?");
                args.add(user.getMaKho());
            }
        }
        if (trangThai != null && !trangThai.isBlank()) {
            sql.append(" AND TrangThai = ?");
            args.add(trangThai.trim());
        }
        sql.append(" ORDER BY NgayHuy DESC");
        return jdbcTemplate.queryForList(sql.toString(), args.toArray());
    }

    @Transactional(readOnly = true)
    public Map<String, Object> getById(String maHH) {
        support.requireAnyRole("VT01", "VT02", "VT04");
        Map<String, Object> header = damageRecord(maHH);
        support.requireWarehouseAccess((String) header.get("MaKho"));
        return header;
    }

    @Transactional
    public Map<String, Object> create(DamagedGoodsRequest req) {
        support.requireAnyRole("VT04");
        support.requireText(req.getMaHH(), "Mã phiếu hủy", 20);
        support.requireText(req.getMaKho(), "Mã kho", 20);
        support.requireText(req.getMaSP(), "Mã sản phẩm", 20);
        support.requirePositive(req.getSoLuong(), "Số lượng hủy");
        support.requireText(req.getLyDo(), "Lý do hủy hàng", 500);
        if (!DISPOSABLE_STATES.contains(req.getTrangThaiHangGoc())) {
            throw new IllegalArgumentException("Chỉ được hủy hàng hỏng hoặc hàng hết hạn");
        }
        support.requireWarehouseAccess(req.getMaKho().trim());
        support.requireActiveWarehouse(req.getMaKho().trim());
        support.requireProduct(req.getMaSP().trim());
        if (support.exists("SELECT COUNT(*) FROM dbo.HANG_HUY WHERE MaHH = ?", req.getMaHH().trim())) {
            throw new IllegalArgumentException("Mã phiếu hủy đã tồn tại: " + req.getMaHH());
        }
        int available = support.currentStock(
                req.getMaKho().trim(), req.getMaSP().trim(), req.getTrangThaiHangGoc());
        if (req.getSoLuong() > available) {
            throw new IllegalArgumentException("Số lượng hủy vượt tồn kho hiện có");
        }
        AuthUserResponse user = support.currentUser();
        jdbcTemplate.update(
                "INSERT INTO dbo.HANG_HUY "
                        + "(MaHH, MaKho, MaSP, TrangThaiHangGoc, SoLuong, LyDo, NguoiLap, TrangThai) "
                        + "VALUES (?, ?, ?, ?, ?, ?, ?, N'Chờ duyệt')",
                req.getMaHH().trim(), req.getMaKho().trim(), req.getMaSP().trim(),
                req.getTrangThaiHangGoc(), req.getSoLuong(), req.getLyDo(), user.getMaNV());
        return getById(req.getMaHH().trim());
    }

    @Transactional
    public Map<String, Object> approve(String maHH) {
        Map<String, Object> header = damageRecordForUpdate(maHH);
        String warehouseId = (String) header.get("MaKho");
        support.requireAdminOrBranchManager(warehouseBranch(warehouseId));
        support.requireActiveWarehouse(warehouseId);
        if (support.currentUser().getMaNV().equals(header.get("NguoiLap"))) {
            throw new IllegalArgumentException("Người lập phiếu không được tự phê duyệt hủy hàng");
        }
        if (!"Chờ duyệt".equals(header.get("TrangThai"))) {
            throw new IllegalArgumentException("Chỉ duyệt được phiếu hủy đang chờ duyệt");
        }
        support.changeStock(warehouseId, (String) header.get("MaSP"),
                (String) header.get("TrangThaiHangGoc"), -((Number) header.get("SoLuong")).intValue(),
                "Hủy hàng", maHH);
        jdbcTemplate.update(
                "UPDATE dbo.HANG_HUY SET TrangThai = N'Đã duyệt', NguoiDuyet = ? WHERE MaHH = ?",
                support.currentUser().getMaNV(), maHH);
        return getById(maHH);
    }

    @Transactional
    public Map<String, Object> reject(String maHH, RejectionRequest req) {
        Map<String, Object> header = damageRecordForUpdate(maHH);
        support.requireAdminOrBranchManager(warehouseBranch((String) header.get("MaKho")));
        if (!"Chờ duyệt".equals(header.get("TrangThai"))) {
            throw new IllegalArgumentException("Chỉ từ chối được phiếu hủy đang chờ duyệt");
        }
        support.requireText(req.getLyDo(), "Lý do từ chối", 500);
        jdbcTemplate.update(
                "UPDATE dbo.HANG_HUY SET TrangThai = N'Từ chối', NguoiTuChoi = ?, "
                        + "ThoiDiemTuChoi = GETDATE(), LyDoTuChoi = ? WHERE MaHH = ?",
                support.currentUser().getMaNV(), req.getLyDo().trim(), maHH);
        return getById(maHH);
    }

    @Transactional
    public Map<String, Object> cancel(String maHH) {
        Map<String, Object> header = damageRecordForUpdate(maHH);
        if (!"Chờ duyệt".equals(header.get("TrangThai"))) {
            throw new IllegalArgumentException("Chỉ hủy được phiếu đang chờ duyệt");
        }
        AuthUserResponse user = support.currentUser();
        if (support.hasRole(user, "VT04")) {
            support.requireWarehouseAccess((String) header.get("MaKho"));
            if (!user.getMaNV().equals(header.get("NguoiLap"))) {
                throw new org.springframework.security.access.AccessDeniedException(
                        "Chỉ người lập phiếu mới được hủy phiếu này");
            }
        } else {
            support.requireAdminOrBranchManager(warehouseBranch((String) header.get("MaKho")));
        }
        jdbcTemplate.update(
                "UPDATE dbo.HANG_HUY SET TrangThai = N'Đã hủy phiếu', NguoiHuy = ?, "
                        + "ThoiDiemHuy = GETDATE() WHERE MaHH = ?",
                user.getMaNV(), maHH);
        return getById(maHH);
    }

    private Map<String, Object> damageRecord(String maHH) {
        try {
            return jdbcTemplate.queryForMap("SELECT * FROM dbo.HANG_HUY WHERE MaHH = ?", maHH);
        } catch (EmptyResultDataAccessException ex) {
            throw new NoSuchElementException("Không tìm thấy phiếu hủy: " + maHH);
        }
    }

    private Map<String, Object> damageRecordForUpdate(String maHH) {
        try {
            return jdbcTemplate.queryForMap(
                    "SELECT * FROM dbo.HANG_HUY WITH (UPDLOCK, HOLDLOCK) WHERE MaHH = ?", maHH);
        } catch (EmptyResultDataAccessException ex) {
            throw new NoSuchElementException("Không tìm thấy phiếu hủy: " + maHH);
        }
    }

    private String warehouseBranch(String maKho) {
        return jdbcTemplate.queryForObject(
                "SELECT MaChiNhanh FROM dbo.KHO WHERE MaKho = ?", String.class, maKho);
    }
}
