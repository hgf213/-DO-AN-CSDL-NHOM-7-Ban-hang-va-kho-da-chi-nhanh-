package com.qlbh.backend.service;

import com.qlbh.backend.dto.WorkflowRequests.ConfirmReceipt;
import com.qlbh.backend.dto.WorkflowRequests.CreateReceipt;
import com.qlbh.backend.dto.WorkflowRequests.ReceivedItem;
import com.qlbh.backend.dto.WorkflowRequests.RejectionRequest;
import com.qlbh.backend.dto.AuthUserResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.NoSuchElementException;

@Service
@RequiredArgsConstructor
public class PhieuNhapService {

    private final JdbcTemplate jdbcTemplate;
    private final WorkflowSupport support;

    @Transactional(readOnly = true)
    public List<Map<String, Object>> search(String maKho, String maNCC, String trangThai) {
        StringBuilder sql = new StringBuilder("SELECT * FROM dbo.PHIEU_NHAP WHERE 1=1");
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
        if (maNCC != null && !maNCC.isBlank()) {
            sql.append(" AND MaNCC = ?");
            args.add(maNCC.trim());
        }
        if (trangThai != null && !trangThai.isBlank()) {
            sql.append(" AND TrangThai = ?");
            args.add(trangThai.trim());
        }
        sql.append(" ORDER BY NgayTao DESC");
        return jdbcTemplate.queryForList(sql.toString(), args.toArray());
    }

    @Transactional(readOnly = true)
    public Map<String, Object> getById(String maPN) {
        Map<String, Object> header = receiptHeader(maPN);
        support.requireWarehouseAccess((String) header.get("MaKho"));
        return withLines(header);
    }

    @Transactional
    public Map<String, Object> create(CreateReceipt req) {
        support.requireAnyRole("VT02", "VT04");
        support.requireText(req.getMaPN(), "Mã phiếu nhập", 20);
        support.requireText(req.getMaKho(), "Mã kho", 20);
        support.requireText(req.getMaNCC(), "Mã nhà cung cấp", 20);
        support.requireWarehouseAccess(req.getMaKho().trim());
        support.requireActiveWarehouse(req.getMaKho().trim());
        if (support.exists("SELECT COUNT(*) FROM dbo.PHIEU_NHAP WHERE MaPN = ?", req.getMaPN().trim())) {
            throw new IllegalArgumentException("Mã phiếu nhập đã tồn tại: " + req.getMaPN());
        }
        if (!support.exists("SELECT COUNT(*) FROM dbo.NHA_CUNG_CAP WHERE MaNCC = ?", req.getMaNCC().trim())) {
            throw new NoSuchElementException("Không tìm thấy nhà cung cấp: " + req.getMaNCC());
        }
        requireActiveSupplier(req.getMaNCC().trim());
        List<String> productIds = req.getChiTiet() == null ? null
                : req.getChiTiet().stream().map(item -> item.getMaSP()).toList();
        support.requireDistinct(productIds, "Danh sách sản phẩm");
        BigDecimal total = BigDecimal.ZERO;
        for (var item : req.getChiTiet()) {
            support.requireText(item.getMaSP(), "Mã sản phẩm", 20);
            support.requirePositive(item.getSoLuongDuKien(), "Số lượng dự kiến");
            if (item.getDonGiaNhap() == null || item.getDonGiaNhap().compareTo(BigDecimal.ZERO) <= 0) {
                throw new IllegalArgumentException("Đơn giá nhập phải lớn hơn 0");
            }
            support.requireProduct(item.getMaSP().trim());
            total = total.add(item.getDonGiaNhap().setScale(2, RoundingMode.HALF_UP)
                    .multiply(BigDecimal.valueOf(item.getSoLuongDuKien())));
        }
        AuthUserResponse user = support.currentUser();
        jdbcTemplate.update(
                "INSERT INTO dbo.PHIEU_NHAP "
                        + "(MaPN, MaKho, MaNCC, NgayTao, NguoiTao, TrangThai, TongTien) "
                        + "VALUES (?, ?, ?, GETDATE(), ?, N'Chờ xác nhận', ?)",
                req.getMaPN().trim(), req.getMaKho().trim(), req.getMaNCC().trim(),
                user.getMaNV(), total);
        for (var item : req.getChiTiet()) {
            jdbcTemplate.update(
                    "INSERT INTO dbo.CHI_TIET_PHIEU_NHAP "
                            + "(MaPN, MaSP, SoLuongDuKien, DonGiaNhap) VALUES (?, ?, ?, ?)",
                    req.getMaPN().trim(), item.getMaSP().trim(), item.getSoLuongDuKien(),
                    item.getDonGiaNhap().setScale(2, RoundingMode.HALF_UP));
        }
        return getById(req.getMaPN().trim());
    }

    @Transactional
    public Map<String, Object> confirm(String maPN, ConfirmReceipt req) {
        support.requireAnyRole("VT04");
        Map<String, Object> header = receiptHeaderForUpdate(maPN);
        String warehouseId = (String) header.get("MaKho");
        support.requireWarehouseAccess(warehouseId);
        support.requireActiveWarehouse(warehouseId);
        requireActiveSupplier((String) header.get("MaNCC"));
        if (!List.of("Chờ xác nhận", "Nhận một phần").contains(header.get("TrangThai"))) {
            throw new IllegalArgumentException("Chỉ ghi nhận được phiếu nhập đang chờ hoặc nhận một phần");
        }
        List<Map<String, Object>> existingLines = lines(maPN);
        support.requireDistinct(
                req.getChiTiet() == null ? null : req.getChiTiet().stream().map(ReceivedItem::getMaSP).toList(),
                "Danh sách sản phẩm thực nhận");
        Map<String, Map<String, Object>> linesByProduct = new HashMap<>();
        for (Map<String, Object> line : existingLines) {
            linesByProduct.put((String) line.get("MaSP"), line);
        }
        for (ReceivedItem item : req.getChiTiet()) {
            String productId = item.getMaSP().trim();
            Map<String, Object> line = linesByProduct.get(productId);
            if (line == null) {
                throw new IllegalArgumentException("Sản phẩm không thuộc phiếu nhập: " + productId);
            }
            int sellable;
            int damaged;
            int inspection;
            boolean categorized = item.getSoLuongHangBanDuoc() != null
                    || item.getSoLuongHangHong() != null || item.getSoLuongChoKiemTra() != null;
            if (categorized) {
                sellable = zeroIfNull(item.getSoLuongHangBanDuoc());
                damaged = zeroIfNull(item.getSoLuongHangHong());
                inspection = zeroIfNull(item.getSoLuongChoKiemTra());
                support.requireNonNegative(sellable, "Số lượng hàng bán được");
                support.requireNonNegative(damaged, "Số lượng hàng hỏng");
                support.requireNonNegative(inspection, "Số lượng chờ kiểm tra");
                long categorizedTotal = (long) sellable + damaged + inspection;
                if (categorizedTotal > Integer.MAX_VALUE) {
                    throw new IllegalArgumentException("Số lượng thực nhận vượt giới hạn cho sản phẩm " + productId);
                }
                if (item.getSoLuongThucNhan() != null
                        && item.getSoLuongThucNhan().longValue() != categorizedTotal) {
                    throw new IllegalArgumentException(
                            "Tổng số lượng theo tình trạng phải bằng số lượng thực nhận cho sản phẩm " + productId);
                }
            } else {
                support.requirePositive(item.getSoLuongThucNhan(), "Số lượng thực nhận");
                sellable = item.getSoLuongThucNhan();
                damaged = 0;
                inspection = 0;
            }
            long receivedTotal = (long) sellable + damaged + inspection;
            if (receivedTotal <= 0) {
                throw new IllegalArgumentException("Số lượng thực nhận phải lớn hơn 0");
            }
            if (receivedTotal > Integer.MAX_VALUE) {
                throw new IllegalArgumentException("Số lượng thực nhận vượt giới hạn cho sản phẩm " + productId);
            }
            int received = (int) receivedTotal;
            int previouslyReceived = numberOrZero(line.get("SoLuongThucNhan"));
            int planned = ((Number) line.get("SoLuongDuKien")).intValue();
            if ((long) previouslyReceived + received > planned) {
                throw new IllegalArgumentException("Số lượng nhận vượt số lượng dự kiến cho sản phẩm " + productId);
            }
            jdbcTemplate.update(
                    "UPDATE dbo.CHI_TIET_PHIEU_NHAP SET SoLuongThucNhan = ?, "
                            + "SoLuongHangBanDuoc = ?, SoLuongHangHong = ?, SoLuongChoKiemTra = ? "
                            + "WHERE MaPN = ? AND MaSP = ?",
                    previouslyReceived + received,
                    numberOrZero(line.get("SoLuongHangBanDuoc")) + sellable,
                    numberOrZero(line.get("SoLuongHangHong")) + damaged,
                    numberOrZero(line.get("SoLuongChoKiemTra")) + inspection,
                    maPN, productId);
        }
        jdbcTemplate.update(
                "UPDATE dbo.PHIEU_NHAP SET TrangThai = N'Nhận một phần', NguoiNhan = ?, "
                        + "ThoiDiemNhan = GETDATE() WHERE MaPN = ?",
                support.currentUser().getMaNV(), maPN);
        return getById(maPN);
    }

    @Transactional
    public Map<String, Object> approve(String maPN) {
        Map<String, Object> header = receiptHeaderForUpdate(maPN);
        String warehouseId = (String) header.get("MaKho");
        support.requireWarehouseAccess(warehouseId);
        support.requireActiveWarehouse(warehouseId);
        requireActiveSupplier((String) header.get("MaNCC"));
        support.requireAdminOrBranchManager(warehouseBranch(warehouseId));
        if (!"Nhận một phần".equals(header.get("TrangThai"))) {
            throw new IllegalArgumentException("Cần ghi nhận hàng thực nhận trước khi phê duyệt");
        }
        if (header.get("ThoiDiemNhan") == null) {
            throw new IllegalArgumentException("Cần ghi nhận số lượng thực nhận trước khi phê duyệt");
        }
        if (support.currentUser().getMaNV().equals(header.get("NguoiTao"))
                || support.currentUser().getMaNV().equals(header.get("NguoiNhan"))) {
            throw new IllegalArgumentException("Người lập hoặc nhận hàng không được tự phê duyệt phiếu nhập");
        }
        BigDecimal total = BigDecimal.ZERO;
        for (Map<String, Object> line : lines(maPN)) {
            String productId = (String) line.get("MaSP");
            int received = numberOrZero(line.get("SoLuongThucNhan"));
            BigDecimal price = (BigDecimal) line.get("DonGiaNhap");
            total = total.add(price.multiply(BigDecimal.valueOf(received)));
            int sellable = numberOrZero(line.get("SoLuongHangBanDuoc"));
            int damaged = numberOrZero(line.get("SoLuongHangHong"));
            int inspection = numberOrZero(line.get("SoLuongChoKiemTra"));
            if (sellable + damaged + inspection != received) {
                throw new IllegalArgumentException(
                        "Số lượng theo tình trạng không khớp số lượng thực nhận cho sản phẩm " + productId);
            }
            if (sellable > 0) {
                support.changeStock(warehouseId, productId, WorkflowSupport.SELLABLE, sellable,
                        "Nhập hàng", maPN);
            }
            if (damaged > 0) {
                support.changeStock(warehouseId, productId, "Hàng hỏng", damaged, "Nhập hàng", maPN);
            }
            if (inspection > 0) {
                support.changeStock(warehouseId, productId, "Chờ kiểm tra", inspection, "Nhập hàng", maPN);
            }
        }
        jdbcTemplate.update(
                "UPDATE dbo.PHIEU_NHAP SET TrangThai = N'Đã xác nhận', NguoiDuyet = ?, TongTien = ? WHERE MaPN = ?",
                support.currentUser().getMaNV(), total, maPN);
        return getById(maPN);
    }

    @Transactional
    public Map<String, Object> reject(String maPN, RejectionRequest req) {
        Map<String, Object> header = receiptHeaderForUpdate(maPN);
        String warehouseId = (String) header.get("MaKho");
        support.requireAdminOrBranchManager(warehouseBranch(warehouseId));
        if (!List.of("Chờ xác nhận", "Nhận một phần").contains(header.get("TrangThai"))) {
            throw new IllegalArgumentException("Chỉ từ chối được phiếu nhập chưa phê duyệt");
        }
        support.requireText(req.getLyDo(), "Lý do từ chối", 500);
        jdbcTemplate.update(
                "UPDATE dbo.PHIEU_NHAP SET TrangThai = N'Từ chối', NguoiTuChoi = ?, "
                        + "ThoiDiemTuChoi = GETDATE(), LyDoTuChoi = ? WHERE MaPN = ?",
                support.currentUser().getMaNV(), req.getLyDo().trim(), maPN);
        return getById(maPN);
    }

    @Transactional
    public Map<String, Object> cancel(String maPN) {
        Map<String, Object> header = receiptHeaderForUpdate(maPN);
        if (!"Chờ xác nhận".equals(header.get("TrangThai"))) {
            throw new IllegalArgumentException("Chỉ hủy được phiếu nhập chưa ghi nhận hàng");
        }
        support.requireWarehouseAccess((String) header.get("MaKho"));
        if (!support.currentUser().getMaNV().equals(header.get("NguoiTao"))) {
            throw new org.springframework.security.access.AccessDeniedException(
                    "Chỉ người lập phiếu mới được hủy phiếu nhập");
        }
        jdbcTemplate.update(
                "UPDATE dbo.PHIEU_NHAP SET TrangThai = N'Đã hủy', NguoiHuy = ?, "
                        + "ThoiDiemHuy = GETDATE() WHERE MaPN = ?",
                support.currentUser().getMaNV(), maPN);
        return getById(maPN);
    }

    private void requireActiveSupplier(String maNCC) {
        if (!support.exists(
                "SELECT COUNT(*) FROM dbo.NHA_CUNG_CAP WHERE MaNCC = ? "
                        + "AND TrangThai = N'Đang hoạt động'",
                maNCC)) {
            throw new IllegalArgumentException("Nhà cung cấp không hoạt động: " + maNCC);
        }
    }

    private int zeroIfNull(Integer value) {
        return value == null ? 0 : value;
    }

    private int numberOrZero(Object value) {
        return value == null ? 0 : ((Number) value).intValue();
    }

    private String warehouseBranch(String maKho) {
        return jdbcTemplate.queryForObject(
                "SELECT MaChiNhanh FROM dbo.KHO WHERE MaKho = ?", String.class, maKho);
    }

    private Map<String, Object> receiptHeader(String maPN) {
        try {
            return jdbcTemplate.queryForMap("SELECT * FROM dbo.PHIEU_NHAP WHERE MaPN = ?", maPN);
        } catch (org.springframework.dao.EmptyResultDataAccessException ex) {
            throw new NoSuchElementException("Không tìm thấy phiếu nhập: " + maPN);
        }
    }

    private Map<String, Object> receiptHeaderForUpdate(String maPN) {
        try {
            return jdbcTemplate.queryForMap(
                    "SELECT * FROM dbo.PHIEU_NHAP WITH (UPDLOCK, HOLDLOCK) WHERE MaPN = ?", maPN);
        } catch (org.springframework.dao.EmptyResultDataAccessException ex) {
            throw new NoSuchElementException("Không tìm thấy phiếu nhập: " + maPN);
        }
    }

    private List<Map<String, Object>> lines(String maPN) {
        return jdbcTemplate.queryForList(
                "SELECT * FROM dbo.CHI_TIET_PHIEU_NHAP WHERE MaPN = ? ORDER BY MaSP", maPN);
    }

    private Map<String, Object> withLines(Map<String, Object> header) {
        header.put("chiTiet", lines((String) header.get("MaPN")));
        return header;
    }
}
