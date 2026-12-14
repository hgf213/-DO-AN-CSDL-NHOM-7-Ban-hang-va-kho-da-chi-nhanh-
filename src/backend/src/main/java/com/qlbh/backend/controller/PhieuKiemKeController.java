package com.qlbh.backend.controller;

import com.qlbh.backend.dto.ApiResponse;
import com.qlbh.backend.dto.WorkflowRequests.CreateStocktake;
import com.qlbh.backend.dto.WorkflowRequests.RecordStocktake;
import com.qlbh.backend.dto.WorkflowRequests.RejectionRequest;
import com.qlbh.backend.service.PhieuKiemKeService;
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
@RequestMapping("/api/phieu-kiem-ke")
@RequiredArgsConstructor
public class PhieuKiemKeController {

    private final PhieuKiemKeService phieuKiemKeService;

    @GetMapping
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02', 'VT04')")
    public ResponseEntity<ApiResponse<List<Map<String, Object>>>> search(
            @RequestParam(required = false) String maKho,
            @RequestParam(required = false) String trangThai) {
        return ResponseEntity.ok(ApiResponse.ok("Tra cứu phiếu kiểm kê thành công",
                phieuKiemKeService.search(maKho, trangThai)));
    }

    @GetMapping("/{maPKK}")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02', 'VT04')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> getById(@PathVariable String maPKK) {
        return ResponseEntity.ok(ApiResponse.ok("Lấy phiếu kiểm kê thành công",
                phieuKiemKeService.getById(maPKK)));
    }

    @PostMapping
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> create(@Valid @RequestBody CreateStocktake req) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok("Lập phiếu kiểm kê thành công", phieuKiemKeService.create(req)));
    }

    @PostMapping("/{maPKK}/ghi-nhan")
    @PreAuthorize("hasRole('VT04')")
    @Operation(summary = "Ghi nhận số lượng thực tế",
            description = "Chỉ nhân viên kho được phân công tại kho của phiếu mới được ghi nhận kết quả kiểm kê.")
    public ResponseEntity<ApiResponse<Map<String, Object>>> record(
            @PathVariable String maPKK, @Valid @RequestBody RecordStocktake req) {
        return ResponseEntity.ok(ApiResponse.ok("Ghi nhận kiểm kê thành công",
                phieuKiemKeService.record(maPKK, req)));
    }

    @PostMapping("/{maPKK}/phe-duyet")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> approve(@PathVariable String maPKK) {
        return ResponseEntity.ok(ApiResponse.ok("Phê duyệt và cập nhật tồn kho thành công",
                phieuKiemKeService.approve(maPKK)));
    }

    @PostMapping("/{maPKK}/tu-choi")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> reject(
            @PathVariable String maPKK, @Valid @RequestBody RejectionRequest req) {
        return ResponseEntity.ok(ApiResponse.ok("Từ chối phiếu kiểm kê thành công",
                phieuKiemKeService.reject(maPKK, req)));
    }

    @PostMapping("/{maPKK}/huy")
    @PreAuthorize("hasAnyRole('VT02', 'VT04')")
    public ResponseEntity<ApiResponse<Map<String, Object>>> cancel(@PathVariable String maPKK) {
        return ResponseEntity.ok(ApiResponse.ok("Hủy phiếu kiểm kê thành công",
                phieuKiemKeService.cancel(maPKK)));
    }
}
