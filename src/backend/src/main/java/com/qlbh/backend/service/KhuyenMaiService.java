package com.qlbh.backend.service;

import com.qlbh.backend.dto.WorkflowRequests.PromotionItem;
import com.qlbh.backend.dto.WorkflowRequests.PromotionRequest;
import lombok.RequiredArgsConstructor;
import org.springframework.dao.EmptyResultDataAccessException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.sql.Timestamp;
import java.util.List;
import java.util.Map;
import java.util.NoSuchElementException;

@Service
@RequiredArgsConstructor
public class KhuyenMaiService {

    private final JdbcTemplate jdbcTemplate;
    private final WorkflowSupport support;

    @Transactional(readOnly = true)
    public List<Map<String, Object>> search(String keyword) {
        support.requireAnyRole("VT01", "VT02", "VT03", "VT04");
        if (keyword == null || keyword.isBlank()) {
            return jdbcTemplate.queryForList(
                    "SELECT * FROM dbo.KHUYEN_MAI ORDER BY NgayBatDau DESC, MaKM");
        }
        String query = "%" + keyword.trim() + "%";
        return jdbcTemplate.queryForList(
                "SELECT * FROM dbo.KHUYEN_MAI WHERE MaKM LIKE ? OR TenKM LIKE ? "
                        + "ORDER BY NgayBatDau DESC, MaKM", query, query);
    }

    @Transactional(readOnly = true)
    public Map<String, Object> getById(String maKM) {
        support.requireAnyRole("VT01", "VT02", "VT03", "VT04");
        return withItems(promotion(maKM));
    }

    @Transactional
    public Map<String, Object> create(PromotionRequest req) {
        support.requireAnyRole("VT01");
        validateHeader(req);
        support.requireText(req.getMaKM(), "Mã khuyến mãi", 20);
        if (support.exists("SELECT COUNT(*) FROM dbo.KHUYEN_MAI WHERE MaKM = ?", req.getMaKM().trim())) {
            throw new IllegalArgumentException("Mã khuyến mãi đã tồn tại: " + req.getMaKM());
        }
        validateItems(req);
        jdbcTemplate.update(
                "INSERT INTO dbo.KHUYEN_MAI "
                        + "(MaKM, TenKM, NgayBatDau, NgayKetThuc, HinhThucGiamGia) VALUES (?, ?, ?, ?, ?)",
                req.getMaKM().trim(), req.getTenKM().trim(), Timestamp.valueOf(req.getNgayBatDau()),
                Timestamp.valueOf(req.getNgayKetThuc()), req.getHinhThucGiamGia());
        insertItems(req.getMaKM().trim(), req.getChiTiet());
        return getById(req.getMaKM().trim());
    }

    @Transactional
    public Map<String, Object> update(String maKM, PromotionRequest req) {
        support.requireAnyRole("VT01");
        promotion(maKM);
        ensureUnused(maKM);
        validateHeader(req);
        validateItems(req);
        jdbcTemplate.update(
                "UPDATE dbo.KHUYEN_MAI SET TenKM = ?, NgayBatDau = ?, NgayKetThuc = ?, "
                        + "HinhThucGiamGia = ? WHERE MaKM = ?",
                req.getTenKM().trim(), Timestamp.valueOf(req.getNgayBatDau()),
                Timestamp.valueOf(req.getNgayKetThuc()), req.getHinhThucGiamGia(), maKM);
        jdbcTemplate.update("DELETE FROM dbo.CHI_TIET_KHUYEN_MAI WHERE MaKM = ?", maKM);
        insertItems(maKM, req.getChiTiet());
        return getById(maKM);
    }

    @Transactional
    public void delete(String maKM) {
        support.requireAnyRole("VT01");
        promotion(maKM);
        ensureUnused(maKM);
        jdbcTemplate.update("DELETE FROM dbo.CHI_TIET_KHUYEN_MAI WHERE MaKM = ?", maKM);
        jdbcTemplate.update("DELETE FROM dbo.KHUYEN_MAI WHERE MaKM = ?", maKM);
    }

    private Map<String, Object> promotion(String maKM) {
        try {
            return jdbcTemplate.queryForMap("SELECT * FROM dbo.KHUYEN_MAI WHERE MaKM = ?", maKM);
        } catch (EmptyResultDataAccessException ex) {
            throw new NoSuchElementException("Không tìm thấy khuyến mãi: " + maKM);
        }
    }

    private Map<String, Object> withItems(Map<String, Object> promotion) {
        promotion.put("chiTiet", jdbcTemplate.queryForList(
                "SELECT MaSP, MucGiam FROM dbo.CHI_TIET_KHUYEN_MAI WHERE MaKM = ? ORDER BY MaSP",
                promotion.get("MaKM")));
        return promotion;
    }

    private void validateHeader(PromotionRequest req) {
        support.requireText(req.getTenKM(), "Tên khuyến mãi", 255);
        if (req.getNgayBatDau() == null || req.getNgayKetThuc() == null) {
            throw new IllegalArgumentException("Ngày bắt đầu và ngày kết thúc không được để trống");
        }
        if (!req.getNgayKetThuc().isAfter(req.getNgayBatDau())) {
            throw new IllegalArgumentException("Ngày kết thúc phải sau ngày bắt đầu");
        }
        if (!List.of("Phần trăm", "Tiền mặt").contains(req.getHinhThucGiamGia())) {
            throw new IllegalArgumentException("Hình thức giảm giá không hợp lệ");
        }
    }

    private void validateItems(PromotionRequest req) {
        List<String> productIds = req.getChiTiet() == null ? null
                : req.getChiTiet().stream().map(PromotionItem::getMaSP).toList();
        support.requireDistinct(productIds, "Danh sách sản phẩm khuyến mãi");
        for (PromotionItem item : req.getChiTiet()) {
            support.requireText(item.getMaSP(), "Mã sản phẩm", 20);
            support.requireProduct(item.getMaSP().trim());
            if (item.getMucGiam() == null || item.getMucGiam().compareTo(BigDecimal.ZERO) <= 0) {
                throw new IllegalArgumentException("Mức giảm phải lớn hơn 0");
            }
            if ("Phần trăm".equals(req.getHinhThucGiamGia())
                    && item.getMucGiam().compareTo(BigDecimal.valueOf(100)) > 0) {
                throw new IllegalArgumentException("Mức giảm phần trăm không được vượt quá 100%");
            }
            BigDecimal price = priceAt(item.getMaSP().trim(), req.getNgayBatDau());
            if ("Tiền mặt".equals(req.getHinhThucGiamGia())
                    && item.getMucGiam().compareTo(price) > 0) {
                throw new IllegalArgumentException("Mức giảm tiền mặt không được vượt giá bán của sản phẩm");
            }
        }
    }

    private BigDecimal priceAt(String maSP, java.time.LocalDateTime date) {
        try {
            return jdbcTemplate.queryForObject(
                    "SELECT TOP (1) GiaMoi FROM dbo.LICH_SU_GIA_BAN "
                            + "WHERE MaSP = ? AND NgayBatDauApDung <= ? "
                            + "ORDER BY NgayBatDauApDung DESC",
                    BigDecimal.class, maSP, Timestamp.valueOf(date));
        } catch (EmptyResultDataAccessException ex) {
            throw new IllegalArgumentException("Sản phẩm chưa có giá bán tại ngày bắt đầu khuyến mãi: " + maSP);
        }
    }

    private void insertItems(String maKM, List<PromotionItem> items) {
        for (PromotionItem item : items) {
            jdbcTemplate.update(
                    "INSERT INTO dbo.CHI_TIET_KHUYEN_MAI (MaKM, MaSP, MucGiam) VALUES (?, ?, ?)",
                    maKM, item.getMaSP().trim(), item.getMucGiam());
        }
    }

    private void ensureUnused(String maKM) {
        if (support.exists("SELECT COUNT(*) FROM dbo.CT_HOA_DON WHERE MaKM = ?", maKM)) {
            throw new IllegalArgumentException("Không thể sửa hoặc xóa khuyến mãi đã được áp dụng trên hóa đơn");
        }
    }
}
