package com.qlbh.backend.service;

import com.qlbh.backend.dto.SanPhamRequest;
import com.qlbh.backend.entity.SanPham;
import com.qlbh.backend.repository.DanhMucRepository;
import com.qlbh.backend.repository.SanPhamRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class SanPhamServiceTest {

    @Mock
    private SanPhamRepository sanPhamRepository;

    @Mock
    private DanhMucRepository danhMucRepository;

    @Mock
    private WorkflowSupport support;

    @InjectMocks
    private SanPhamService sanPhamService;

    @Test
    void searchTrimsFiltersAndConvertsBlankFiltersToNull() {
        when(sanPhamRepository.search("sua", "DM01", null)).thenReturn(java.util.List.of());

        sanPhamService.search(" sua ", " DM01 ", " ");

        verify(sanPhamRepository).search("sua", "DM01", null);
    }

    @Test
    void createRejectsUnknownCategory() {
        SanPhamRequest request = new SanPhamRequest();
        request.setMaSP("SP01");
        request.setTenSP("Sữa");
        request.setMaDanhMuc("DM404");
        when(danhMucRepository.existsById("DM404")).thenReturn(false);

        assertThrows(java.util.NoSuchElementException.class, () -> sanPhamService.create(request));
    }

    @Test
    void updateKeepsProductCodeAndUpdatesItsFields() {
        SanPham existing = SanPham.builder()
                .maSP("SP01")
                .tenSP("Tên cũ")
                .maDanhMuc("DM01")
                .donViTinh("Hộp")
                .build();
        SanPhamRequest request = new SanPhamRequest();
        request.setMaSP("SP02");
        request.setTenSP(" Tên mới ");
        request.setMaDanhMuc("DM02");
        request.setDonViTinh(" Chai ");
        when(sanPhamRepository.findById("SP01")).thenReturn(Optional.of(existing));
        when(danhMucRepository.existsById("DM02")).thenReturn(true);
        when(sanPhamRepository.save(existing)).thenReturn(existing);

        SanPham updated = sanPhamService.update("SP01", request);

        assertEquals("SP01", updated.getMaSP());
        assertEquals("Tên mới", updated.getTenSP());
        assertEquals("DM02", updated.getMaDanhMuc());
        assertEquals("Chai", updated.getDonViTinh());
    }

}
