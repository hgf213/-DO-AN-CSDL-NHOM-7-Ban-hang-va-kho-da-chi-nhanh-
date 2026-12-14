package com.qlbh.backend.service;

import com.qlbh.backend.dto.WorkflowRequests.PriceHistoryRequest;
import lombok.RequiredArgsConstructor;
import org.springframework.dao.EmptyResultDataAccessException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;

@Service
@RequiredArgsConstructor
public class LichSuGiaBanService {

    private final JdbcTemplate jdbcTemplate;
    private final WorkflowSupport support;

    @Transactional(readOnly = true)
    public List<Map<String, Object>> search(String maSP, LocalDate tuNgay, LocalDate denNgay) {
        support.requireAnyRole("VT01", "VT02", "VT03", "VT04");
        StringBuilder sql = new StringBuilder("SELECT * FROM dbo.LICH_SU_GIA_BAN WHERE 1=1");
        List<Object> args = new ArrayList<>();
        if (maSP != null && !maSP.isBlank()) {
            support.requireProduct(maSP.trim());
            sql.append(" AND MaSP = ?");
            args.add(maSP.trim());
        }
        if (tuNgay != null) {
            sql.append(" AND NgayBatDauApDung >= ?");
            args.add(java.sql.Timestamp.valueOf(tuNgay.atStartOfDay()));
        }
        if (denNgay != null) {
            if (tuNgay != null && denNgay.isBefore(tuNgay)) {
                throw new IllegalArgumentException("denNgay không được trước tuNgay");
            }
            sql.append(" AND NgayBatDauApDung < ?");
            args.add(java.sql.Timestamp.valueOf(denNgay.plusDays(1).atStartOfDay()));
        }
        sql.append(" ORDER BY MaSP, NgayBatDauApDung DESC");
        return jdbcTemplate.queryForList(sql.toString(), args.toArray());
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> getByProduct(String maSP) {
        support.requireAnyRole("VT01", "VT02", "VT03", "VT04");
        support.requireProduct(maSP);
        return jdbcTemplate.queryForList(
                "SELECT * FROM dbo.LICH_SU_GIA_BAN WHERE MaSP = ? ORDER BY NgayBatDauApDung DESC", maSP);
    }

    @Transactional
    public Map<String, Object> create(PriceHistoryRequest req) {
        support.requireAnyRole("VT01");
        support.requireText(req.getMaSP(), "Mã sản phẩm", 20);
        support.requireProduct(req.getMaSP().trim());
        if (req.getNgayBatDauApDung() == null) {
            throw new IllegalArgumentException("Ngày bắt đầu áp dụng không được để trống");
        }
        if (req.getGiaMoi() == null || req.getGiaMoi().compareTo(BigDecimal.ZERO) <= 0) {
            throw new IllegalArgumentException("Giá mới phải lớn hơn 0");
        }
        String productId = req.getMaSP().trim();
        LocalDateTime effectiveAt = req.getNgayBatDauApDung();
        LocalDateTime latestEffectiveAt = jdbcTemplate.query(
                "SELECT MAX(NgayBatDauApDung) FROM dbo.LICH_SU_GIA_BAN WHERE MaSP = ?",
                resultSet -> resultSet.next() ? resultSet.getTimestamp(1) == null
                        ? null : resultSet.getTimestamp(1).toLocalDateTime() : null,
                productId);
        if (latestEffectiveAt != null && !effectiveAt.isAfter(latestEffectiveAt)) {
            throw new IllegalArgumentException("Ngày áp dụng phải sau lần thay đổi giá gần nhất");
        }
        BigDecimal oldPrice = BigDecimal.ZERO;
        try {
            BigDecimal previousPrice = jdbcTemplate.queryForObject(
                    "SELECT TOP (1) GiaMoi FROM dbo.LICH_SU_GIA_BAN "
                            + "WHERE MaSP = ? AND NgayBatDauApDung < ? "
                            + "ORDER BY NgayBatDauApDung DESC",
                    BigDecimal.class, productId, java.sql.Timestamp.valueOf(effectiveAt));
            if (previousPrice != null) {
                oldPrice = previousPrice;
            }
        } catch (EmptyResultDataAccessException ignored) {
            // The first recorded price has no previous price.
        }
        jdbcTemplate.update(
                "INSERT INTO dbo.LICH_SU_GIA_BAN (MaSP, NgayBatDauApDung, GiaCu, GiaMoi) VALUES (?, ?, ?, ?)",
                productId, java.sql.Timestamp.valueOf(effectiveAt), oldPrice, req.getGiaMoi());
        return jdbcTemplate.queryForMap(
                "SELECT * FROM dbo.LICH_SU_GIA_BAN WHERE MaSP = ? AND NgayBatDauApDung = ?",
                productId, java.sql.Timestamp.valueOf(effectiveAt));
    }
}
