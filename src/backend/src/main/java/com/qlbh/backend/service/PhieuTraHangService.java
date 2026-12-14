package com.qlbh.backend.service;

import com.qlbh.backend.dto.AuthUserResponse;
import com.qlbh.backend.dto.WorkflowRequests.CreateReturn;
import com.qlbh.backend.dto.WorkflowRequests.RejectionRequest;
import com.qlbh.backend.dto.WorkflowRequests.ReturnItem;
import lombok.RequiredArgsConstructor;
import org.springframework.dao.EmptyResultDataAccessException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.NoSuchElementException;

@Service
@RequiredArgsConstructor
public class PhieuTraHangService {

    private static final String EXCHANGE = "Đổi sản phẩm";
    private static final BigDecimal EXCHANGE_ONLY_REFUND_TOTAL = BigDecimal.ZERO;

    private final JdbcTemplate jdbcTemplate;
    private final WorkflowSupport support;

    @Transactional(readOnly = true)
    public List<Map<String, Object>> search(String maHD, String maChiNhanh, String trangThai) {
        StringBuilder sql = new StringBuilder("SELECT * FROM dbo.PHIEU_TRA_HANG WHERE 1=1");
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
        addFilter(sql, args, "MaHD", maHD);
        addFilter(sql, args, "TrangThai", trangThai);
        sql.append(" ORDER BY NgayTra DESC");
        return jdbcTemplate.queryForList(sql.toString(), args.toArray());
    }

    @Transactional(readOnly = true)
    public Map<String, Object> getById(String maPTH) {
        Map<String, Object> header = returnHeader(maPTH);
        support.requireBranchAccess((String) header.get("MaChiNhanh"));
        return withLines(header);
    }

    @Transactional
    public Map<String, Object> create(CreateReturn req) {
        support.requireAnyRole("VT02", "VT03");
        support.requireText(req.getMaPTH(), "Mã phiếu trả hàng", 20);
        support.requireText(req.getMaHD(), "Mã hóa đơn", 20);
        if (support.exists("SELECT COUNT(*) FROM dbo.PHIEU_TRA_HANG WHERE MaPTH = ?", req.getMaPTH().trim())) {
            throw new IllegalArgumentException("Mã phiếu trả hàng đã tồn tại: " + req.getMaPTH());
        }
        Map<String, Object> invoice = invoiceHeaderForUpdate(req.getMaHD().trim());
        if (!"Đã thanh toán".equals(invoice.get("TrangThai"))) {
            throw new IllegalArgumentException("Chỉ nhận trả hàng từ hóa đơn đã thanh toán");
        }
        if (!support.exists(
                "SELECT COUNT(*) FROM dbo.HOA_DON WHERE MaHD = ? AND NgayThanhToan IS NOT NULL "
                        + "AND GETDATE() <= DATEADD(day, 3, NgayThanhToan)",
                req.getMaHD().trim())) {
            throw new IllegalArgumentException("Đã quá thời hạn trả hàng 3 ngày kể từ ngày thanh toán hóa đơn");
        }
        String branchId = (String) invoice.get("MaChiNhanh");
        support.requireBranchAccess(branchId);
        support.requireActiveBranch(branchId);
        support.requireActiveWarehouse(warehouseForBranch(branchId));
        List<String> productIds = req.getChiTiet() == null ? null
                : req.getChiTiet().stream().map(ReturnItem::getMaSP).toList();
        support.requireDistinct(productIds, "Danh sách sản phẩm trả");
        if (req.getChiTiet() == null || req.getChiTiet().isEmpty()) {
            throw new IllegalArgumentException("Phiếu trả hàng phải có ít nhất một sản phẩm");
        }
        AuthUserResponse user = support.currentUser();
        Map<String, Integer> requestedByProduct = new HashMap<>();
        List<ReturnItem> items = req.getChiTiet();
        for (ReturnItem item : items) {
            support.requireText(item.getMaSP(), "Mã sản phẩm", 20);
            support.requireText(item.getLyDoTra(), "Lý do trả hàng", 500);
            support.requirePositive(item.getSoLuongTra(), "Số lượng trả");
            if (!WorkflowSupport.STOCK_STATES.contains(item.getTinhTrangHang())) {
                throw new IllegalArgumentException("Tình trạng hàng trả không hợp lệ");
            }
            if (!EXCHANGE.equals(item.getCachXuLy())) {
                throw new IllegalArgumentException("Phiếu trả hàng chỉ hỗ trợ đổi sản phẩm");
            }
            int soldQuantity = soldQuantity(req.getMaHD().trim(), item.getMaSP().trim());
            int alreadyReturned = returnedQuantity(req.getMaHD().trim(), item.getMaSP().trim());
            int aggregate = requestedByProduct.merge(item.getMaSP().trim(), item.getSoLuongTra(), Integer::sum);
            if (alreadyReturned + aggregate > soldQuantity) {
                throw new IllegalArgumentException("Số lượng trả vượt số lượng đã bán của sản phẩm " + item.getMaSP());
            }
            support.requireText(item.getMaSPDoi(), "Mã sản phẩm đổi", 20);
            support.requirePositive(item.getSoLuongDoi(), "Số lượng đổi");
            support.requireProduct(item.getMaSPDoi().trim());
            if (!sameCategory(item.getMaSP().trim(), item.getMaSPDoi().trim())) {
                throw new IllegalArgumentException("Sản phẩm đổi phải cùng danh mục với sản phẩm trả");
            }
        }
        jdbcTemplate.update(
                "INSERT INTO dbo.PHIEU_TRA_HANG "
                        + "(MaPTH, MaHD, MaChiNhanh, MaNV, NgayTra, TrangThai, TongTienHoan) "
                        + "VALUES (?, ?, ?, ?, GETDATE(), N'Chờ xác nhận', ?)",
                req.getMaPTH().trim(), req.getMaHD().trim(), branchId, user.getMaNV(),
                EXCHANGE_ONLY_REFUND_TOTAL);
        for (ReturnItem item : items) {
            jdbcTemplate.update(
                    "INSERT INTO dbo.CHI_TIET_PHIEU_TRA_HANG "
                            + "(MaPTH, MaSP, SoLuongTra, LyDoTra, TinhTrangHang, CachXuLy, MaSPDoi, SoLuongDoi) "
                            + "VALUES (?, ?, ?, ?, ?, ?, ?, ?)",
                    req.getMaPTH().trim(), item.getMaSP().trim(), item.getSoLuongTra(),
                    item.getLyDoTra(), item.getTinhTrangHang(), item.getCachXuLy(),
                    item.getMaSPDoi() == null || item.getMaSPDoi().isBlank() ? null : item.getMaSPDoi().trim(),
                    item.getSoLuongDoi());
        }
        return getById(req.getMaPTH().trim());
    }

    @Transactional
    public Map<String, Object> confirm(String maPTH) {
        Map<String, Object> header = returnHeaderForUpdate(maPTH);
        String branchId = (String) header.get("MaChiNhanh");
        support.requireAnyRole("VT02");
        support.requireBranchAccess(branchId);
        if (support.currentUser().getMaNV().equals(header.get("MaNV"))) {
            throw new IllegalArgumentException("Người lập phiếu không được tự phê duyệt phiếu trả hàng");
        }
        if (!"Chờ xác nhận".equals(header.get("TrangThai"))) {
            throw new IllegalArgumentException("Chỉ xác nhận được phiếu trả hàng đang chờ xác nhận");
        }
        String warehouseId = warehouseForBranch(branchId);
        support.requireActiveWarehouse(warehouseId);
        jdbcTemplate.update(
                "UPDATE dbo.PHIEU_TRA_HANG SET TrangThai = N'Đã xác nhận', NguoiXacNhan = ? WHERE MaPTH = ?",
                support.currentUser().getMaNV(), maPTH);
        return getById(maPTH);
    }

    @Transactional
    public Map<String, Object> completeExchange(String maPTH) {
        Map<String, Object> header = returnHeaderForUpdate(maPTH);
        String branchId = (String) header.get("MaChiNhanh");
        support.requireAnyRole("VT03");
        support.requireBranchAccess(branchId);
        if (!"Đã xác nhận".equals(header.get("TrangThai"))) {
            throw new IllegalArgumentException("Chỉ hoàn tất đổi sản phẩm cho phiếu trả hàng đã được xác nhận");
        }
        if (hasAppliedExchangeStock(maPTH)) {
            throw new IllegalArgumentException("Phiếu trả hàng đã hoàn tất đổi sản phẩm trước đó");
        }
        String warehouseId = warehouseForBranch(branchId);
        support.requireActiveWarehouse(warehouseId);
        for (Map<String, Object> line : lines(maPTH)) {
            String productId = (String) line.get("MaSP");
            int returned = ((Number) line.get("SoLuongTra")).intValue();
            String condition = (String) line.get("TinhTrangHang");
            support.changeStock(warehouseId, productId, condition, returned,
                    "Trả hàng", maPTH);
            if (EXCHANGE.equals(line.get("CachXuLy"))) {
                int exchangeQuantity = ((Number) line.get("SoLuongDoi")).intValue();
                support.changeStock(warehouseId, (String) line.get("MaSPDoi"),
                        WorkflowSupport.SELLABLE, -exchangeQuantity, "Đổi hàng", maPTH);
            }
        }
        return getById(maPTH);
    }

    @Transactional
    public Map<String, Object> reject(String maPTH, RejectionRequest req) {
        Map<String, Object> header = returnHeaderForUpdate(maPTH);
        String branchId = (String) header.get("MaChiNhanh");
        support.requireAdminOrBranchManager(branchId);
        if (!"Chờ xác nhận".equals(header.get("TrangThai"))) {
            throw new IllegalArgumentException("Chỉ từ chối được phiếu trả hàng đang chờ xác nhận");
        }
        support.requireText(req.getLyDo(), "Lý do từ chối", 500);
        jdbcTemplate.update(
                "UPDATE dbo.PHIEU_TRA_HANG SET TrangThai = N'Từ chối', NguoiTuChoi = ?, "
                        + "ThoiDiemTuChoi = GETDATE(), LyDoTuChoi = ? WHERE MaPTH = ?",
                support.currentUser().getMaNV(), req.getLyDo().trim(), maPTH);
        return getById(maPTH);
    }

    @Transactional
    public Map<String, Object> cancel(String maPTH) {
        Map<String, Object> header = returnHeaderForUpdate(maPTH);
        if (!"Chờ xác nhận".equals(header.get("TrangThai"))) {
            throw new IllegalArgumentException("Chỉ hủy được phiếu trả hàng đang chờ xác nhận");
        }
        support.requireBranchAccess((String) header.get("MaChiNhanh"));
        if (!support.currentUser().getMaNV().equals(header.get("MaNV"))) {
            throw new org.springframework.security.access.AccessDeniedException(
                    "Chỉ người lập phiếu mới được hủy phiếu trả hàng");
        }
        jdbcTemplate.update(
                "UPDATE dbo.PHIEU_TRA_HANG SET TrangThai = N'Đã hủy', NguoiHuy = ?, "
                        + "ThoiDiemHuy = GETDATE() WHERE MaPTH = ?",
                support.currentUser().getMaNV(), maPTH);
        return getById(maPTH);
    }

    private int soldQuantity(String maHD, String maSP) {
        try {
            Integer count = jdbcTemplate.queryForObject(
                    "SELECT SoLuong FROM dbo.CT_HOA_DON WHERE MaHD = ? AND MaSP = ?",
                    Integer.class, maHD, maSP);
            return count == null ? 0 : count;
        } catch (EmptyResultDataAccessException ex) {
            throw new NoSuchElementException("Sản phẩm không có trong hóa đơn: " + maSP);
        }
    }

    private int returnedQuantity(String maHD, String maSP) {
        Integer count = jdbcTemplate.queryForObject(
                "SELECT COALESCE(SUM(ct.SoLuongTra), 0) FROM dbo.CHI_TIET_PHIEU_TRA_HANG ct "
                        + "JOIN dbo.PHIEU_TRA_HANG h ON h.MaPTH = ct.MaPTH "
                        + "WHERE h.MaHD = ? AND ct.MaSP = ? "
                        + "AND h.TrangThai NOT IN (N'Từ chối', N'Đã hủy')",
                Integer.class, maHD, maSP);
        return count == null ? 0 : count;
    }

    private boolean sameCategory(String firstProductId, String secondProductId) {
        try {
            return Boolean.TRUE.equals(jdbcTemplate.queryForObject(
                    "SELECT CASE WHEN firstProduct.MaDanhMuc = secondProduct.MaDanhMuc "
                            + "THEN CAST(1 AS bit) ELSE CAST(0 AS bit) END "
                            + "FROM dbo.SAN_PHAM firstProduct "
                            + "JOIN dbo.SAN_PHAM secondProduct ON secondProduct.MaSP = ? "
                            + "WHERE firstProduct.MaSP = ?",
                    Boolean.class, secondProductId, firstProductId));
        } catch (EmptyResultDataAccessException ex) {
            throw new NoSuchElementException("Không tìm thấy sản phẩm đổi hoặc sản phẩm trả");
        }
    }

    private Map<String, Object> invoiceHeader(String maHD) {
        try {
            return jdbcTemplate.queryForMap("SELECT * FROM dbo.HOA_DON WHERE MaHD = ?", maHD);
        } catch (EmptyResultDataAccessException ex) {
            throw new NoSuchElementException("Không tìm thấy hóa đơn: " + maHD);
        }
    }

    private Map<String, Object> invoiceHeaderForUpdate(String maHD) {
        try {
            return jdbcTemplate.queryForMap(
                    "SELECT * FROM dbo.HOA_DON WITH (UPDLOCK, HOLDLOCK) WHERE MaHD = ?", maHD);
        } catch (EmptyResultDataAccessException ex) {
            throw new NoSuchElementException("Không tìm thấy hóa đơn: " + maHD);
        }
    }

    private String warehouseForBranch(String maChiNhanh) {
        try {
            return jdbcTemplate.queryForObject(
                    "SELECT MaKho FROM dbo.KHO WHERE MaChiNhanh = ?", String.class, maChiNhanh);
        } catch (EmptyResultDataAccessException ex) {
            throw new NoSuchElementException("Chi nhánh chưa được gán kho");
        }
    }

    private Map<String, Object> returnHeader(String maPTH) {
        try {
            return jdbcTemplate.queryForMap("SELECT * FROM dbo.PHIEU_TRA_HANG WHERE MaPTH = ?", maPTH);
        } catch (EmptyResultDataAccessException ex) {
            throw new NoSuchElementException("Không tìm thấy phiếu trả hàng: " + maPTH);
        }
    }

    private Map<String, Object> returnHeaderForUpdate(String maPTH) {
        try {
            return jdbcTemplate.queryForMap(
                    "SELECT * FROM dbo.PHIEU_TRA_HANG WITH (UPDLOCK, HOLDLOCK) WHERE MaPTH = ?", maPTH);
        } catch (EmptyResultDataAccessException ex) {
            throw new NoSuchElementException("Không tìm thấy phiếu trả hàng: " + maPTH);
        }
    }

    private List<Map<String, Object>> lines(String maPTH) {
        return jdbcTemplate.queryForList(
                "SELECT * FROM dbo.CHI_TIET_PHIEU_TRA_HANG WHERE MaPTH = ? ORDER BY MaSP", maPTH);
    }

    private boolean hasAppliedExchangeStock(String maPTH) {
        return support.exists(
                "SELECT COUNT(*) FROM dbo.LICH_SU_BIEN_DONG_TON_KHO "
                        + "WHERE MaChungTu = ? AND LoaiNghiepVu IN (N'Trả hàng', N'Đổi hàng')",
                maPTH);
    }

    private Map<String, Object> withLines(Map<String, Object> header) {
        String maPTH = (String) header.get("MaPTH");
        header.put("chiTiet", lines(maPTH));
        header.put("daHoanTatDoiHang", hasAppliedExchangeStock(maPTH));
        return header;
    }

    private void addFilter(StringBuilder sql, List<Object> args, String column, String value) {
        if (value != null && !value.isBlank()) {
            sql.append(" AND ").append(column).append(" = ?");
            args.add(value.trim());
        }
    }
}
