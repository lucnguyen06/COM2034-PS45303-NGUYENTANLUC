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
END;
GO

SET NOCOUNT ON;
PRINT N'=== KIỂM THỬ Y3.2e: usp_XemDanhGia ===';

EXEC dbo.usp_XemDanhGia @MaNhaTro = 1;
GO
