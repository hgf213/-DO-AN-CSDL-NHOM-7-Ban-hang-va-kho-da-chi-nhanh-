package com.qlbh.backend.controller;

import com.qlbh.backend.dto.ApiResponse;
import com.qlbh.backend.dto.WorkflowRequests.CreateReturn;
import com.qlbh.backend.dto.WorkflowRequests.RejectionRequest;
import com.qlbh.backend.service.PhieuTraHangService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import io.swagger.v3.oas.annotations.Operation;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/phieu-tra-hang")
@RequiredArgsConstructor
public class PhieuTraHangController {

    private final PhieuTraHangService phieuTraHangService;

    @GetMapping
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02', 'VT03')")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> search(
            @RequestParam(required = false) String maHD,
            @RequestParam(required = false) String maChiNhanh,
            @RequestParam(required = false) String trangThai) {
        return ResponseEntity.ok(ApiResponse.ok("Tra cứu phiếu trả hàng thành công",
                phieuTraHangService.search(maHD, maChiNhanh, trangThai)));
    }

    @GetMapping("/{maPTH}")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02', 'VT03')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> getById(@PathVariable String maPTH) {
        return ResponseEntity.ok(ApiResponse.ok("Lấy phiếu trả hàng thành công",
                phieuTraHangService.getById(maPTH)));
    }

    @PostMapping
    @PreAuthorize("hasAnyRole('VT02', 'VT03')")
    @Operation(summary = "Lập phiếu đổi sản phẩm",
            description = "Nghiệp vụ hiện chỉ hỗ trợ đổi sản phẩm, không hoàn tiền; TongTienHoan luôn bằng 0.")
    public ResponseEntity<ApiResponse<Map<String, Object>>> create(@Valid @RequestBody CreateReturn req) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok("Lập phiếu trả hàng thành công", phieuTraHangService.create(req)));
    }

    @PostMapping("/{maPTH}/xac-nhan")
    @PreAuthorize("hasRole('VT02')")
    @Operation(summary = "Quản lý chi nhánh xác nhận phiếu trả hàng",
            description = "Chuyển trạng thái phiếu sang Đã xác nhận; chưa cập nhật tồn kho cho tới khi hoàn tất đổi hàng.")
    public ResponseEntity<ApiResponse<Map<String, Object>>> confirm(@PathVariable String maPTH) {
        return ResponseEntity.ok(ApiResponse.ok("Xác nhận trả hàng thành công",
                phieuTraHangService.confirm(maPTH)));
    }

    @PostMapping("/{maPTH}/hoan-tat")
    @PreAuthorize("hasRole('VT03')")
    @Operation(summary = "Nhân viên bán hàng ghi nhận hoàn tất đổi sản phẩm",
            description = "Cộng hàng trả và trừ hàng đổi khỏi tồn kho cho phiếu đã xác nhận; mỗi phiếu chỉ cập nhật tồn kho một lần.")
    public ResponseEntity<ApiResponse<Map<String, Object>>> completeExchange(@PathVariable String maPTH) {
        return ResponseEntity.ok(ApiResponse.ok("Hoàn tất đổi sản phẩm thành công",
                phieuTraHangService.completeExchange(maPTH)));
    }

    @PostMapping("/{maPTH}/tu-choi")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> reject(
            @PathVariable String maPTH, @Valid @RequestBody RejectionRequest req) {
        return ResponseEntity.ok(ApiResponse.ok("Từ chối phiếu trả hàng thành công",
                phieuTraHangService.reject(maPTH, req)));
    }

    @PostMapping("/{maPTH}/huy")
    @PreAuthorize("hasAnyRole('VT02', 'VT03')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> cancel(@PathVariable String maPTH) {
        return ResponseEntity.ok(ApiResponse.ok("Hủy phiếu trả hàng thành công",
                phieuTraHangService.cancel(maPTH)));
    }
}
