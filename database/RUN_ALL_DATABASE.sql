/* ============================================================================
   RUN_ALL_DATABASE.sql — MASTER DEPLOYMENT SCRIPT (NHÓM 7)
   Hệ thống: Quản Lý Bán Hàng & Kho Đa Chi Nhánh (QuanLyBanHangDaChiNhanh)
   ----------------------------------------------------------------------------
   Cách chạy (SQLCMD mode trong SSMS hoặc CLI sqlcmd từ thư mục database/):
     sqlcmd -S localhost,1433 -U sa -P "<password>" -C -b -i RUN_ALL_DATABASE.sql

   Thứ tự triển khai chuẩn:
     1. Schema gốc (24 bảng, TV2)
     2. Dữ liệu mẫu chuẩn (TV2 + bổ sung NV09/NV10 & NgayLap HD01..HD08)
     3. Migrations mở rộng & đồng bộ Backend (001..008, TV4)
     4. Sequence & Table Type (01, TV3 — chạy SAU Seed để SEQUENCE bắt đầu đúng)
     5. Temporal Table & Index (02, TV3)
     6. Function & View (03 TV3 + View/Function TV5 — đã hợp nhất VW_SanPhamBanChay)
     7. Stored Procedures (04, 05, 06 TV3 + StoredProcedure TV5)
     8. Trigger nghiệp vụ & bảo vệ toàn vẹn (10 TV3)
     9. Phân quyền Role/User đầy đủ cho TV3 + TV5 (07 TV3)
   ============================================================================ */

SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

PRINT N'====================================================================';
PRINT N'BẮT ĐẦU TRIỂN KHAI TOÀN BỘ CSDL QuanLyBanHangDaChiNhanh';
PRINT N'====================================================================';
GO

-- 1. Schema gốc (TV2)
:r ./01_schema/01_schema_ddl_TV2_Linh.sql

-- 2. Dữ liệu mẫu chuẩn (TV2)
:r ./02_seed_data/02_seed_data_TV2_Linh.sql

-- 3. Migrations đồng bộ Backend (TV4: 001..008)
:r ./01_schema/migrations_TV4_Hieu/001_create_khach_hang.sql
:r ./01_schema/migrations_TV4_Hieu/002_enable_workflow_api.sql
:r ./01_schema/migrations_TV4_Hieu/003_separate_receipt_confirmation.sql
:r ./01_schema/migrations_TV4_Hieu/004_stocktake_audit.sql
:r ./01_schema/migrations_TV4_Hieu/005_hash_seed_passwords.sql
:r ./01_schema/migrations_TV4_Hieu/006_complete_workflows.sql
:r ./01_schema/migrations_TV4_Hieu/007_branch_warehouse_and_disposal_status.sql
:r ./01_schema/migrations_TV4_Hieu/008_audit_and_supplier_status.sql

-- 4. Đối tượng hỗ trợ: Sequence & Table Type (TV3 — chạy sau Seed)
:r ./03_programmability/01_DoiTuongHoTro_TV3_Huy.sql

-- 5. Temporal Table & Index (TV3)
:r ./03_programmability/02_Temporal_Index_TV3_Huy.sql

-- 6. Function & View (TV3 + TV5)
:r ./03_programmability/03_Function_View_TV3_Huy.sql
:r ./03_programmability/view_TV5_LanHuong.sql
:r ./03_programmability/function_TV5_LanHuong.sql

-- 7. Stored Procedures (TV3 + TV5)
:r ./03_programmability/04_ThuTuc_HeThong_TV3_Huy.sql
:r ./03_programmability/05_ThuTuc_NghiepVu_TV3_Huy.sql
:r ./03_programmability/06_BaoCao_TraCuu_TV3_Huy.sql
:r ./03_programmability/StoredProcedure_TV5_LanHuong.sql

-- 8. Trigger nghiệp vụ & bảo vệ toàn vẹn (TV3)
:r ./03_programmability/10_Trigger_NghiepVu_TV3_Huy.sql

-- 9. Phân quyền Role / User (TV3 + TV5)
:r ./03_programmability/07_PhanQuyen_TV3_Huy.sql

PRINT N'====================================================================';
PRINT N'HOÀN TẤT TRIỂN KHAI TOÀN BỘ CSDL QuanLyBanHangDaChiNhanh (0 LỖI)!';
PRINT N'====================================================================';
GO
