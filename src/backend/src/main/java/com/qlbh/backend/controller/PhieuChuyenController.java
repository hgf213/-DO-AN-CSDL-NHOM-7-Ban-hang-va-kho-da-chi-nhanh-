package com.qlbh.backend.controller;

import com.qlbh.backend.dto.ApiResponse;
import com.qlbh.backend.dto.WorkflowRequests.ConfirmTransferReceipt;
import com.qlbh.backend.dto.WorkflowRequests.ConfirmTransferExport;
import com.qlbh.backend.dto.WorkflowRequests.CreateTransfer;
import com.qlbh.backend.dto.WorkflowRequests.DiscrepancyResolutionRequest;
import com.qlbh.backend.dto.WorkflowRequests.RejectionRequest;
import com.qlbh.backend.service.PhieuChuyenService;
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
@RequestMapping("/api/phieu-chuyen")
@RequiredArgsConstructor
public class PhieuChuyenController {

    private final PhieuChuyenService phieuChuyenService;

    @GetMapping
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02', 'VT04')")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> search(
            @RequestParam(required = false) String kho,
            @RequestParam(required = false) String trangThai) {
        return ResponseEntity.ok(ApiResponse.ok("Tra cứu phiếu chuyển thành công",
                phieuChuyenService.search(kho, trangThai)));
    }

    @GetMapping("/{maPC}")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02', 'VT04')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> getById(@PathVariable String maPC) {
        return ResponseEntity.ok(ApiResponse.ok("Lấy phiếu chuyển thành công", phieuChuyenService.getById(maPC)));
    }

    @GetMapping("/{maPC}/lich-su")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02', 'VT04')")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> statusHistory(@PathVariable String maPC) {
        return ResponseEntity.ok(ApiResponse.ok("Lấy lịch sử trạng thái phiếu chuyển thành công",
                phieuChuyenService.statusHistory(maPC)));
    }

    @PostMapping
    @PreAuthorize("hasAnyRole('VT02', 'VT04')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> create(@Valid @RequestBody CreateTransfer req) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok("Lập phiếu chuyển kho thành công", phieuChuyenService.create(req)));
    }

    @PostMapping("/{maPC}/duyet")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> approve(@PathVariable String maPC) {
        return ResponseEntity.ok(ApiResponse.ok("Duyệt phiếu chuyển thành công",
                phieuChuyenService.approve(maPC)));
    }

    @PostMapping("/{maPC}/xac-nhan-xuat")
    @PreAuthorize("hasRole('VT04')")
    @Operation(summary = "Xác nhận số lượng thực xuất",
            description = "Nhân viên kho gửi số lượng thực xuất theo từng sản phẩm; số lượng không được vượt kế hoạch.")
    public ResponseEntity<ApiResponse<Map<String, Object>>> confirmExport(
            @PathVariable String maPC, @Valid @RequestBody ConfirmTransferExport req) {
        return ResponseEntity.ok(ApiResponse.ok("Xác nhận xuất kho thành công",
                phieuChuyenService.confirmExport(maPC, req)));
    }

    @PostMapping("/{maPC}/xac-nhan-nhan")
    @PreAuthorize("hasRole('VT04')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> confirmReceipt(
            @PathVariable String maPC, @Valid @RequestBody ConfirmTransferReceipt req) {
        return ResponseEntity.ok(ApiResponse.ok("Xác nhận nhận kho thành công",
                phieuChuyenService.confirmReceipt(maPC, req)));
    }

    @PostMapping("/{maPC}/xu-ly-chenh-lech")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> resolveDiscrepancy(
            @PathVariable String maPC, @Valid @RequestBody DiscrepancyResolutionRequest req) {
        return ResponseEntity.ok(ApiResponse.ok("Xử lý chênh lệch phiếu chuyển thành công",
                phieuChuyenService.resolveDiscrepancy(maPC, req)));
    }

    @PostMapping("/{maPC}/tu-choi")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> reject(
            @PathVariable String maPC, @Valid @RequestBody RejectionRequest req) {
        return ResponseEntity.ok(ApiResponse.ok("Từ chối phiếu chuyển thành công",
                phieuChuyenService.reject(maPC, req)));
    }

    @PostMapping("/{maPC}/huy")
    @PreAuthorize("hasAnyRole('VT02', 'VT04')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> cancel(@PathVariable String maPC) {
        return ResponseEntity.ok(ApiResponse.ok("Hủy phiếu chuyển thành công",
                phieuChuyenService.cancel(maPC)));
    }
}
