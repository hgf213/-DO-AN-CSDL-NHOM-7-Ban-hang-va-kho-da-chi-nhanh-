package com.qlbh.backend.controller;

import com.qlbh.backend.dto.ApiResponse;
import com.qlbh.backend.service.ThongKeService;
import lombok.RequiredArgsConstructor;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.time.LocalDate;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/thong-ke")
@RequiredArgsConstructor
@PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02', 'VT04')")
public class ThongKeController {

    private final ThongKeService thongKeService;

    @GetMapping("/doanh-thu")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02')")
    public ApiResponse<List<Map<String, Object>>> revenue(
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate tuNgay,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate denNgay,
            @RequestParam(required = false) String maChiNhanh,
            @RequestParam(defaultValue = "ngay") String nhomTheo) {
        return ApiResponse.ok("Thống kê doanh thu thành công",
                thongKeService.revenue(tuNgay, denNgay, maChiNhanh, nhomTheo));
    }

    @GetMapping("/san-pham-ban-chay")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02')")
    public ApiResponse<List<Map<String, Object>>> bestSellers(
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate tuNgay,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate denNgay,
            @RequestParam(required = false) String maChiNhanh,
            @RequestParam(defaultValue = "10") int limit) {
        return ApiResponse.ok("Thống kê sản phẩm bán chạy thành công",
                thongKeService.bestSellers(tuNgay, denNgay, maChiNhanh, limit));
    }

    @GetMapping("/nhap-xuat-ton")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02', 'VT04')")
    public ApiResponse<List<Map<String, Object>>> inventory(
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate tuNgay,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate denNgay,
            @RequestParam(required = false) String maKho) {
        return ApiResponse.ok("Báo cáo nhập - xuất - tồn thành công",
                thongKeService.inventory(tuNgay, denNgay, maKho));
    }

    @GetMapping("/nhap-hang")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02', 'VT04')")
    public ApiResponse<Map<String, Object>> imports(
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate tuNgay,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate denNgay,
            @RequestParam(required = false) String maChiNhanh,
            @RequestParam(required = false) String maKho,
            @RequestParam(required = false) String maNCC,
            @RequestParam(required = false) String maSP) {
        return ApiResponse.ok("Thống kê nhập hàng thành công",
                thongKeService.imports(tuNgay, denNgay, maChiNhanh, maKho, maNCC, maSP));
    }

    @GetMapping("/chi-nhanh")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02')")
    public ApiResponse<List<Map<String, Object>>> branchSummary(
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate tuNgay,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate denNgay,
            @RequestParam(required = false) String maChiNhanh) {
        return ApiResponse.ok("Thống kê theo chi nhánh thành công",
                thongKeService.branchSummary(tuNgay, denNgay, maChiNhanh));
    }

    @GetMapping("/canh-bao-ton-kho")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02', 'VT04')")
    public ApiResponse<List<Map<String, Object>>> inventoryAlerts(
            @RequestParam(required = false) String maKho) {
        return ApiResponse.ok("Lấy cảnh báo tồn kho từ vw_CanhBaoTonKho thành công",
                thongKeService.inventoryAlerts(maKho));
    }

    @GetMapping("/ton-kho-sp")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02', 'VT03', 'VT04')")
    public ApiResponse<List<Map<String, Object>>> inventoryLookupViaSp(
            @RequestParam(required = false) String maKho,
            @RequestParam(required = false) String maSP) {
        return ApiResponse.ok("Tra cứu tồn kho qua sp_TraCuuTonKho thành công",
                thongKeService.inventoryLookupViaSp(maKho, maSP));
    }

    @GetMapping("/view/san-pham-ban-chay")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02')")
    public ApiResponse<List<Map<String, Object>>> bestSellersFromView(
            @RequestParam(defaultValue = "10") int limit) {
        return ApiResponse.ok("Lấy top sản phẩm bán chạy từ VW_SanPhamBanChay thành công",
                thongKeService.bestSellersFromView(limit));
    }

    @GetMapping("/sp/doanh-thu-chi-nhanh")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02')")
    public ApiResponse<List<Map<String, Object>>> branchRevenueViaSp(
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate tuNgay,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate denNgay,
            @RequestParam(required = false) String maChiNhanh) {
        return ApiResponse.ok("Thống kê doanh thu chi nhánh qua SP_ThongKeDoanhThuChiNhanh thành công",
                thongKeService.branchRevenueViaSp(tuNgay, denNgay, maChiNhanh));
    }

    @GetMapping("/sp/san-pham-ban-chay")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02')")
    public ApiResponse<List<Map<String, Object>>> bestSellersViaSp(
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate tuNgay,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate denNgay,
            @RequestParam(required = false) String maChiNhanh,
            @RequestParam(defaultValue = "10") int limit) {
        return ApiResponse.ok("Thống kê sản phẩm bán chạy qua SP_ThongKeSanPhamBanChay thành công",
                thongKeService.bestSellersViaSp(tuNgay, denNgay, maChiNhanh, limit));
    }

    @GetMapping("/sp/nhap-xuat-ton")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02', 'VT04')")
    public ApiResponse<List<Map<String, Object>>> inventoryMovementViaSp(
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate tuNgay,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate denNgay,
            @RequestParam(required = false) String maKho,
            @RequestParam(required = false) String maSP) {
        return ApiResponse.ok("Báo cáo nhập-xuất-tồn qua SP_ThongKeNhapXuatTon thành công",
                thongKeService.inventoryMovementViaSp(tuNgay, denNgay, maKho, maSP));
    }
}
