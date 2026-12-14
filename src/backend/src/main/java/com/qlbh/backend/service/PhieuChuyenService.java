package com.qlbh.backend.service;

import com.qlbh.backend.dto.AuthUserResponse;
import com.qlbh.backend.dto.WorkflowRequests.ConfirmTransferReceipt;
import com.qlbh.backend.dto.WorkflowRequests.ConfirmTransferExport;
import com.qlbh.backend.dto.WorkflowRequests.CreateTransfer;
import com.qlbh.backend.dto.WorkflowRequests.DiscrepancyResolutionRequest;
import com.qlbh.backend.dto.WorkflowRequests.RejectionRequest;
import com.qlbh.backend.dto.WorkflowRequests.TransferExportItem;
import com.qlbh.backend.dto.WorkflowRequests.TransferReceivedItem;
import lombok.RequiredArgsConstructor;
import org.springframework.dao.EmptyResultDataAccessException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.NoSuchElementException;
import java.util.Objects;

@Service
@RequiredArgsConstructor
public class PhieuChuyenService {

    private final JdbcTemplate jdbcTemplate;
    private final WorkflowSupport support;

    @Transactional(readOnly = true)
    public List<Map<String, Object>> search(String kho, String trangThai) {
        StringBuilder sql = new StringBuilder(
                "SELECT * FROM dbo.PHIEU_CHUYEN WHERE (KhoGui = ? OR KhoNhan = ?)");
        List<Object> args = new ArrayList<>();
        AuthUserResponse user = support.currentUser();
        support.requireAnyRole("VT01", "VT02", "VT04");
        if (support.isGlobalAdmin(user)) {
            sql = new StringBuilder("SELECT * FROM dbo.PHIEU_CHUYEN WHERE 1=1");
        } else if (support.hasRole(user, "VT02")) {
            sql = new StringBuilder("SELECT * FROM dbo.PHIEU_CHUYEN WHERE ("
                    + "KhoGui IN (SELECT MaKho FROM dbo.KHO WHERE MaChiNhanh = ?) "
                    + "OR KhoNhan IN (SELECT MaKho FROM dbo.KHO WHERE MaChiNhanh = ?))");
            args.add(user.getMaChiNhanh());
            args.add(user.getMaChiNhanh());
        } else {
            support.requireWarehouseAccess(user.getMaKho());
            args.add(user.getMaKho());
            args.add(user.getMaKho());
        }
        if (kho != null && !kho.isBlank()) {
            support.requireWarehouseAccess(kho.trim());
            sql.append(" AND (KhoGui = ? OR KhoNhan = ?)");
            args.add(kho.trim());
            args.add(kho.trim());
        }
        if (trangThai != null && !trangThai.isBlank()) {
            sql.append(" AND TrangThai = ?");
            args.add(trangThai.trim());
        }
        sql.append(" ORDER BY NgayLap DESC");
        return jdbcTemplate.queryForList(sql.toString(), args.toArray());
    }

    @Transactional(readOnly = true)
    public Map<String, Object> getById(String maPC) {
        Map<String, Object> header = transferHeader(maPC);
        ensureTransferAccess(header);
        return withLines(header);
    }

    @Transactional
    public Map<String, Object> create(CreateTransfer req) {
        support.requireAnyRole("VT02", "VT04");
        support.requireText(req.getMaPC(), "Mã phiếu chuyển", 20);
        support.requireText(req.getKhoGui(), "Kho gửi", 20);
        support.requireText(req.getKhoNhan(), "Kho nhận", 20);
        if (req.getKhoGui().trim().equals(req.getKhoNhan().trim())) {
            throw new IllegalArgumentException("Kho gửi và kho nhận phải khác nhau");
        }
        requireActiveWarehouse(req.getKhoGui().trim());
        if (!support.exists("SELECT COUNT(*) FROM dbo.KHO WHERE MaKho = ?", req.getKhoNhan().trim())) {
            throw new NoSuchElementException("Không tìm thấy kho nhận: " + req.getKhoNhan());
        }
        requireActiveWarehouse(req.getKhoNhan().trim());
        requireTransferCreationAccess(req.getKhoGui().trim(), req.getKhoNhan().trim());
        if (support.exists("SELECT COUNT(*) FROM dbo.PHIEU_CHUYEN WHERE MaPC = ?", req.getMaPC().trim())) {
            throw new IllegalArgumentException("Mã phiếu chuyển đã tồn tại: " + req.getMaPC());
        }
        List<String> productIds = req.getChiTiet() == null ? null
                : req.getChiTiet().stream().map(item -> item.getMaSP()).toList();
        support.requireDistinct(productIds, "Danh sách sản phẩm");
        for (var item : req.getChiTiet()) {
            support.requireText(item.getMaSP(), "Mã sản phẩm", 20);
            support.requirePositive(item.getSoLuongXuat(), "Số lượng chuyển");
            support.requireProduct(item.getMaSP().trim());
            int available = support.currentStock(
                    req.getKhoGui().trim(), item.getMaSP().trim(), WorkflowSupport.SELLABLE);
            if (item.getSoLuongXuat() > available) {
                throw new IllegalArgumentException(
                        "Không đủ tồn kho khả dụng cho sản phẩm " + item.getMaSP());
            }
        }
        AuthUserResponse user = support.currentUser();
        jdbcTemplate.update(
                "INSERT INTO dbo.PHIEU_CHUYEN (MaPC, KhoGui, KhoNhan, NguoiLap, TrangThai, NgayLap) "
                        + "VALUES (?, ?, ?, ?, N'Chờ duyệt', GETDATE())",
                req.getMaPC().trim(), req.getKhoGui().trim(), req.getKhoNhan().trim(), user.getMaNV());
        recordStatusChange(req.getMaPC().trim(), null, "Chờ duyệt");
        for (var item : req.getChiTiet()) {
            jdbcTemplate.update(
                    "INSERT INTO dbo.CHI_TIET_PHIEU_CHUYEN (MaPC, MaSP, SoLuongXuat) VALUES (?, ?, ?)",
                    req.getMaPC().trim(), item.getMaSP().trim(), item.getSoLuongXuat());
        }
        return getById(req.getMaPC().trim());
    }

    @Transactional
    public Map<String, Object> approve(String maPC) {
        Map<String, Object> header = transferHeaderForUpdate(maPC);
        ensureTransferAccess(header);
        requireTransferApprover(header);
        requireActiveWarehouse((String) header.get("KhoGui"));
        requireActiveWarehouse((String) header.get("KhoNhan"));
        if (!"Chờ duyệt".equals(header.get("TrangThai"))) {
            throw new IllegalArgumentException("Chỉ duyệt được phiếu chuyển đang chờ duyệt");
        }
        String newStatus = "Đã duyệt";
        jdbcTemplate.update(
                "UPDATE dbo.PHIEU_CHUYEN SET TrangThai = N'Đã duyệt', NguoiDuyet = ?, NgayDuyet = GETDATE() "
                        + "WHERE MaPC = ?",
                support.currentUser().getMaNV(), maPC);
        recordStatusChange(maPC, (String) header.get("TrangThai"), newStatus);
        return getById(maPC);
    }

    @Transactional
    public Map<String, Object> confirmExport(String maPC, ConfirmTransferExport req) {
        Map<String, Object> header = transferHeaderForUpdate(maPC);
        String sourceWarehouse = (String) header.get("KhoGui");
        String destinationWarehouse = (String) header.get("KhoNhan");
        support.requireAnyRole("VT04");
        support.requireWarehouseAccess(sourceWarehouse);
        requireActiveWarehouse(sourceWarehouse);
        requireActiveWarehouse(destinationWarehouse);
        if (!"Đã duyệt".equals(header.get("TrangThai"))) {
            throw new IllegalArgumentException("Phiếu chuyển phải được duyệt trước khi xuất kho");
        }
        List<Map<String, Object>> lines = lines(maPC);
        if (lines.isEmpty()) {
            throw new IllegalArgumentException("Phiếu chuyển không có sản phẩm");
        }
        List<String> exportedProductIds = req.getChiTiet() == null ? null
                : req.getChiTiet().stream().map(TransferExportItem::getMaSP).toList();
        support.requireDistinct(exportedProductIds, "Danh sách sản phẩm thực xuất");
        Map<String, Integer> exportedByProduct = new HashMap<>();
        for (TransferExportItem item : req.getChiTiet()) {
            support.requireNonNegative(item.getSoLuongThucXuat(), "Số lượng thực xuất");
            exportedByProduct.put(item.getMaSP().trim(), item.getSoLuongThucXuat());
        }
        if (exportedByProduct.size() != lines.size()
                || lines.stream().anyMatch(line -> !exportedByProduct.containsKey(line.get("MaSP")))) {
            throw new IllegalArgumentException("Cần xác nhận số lượng thực xuất cho toàn bộ sản phẩm trên phiếu");
        }
        for (Map<String, Object> line : lines) {
            String productId = (String) line.get("MaSP");
            int planned = ((Number) line.get("SoLuongXuat")).intValue();
            int quantity = exportedByProduct.get(productId);
            if (quantity > planned) {
                throw new IllegalArgumentException("Số lượng thực xuất vượt số lượng dự kiến cho sản phẩm " + productId);
            }
            support.changeStock(sourceWarehouse, (String) line.get("MaSP"),
                    WorkflowSupport.SELLABLE, -quantity, "Xuất chuyển kho", maPC);
            jdbcTemplate.update(
                    "UPDATE dbo.CHI_TIET_PHIEU_CHUYEN SET SoLuongDangVanChuyen = ? WHERE MaPC = ? AND MaSP = ?",
                    quantity, maPC, productId);
        }
        if (exportedByProduct.values().stream().mapToLong(Integer::longValue).sum() == 0) {
            throw new IllegalArgumentException("Số lượng thực xuất phải lớn hơn 0");
        }
        String newStatus = "Đang vận chuyển";
        jdbcTemplate.update(
                "UPDATE dbo.PHIEU_CHUYEN SET TrangThai = N'Đang vận chuyển', NguoiXuat = ?, NgayXuat = GETDATE() "
                        + "WHERE MaPC = ?",
                support.currentUser().getMaNV(), maPC);
        recordStatusChange(maPC, (String) header.get("TrangThai"), newStatus);
        return getById(maPC);
    }

    @Transactional
    public Map<String, Object> confirmReceipt(String maPC, ConfirmTransferReceipt req) {
        Map<String, Object> header = transferHeaderForUpdate(maPC);
        String sourceWarehouse = (String) header.get("KhoGui");
        String destinationWarehouse = (String) header.get("KhoNhan");
        support.requireAnyRole("VT04");
        requireActiveWarehouse(sourceWarehouse);
        requireActiveWarehouse(destinationWarehouse);
        support.requireWarehouseAccess(destinationWarehouse);
        if (!List.of("Đang vận chuyển", "Nhận một phần").contains(header.get("TrangThai"))) {
            throw new IllegalArgumentException("Phiếu chuyển chưa ở trạng thái vận chuyển hoặc nhận một phần");
        }
        List<Map<String, Object>> existingLines = lines(maPC);
        support.requireDistinct(req.getChiTiet() == null ? null
                : req.getChiTiet().stream().map(TransferReceivedItem::getMaSP).toList(),
                "Danh sách sản phẩm nhận");
        Map<String, Map<String, Object>> linesByProduct = new HashMap<>();
        for (Map<String, Object> line : existingLines) {
            linesByProduct.put((String) line.get("MaSP"), line);
        }
        for (TransferReceivedItem item : req.getChiTiet()) {
            String productId = item.getMaSP().trim();
            support.requirePositive(item.getSoLuongNhan(), "Số lượng nhận lần này");
            Map<String, Object> line = linesByProduct.get(productId);
            if (line == null) {
                throw new IllegalArgumentException("Sản phẩm không thuộc phiếu chuyển: " + productId);
            }
            int shipped = numberOrZero(line.get("SoLuongDangVanChuyen"));
            int alreadyReceived = numberOrZero(line.get("SoLuongNhan"));
            int quantity = item.getSoLuongNhan();
            if ((long) alreadyReceived + quantity > shipped) {
                throw new IllegalArgumentException(
                        "Số lượng nhận vượt số lượng còn đang vận chuyển cho sản phẩm " + productId);
            }
            int cumulativeReceived = alreadyReceived + quantity;
            int remaining = shipped - cumulativeReceived;
            support.changeStock(destinationWarehouse, productId, WorkflowSupport.SELLABLE, quantity,
                    "Nhận chuyển kho", maPC);
            jdbcTemplate.update(
                    "UPDATE dbo.CHI_TIET_PHIEU_CHUYEN SET SoLuongNhan = ?, SoLuongChenhLech = ? "
                            + "WHERE MaPC = ? AND MaSP = ?",
                    cumulativeReceived, remaining, maPC, productId);
        }
        List<Map<String, Object>> updatedLines = lines(maPC);
        boolean hasRemaining = updatedLines.stream().anyMatch(line ->
                numberOrZero(line.get("SoLuongDangVanChuyen"))
                        > numberOrZero(line.get("SoLuongNhan")));
        String status = hasRemaining
                ? (Boolean.TRUE.equals(req.getKetThucNhan())
                        ? "Chờ xử lý chênh lệch" : "Nhận một phần")
                : "Đã hoàn tất";
        jdbcTemplate.update(
                "UPDATE dbo.PHIEU_CHUYEN SET TrangThai = ?, NguoiNhan = ?, NgayNhan = GETDATE() WHERE MaPC = ?",
                status,
                support.currentUser().getMaNV(), maPC);
        recordStatusChange(maPC, (String) header.get("TrangThai"), status);
        return getById(maPC);
    }

    @Transactional
    public Map<String, Object> resolveDiscrepancy(
            String maPC, DiscrepancyResolutionRequest req) {
        Map<String, Object> header = transferHeaderForUpdate(maPC);
        if (!"Chờ xử lý chênh lệch".equals(header.get("TrangThai"))) {
            throw new IllegalArgumentException("Phiếu chuyển không ở trạng thái chờ xử lý chênh lệch");
        }
        requireDiscrepancyResolver(header);
        support.requireText(req.getNoiDung(), "Nội dung xử lý chênh lệch", 500);
        jdbcTemplate.update(
                "UPDATE dbo.PHIEU_CHUYEN SET TrangThai = N'Đã hoàn tất', "
                        + "NguoiXuLyChenhLech = ?, ThoiDiemXuLyChenhLech = GETDATE(), "
                        + "NoiDungXuLyChenhLech = ? WHERE MaPC = ?",
                support.currentUser().getMaNV(), req.getNoiDung().trim(), maPC);
        recordStatusChange(maPC, (String) header.get("TrangThai"), "Đã hoàn tất");
        return getById(maPC);
    }

    @Transactional
    public Map<String, Object> reject(String maPC, RejectionRequest req) {
        Map<String, Object> header = transferHeaderForUpdate(maPC);
        support.requireText(req.getLyDo(), "Lý do từ chối", 500);
        if (!List.of("Chờ duyệt", "Đã duyệt").contains(header.get("TrangThai"))) {
            throw new IllegalArgumentException("Chỉ từ chối được phiếu chuyển chưa xuất kho");
        }
        requireTransferApprover(header);
        jdbcTemplate.update(
                "UPDATE dbo.PHIEU_CHUYEN SET TrangThai = N'Từ chối', NguoiTuChoi = ?, "
                        + "ThoiDiemTuChoi = GETDATE(), LyDoTuChoi = ? WHERE MaPC = ?",
                support.currentUser().getMaNV(), req.getLyDo().trim(), maPC);
        recordStatusChange(maPC, (String) header.get("TrangThai"), "Từ chối");
        return getById(maPC);
    }

    @Transactional
    public Map<String, Object> cancel(String maPC) {
        Map<String, Object> header = transferHeaderForUpdate(maPC);
        if (!List.of("Chờ duyệt", "Đã duyệt").contains(header.get("TrangThai"))) {
            throw new IllegalArgumentException("Chỉ hủy được phiếu chuyển chưa xuất kho");
        }
        ensureTransferAccess(header);
        if (!support.currentUser().getMaNV().equals(header.get("NguoiLap"))) {
            throw new org.springframework.security.access.AccessDeniedException(
                    "Chỉ người lập phiếu mới được hủy phiếu chuyển");
        }
        jdbcTemplate.update(
                "UPDATE dbo.PHIEU_CHUYEN SET TrangThai = N'Đã hủy', NguoiHuy = ?, "
                        + "ThoiDiemHuy = GETDATE() WHERE MaPC = ?",
                support.currentUser().getMaNV(), maPC);
        recordStatusChange(maPC, (String) header.get("TrangThai"), "Đã hủy");
        return getById(maPC);
    }

    private void ensureTransferAccess(Map<String, Object> header) {
        AuthUserResponse user = support.currentUser();
        if (support.hasRole(user, "VT02")) {
            String branch = user.getMaChiNhanh();
            if (!warehouseInBranch((String) header.get("KhoGui"), branch)
                    && !warehouseInBranch((String) header.get("KhoNhan"), branch)) {
                throw new org.springframework.security.access.AccessDeniedException(
                        "Không được truy cập phiếu chuyển này");
            }
        } else if (support.hasRole(user, "VT04")) {
            String assignedWarehouse = user.getMaKho();
            if (!header.get("KhoGui").equals(assignedWarehouse)
                    && !header.get("KhoNhan").equals(assignedWarehouse)) {
                throw new org.springframework.security.access.AccessDeniedException(
                        "Không được truy cập phiếu chuyển này");
            }
        } else if (!support.isGlobalAdmin(user)) {
            String assignedWarehouse = user.getMaKho();
            if (!header.get("KhoGui").equals(assignedWarehouse)
                    && !header.get("KhoNhan").equals(assignedWarehouse)) {
                throw new org.springframework.security.access.AccessDeniedException(
                        "Không được truy cập phiếu chuyển này");
            }
        }
    }

    private boolean warehouseInBranch(String maKho, String maChiNhanh) {
        return support.exists("SELECT COUNT(*) FROM dbo.KHO WHERE MaKho = ? AND MaChiNhanh = ?",
                maKho, maChiNhanh);
    }

    private String warehouseBranch(String maKho) {
        return jdbcTemplate.queryForObject(
                "SELECT MaChiNhanh FROM dbo.KHO WHERE MaKho = ?", String.class, maKho);
    }

    private void requireTransferApprover(Map<String, Object> header) {
        AuthUserResponse user = support.currentUser();
        if (support.isGlobalAdmin(user)) {
            return;
        }
        if (!support.hasRole(user, "VT02")
                || user.getMaChiNhanh() == null
                || (!user.getMaChiNhanh().equals(warehouseBranch((String) header.get("KhoGui")))
                && !user.getMaChiNhanh().equals(warehouseBranch((String) header.get("KhoNhan"))))) {
            throw new org.springframework.security.access.AccessDeniedException(
                    "Chỉ Admin hoặc quản lý của chi nhánh liên quan mới được duyệt phiếu chuyển");
        }
    }

    private void requireTransferCreationAccess(String sourceWarehouse, String destinationWarehouse) {
        AuthUserResponse user = support.currentUser();
        boolean hasAccess = (support.hasRole(user, "VT02")
                && (warehouseInBranch(sourceWarehouse, user.getMaChiNhanh())
                || warehouseInBranch(destinationWarehouse, user.getMaChiNhanh())))
                || (support.hasRole(user, "VT04")
                && (sourceWarehouse.equals(user.getMaKho())
                || destinationWarehouse.equals(user.getMaKho())));
        if (!hasAccess) {
            throw new org.springframework.security.access.AccessDeniedException(
                    "Chỉ được lập phiếu chuyển khi kho gửi hoặc kho nhận thuộc phạm vi được phân công");
        }
        boolean sourceIsCentral = isCentralWarehouse(sourceWarehouse);
        boolean destinationIsCentral = isCentralWarehouse(destinationWarehouse);
        if (destinationIsCentral) {
            throw new IllegalArgumentException(sourceIsCentral
                    ? "Không được chuyển giữa các Tổng kho; chỉ cho phép Tổng kho → Kho chi nhánh hoặc Kho chi nhánh → Kho chi nhánh"
                    : "Không được chuyển từ Kho chi nhánh về Tổng kho; chỉ cho phép Tổng kho → Kho chi nhánh hoặc Kho chi nhánh → Kho chi nhánh");
        }
    }

    private void requireDiscrepancyResolver(Map<String, Object> header) {
        String source = (String) header.get("KhoGui");
        String destination = (String) header.get("KhoNhan");
        AuthUserResponse user = support.currentUser();
        boolean centralWarehouseInvolved = isCentralWarehouse(source) || isCentralWarehouse(destination);
        if (support.isGlobalAdmin(user) && centralWarehouseInvolved) {
            return;
        }
        String branch = user.getMaChiNhanh();
        if (!support.hasRole(user, "VT02") || branch == null
                || (!branch.equals(warehouseBranch(source))
                && !branch.equals(warehouseBranch(destination)))) {
            throw new org.springframework.security.access.AccessDeniedException(
                    centralWarehouseInvolved
                            ? "Chỉ Admin hoặc Quản lý chi nhánh liên quan mới được xử lý chênh lệch"
                            : "Chỉ Quản lý chi nhánh liên quan mới được xử lý chênh lệch");
        }
    }

    private boolean isCentralWarehouse(String maKho) {
        return support.exists(
                "SELECT COUNT(*) FROM dbo.KHO WHERE MaKho = ? AND LoaiKho = N'Tổng kho'", maKho);
    }

    private int numberOrZero(Object value) {
        return value == null ? 0 : ((Number) value).intValue();
    }

    private void requireActiveWarehouse(String maKho) {
        support.requireActiveWarehouse(maKho);
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> statusHistory(String maPC) {
        Map<String, Object> header = transferHeader(maPC);
        ensureTransferAccess(header);
        return jdbcTemplate.queryForList(
                "SELECT MaLSTT, MaPC, TrangThaiCu, TrangThaiMoi, NguoiThucHien, ThoiDiem "
                        + "FROM dbo.LICH_SU_TRANG_THAI_PHIEU_CHUYEN "
                        + "WHERE MaPC = ? ORDER BY MaLSTT",
                maPC);
    }

    private void recordStatusChange(String maPC, String oldStatus, String newStatus) {
        if (Objects.equals(oldStatus, newStatus)) {
            return;
        }
        jdbcTemplate.update(
                "INSERT INTO dbo.LICH_SU_TRANG_THAI_PHIEU_CHUYEN "
                        + "(MaPC, TrangThaiCu, TrangThaiMoi, NguoiThucHien, ThoiDiem) "
                        + "VALUES (?, ?, ?, ?, GETDATE())",
                maPC, oldStatus, newStatus, support.currentUser().getMaNV());
    }

    private Map<String, Object> transferHeader(String maPC) {
        try {
            return jdbcTemplate.queryForMap("SELECT * FROM dbo.PHIEU_CHUYEN WHERE MaPC = ?", maPC);
        } catch (EmptyResultDataAccessException ex) {
            throw new NoSuchElementException("Không tìm thấy phiếu chuyển: " + maPC);
        }
    }

    private Map<String, Object> transferHeaderForUpdate(String maPC) {
        try {
            return jdbcTemplate.queryForMap(
                    "SELECT * FROM dbo.PHIEU_CHUYEN WITH (UPDLOCK, HOLDLOCK) WHERE MaPC = ?", maPC);
        } catch (EmptyResultDataAccessException ex) {
            throw new NoSuchElementException("Không tìm thấy phiếu chuyển: " + maPC);
        }
    }

    private List<Map<String, Object>> lines(String maPC) {
        return jdbcTemplate.queryForList(
                "SELECT * FROM dbo.CHI_TIET_PHIEU_CHUYEN WHERE MaPC = ? ORDER BY MaSP", maPC);
    }

    private Map<String, Object> withLines(Map<String, Object> header) {
        header.put("chiTiet", lines((String) header.get("MaPC")));
        return header;
    }
}
