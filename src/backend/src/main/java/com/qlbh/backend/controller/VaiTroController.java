package com.qlbh.backend.controller;

import com.qlbh.backend.dto.ApiResponse;
import com.qlbh.backend.dto.VaiTroRequest;
import com.qlbh.backend.entity.VaiTro;
import com.qlbh.backend.service.VaiTroService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/vai-tro")
@RequiredArgsConstructor
public class VaiTroController {
    private final VaiTroService vaiTroService;

    @GetMapping
    @PreAuthorize("hasRole('ADMIN') or hasRole('VT01')")
    public ResponseEntity<ApiResponse<List<VaiTro>>> getAll() {
        return ResponseEntity.ok(ApiResponse.ok("Lấy danh sách vai trò thành công", vaiTroService.getAll()));
    }

    @PostMapping
    @PreAuthorize("hasRole('ADMIN') or hasRole('VT01')")
    public ResponseEntity<ApiResponse<VaiTro>> create(@Valid @RequestBody VaiTroRequest req) {
        return ResponseEntity.ok(ApiResponse.ok("Thêm vai trò thành công", vaiTroService.create(req)));
    }

    @PutMapping("/{maVaiTro}")
    @PreAuthorize("hasRole('ADMIN') or hasRole('VT01')")
    public ResponseEntity<ApiResponse<VaiTro>> update(
            @PathVariable String maVaiTro, @Valid @RequestBody VaiTroRequest req) {
        return ResponseEntity.ok(ApiResponse.ok("Cập nhật vai trò thành công",
                vaiTroService.update(maVaiTro, req)));
    }

    @DeleteMapping("/{maVaiTro}")
    @PreAuthorize("hasRole('ADMIN') or hasRole('VT01')")
    public ResponseEntity<ApiResponse<Void>> delete(@PathVariable String maVaiTro) {
        vaiTroService.delete(maVaiTro);
        return ResponseEntity.ok(ApiResponse.ok("Xóa vai trò thành công", null));
    }
}
