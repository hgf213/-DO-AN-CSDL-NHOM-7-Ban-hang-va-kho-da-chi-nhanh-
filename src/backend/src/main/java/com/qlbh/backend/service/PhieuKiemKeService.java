package com.qlbh.backend.service;

import com.qlbh.backend.dto.AuthUserResponse;
import com.qlbh.backend.dto.WorkflowRequests.CreateStocktake;
import com.qlbh.backend.dto.WorkflowRequests.RecordStocktake;
import com.qlbh.backend.dto.WorkflowRequests.StocktakeItem;
import com.qlbh.backend.dto.WorkflowRequests.StocktakePlanItem;
import com.qlbh.backend.dto.WorkflowRequests.RejectionRequest;
import lombok.RequiredArgsConstructor;
import org.springframework.dao.EmptyResultDataAccessException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.NoSuchElementException;
import java.util.Set;

@Service
@RequiredArgsConstructor
public class PhieuKiemKeService {

    private final JdbcTemplate jdbcTemplate;
    private final WorkflowSupport support;

    @Transactional(readOnly = true)
    public List<Map<String, Object>> search(String maKho, String trangThai) {
        StringBuilder sql = new StringBuilder("SELECT * FROM dbo.PHIEU_KIEM_KE WHERE 1=1");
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
        sql.append(" ORDER BY NgayKiemKe DESC");
        return jdbcTemplate.queryForList(sql.toString(), args.toArray());
    }

    @Transactional(readOnly = true)
    public Map<String, Object> getById(String maPKK) {
        Map<String, Object> header = stocktakeHeader(maPKK);
        support.requireWarehouseAccess((String) header.get("MaKho"));
        return withLines(header);
    }

    @Transactional
    public Map<String, Object> create(CreateStocktake req) {
        support.requireText(req.getMaPKK(), "Mã phiếu kiểm kê", 20);
        support.requireText(req.getMaKho(), "Mã kho", 20);
        support.requireWarehouseAccess(req.getMaKho().trim());
        support.requireActiveWarehouse(req.getMaKho().trim());
        support.requireAdminOrBranchManager(warehouseBranch(req.getMaKho().trim()));
        if (support.exists("SELECT COUNT(*) FROM dbo.PHIEU_KIEM_KE WHERE MaPKK = ?", req.getMaPKK().trim())) {
            throw new IllegalArgumentException("Mã phiếu kiểm kê đã tồn tại: " + req.getMaPKK());
        }
        if (req.getChiTiet() == null || req.getChiTiet().isEmpty()) {
            throw new IllegalArgumentException("Phiếu kiểm kê phải có ít nhất một dòng");
        }
        Set<String> keys = new HashSet<>();
        for (StocktakePlanItem item : req.getChiTiet()) {
            support.requireText(item.getMaSP(), "Mã sản phẩm", 20);
            if (!WorkflowSupport.STOCK_STATES.contains(item.getTrangThaiHang())) {
                throw new IllegalArgumentException("Trạng thái hàng kiểm kê không hợp lệ");
            }
            String key = item.getMaSP().trim() + "\u0000" + item.getTrangThaiHang();
            if (!keys.add(key)) {
                throw new IllegalArgumentException("Sản phẩm và trạng thái hàng bị lặp trong phiếu kiểm kê");
            }
            support.requireProduct(item.getMaSP().trim());
        }
        Set<String> warehouseStockKeys = new HashSet<>(jdbcTemplate.query(
                "SELECT MaSP, TrangThaiHang FROM dbo.TON_KHO WITH (UPDLOCK, HOLDLOCK) "
                        + "WHERE MaKho = ? AND SoLuongTon > 0",
                (resultSet, rowNumber) ->
                        stocktakeKey(resultSet.getString("MaSP"), resultSet.getString("TrangThaiHang")),
                req.getMaKho().trim()));
        if (!keys.containsAll(warehouseStockKeys)) {
            warehouseStockKeys.removeAll(keys);
            throw new IllegalArgumentException(
                    "Phiếu kiểm kê còn thiếu sản phẩm/trạng thái đang có tồn kho: "
                            + warehouseStockKeys.stream()
                            .map(key -> key.replace("\u0000", " / "))
                            .collect(java.util.stream.Collectors.joining(", ")));
        }
        AuthUserResponse user = support.currentUser();
        jdbcTemplate.update(
                "INSERT INTO dbo.PHIEU_KIEM_KE "
                        + "(MaPKK, MaKho, NgayKiemKe, NguoiLap, TrangThai) "
                        + "VALUES (?, ?, GETDATE(), ?, N'Đang kiểm kê')",
                req.getMaPKK().trim(), req.getMaKho().trim(), user.getMaNV());
        for (StocktakePlanItem item : req.getChiTiet()) {
            String productId = item.getMaSP().trim();
            int systemQuantity = support.currentStock(req.getMaKho().trim(), productId, item.getTrangThaiHang());
            jdbcTemplate.update(
                    "INSERT INTO dbo.CHI_TIET_KIEM_KE "
                            + "(MaPKK, MaSP, TrangThaiHang, SoLuongHeThong, SoLuongThucTe, NguyenNhan) "
                            + "VALUES (?, ?, ?, ?, NULL, NULL)",
                    req.getMaPKK().trim(), productId, item.getTrangThaiHang(),
                    systemQuantity);
        }
        return getById(req.getMaPKK().trim());
    }

    @Transactional
    public Map<String, Object> record(String maPKK, RecordStocktake req) {
        support.requireAnyRole("VT04");
        Map<String, Object> header = stocktakeHeaderForUpdate(maPKK);
        String warehouseId = (String) header.get("MaKho");
        support.requireWarehouseAccess(warehouseId);
        support.requireActiveWarehouse(warehouseId);
        if (!"Đang kiểm kê".equals(header.get("TrangThai"))) {
            throw new IllegalArgumentException("Chỉ ghi nhận được phiếu đang kiểm kê");
        }
        List<Map<String, Object>> existingLines = lines(maPKK);
        if (req.getChiTiet() == null || req.getChiTiet().isEmpty()) {
            throw new IllegalArgumentException("Cần ghi nhận số lượng thực tế cho phiếu kiểm kê");
        }
        Set<String> existingKeys = new HashSet<>();
        Map<String, Integer> expectedQuantities = new HashMap<>();
        for (Map<String, Object> line : existingLines) {
            String key = stocktakeKey((String) line.get("MaSP"), (String) line.get("TrangThaiHang"));
            existingKeys.add(key);
            expectedQuantities.put(key, ((Number) line.get("SoLuongHeThong")).intValue());
        }
        Set<String> recordedKeys = new HashSet<>();
        for (StocktakeItem item : req.getChiTiet()) {
            support.requireText(item.getMaSP(), "Mã sản phẩm", 20);
            support.requireNonNegative(item.getSoLuongThucTe(), "Số lượng thực tế");
            if (!WorkflowSupport.STOCK_STATES.contains(item.getTrangThaiHang())) {
                throw new IllegalArgumentException("Trạng thái hàng kiểm kê không hợp lệ");
            }
            if (!recordedKeys.add(stocktakeKey(item.getMaSP().trim(), item.getTrangThaiHang()))) {
                throw new IllegalArgumentException("Sản phẩm và trạng thái hàng bị lặp trong phiếu kiểm kê");
            }
            String key = stocktakeKey(item.getMaSP().trim(), item.getTrangThaiHang());
            if (!expectedQuantities.containsKey(key)) {
                throw new IllegalArgumentException("Sản phẩm/trạng thái không thuộc phiếu kiểm kê: "
                        + item.getMaSP());
            }
            if (!item.getSoLuongThucTe().equals(expectedQuantities.get(key))) {
                support.requireText(item.getNguyenNhan(), "Nguyên nhân chênh lệch", 500);
            } else if (item.getNguyenNhan() != null && item.getNguyenNhan().trim().length() > 500) {
                throw new IllegalArgumentException("Nguyên nhân tối đa 500 ký tự");
            }
        }
        if (!existingKeys.equals(recordedKeys)) {
            throw new IllegalArgumentException("Cần ghi nhận số lượng cho toàn bộ sản phẩm và trạng thái đã lập");
        }
        for (StocktakeItem item : req.getChiTiet()) {
            jdbcTemplate.update(
                    "UPDATE dbo.CHI_TIET_KIEM_KE SET SoLuongThucTe = ?, NguyenNhan = ? "
                            + "WHERE MaPKK = ? AND MaSP = ? AND TrangThaiHang = ?",
                    item.getSoLuongThucTe(), item.getNguyenNhan(), maPKK,
                    item.getMaSP().trim(), item.getTrangThaiHang());
        }
        jdbcTemplate.update(
                "UPDATE dbo.PHIEU_KIEM_KE SET NguoiKiemKe = ?, TrangThai = N'Chờ phê duyệt' WHERE MaPKK = ?",
                support.currentUser().getMaNV(), maPKK);
        return getById(maPKK);
    }

    @Transactional
    public Map<String, Object> approve(String maPKK) {
        Map<String, Object> header = stocktakeHeaderForUpdate(maPKK);
        String warehouseId = (String) header.get("MaKho");
        support.requireWarehouseAccess(warehouseId);
        support.requireActiveWarehouse(warehouseId);
        support.requireAdminOrBranchManager(warehouseBranch(warehouseId));
        if (!"Chờ phê duyệt".equals(header.get("TrangThai"))) {
            throw new IllegalArgumentException("Phiếu kiểm kê chưa ở trạng thái chờ phê duyệt");
        }
        if (support.currentUser().getMaNV().equals(header.get("NguoiKiemKe"))
                || support.currentUser().getMaNV().equals(header.get("NguoiLap"))) {
            throw new IllegalArgumentException("Người lập hoặc kiểm kê không được tự phê duyệt phiếu");
        }
        List<Map<String, Object>> details = lines(maPKK);
        for (Map<String, Object> line : details) {
            if (line.get("SoLuongThucTe") == null) {
                throw new IllegalArgumentException("Cần ghi nhận số lượng thực tế trước khi phê duyệt");
            }
            String productId = (String) line.get("MaSP");
            String state = (String) line.get("TrangThaiHang");
            int expected = ((Number) line.get("SoLuongHeThong")).intValue();
            int actual = ((Number) line.get("SoLuongThucTe")).intValue();
            if (actual != expected) {
                support.requireText((String) line.get("NguyenNhan"), "Nguyên nhân chênh lệch", 500);
            } else if (line.get("NguyenNhan") != null
                    && ((String) line.get("NguyenNhan")).trim().length() > 500) {
                throw new IllegalArgumentException("Nguyên nhân tối đa 500 ký tự");
            }
            int current = support.currentStock(warehouseId, productId, state);
            if (current != expected) {
                throw new IllegalArgumentException("Tồn kho đã thay đổi sau khi lập phiếu cho sản phẩm "
                        + productId + "; cần kiểm kê lại");
            }
            support.changeStock(warehouseId, productId, state, actual - expected,
                    "Điều chỉnh kiểm kê", maPKK);
        }
        jdbcTemplate.update(
                "UPDATE dbo.PHIEU_KIEM_KE SET TrangThai = N'Đã phê duyệt', NguoiDuyet = ? WHERE MaPKK = ?",
                support.currentUser().getMaNV(), maPKK);
        return getById(maPKK);
    }

    @Transactional
    public Map<String, Object> reject(String maPKK, RejectionRequest req) {
        Map<String, Object> header = stocktakeHeaderForUpdate(maPKK);
        String warehouseId = (String) header.get("MaKho");
        support.requireAdminOrBranchManager(warehouseBranch(warehouseId));
        if (!List.of("Đang kiểm kê", "Chờ phê duyệt").contains(header.get("TrangThai"))) {
            throw new IllegalArgumentException("Chỉ từ chối được phiếu kiểm kê chưa phê duyệt");
        }
        support.requireText(req.getLyDo(), "Lý do từ chối", 500);
        jdbcTemplate.update(
                "UPDATE dbo.PHIEU_KIEM_KE SET TrangThai = N'Từ chối', NguoiTuChoi = ?, "
                        + "ThoiDiemTuChoi = GETDATE(), LyDoTuChoi = ? WHERE MaPKK = ?",
                support.currentUser().getMaNV(), req.getLyDo().trim(), maPKK);
        return getById(maPKK);
    }

    @Transactional
    public Map<String, Object> cancel(String maPKK) {
        Map<String, Object> header = stocktakeHeaderForUpdate(maPKK);
        if (!"Đang kiểm kê".equals(header.get("TrangThai"))) {
            throw new IllegalArgumentException("Chỉ hủy được phiếu kiểm kê chưa ghi nhận kết quả");
        }
        support.requireWarehouseAccess((String) header.get("MaKho"));
        if (!support.currentUser().getMaNV().equals(header.get("NguoiLap"))) {
            throw new org.springframework.security.access.AccessDeniedException(
                    "Chỉ người lập phiếu mới được hủy phiếu kiểm kê");
        }
        jdbcTemplate.update(
                "UPDATE dbo.PHIEU_KIEM_KE SET TrangThai = N'Đã hủy', NguoiHuy = ?, "
                        + "ThoiDiemHuy = GETDATE() WHERE MaPKK = ?",
                support.currentUser().getMaNV(), maPKK);
        return getById(maPKK);
    }

    private Map<String, Object> stocktakeHeader(String maPKK) {
        try {
            return jdbcTemplate.queryForMap("SELECT * FROM dbo.PHIEU_KIEM_KE WHERE MaPKK = ?", maPKK);
        } catch (EmptyResultDataAccessException ex) {
            throw new NoSuchElementException("Không tìm thấy phiếu kiểm kê: " + maPKK);
        }
    }

    private Map<String, Object> stocktakeHeaderForUpdate(String maPKK) {
        try {
            return jdbcTemplate.queryForMap(
                    "SELECT * FROM dbo.PHIEU_KIEM_KE WITH (UPDLOCK, HOLDLOCK) WHERE MaPKK = ?", maPKK);
        } catch (EmptyResultDataAccessException ex) {
            throw new NoSuchElementException("Không tìm thấy phiếu kiểm kê: " + maPKK);
        }
    }

    private List<Map<String, Object>> lines(String maPKK) {
        return jdbcTemplate.queryForList(
                "SELECT * FROM dbo.CHI_TIET_KIEM_KE WHERE MaPKK = ? ORDER BY MaSP, TrangThaiHang", maPKK);
    }

    private String warehouseBranch(String maKho) {
        return jdbcTemplate.queryForObject(
                "SELECT MaChiNhanh FROM dbo.KHO WHERE MaKho = ?", String.class, maKho);
    }

    private String stocktakeKey(String maSP, String state) {
        return maSP + "\u0000" + state;
    }

    private Map<String, Object> withLines(Map<String, Object> header) {
        header.put("chiTiet", lines((String) header.get("MaPKK")));
        return header;
    }
}
