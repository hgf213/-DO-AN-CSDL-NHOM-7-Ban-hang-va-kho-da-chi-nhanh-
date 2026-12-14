package com.qlbh.backend.service;

import com.qlbh.backend.dto.AuthUserResponse;
import com.qlbh.backend.dto.NhanVienRequest;
import com.qlbh.backend.entity.Kho;
import com.qlbh.backend.entity.NhanVien;
import com.qlbh.backend.entity.VaiTro;
import com.qlbh.backend.repository.ChiNhanhRepository;
import com.qlbh.backend.repository.KhoRepository;
import com.qlbh.backend.repository.NhanVienRepository;
import com.qlbh.backend.repository.VaiTroRepository;
import org.junit.jupiter.api.Test;

import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

class NhanVienServiceTest {

    @Test
    void branchManagerCanCreateWarehouseEmployeeForTheirBranch() {
        NhanVienRepository employees = mock(NhanVienRepository.class);
        VaiTroRepository roles = mock(VaiTroRepository.class);
        KhoRepository warehouses = mock(KhoRepository.class);
        WorkflowSupport support = mock(WorkflowSupport.class);
        AuthUserResponse manager = AuthUserResponse.builder()
                .maNV("NV02")
                .maVaiTro("VT02")
                .maChiNhanh("CN01")
                .build();
        NhanVienService service = new NhanVienService(
                employees, roles, mock(ChiNhanhRepository.class), warehouses, support);
        when(support.currentUser()).thenReturn(manager);
        when(support.isGlobalAdmin(manager)).thenReturn(false);
        when(employees.existsById("NV10")).thenReturn(false);
        when(roles.findById("VT04")).thenReturn(Optional.of(VaiTro.builder().maVaiTro("VT04").build()));
        when(warehouses.findById("K01")).thenReturn(Optional.of(Kho.builder().maKho("K01").build()));
        when(employees.save(any(NhanVien.class))).thenAnswer(invocation -> invocation.getArgument(0));
        NhanVienRequest request = new NhanVienRequest();
        request.setMaNV("NV10");
        request.setHoTen("Nhân viên kho");
        request.setMaVaiTro("VT04");
        request.setMaKho("K01");

        NhanVien created = service.create(request);

        assertEquals("VT04", created.getVaiTro().getMaVaiTro());
        assertNull(created.getChiNhanh());
        assertEquals("K01", created.getKho().getMaKho());
        verify(support).requireWarehouseAccess("K01");
    }
}
