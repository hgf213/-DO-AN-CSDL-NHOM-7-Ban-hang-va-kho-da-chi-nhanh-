package com.qlbh.backend.service;

import com.qlbh.backend.dto.DanhMucRequest;
import com.qlbh.backend.entity.DanhMuc;
import com.qlbh.backend.repository.DanhMucRepository;
import com.qlbh.backend.repository.SanPhamRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.NoSuchElementException;

@Service
@RequiredArgsConstructor
public class DanhMucService {

    private final DanhMucRepository danhMucRepository;
    private final SanPhamRepository sanPhamRepository;
    private final WorkflowSupport support;

    public List<DanhMuc> search(String keyword) {
        return danhMucRepository.search(normalize(keyword));
    }

    public DanhMuc getById(String maDanhMuc) {
        return danhMucRepository.findById(maDanhMuc)
                .orElseThrow(() -> new NoSuchElementException("Không tìm thấy danh mục: " + maDanhMuc));
    }

    @Transactional
    public DanhMuc create(DanhMucRequest req) {
        support.requireAnyRole("VT01");
        String maDanhMuc = req.getMaDanhMuc().trim();
        if (danhMucRepository.existsById(maDanhMuc)) {
            throw new IllegalArgumentException("Mã danh mục đã tồn tại: " + maDanhMuc);
        }
        return danhMucRepository.save(DanhMuc.builder()
                .maDanhMuc(maDanhMuc)
                .tenDanhMuc(req.getTenDanhMuc().trim())
                .build());
    }

    @Transactional
    public DanhMuc update(String maDanhMuc, DanhMucRequest req) {
        support.requireAnyRole("VT01");
        DanhMuc current = getById(maDanhMuc);
        current.setTenDanhMuc(req.getTenDanhMuc().trim());
        return danhMucRepository.save(current);
    }

    @Transactional
    public void delete(String maDanhMuc) {
        support.requireAnyRole("VT01");
        DanhMuc current = getById(maDanhMuc);
        if (sanPhamRepository.existsByMaDanhMuc(maDanhMuc)) {
            throw new IllegalArgumentException("Không thể xóa danh mục đang có sản phẩm");
        }
        danhMucRepository.delete(current);
    }

    private String normalize(String value) {
        return value == null || value.isBlank() ? null : value.trim();
    }
}
