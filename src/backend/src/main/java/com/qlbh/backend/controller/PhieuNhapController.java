package com.qlbh.backend.controller;

import com.qlbh.backend.dto.ApiResponse;
import com.qlbh.backend.dto.WorkflowRequests.ConfirmReceipt;
import com.qlbh.backend.dto.WorkflowRequests.CreateReceipt;
import com.qlbh.backend.dto.WorkflowRequests.RejectionRequest;
import com.qlbh.backend.service.PhieuNhapService;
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
@RequestMapping("/api/phieu-nhap")
@RequiredArgsConstructor
public class PhieuNhapController {

    private final PhieuNhapService phieuNhapService;

    @GetMapping
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02', 'VT04')")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> search(
            @RequestParam(required = false) String maKho,
            @RequestParam(required = false) String maNCC,
            @RequestParam(required = false) String trangThai) {
        return ResponseEntity.ok(ApiResponse.ok("Tra cứu phiếu nhập thành công",
                phieuNhapService.search(maKho, maNCC, trangThai)));
    }

    @GetMapping("/{maPN}")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02', 'VT04')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> getById(@PathVariable String maPN) {
        return ResponseEntity.ok(ApiResponse.ok("Lấy phiếu nhập thành công", phieuNhapService.getById(maPN)));
    }

    @PostMapping
    @PreAuthorize("hasAnyRole('VT02', 'VT04')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> create(@Valid @RequestBody CreateReceipt req) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok("Lập phiếu nhập thành công", phieuNhapService.create(req)));
    }

    @PostMapping("/{maPN}/thuc-nhan")
    @PreAuthorize("hasRole('VT04')")
    @Operation(summary = "Ghi nhận số lượng thực nhận",
            description = "Chỉ nhân viên kho VT04 của kho ghi nhận hàng thực nhận. Admin hoặc quản lý chi nhánh duyệt sau khi bước này hoàn tất.")
    public ResponseEntity<ApiResponse<Map<String, Object>>> receive(
            @PathVariable String maPN, @Valid @RequestBody ConfirmReceipt req) {
        return ResponseEntity.ok(ApiResponse.ok("Ghi nhận số lượng thực nhận thành công",
                phieuNhapService.confirm(maPN, req)));
    }

    @PostMapping("/{maPN}/phe-duyet")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> approve(@PathVariable String maPN) {
        return ResponseEntity.ok(ApiResponse.ok("Phê duyệt nhập hàng thành công",
                phieuNhapService.approve(maPN)));
    }

    @PostMapping("/{maPN}/tu-choi")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> reject(
            @PathVariable String maPN, @Valid @RequestBody RejectionRequest req) {
        return ResponseEntity.ok(ApiResponse.ok("Từ chối phiếu nhập thành công",
                phieuNhapService.reject(maPN, req)));
    }

    @PostMapping("/{maPN}/huy")
    @PreAuthorize("hasAnyRole('VT02', 'VT04')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> cancel(@PathVariable String maPN) {
        return ResponseEntity.ok(ApiResponse.ok("Hủy phiếu nhập thành công",
                phieuNhapService.cancel(maPN)));
    }
}
