package com.qlbh.backend.service;

import com.qlbh.backend.dto.AuthUserResponse;
import com.qlbh.backend.dto.WorkflowRequests.CreateInvoice;
import com.qlbh.backend.dto.WorkflowRequests.InvoiceItem;
import lombok.RequiredArgsConstructor;
import org.springframework.dao.EmptyResultDataAccessException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.NoSuchElementException;

@Service
@RequiredArgsConstructor
public class HoaDonService {

    private static final String CASH = "Tiền mặt";
    private static final String MANUAL_TRANSFER = "Chuyển khoản thủ công";

    private final JdbcTemplate jdbcTemplate;
    private final WorkflowSupport support;

    @Transactional(readOnly = true)
    public List<Map<String, Object>> search(
            String maHD, String maChiNhanh, String maKH, String trangThai,
            LocalDate tuNgay, LocalDate denNgay) {
        StringBuilder sql = new StringBuilder("SELECT * FROM dbo.HOA_DON WHERE 1=1");
        List<Object> args = new ArrayList<>();
        AuthUserResponse user = support.currentUser();
        if (maChiNhanh != null && !maChiNhanh.isBlank()) {
            support.requireBranchAccess(maChiNhanh.trim());
            sql.append(" AND MaChiNhanh = ?");
            args.add(maChiNhanh.trim());
        } else if (!support.isGlobalAdmin(user)) {
            support.requireBranchAccess(user.getMaChiNhanh());
            sql.append(" AND MaChiNhanh = ?");
            args.add(user.getMaChiNhanh());
        }
        addExactFilter(sql, args, "MaHD", maHD);
        addExactFilter(sql, args, "MaKH", maKH);
        addExactFilter(sql, args, "TrangThai", trangThai);
        if (tuNgay != null) {
            sql.append(" AND NgayLap >= ?");
            args.add(java.sql.Date.valueOf(tuNgay));
        }
        if (denNgay != null) {
            if (tuNgay != null && denNgay.isBefore(tuNgay)) {
                throw new IllegalArgumentException("denNgay không được trước tuNgay");
            }
            sql.append(" AND NgayLap < DATEADD(day, 1, ?)");
            args.add(java.sql.Date.valueOf(denNgay));
        }
        sql.append(" ORDER BY NgayLap DESC");
        return jdbcTemplate.queryForList(sql.toString(), args.toArray());
    }

    @Transactional(readOnly = true)
    public Map<String, Object> getById(String maHD) {
        Map<String, Object> header = invoiceHeader(maHD);
        support.requireBranchAccess((String) header.get("MaChiNhanh"));
        return withLines(header);
    }

    @Transactional
    public Map<String, Object> create(CreateInvoice req) {
        support.requireAnyRole("VT03");
        support.requireText(req.getMaHD(), "Mã hóa đơn", 20);
        if (!CASH.equals(req.getPhuongThucThanhToan()) && !MANUAL_TRANSFER.equals(req.getPhuongThucThanhToan())) {
            throw new IllegalArgumentException("Phương thức thanh toán phải là Tiền mặt hoặc Chuyển khoản thủ công");
        }
        AuthUserResponse user = support.currentUser();
        String branchId = req.getMaChiNhanh() == null || req.getMaChiNhanh().isBlank()
                ? user.getMaChiNhanh() : req.getMaChiNhanh().trim();
        support.requireText(branchId, "Mã chi nhánh", 20);
        support.requireBranchAccess(branchId);
        support.requireActiveBranch(branchId);
        if (support.exists("SELECT COUNT(*) FROM dbo.HOA_DON WHERE MaHD = ?", req.getMaHD().trim())) {
            throw new IllegalArgumentException("Mã hóa đơn đã tồn tại: " + req.getMaHD());
        }
        String warehouseId = warehouseForBranch(branchId);
        support.requireActiveWarehouse(warehouseId);
        if (req.getMaKH() != null && !req.getMaKH().isBlank()
                && !support.exists("SELECT COUNT(*) FROM dbo.KHACH_HANG WHERE MaKH = ?", req.getMaKH().trim())) {
            throw new NoSuchElementException("Không tìm thấy khách hàng: " + req.getMaKH());
        }
        List<String> productIds = req.getChiTiet() == null ? null
                : req.getChiTiet().stream().map(InvoiceItem::getMaSP).toList();
        support.requireDistinct(productIds, "Danh sách sản phẩm");
        if (req.getChiTiet() == null || req.getChiTiet().isEmpty()) {
            throw new IllegalArgumentException("Hóa đơn phải có ít nhất một sản phẩm");
        }
        BigDecimal total = BigDecimal.ZERO;
        Map<String, BigDecimal> prices = new HashMap<>();
        Map<String, PromotionSelection> promotions = new HashMap<>();
        List<InvoiceItem> orderedItems = req.getChiTiet().stream()
                .sorted(java.util.Comparator.comparing(
                        item -> item.getMaSP() == null ? "" : item.getMaSP().trim()))
                .toList();
        for (InvoiceItem item : orderedItems) {
            support.requireText(item.getMaSP(), "Mã sản phẩm", 20);
            support.requirePositive(item.getSoLuong(), "Số lượng bán");
            String productId = item.getMaSP().trim();
            support.requireProduct(productId);
            int available = support.currentStock(warehouseId, productId, WorkflowSupport.SELLABLE);
            if (available < item.getSoLuong()) {
                throw new IllegalArgumentException("Không đủ tồn kho cho sản phẩm " + productId
                        + " ở trạng thái " + WorkflowSupport.SELLABLE);
            }
            BigDecimal price = currentPrice(productId);
            PromotionSelection promotion = bestPromotion(productId, price);
            prices.put(productId, price);
            promotions.put(productId, promotion);
            BigDecimal afterDiscount = price.subtract(promotion.discount());
            total = total.add(afterDiscount.multiply(BigDecimal.valueOf(item.getSoLuong())));
        }
        jdbcTemplate.update(
                "INSERT INTO dbo.HOA_DON "
                        + "(MaHD, MaChiNhanh, MaNV, NgayLap, PhuongThucThanhToan, TongTien, TrangThai, MaKH) "
                        + "VALUES (?, ?, ?, GETDATE(), ?, ?, N'Đã thanh toán', ?)",
                req.getMaHD().trim(), branchId, user.getMaNV(), req.getPhuongThucThanhToan(), total,
                req.getMaKH() == null || req.getMaKH().isBlank() ? null : req.getMaKH().trim());
        for (InvoiceItem item : orderedItems) {
            String productId = item.getMaSP().trim();
            BigDecimal unitPrice = prices.get(productId);
            PromotionSelection promotion = promotions.get(productId);
            BigDecimal discount = promotion.discount();
            BigDecimal netPrice = unitPrice.subtract(discount);
            BigDecimal lineTotal = netPrice.multiply(BigDecimal.valueOf(item.getSoLuong()));
            jdbcTemplate.update(
                    "INSERT INTO dbo.CT_HOA_DON "
                            + "(MaHD, MaSP, SoLuong, DonGia, MaKM, MucGiamGia, GiaBanSauGiam, ThanhTien) "
                            + "VALUES (?, ?, ?, ?, ?, ?, ?, ?)",
                    req.getMaHD().trim(), productId, item.getSoLuong(),
                    unitPrice, promotion.maKM(), discount, netPrice, lineTotal);
            support.changeStock(warehouseId, productId, WorkflowSupport.SELLABLE,
                    -item.getSoLuong(), "Bán hàng", req.getMaHD().trim());
        }
        jdbcTemplate.update("UPDATE dbo.HOA_DON SET NgayThanhToan = GETDATE() WHERE MaHD = ?",
                req.getMaHD().trim());
        return getById(req.getMaHD().trim());
    }

    private String warehouseForBranch(String maChiNhanh) {
        try {
            return jdbcTemplate.queryForObject(
                    "SELECT MaKho FROM dbo.KHO WHERE MaChiNhanh = ?", String.class, maChiNhanh);
        } catch (EmptyResultDataAccessException ex) {
            throw new NoSuchElementException("Chi nhánh chưa được gán kho");
        }
    }

    private Map<String, Object> invoiceHeader(String maHD) {
        try {
            return jdbcTemplate.queryForMap("SELECT * FROM dbo.HOA_DON WHERE MaHD = ?", maHD);
        } catch (EmptyResultDataAccessException ex) {
            throw new NoSuchElementException("Không tìm thấy hóa đơn: " + maHD);
        }
    }

    private BigDecimal currentPrice(String maSP) {
        try {
            return jdbcTemplate.queryForObject(
                    "SELECT TOP (1) GiaMoi FROM dbo.LICH_SU_GIA_BAN "
                            + "WHERE MaSP = ? AND NgayBatDauApDung <= GETDATE() "
                            + "ORDER BY NgayBatDauApDung DESC",
                    BigDecimal.class, maSP);
        } catch (EmptyResultDataAccessException ex) {
            throw new NoSuchElementException("Sản phẩm chưa có giá bán hiện hành: " + maSP);
        }
    }

    private PromotionSelection bestPromotion(String maSP, BigDecimal price) {
        List<Map<String, Object>> candidates = jdbcTemplate.queryForList(
                "SELECT k.MaKM, k.HinhThucGiamGia, ct.MucGiam FROM dbo.KHUYEN_MAI k "
                        + "JOIN dbo.CHI_TIET_KHUYEN_MAI ct ON ct.MaKM = k.MaKM "
                        + "WHERE ct.MaSP = ? AND GETDATE() >= k.NgayBatDau "
                        + "AND GETDATE() < DATEADD(day, 1, CONVERT(date, k.NgayKetThuc)) "
                        + "ORDER BY k.MaKM",
                maSP);
        PromotionSelection best = new PromotionSelection(null, BigDecimal.ZERO);
        for (Map<String, Object> candidate : candidates) {
            BigDecimal amount = (BigDecimal) candidate.get("MucGiam");
            BigDecimal discount = "Phần trăm".equals(candidate.get("HinhThucGiamGia"))
                    ? price.multiply(amount).divide(BigDecimal.valueOf(100), 2, RoundingMode.HALF_UP)
                    : money(amount);
            discount = discount.min(price);
            if (discount.compareTo(best.discount()) > 0) {
                best = new PromotionSelection((String) candidate.get("MaKM"), discount);
            }
        }
        return best;
    }

    private List<Map<String, Object>> lines(String maHD) {
        return jdbcTemplate.queryForList("SELECT * FROM dbo.CT_HOA_DON WHERE MaHD = ? ORDER BY MaSP", maHD);
    }

    private Map<String, Object> withLines(Map<String, Object> header) {
        header.put("chiTiet", lines((String) header.get("MaHD")));
        return header;
    }

    private void addExactFilter(StringBuilder sql, List<Object> args, String column, String value) {
        if (value != null && !value.isBlank()) {
            sql.append(" AND ").append(column).append(" = ?");
            args.add(value.trim());
        }
    }

    private BigDecimal money(BigDecimal value) {
        return value.setScale(2, RoundingMode.HALF_UP);
    }

    private record PromotionSelection(String maKM, BigDecimal discount) {
    }
}
