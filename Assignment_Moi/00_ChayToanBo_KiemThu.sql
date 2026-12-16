/*
================================================================================
  MÔN HỌC  : COM2034 — Quản trị Cơ sở dữ liệu với SQL Server
  SINH VIÊN: Nguyễn Tấn Lực · MSSV: PS45303 · Login: LucNTPS45303
  TỆP      : 00_ChayToanBo_KiemThu.sql (Kịch bản chạy tổng hợp chế độ SQLCMD)
  CÁCH CHẠY:
    Mở PowerShell tại thư mục Assignment_Moi\ và chạy:
      sqlcmd -S .\SQLEXPRESS -E -C -b -i 00_ChayToanBo_KiemThu.sql
    (Hoặc bật Query -> SQLCMD Mode trong SSMS trước khi nhấn F5.)
  LƯU Ý    :
    Tệp Y4_2_SaoLuuCSDL.sql phải được chạy riêng khi đăng nhập bằng tài khoản
    Admin_LucNTPS45303 để chứng minh đúng yêu cầu Y4 của đề bài.
================================================================================
*/

:ON ERROR EXIT

PRINT N'====================================================================';
PRINT N'BẮT ĐẦU KHỞI TẠO & KIỂM THỬ TOÀN BỘ CSDL QLNHATRO_LucNTPS45303 (v2)';
PRINT N'====================================================================';
GO

:r 01_ThietKe_DuLieu.sql
:r Y3_1_ThemThongTin.sql
:r Y3_2a_TimKiemNhaTro.sql
:r Y3_2b_HamMaNguoiDung.sql
:r Y3_2c_HamDemLikeDislike.sql
:r Y3_2d_ViewTop10NhaTro.sql
:r Y3_2e_XemDanhGiaNhaTro.sql
:r Y3_3_1_XoaNhaTroTheoDislike.sql
:r Y3_3_2_XoaNhaTroTheoNgay.sql
:r Y3_4_MoRong_NghiepVu.sql
:r Y4_1_TaoNguoiDung_PhanQuyen.sql

USE [QLNHATRO_LucNTPS45303];
GO

SET NOCOUNT ON;
PRINT N'=== KIỂM TRA TỔNG HỢP SỐ LƯỢNG BẢN GHI VÀ ĐỐI TƯỢNG SAU KHI CHẠY ===';

-- 1. Kiểm tra số dòng dữ liệu mẫu của 8 bảng
SELECT TenBang, SoBanGhi
FROM (
    SELECT 1 AS TT, N'dbo.LOAINHA'          AS TenBang, COUNT(*) AS SoBanGhi FROM dbo.LOAINHA
    UNION ALL SELECT 2, N'dbo.NGUOIDUNG',        COUNT(*) FROM dbo.NGUOIDUNG
    UNION ALL SELECT 3, N'dbo.NHATRO',           COUNT(*) FROM dbo.NHATRO
    UNION ALL SELECT 4, N'dbo.DANHGIA',          COUNT(*) FROM dbo.DANHGIA
    UNION ALL SELECT 5, N'dbo.TIENICH',          COUNT(*) FROM dbo.TIENICH
    UNION ALL SELECT 6, N'dbo.NHATRO_TIENICH',   COUNT(*) FROM dbo.NHATRO_TIENICH
    UNION ALL SELECT 7, N'dbo.HINHANH_NHATRO',   COUNT(*) FROM dbo.HINHANH_NHATRO
    UNION ALL SELECT 8, N'dbo.LICHHEN_XEMPHONG', COUNT(*) FROM dbo.LICHHEN_XEMPHONG
) AS TK
ORDER BY TT;

IF (SELECT COUNT(*) FROM dbo.LOAINHA)          <> 4
    OR (SELECT COUNT(*) FROM dbo.NGUOIDUNG)        <> 12
    OR (SELECT COUNT(*) FROM dbo.NHATRO)           <> 12
    OR (SELECT COUNT(*) FROM dbo.DANHGIA)          <> 22
    OR (SELECT COUNT(*) FROM dbo.TIENICH)          <> 12
    OR (SELECT COUNT(*) FROM dbo.NHATRO_TIENICH)   <> 30
    OR (SELECT COUNT(*) FROM dbo.HINHANH_NHATRO)   <> 18
    OR (SELECT COUNT(*) FROM dbo.LICHHEN_XEMPHONG) <> 12
    RAISERROR(N'Lỗi tổng hợp: Số lượng bản ghi mẫu không khớp kỳ vọng (4, 12, 12, 22, 12, 30, 18, 12).', 16, 1);

-- 2. Kiểm tra số lượng đối tượng lập trình & chỉ mục trong CSDL
DECLARE @SoBang     int = (SELECT COUNT(*) FROM sys.tables),
        @SoSP       int = (SELECT COUNT(*) FROM sys.procedures),
        @SoHam      int = (SELECT COUNT(*) FROM sys.objects WHERE type IN ('FN', 'IF', 'TF')),
        @SoView     int = (SELECT COUNT(*) FROM sys.views),
        @SoTrigger  int = (SELECT COUNT(*) FROM sys.triggers),
        @SoChiMuc   int = (
            SELECT COUNT(*)
            FROM sys.indexes AS ix
            INNER JOIN sys.tables AS tb ON tb.object_id = ix.object_id
            WHERE tb.is_ms_shipped = 0
              AND ix.is_primary_key = 0
              AND ix.is_unique_constraint = 0
              AND ix.name IS NOT NULL
        );

SELECT
    @SoBang    AS TongBang,
    @SoSP      AS TongStoredProcedure,
    @SoHam     AS TongHam,
    @SoView    AS TongView,
    @SoTrigger AS TongTrigger,
    @SoChiMuc  AS TongChiMucToiUu;

IF @SoBang <> 8 OR @SoSP <> 10 OR @SoHam <> 2 OR @SoView <> 3 OR @SoTrigger <> 2 OR @SoChiMuc <> 12
    RAISERROR(N'Lỗi tổng hợp: Số lượng đối tượng (8 bảng, 10 SP, 2 hàm, 3 view, 2 trigger, 12 chỉ mục) không khớp.', 16, 1);

PRINT N'HOÀN TẤT KIỂM THỬ TOÀN HỆ THỐNG (00..Y4_1). Hãy chạy Y4_2_SaoLuuCSDL.sql bằng Admin_LucNTPS45303!';
GO
