package com.qlbh.backend.service;

import com.qlbh.backend.dto.AuthUserResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.sql.Date;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

@Service
@RequiredArgsConstructor
public class ThongKeService {

    private final JdbcTemplate jdbcTemplate;
    private final WorkflowSupport support;

    @Transactional(readOnly = true)
    public List<Map<String, Object>> revenue(LocalDate from, LocalDate to, String requestedBranch) {
        return revenue(from, to, requestedBranch, "ngay");
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> revenue(
            LocalDate from, LocalDate to, String requestedBranch, String grouping) {
        validateDateRange(from, to);
        String bucket = switch (grouping == null ? "ngay" : grouping.toLowerCase()) {
            case "ngay" -> "CONVERT(varchar(10), %s, 23)";
            case "thang" -> "CONVERT(varchar(10), DATEFROMPARTS(YEAR(%s), MONTH(%s), 1), 23)";
            case "nam" -> "CONVERT(varchar(10), DATEFROMPARTS(YEAR(%s), 1, 1), 23)";
            default -> throw new IllegalArgumentException("nhomTheo phải là ngay, thang hoặc nam");
        };
        String invoiceBucket = formatBucket(bucket, "h.NgayThanhToan");
        String returnBucket = formatBucket(bucket, "r.NgayTra");
        String branch = branchScope(requestedBranch);
        List<Object> args = new ArrayList<>();
        StringBuilder sql = new StringBuilder("WITH CashFlows AS ("
                + "SELECT " + invoiceBucket + " AS Ngay, h.MaChiNhanh, "
                + "COUNT_BIG(*) AS SoHoaDon, SUM(h.TongTien) AS DoanhThu, "
                + "SUM(COALESCE(discounts.TongGiamGia, 0)) AS TongGiamGia, "
                + "CAST(0 AS decimal(18, 2)) AS TienHoan "
                + "FROM dbo.HOA_DON h "
                + "LEFT JOIN (SELECT MaHD, SUM(MucGiamGia * SoLuong) AS TongGiamGia "
                + "FROM dbo.CT_HOA_DON GROUP BY MaHD) discounts ON discounts.MaHD = h.MaHD "
                + "WHERE h.TrangThai = N'Đã thanh toán' AND h.NgayThanhToan IS NOT NULL ");
        appendDateFilters(sql, args, "h.NgayThanhToan", from, to);
        appendBranchFilter(sql, args, "h.MaChiNhanh", branch);
        sql.append(" GROUP BY ").append(invoiceBucket).append(", h.MaChiNhanh "
                + "UNION ALL SELECT ").append(returnBucket).append(", r.MaChiNhanh, "
                + "CAST(0 AS bigint), CAST(0 AS decimal(18, 2)), CAST(0 AS decimal(18, 2)), "
                + "SUM(r.TongTienHoan) FROM dbo.PHIEU_TRA_HANG r "
                + "WHERE r.TrangThai = N'Đã xác nhận' ");
        appendDateFilters(sql, args, "r.NgayTra", from, to);
        appendBranchFilter(sql, args, "r.MaChiNhanh", branch);
        sql.append(" GROUP BY ").append(returnBucket).append(", r.MaChiNhanh) "
                + "SELECT f.Ngay, f.Ngay AS Ky, b.MaChiNhanh, b.TenChiNhanh, "
                + "SUM(f.SoHoaDon) AS SoHoaDon, SUM(f.DoanhThu) AS DoanhThu, "
                + "SUM(f.TongGiamGia) AS TongGiamGia, "
                + "SUM(f.DoanhThu) + SUM(f.TongGiamGia) AS DoanhThuTruocGiam, "
                + "SUM(f.TienHoan) AS TienHoan, "
                + "SUM(f.DoanhThu) - SUM(f.TienHoan) AS DoanhThuThuan "
                + "FROM CashFlows f JOIN dbo.CHI_NHANH b ON b.MaChiNhanh = f.MaChiNhanh "
                + "GROUP BY f.Ngay, b.MaChiNhanh, b.TenChiNhanh "
                + "ORDER BY f.Ngay DESC, b.MaChiNhanh");
        return jdbcTemplate.queryForList(sql.toString(), args.toArray());
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> bestSellers(
            LocalDate from, LocalDate to, String requestedBranch, int limit) {
        validateDateRange(from, to);
        if (limit < 1 || limit > 100) {
            throw new IllegalArgumentException("limit phải nằm trong khoảng 1 đến 100");
        }
        String branch = branchScope(requestedBranch);
        List<Object> args = new ArrayList<>();
        StringBuilder sql = new StringBuilder("""
                WITH ProductFlows AS (
                    SELECT d.MaSP, SUM(d.SoLuong) AS SoLuongBan,
                           CAST(0 AS bigint) AS SoLuongTra, SUM(d.ThanhTien) AS DoanhThu
                    FROM dbo.HOA_DON h
                    JOIN dbo.CT_HOA_DON d ON d.MaHD = h.MaHD
                    WHERE h.TrangThai = N'Đã thanh toán'
                      AND h.NgayThanhToan IS NOT NULL
                """);
        appendDateFilters(sql, args, "h.NgayThanhToan", from, to);
        appendBranchFilter(sql, args, "h.MaChiNhanh", branch);
        sql.append("""
                    GROUP BY d.MaSP
                    UNION ALL
                    SELECT d.MaSP, CAST(0 AS bigint), SUM(d.SoLuongTra),
                           CAST(0 AS decimal(18, 2))
                    FROM dbo.PHIEU_TRA_HANG r
                    JOIN dbo.CHI_TIET_PHIEU_TRA_HANG d ON d.MaPTH = r.MaPTH
                    WHERE r.TrangThai = N'Đã xác nhận'
                """);
        appendDateFilters(sql, args, "r.NgayTra", from, to);
        appendBranchFilter(sql, args, "r.MaChiNhanh", branch);
        sql.append("""
                    GROUP BY d.MaSP
                )
                SELECT TOP (?) p.MaSP, p.TenSP,
                       SUM(f.SoLuongBan) AS SoLuongBan,
                       SUM(f.SoLuongTra) AS SoLuongTra,
                       SUM(f.SoLuongBan) - SUM(f.SoLuongTra) AS SoLuongBanThuan,
                       SUM(f.DoanhThu) AS DoanhThu
                FROM ProductFlows f
                JOIN dbo.SAN_PHAM p ON p.MaSP = f.MaSP
                GROUP BY p.MaSP, p.TenSP
                HAVING SUM(f.SoLuongBan) - SUM(f.SoLuongTra) > 0
                ORDER BY SoLuongBanThuan DESC, SoLuongBan DESC, p.MaSP
                """);
        args.add(limit);
        return jdbcTemplate.queryForList(sql.toString(), args.toArray());
    }

    @Transactional(readOnly = true)
    public Map<String, Object> imports(
            LocalDate from, LocalDate to, String requestedBranch, String requestedWarehouse,
            String supplierId, String productId) {
        validateDateRange(from, to);
        AuthUserResponse user = support.currentUser();
        String warehouse = warehouseScope(requestedWarehouse);
        String branch;
        if (support.hasRole(user, "VT04")) {
            branch = warehouse == null ? null : jdbcTemplate.queryForObject(
                    "SELECT MaChiNhanh FROM dbo.KHO WHERE MaKho = ?", String.class, warehouse);
            if (requestedBranch != null && !requestedBranch.isBlank()
                    && !requestedBranch.trim().equals(branch)) {
                throw new org.springframework.security.access.AccessDeniedException(
                        "Nhân viên kho chỉ được xem báo cáo cho kho được phân công");
            }
        } else {
            branch = branchScope(requestedBranch);
            if (branch != null && warehouse != null
                    && !support.exists(
                        "SELECT COUNT(*) FROM dbo.KHO WHERE MaKho = ? AND MaChiNhanh = ?",
                        warehouse, branch)) {
                throw new org.springframework.security.access.AccessDeniedException(
                        "Kho không thuộc chi nhánh được chọn");
            }
        }
        List<Object> args = new ArrayList<>();
        StringBuilder filters = new StringBuilder(
                " WHERE h.TrangThai = N'Đã xác nhận' AND d.SoLuongThucNhan > 0");
        appendDateFilters(filters, args, "COALESCE(h.ThoiDiemNhan, h.NgayTao)", from, to);
        appendBranchFilter(filters, args, "k.MaChiNhanh", branch);
        if (warehouse != null) {
            filters.append(" AND h.MaKho = ?");
            args.add(warehouse);
        }
        if (supplierId != null && !supplierId.isBlank()) {
            filters.append(" AND h.MaNCC = ?");
            args.add(supplierId.trim());
        }
        if (productId != null && !productId.isBlank()) {
            filters.append(" AND d.MaSP = ?");
            args.add(productId.trim());
        }
        String joins = " FROM dbo.PHIEU_NHAP h "
                + "JOIN dbo.CHI_TIET_PHIEU_NHAP d ON d.MaPN = h.MaPN "
                + "JOIN dbo.NHA_CUNG_CAP n ON n.MaNCC = h.MaNCC "
                + "JOIN dbo.KHO k ON k.MaKho = h.MaKho "
                + "JOIN dbo.SAN_PHAM p ON p.MaSP = d.MaSP ";
        Map<String, Object> report = new LinkedHashMap<>();
        report.put("tongHop", jdbcTemplate.queryForMap(
                "SELECT COUNT(DISTINCT h.MaPN) AS TongSoPhieu, "
                        + "COALESCE(SUM(d.SoLuongThucNhan), 0) AS TongThucNhan, "
                        + "COALESCE(SUM(d.SoLuongThucNhan * d.DonGiaNhap), 0) AS TongGiaTriNhap "
                        + joins + filters, args.toArray()));
        report.put("theoNhaCungCap", importGroups(
                "n.MaNCC, n.TenNCC", joins, filters, args));
        report.put("theoSanPham", importGroups(
                "p.MaSP, p.TenSP", joins, filters, args));
        report.put("theoKho", importGroups(
                "h.MaKho, k.TenKho, k.MaChiNhanh", joins, filters, args));
        return report;
    }

    private List<Map<String, Object>> importGroups(
            String groupFields, String joins, StringBuilder filters, List<Object> args) {
        String sql = "SELECT " + groupFields
                + ", COUNT(DISTINCT h.MaPN) AS SoPhieuNhap, "
                + "SUM(d.SoLuongThucNhan) AS TongThucNhan, "
                + "SUM(d.SoLuongThucNhan * d.DonGiaNhap) AS TongGiaTriNhap "
                + joins + filters + " GROUP BY " + groupFields;
        return jdbcTemplate.queryForList(sql, args.toArray());
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> inventory(
            LocalDate from, LocalDate to, String requestedWarehouse) {
        validateDateRange(from, to);
        String warehouse = warehouseScope(requestedWarehouse);
        List<Object> args = new ArrayList<>();
        StringBuilder sql = new StringBuilder("""
                WITH Movements AS (
                    SELECT h.MaKho, d.MaSP, d.SoLuongThucNhan AS NhapMua,
                           0 AS NhapChuyen, 0 AS NhapTraHang, 0 AS NhapKiemKe,
                           0 AS XuatBan, 0 AS XuatChuyen, 0 AS XuatDoiHang, 0 AS XuatKiemKe,
                           0 AS XuatHangHuy
                    FROM dbo.PHIEU_NHAP h
                    JOIN dbo.CHI_TIET_PHIEU_NHAP d ON d.MaPN = h.MaPN
                    WHERE h.TrangThai = N'Đã xác nhận'
                      AND d.SoLuongThucNhan > 0
                """);
        appendDateFilters(sql, args, "COALESCE(h.ThoiDiemNhan, h.NgayTao)", from, to);
        sql.append("""
                    UNION ALL
                    SELECT k.MaKho, d.MaSP, 0, 0, 0, 0, d.SoLuong, 0, 0, 0, 0
                    FROM dbo.HOA_DON h
                    JOIN dbo.CT_HOA_DON d ON d.MaHD = h.MaHD
                    JOIN dbo.KHO k ON k.MaChiNhanh = h.MaChiNhanh
                    WHERE h.TrangThai = N'Đã thanh toán'
                      AND h.NgayThanhToan IS NOT NULL
                """);
        appendDateFilters(sql, args, "h.NgayThanhToan", from, to);
        sql.append("""
                    UNION ALL
                    SELECT h.KhoGui, d.MaSP, 0, 0, 0, 0, 0,
                           d.SoLuongXuat, 0, 0, 0
                    FROM dbo.PHIEU_CHUYEN h
                    JOIN dbo.CHI_TIET_PHIEU_CHUYEN d ON d.MaPC = h.MaPC
                    WHERE h.TrangThai IN (N'Đang vận chuyển', N'Nhận một phần', N'Đã hoàn tất',
                                          N'Chờ xử lý chênh lệch')
                """);
        appendDateFilters(sql, args, "COALESCE(h.NgayXuat, h.NgayLap)", from, to);
        sql.append("""
                    UNION ALL
                    SELECT h.KhoNhan, d.MaSP, 0, d.SoLuongNhan, 0, 0, 0, 0, 0, 0, 0
                    FROM dbo.PHIEU_CHUYEN h
                    JOIN dbo.CHI_TIET_PHIEU_CHUYEN d ON d.MaPC = h.MaPC
                    WHERE h.TrangThai IN (N'Nhận một phần', N'Đã hoàn tất',
                                          N'Chờ xử lý chênh lệch')
                      AND d.SoLuongNhan > 0
                """);
        appendDateFilters(sql, args, "h.NgayNhan", from, to);
        sql.append("""
                    UNION ALL
                    SELECT k.MaKho, d.MaSP, 0, 0, d.SoLuongTra, 0, 0, 0, 0, 0, 0
                    FROM dbo.PHIEU_TRA_HANG h
                    JOIN dbo.CHI_TIET_PHIEU_TRA_HANG d ON d.MaPTH = h.MaPTH
                    JOIN dbo.KHO k ON k.MaChiNhanh = h.MaChiNhanh
                    WHERE h.TrangThai = N'Đã xác nhận'
                      AND EXISTS (
                          SELECT 1 FROM dbo.LICH_SU_BIEN_DONG_TON_KHO ls
                          WHERE ls.MaChungTu = h.MaPTH
                            AND ls.LoaiNghiepVu IN (N'Trả hàng', N'Đổi hàng')
                      )
                """);
        appendDateFilters(sql, args, "h.NgayTra", from, to);
        sql.append("""
                    UNION ALL
                    SELECT k.MaKho, d.MaSPDoi, 0, 0, 0, 0, 0, 0, d.SoLuongDoi, 0, 0
                    FROM dbo.PHIEU_TRA_HANG h
                    JOIN dbo.CHI_TIET_PHIEU_TRA_HANG d ON d.MaPTH = h.MaPTH
                    JOIN dbo.KHO k ON k.MaChiNhanh = h.MaChiNhanh
                    WHERE h.TrangThai = N'Đã xác nhận'
                      AND d.CachXuLy = N'Đổi sản phẩm'
                      AND EXISTS (
                          SELECT 1 FROM dbo.LICH_SU_BIEN_DONG_TON_KHO ls
                          WHERE ls.MaChungTu = h.MaPTH
                            AND ls.LoaiNghiepVu IN (N'Trả hàng', N'Đổi hàng')
                      )
                """);
        appendDateFilters(sql, args, "h.NgayTra", from, to);
        sql.append("""
                    UNION ALL
                    SELECT h.MaKho, d.MaSP,
                           0, 0, 0,
                           CASE WHEN d.SoLuongThucTe > d.SoLuongHeThong
                                THEN d.SoLuongThucTe - d.SoLuongHeThong ELSE 0 END,
                           0, 0, 0,
                           CASE WHEN d.SoLuongHeThong > d.SoLuongThucTe
                                THEN d.SoLuongHeThong - d.SoLuongThucTe ELSE 0 END,
                           0
                    FROM dbo.PHIEU_KIEM_KE h
                    JOIN dbo.CHI_TIET_KIEM_KE d ON d.MaPKK = h.MaPKK
                    WHERE h.TrangThai = N'Đã phê duyệt'
                """);
        appendDateFilters(sql, args, "h.NgayKiemKe", from, to);
        sql.append("""
                    UNION ALL
                    SELECT h.MaKho, h.MaSP, 0, 0, 0, 0, 0, 0, 0, 0, h.SoLuong
                    FROM dbo.HANG_HUY h
                    WHERE h.TrangThai = N'Đã duyệt'
                """);
        appendDateFilters(sql, args, "h.NgayHuy", from, to);
        sql.append("""
                ),
                StockTotals AS (
                    SELECT MaKho, MaSP,
                           SUM(CASE WHEN TrangThaiHang = N'Hàng bán được' THEN SoLuongTon ELSE 0 END)
                               AS TonHangBanDuoc,
                           SUM(CASE WHEN TrangThaiHang = N'Hàng hỏng' THEN SoLuongTon ELSE 0 END)
                               AS TonHangHong,
                           SUM(CASE WHEN TrangThaiHang = N'Hàng hết hạn' THEN SoLuongTon ELSE 0 END)
                               AS TonHangHetHan,
                           SUM(CASE WHEN TrangThaiHang = N'Chờ kiểm tra' THEN SoLuongTon ELSE 0 END)
                               AS TonChoKiemTra,
                           SUM(SoLuongTon) AS TonHienTai
                    FROM dbo.TON_KHO
                    GROUP BY MaKho, MaSP
                ),
                TransitTotals AS (
                    SELECT h.KhoNhan AS MaKho, d.MaSP,
                           SUM(CASE WHEN COALESCE(d.SoLuongDangVanChuyen, 0)
                                         > COALESCE(d.SoLuongNhan, 0)
                                    THEN COALESCE(d.SoLuongDangVanChuyen, 0)
                                         - COALESCE(d.SoLuongNhan, 0)
                                    ELSE 0 END) AS DangVanChuyen
                    FROM dbo.PHIEU_CHUYEN h
                    JOIN dbo.CHI_TIET_PHIEU_CHUYEN d ON d.MaPC = h.MaPC
                    WHERE h.TrangThai IN (N'Đang vận chuyển', N'Nhận một phần')
                    GROUP BY h.KhoNhan, d.MaSP
                ),
                MovementTotals AS (
                    SELECT MaKho, MaSP,
                           SUM(NhapMua) AS NhapMua, SUM(NhapChuyen) AS NhapChuyen,
                           SUM(NhapTraHang) AS NhapTraHang, SUM(NhapKiemKe) AS NhapKiemKe,
                           SUM(XuatBan) AS XuatBan, SUM(XuatChuyen) AS XuatChuyen,
                           SUM(XuatDoiHang) AS XuatDoiHang, SUM(XuatKiemKe) AS XuatKiemKe,
                           SUM(XuatHangHuy) AS XuatHangHuy
                    FROM Movements
                    GROUP BY MaKho, MaSP
                ),
                StockKeys AS (
                    SELECT MaKho, MaSP FROM StockTotals
                    UNION
                    SELECT MaKho, MaSP FROM MovementTotals
                    UNION
                    SELECT MaKho, MaSP FROM TransitTotals
                )
                SELECT k.MaKho, k.TenKho, k.MaChiNhanh, p.MaSP, p.TenSP,
                       COALESCE(m.NhapMua, 0) AS NhapMua,
                       COALESCE(m.NhapChuyen, 0) AS NhapChuyen,
                       COALESCE(m.NhapTraHang, 0) AS NhapTraHang,
                       COALESCE(m.NhapKiemKe, 0) AS NhapKiemKe,
                       COALESCE(m.NhapMua, 0) + COALESCE(m.NhapChuyen, 0)
                           + COALESCE(m.NhapTraHang, 0) + COALESCE(m.NhapKiemKe, 0) AS TongNhap,
                       COALESCE(m.XuatBan, 0) AS XuatBan,
                       COALESCE(m.XuatChuyen, 0) AS XuatChuyen,
                       COALESCE(m.XuatDoiHang, 0) AS XuatDoiHang,
                       COALESCE(m.XuatKiemKe, 0) AS XuatKiemKe,
                       COALESCE(m.XuatHangHuy, 0) AS XuatHangHuy,
                       COALESCE(m.XuatBan, 0) + COALESCE(m.XuatChuyen, 0)
                           + COALESCE(m.XuatDoiHang, 0) + COALESCE(m.XuatKiemKe, 0)
                           + COALESCE(m.XuatHangHuy, 0) AS TongXuat,
                       COALESCE(s.TonHangBanDuoc, 0) AS TonHangBanDuoc,
                       COALESCE(s.TonHangHong, 0) AS TonHangHong,
                       COALESCE(s.TonHangHetHan, 0) AS TonHangHetHan,
                       COALESCE(s.TonChoKiemTra, 0) AS TonChoKiemTra,
                       COALESCE(s.TonHienTai, 0) AS TonHienTai,
                       COALESCE(t.DangVanChuyen, 0) AS DangVanChuyen
                FROM StockKeys x
                JOIN dbo.KHO k ON k.MaKho = x.MaKho
                JOIN dbo.SAN_PHAM p ON p.MaSP = x.MaSP
                LEFT JOIN StockTotals s ON s.MaKho = x.MaKho AND s.MaSP = x.MaSP
                LEFT JOIN MovementTotals m ON m.MaKho = x.MaKho AND m.MaSP = x.MaSP
                LEFT JOIN TransitTotals t ON t.MaKho = x.MaKho AND t.MaSP = x.MaSP
                WHERE 1 = 1
                """);
        if (warehouse != null) {
            sql.append(" AND k.MaKho = ?");
            args.add(warehouse);
        }
        sql.append(" ORDER BY k.MaKho, p.MaSP");
        return jdbcTemplate.queryForList(sql.toString(), args.toArray());
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> branchSummary(LocalDate from, LocalDate to, String requestedBranch) {
        validateDateRange(from, to);
        String branch = branchScope(requestedBranch);
        List<Object> args = new ArrayList<>();
        StringBuilder sql = new StringBuilder("""
                WITH Sales AS (
                    SELECT h.MaChiNhanh, CAST(1 AS bigint) AS SoHoaDon, MAX(h.TongTien) AS DoanhThu,
                           SUM(COALESCE(d.MucGiamGia * d.SoLuong, 0)) AS TongGiamGia,
                           SUM(COALESCE(d.SoLuong, 0)) AS SoLuongBan
                    FROM dbo.HOA_DON h
                    LEFT JOIN dbo.CT_HOA_DON d ON d.MaHD = h.MaHD
                    WHERE h.TrangThai = N'Đã thanh toán'
                      AND h.NgayThanhToan IS NOT NULL
                """);
        appendDateFilters(sql, args, "h.NgayThanhToan", from, to);
        appendBranchFilter(sql, args, "h.MaChiNhanh", branch);
        sql.append("""
                    GROUP BY h.MaChiNhanh, h.MaHD
                ),
                SalesByBranch AS (
                    SELECT MaChiNhanh, SUM(SoHoaDon) AS SoHoaDon,
                           SUM(DoanhThu) AS DoanhThu, SUM(TongGiamGia) AS TongGiamGia,
                           SUM(SoLuongBan) AS SoLuongBan
                    FROM Sales
                    GROUP BY MaChiNhanh
                ),
                ReturnsByBranch AS (
                    SELECT r.MaChiNhanh, SUM(r.TongTienHoan) AS TienHoan
                    FROM dbo.PHIEU_TRA_HANG r
                    WHERE r.TrangThai = N'Đã xác nhận'
                """);
        appendDateFilters(sql, args, "r.NgayTra", from, to);
        appendBranchFilter(sql, args, "r.MaChiNhanh", branch);
        sql.append("""
                    GROUP BY r.MaChiNhanh
                )
                SELECT b.MaChiNhanh, b.TenChiNhanh,
                       COALESCE(s.SoHoaDon, 0) AS SoHoaDon,
                       COALESCE(s.SoLuongBan, 0) AS SoLuongBan,
                       COALESCE(s.DoanhThu, 0) AS DoanhThu,
                       COALESCE(s.TongGiamGia, 0) AS TongGiamGia,
                       COALESCE(s.DoanhThu, 0) + COALESCE(s.TongGiamGia, 0) AS DoanhThuTruocGiam,
                       COALESCE(r.TienHoan, 0) AS TienHoan,
                       COALESCE(s.DoanhThu, 0) - COALESCE(r.TienHoan, 0) AS DoanhThuThuan
                FROM dbo.CHI_NHANH b
                LEFT JOIN SalesByBranch s ON s.MaChiNhanh = b.MaChiNhanh
                LEFT JOIN ReturnsByBranch r ON r.MaChiNhanh = b.MaChiNhanh
                WHERE 1 = 1
                """);
        if (branch != null) {
            sql.append(" AND b.MaChiNhanh = ?");
            args.add(branch);
        }
        sql.append(" ORDER BY DoanhThuThuan DESC, b.MaChiNhanh");
        return jdbcTemplate.queryForList(sql.toString(), args.toArray());
    }

    /**
     * Tích hợp tầng View của TV3: dbo.vw_CanhBaoTonKho (cảnh báo sắp hết hàng / hàng hỏng).
     */
    @Transactional(readOnly = true)
    public List<Map<String, Object>> inventoryAlerts(String requestedWarehouse) {
        String warehouse = warehouseScope(requestedWarehouse);
        if (warehouse != null) {
            return jdbcTemplate.queryForList(
                    "SELECT * FROM dbo.vw_CanhBaoTonKho WHERE MaKho = ? ORDER BY MaKho, MaSP",
                    warehouse);
        }
        return jdbcTemplate.queryForList(
                "SELECT * FROM dbo.vw_CanhBaoTonKho ORDER BY MaKho, MaSP");
    }

    /**
     * Tích hợp Stored Procedure của TV3: dbo.sp_TraCuuTonKho.
     */
    @Transactional(readOnly = true)
    public List<Map<String, Object>> inventoryLookupViaSp(String requestedWarehouse, String maSP) {
        AuthUserResponse user = support.currentUser();
        String warehouse = warehouseReadScope(requestedWarehouse);
        String product = (maSP == null || maSP.isBlank()) ? null : maSP.trim();
        return jdbcTemplate.queryForList(
                "EXEC dbo.sp_TraCuuTonKho @NguoiDung = ?, @MaKho = ?, @MaSP = ?",
                user.getMaNV(), warehouse, product);
    }

    /**
     * Tích hợp View chuẩn hợp nhất TV3+TV5: dbo.VW_SanPhamBanChay.
     */
    @Transactional(readOnly = true)
    public List<Map<String, Object>> bestSellersFromView(int limit) {
        if (limit < 1 || limit > 100) {
            throw new IllegalArgumentException("limit phải nằm trong khoảng 1 đến 100");
        }
        return jdbcTemplate.queryForList(
                "SELECT TOP (?) MaSP, TenSP, TongSoLuongBan, TongDoanhThu, XepHang "
                        + "FROM dbo.VW_SanPhamBanChay ORDER BY XepHang, MaSP",
                limit);
    }

    /**
     * Tích hợp Stored Procedure báo cáo của TV5: dbo.SP_ThongKeDoanhThuChiNhanh.
     */
    @Transactional(readOnly = true)
    public List<Map<String, Object>> branchRevenueViaSp(
            LocalDate from, LocalDate to, String requestedBranch) {
        validateDateRange(from, to);
        AuthUserResponse user = support.currentUser();
        String branch = branchScope(requestedBranch);
        return jdbcTemplate.queryForList(
                "EXEC dbo.SP_ThongKeDoanhThuChiNhanh @MaChiNhanh = ?, @TuNgay = ?, @DenNgay = ?, @TenDangNhap = ?",
                branch,
                from != null ? Date.valueOf(from) : null,
                to != null ? Date.valueOf(to) : null,
                user.getTenDangNhap());
    }

    /**
     * Tích hợp Stored Procedure báo cáo của TV5: dbo.SP_ThongKeSanPhamBanChay.
     */
    @Transactional(readOnly = true)
    public List<Map<String, Object>> bestSellersViaSp(
            LocalDate from, LocalDate to, String requestedBranch, int limit) {
        validateDateRange(from, to);
        if (limit < 1 || limit > 100) {
            throw new IllegalArgumentException("limit phải nằm trong khoảng 1 đến 100");
        }
        AuthUserResponse user = support.currentUser();
        String branch = branchScope(requestedBranch);
        return jdbcTemplate.queryForList(
                "EXEC dbo.SP_ThongKeSanPhamBanChay @Top = ?, @TuNgay = ?, @DenNgay = ?, @MaChiNhanh = ?, @TenDangNhap = ?",
                limit,
                from != null ? Date.valueOf(from) : null,
                to != null ? Date.valueOf(to) : null,
                branch,
                user.getTenDangNhap());
    }

    /**
     * Tích hợp Stored Procedure báo cáo của TV5: dbo.SP_ThongKeNhapXuatTon.
     */
    @Transactional(readOnly = true)
    public List<Map<String, Object>> inventoryMovementViaSp(
            LocalDate from, LocalDate to, String requestedWarehouse, String maSP) {
        validateDateRange(from, to);
        AuthUserResponse user = support.currentUser();
        String warehouse = warehouseScope(requestedWarehouse);
        String product = (maSP == null || maSP.isBlank()) ? null : maSP.trim();
        return jdbcTemplate.queryForList(
                "EXEC dbo.SP_ThongKeNhapXuatTon @MaKho = ?, @MaSP = ?, @TrangThaiHang = NULL, "
                        + "@TuNgay = ?, @DenNgay = ?, @MaChiNhanh = NULL, @TenDangNhap = ?",
                warehouse,
                product,
                from != null ? Date.valueOf(from) : null,
                to != null ? Date.valueOf(to) : null,
                user.getTenDangNhap());
    }

    private String branchScope(String requestedBranch) {
        AuthUserResponse user = support.currentUser();
        if (requestedBranch != null && !requestedBranch.isBlank()) {
            String branch = requestedBranch.trim();
            support.requireBranchAccess(branch);
            return branch;
        }
        if (!support.isGlobalAdmin(user)) {
            String branch = user.getMaChiNhanh();
            support.requireBranchAccess(branch);
            return branch;
        }
        return null;
    }

    private String warehouseScope(String requestedWarehouse) {
        return resolveWarehouseScope(requestedWarehouse, false);
    }

    private String warehouseReadScope(String requestedWarehouse) {
        return resolveWarehouseScope(requestedWarehouse, true);
    }

    private String resolveWarehouseScope(String requestedWarehouse, boolean allowSalesRead) {
        AuthUserResponse user = support.currentUser();
        if (requestedWarehouse != null && !requestedWarehouse.isBlank()) {
            String warehouse = requestedWarehouse.trim();
            if (allowSalesRead) {
                support.requireWarehouseReadAccess(warehouse);
            } else {
                support.requireWarehouseAccess(warehouse);
            }
            return warehouse;
        }
        if (!support.isGlobalAdmin(user)) {
            boolean branchScoped = support.hasRole(user, "VT02")
                    || (allowSalesRead && support.hasRole(user, "VT03"));
            String warehouse = branchScoped
                    ? support.queryOne(
                            "SELECT MaKho FROM dbo.KHO WHERE MaChiNhanh = ?",
                            String.class, user.getMaChiNhanh())
                    : user.getMaKho();
            if (allowSalesRead) {
                support.requireWarehouseReadAccess(warehouse);
            } else {
                support.requireWarehouseAccess(warehouse);
            }
            return warehouse;
        }
        return null;
    }

    private void validateDateRange(LocalDate from, LocalDate to) {
        if (from != null && to != null && to.isBefore(from)) {
            throw new IllegalArgumentException("denNgay không được trước tuNgay");
        }
    }

    private void appendDateFilters(
            StringBuilder sql, List<Object> args, String column, LocalDate from, LocalDate to) {
        if (from != null) {
            sql.append(" AND ").append(column).append(" >= ?");
            args.add(Date.valueOf(from));
        }
        if (to != null) {
            sql.append(" AND ").append(column).append(" < DATEADD(day, 1, ?)");
            args.add(Date.valueOf(to));
        }
    }

    private void appendBranchFilter(
            StringBuilder sql, List<Object> args, String column, String branch) {
        if (branch != null) {
            sql.append(" AND ").append(column).append(" = ?");
            args.add(branch);
        }
    }

    private String formatBucket(String template, String column) {
        return template.replace("%s", column);
    }
}
