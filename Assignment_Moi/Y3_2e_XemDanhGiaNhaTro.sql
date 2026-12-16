/*
================================================================================
  MÔN HỌC  : COM2034 — Quản trị Cơ sở dữ liệu với SQL Server
  SINH VIÊN: Nguyễn Tấn Lực · MSSV: PS45303 · Login: LucNTPS45303
  TỆP      : Y3_2e_XemDanhGiaNhaTro.sql (Y3.2e — SP xem chi tiết đánh giá)
  CSDL     : QLNHATRO_LucNTPS45303
  MÔ TẢ    :
    - Tạo SP dbo.usp_XemDanhGia(@MaNhaTro) trả về Mã nhà trọ, Tên người đánh giá,
      Trạng thái LIKE/DISLIKE và Nội dung đánh giá.
    - Bổ sung kiểm tra tham số, kiểm tra tồn tại nhà trọ, thông báo thân thiện
      khi nhà trọ chưa có đánh giá, và xử lý ngoại lệ TRY...CATCH.
================================================================================
*/

USE [QLNHATRO_LucNTPS45303];
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID(N'dbo.usp_XemDanhGia', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_XemDanhGia;
GO

CREATE PROCEDURE dbo.usp_XemDanhGia
    @MaNhaTro int = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @MaNhaTro IS NULL OR @MaNhaTro <= 0
    BEGIN
        PRINT N'Lỗi [Xem đánh giá]: Vui lòng nhập mã nhà trọ hợp lệ (> 0).';
        RETURN 1;
    END;

    IF NOT EXISTS (SELECT 1 FROM dbo.NHATRO WHERE MaNhaTro = @MaNhaTro)
    BEGIN
        PRINT N'Thông báo [Xem đánh giá]: Mã nhà trọ không tồn tại trong hệ thống.';
        RETURN 2;
    END;

    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM dbo.DANHGIA WHERE MaNhaTro = @MaNhaTro)
            PRINT N'Thông báo [Xem đánh giá]: Nhà trọ #' + CONVERT(nvarchar(20), @MaNhaTro) + N' hiện chưa có đánh giá nào.';

        SELECT
            dg.MaNhaTro,
            nd.HoTen     AS TenNguoiDanhGia,
            dg.TrangThai,
            dg.NoiDung
        FROM dbo.DANHGIA AS dg
        INNER JOIN dbo.NGUOIDUNG AS nd ON nd.MaND = dg.MaND
        WHERE dg.MaNhaTro = @MaNhaTro
        ORDER BY dg.MaND ASC;

        RETURN 0;
    END TRY
    BEGIN CATCH
        PRINT N'Lỗi [Xem đánh giá]: ' + ERROR_MESSAGE();
        RETURN 3;
    END CATCH;
END;
GO

-- ============================================================================
-- PHẦN KIỂM THỬ Y3.2e (CÓ ĐÁNH GIÁ, CHƯA CÓ ĐÁNH GIÁ, MÃ SAI & ÂM)
-- ============================================================================
SET NOCOUNT ON;
PRINT N'=== KIỂM THỬ Y3.2e: usp_XemDanhGia ===';

DECLARE @KQ_DG1 int, @KQ_DG12 int, @KQ_DG9999 int, @KQ_DGAm int;

EXEC @KQ_DG1    = dbo.usp_XemDanhGia @MaNhaTro = 1;
EXEC @KQ_DG12   = dbo.usp_XemDanhGia @MaNhaTro = 12;
EXEC @KQ_DG9999 = dbo.usp_XemDanhGia @MaNhaTro = 9999;
EXEC @KQ_DGAm   = dbo.usp_XemDanhGia @MaNhaTro = -5;

IF @KQ_DG1 <> 0 OR @KQ_DG12 <> 0 OR @KQ_DG9999 <> 2 OR @KQ_DGAm <> 1
    RAISERROR(N'Lỗi kiểm thử: usp_XemDanhGia trả về mã trạng thái không khớp kỳ vọng.', 16, 1);
GO
