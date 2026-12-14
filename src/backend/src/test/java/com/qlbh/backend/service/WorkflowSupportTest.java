package com.qlbh.backend.service;

import com.qlbh.backend.dto.AuthUserResponse;
import com.qlbh.backend.entity.ChiNhanh;
import com.qlbh.backend.entity.Kho;
import com.qlbh.backend.entity.NhanVien;
import com.qlbh.backend.entity.VaiTro;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpSession;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.access.AccessDeniedException;

import static org.junit.jupiter.api.Assertions.assertDoesNotThrow;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

class WorkflowSupportTest {

    private final HttpServletRequest request = mock(HttpServletRequest.class);
    private WorkflowSupport support;

    @BeforeEach
    void setUp() {
        HttpSession session = mock(HttpSession.class);
        when(request.getSession(false)).thenReturn(session);
        when(session.getAttribute("AUTH_USER")).thenReturn(AuthUserResponse.builder()
                .maNV("NV02")
                .maVaiTro("VT02")
                .maChiNhanh("CN01")
                .build());
        support = new WorkflowSupport(mock(JdbcTemplate.class), request);
    }

    @Test
    void branchManagerCanManageWarehouseEmployeeAssignedToTheirBranch() {
        ChiNhanh branch = ChiNhanh.builder().maChiNhanh("CN01").build();
        Kho warehouse = Kho.builder().maKho("K01").chiNhanh(branch).build();
        NhanVien employee = NhanVien.builder()
                .vaiTro(VaiTro.builder().maVaiTro("VT04").build())
                .kho(warehouse)
                .build();

        assertDoesNotThrow(() -> support.requireSameBranchEmployee(employee));
        assertDoesNotThrow(() -> support.requireEmployeeRoleAllowedForCurrentUser("VT04"));
    }

    @Test
    void branchManagerCannotManageEmployeesOutsideTheirBranchOrGrantElevatedRoles() {
        ChiNhanh otherBranch = ChiNhanh.builder().maChiNhanh("CN02").build();
        Kho otherWarehouse = Kho.builder().maKho("K02").chiNhanh(otherBranch).build();
        NhanVien employee = NhanVien.builder().kho(otherWarehouse).build();

        assertThrows(AccessDeniedException.class, () -> support.requireSameBranchEmployee(employee));
        assertThrows(AccessDeniedException.class,
                () -> support.requireEmployeeRoleAllowedForCurrentUser("VT01"));
        assertThrows(AccessDeniedException.class,
                () -> support.requireEmployeeRoleAllowedForCurrentUser("VT02"));
    }
}
