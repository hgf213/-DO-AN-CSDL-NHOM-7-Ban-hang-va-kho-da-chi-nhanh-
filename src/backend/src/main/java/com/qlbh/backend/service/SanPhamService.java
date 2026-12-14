package com.qlbh.backend.service;

import com.qlbh.backend.dto.SanPhamRequest;
import com.qlbh.backend.entity.SanPham;
import com.qlbh.backend.repository.DanhMucRepository;
import com.qlbh.backend.repository.SanPhamRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.NoSuchElementException;

@Service
@RequiredArgsConstructor
public class SanPhamService {

    private final SanPhamRepository sanPhamRepository;
    private final DanhMucRepository danhMucRepository;
    private final WorkflowSupport support;

    public List<SanPham> search(String keyword, String maDanhMuc, String donViTinh) {
        return sanPhamRepository.search(normalize(keyword), normalize(maDanhMuc), normalize(donViTinh));
    }

    public SanPham getById(String maSP) {
        return sanPhamRepository.findById(maSP)
                .orElseThrow(() -> new NoSuchElementException("Không tìm thấy sản phẩm: " + maSP));
    }

    @Transactional
    public SanPham create(SanPhamRequest req) {
        support.requireAnyRole("VT01");
        String maSP = req.getMaSP().trim();
        if (sanPhamRepository.existsById(maSP)) {
            throw new IllegalArgumentException("Mã sản phẩm đã tồn tại: " + maSP);
        }
        String maDanhMuc = req.getMaDanhMuc().trim();
        requireCategory(maDanhMuc);
        return sanPhamRepository.save(SanPham.builder()
                .maSP(maSP)
                .tenSP(req.getTenSP().trim())
                .maDanhMuc(maDanhMuc)
                .donViTinh(normalize(req.getDonViTinh()))
                .build());
    }

    @Transactional
    public SanPham update(String maSP, SanPhamRequest req) {
        support.requireAnyRole("VT01");
        SanPham current = getById(maSP);
        String maDanhMuc = req.getMaDanhMuc().trim();
        requireCategory(maDanhMuc);
        current.setTenSP(req.getTenSP().trim());
        current.setMaDanhMuc(maDanhMuc);
        current.setDonViTinh(normalize(req.getDonViTinh()));
        return sanPhamRepository.save(current);
    }

    @Transactional
    public void delete(String maSP) {
        support.requireAnyRole("VT01");
        sanPhamRepository.delete(getById(maSP));
    }

    private void requireCategory(String maDanhMuc) {
        if (!danhMucRepository.existsById(maDanhMuc)) {
            throw new NoSuchElementException("Không tìm thấy danh mục: " + maDanhMuc);
        }
    }

    private String normalize(String value) {
        return value == null || value.isBlank() ? null : value.trim();
    }
}
