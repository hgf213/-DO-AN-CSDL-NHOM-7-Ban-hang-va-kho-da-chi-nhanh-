package com.qlbh.backend.service;

import com.qlbh.backend.dto.AuthUserResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.sql.Date;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;

@Service
@RequiredArgsConstructor
public class LichSuBienDongTonKhoService {

    private final JdbcTemplate jdbcTemplate;
    private final WorkflowSupport support;

    @Transactional(readOnly = true)
    public List<Map<String, Object>> search(
            String requestedWarehouse, String productId, String movementType,
            LocalDate from, LocalDate to, String actorId, int offset, int limit) {
        support.requireAnyRole("VT01", "VT02", "VT04");
        validateDateRange(from, to);
        if (offset < 0) {
            throw new IllegalArgumentException("offset không được âm");
        }
        if (limit < 1 || limit > 500) {
            throw new IllegalArgumentException("limit phải nằm trong khoảng 1 đến 500");
        }

        AuthUserResponse user = support.currentUser();
        StringBuilder sql = new StringBuilder(
                "SELECT MaBD, MaKho, MaSP, LoaiNghiepVu, SoLuongTruoc, SoLuongThayDoi, "
                        + "SoLuongSau, TrangThaiHang, MaChungTu, ThoiGian, NguoiThucHien "
                        + "FROM dbo.LICH_SU_BIEN_DONG_TON_KHO WHERE 1 = 1");
        List<Object> args = new ArrayList<>();

        if (requestedWarehouse != null && !requestedWarehouse.isBlank()) {
            String warehouse = requestedWarehouse.trim();
            support.requireWarehouseAccess(warehouse);
            sql.append(" AND MaKho = ?");
            args.add(warehouse);
        } else if (!support.isGlobalAdmin(user)) {
            if (support.hasRole(user, "VT02")) {
                support.requireBranchAccess(user.getMaChiNhanh());
                sql.append(" AND MaKho IN (SELECT MaKho FROM dbo.KHO WHERE MaChiNhanh = ?)");
                args.add(user.getMaChiNhanh());
            } else {
                support.requireWarehouseAccess(user.getMaKho());
                sql.append(" AND MaKho = ?");
                args.add(user.getMaKho());
            }
        }
        appendExactFilter(sql, args, "MaSP", productId);
        appendExactFilter(sql, args, "LoaiNghiepVu", movementType);
        appendExactFilter(sql, args, "NguoiThucHien", actorId);
        if (from != null) {
            sql.append(" AND ThoiGian >= ?");
            args.add(Date.valueOf(from));
        }
        if (to != null) {
            sql.append(" AND ThoiGian < DATEADD(day, 1, ?)");
            args.add(Date.valueOf(to));
        }
        sql.append(" ORDER BY ThoiGian DESC, MaBD DESC OFFSET ? ROWS FETCH NEXT ? ROWS ONLY");
        args.add(offset);
        args.add(limit);
        return jdbcTemplate.queryForList(sql.toString(), args.toArray());
    }

    private void appendExactFilter(StringBuilder sql, List<Object> args, String column, String value) {
        if (value != null && !value.isBlank()) {
            sql.append(" AND ").append(column).append(" = ?");
            args.add(value.trim());
        }
    }

    private void validateDateRange(LocalDate from, LocalDate to) {
        if (from != null && to != null && to.isBefore(from)) {
            throw new IllegalArgumentException("denNgay không được trước tuNgay");
        }
    }
}
