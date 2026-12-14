package com.qlbh.backend.controller;

import com.qlbh.backend.dto.ApiResponse;
import com.qlbh.backend.dto.NhaCungCapRequest;
import com.qlbh.backend.entity.NhaCungCap;
import com.qlbh.backend.service.NhaCungCapService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/nha-cung-cap")
@RequiredArgsConstructor
public class NhaCungCapController {

    private final NhaCungCapService nhaCungCapService;

    @GetMapping
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02', 'VT04')")
    public ResponseEntity<ApiResponse<List<NhaCungCap>>> search(
            @RequestParam(required = false) String keyword) {
        return ResponseEntity.ok(ApiResponse.ok("Lấy danh sách nhà cung cấp thành công",
                nhaCungCapService.search(keyword)));
    }

    @GetMapping("/{maNCC}")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01', 'VT02', 'VT04')")
    public ResponseEntity<ApiResponse<NhaCungCap>> getById(@PathVariable String maNCC) {
        return ResponseEntity.ok(ApiResponse.ok("Lấy thông tin nhà cung cấp thành công",
                nhaCungCapService.getById(maNCC)));
    }

    @PostMapping
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01')")
    public ResponseEntity<ApiResponse<NhaCungCap>> create(@Valid @RequestBody NhaCungCapRequest req) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok("Thêm nhà cung cấp thành công", nhaCungCapService.create(req)));
    }

    @PutMapping("/{maNCC}")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01')")
    public ResponseEntity<ApiResponse<NhaCungCap>> update(
            @PathVariable String maNCC,
            @Valid @RequestBody NhaCungCapRequest req) {
        return ResponseEntity.ok(ApiResponse.ok("Cập nhật nhà cung cấp thành công",
                nhaCungCapService.update(maNCC, req)));
    }

    @DeleteMapping("/{maNCC}")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01')")
    public ResponseEntity<ApiResponse<Void>> delete(@PathVariable String maNCC) {
        nhaCungCapService.delete(maNCC);
        return ResponseEntity.ok(ApiResponse.ok("Xóa nhà cung cấp thành công", null));
    }

    @PostMapping("/{maNCC}/ngung-hoat-dong")
    @PreAuthorize("hasAnyRole('ADMIN', 'VT01')")
    public ResponseEntity<ApiResponse<Void>> deactivate(@PathVariable String maNCC) {
        nhaCungCapService.deactivate(maNCC);
        return ResponseEntity.ok(ApiResponse.ok("Ngừng hoạt động nhà cung cấp thành công", null));
    }
}
