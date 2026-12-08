USE [QLNHATRO_LucNTPS45303];
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID(N'dbo.fn_DemDanhGia', N'IF') IS NOT NULL
    DROP FUNCTION dbo.fn_DemDanhGia;
GO

CREATE FUNCTION dbo.fn_DemDanhGia (@MaNhaTro int)
RETURNS TABLE
AS
RETURN
(
    SELECT
        @MaNhaTro AS MaNhaTro,
        COUNT(CASE WHEN TrangThai = 'LIKE'    THEN 1 END) AS TongLike,
        COUNT(CASE WHEN TrangThai = 'DISLIKE' THEN 1 END) AS TongDislike
    FROM dbo.DANHGIA
    WHERE MaNhaTro = @MaNhaTro
);
GO

SET NOCOUNT ON;
PRINT N'=== KIỂM THỬ Y3.2c: fn_DemDanhGia ===';

SELECT MaNhaTro, TongLike, TongDislike FROM dbo.fn_DemDanhGia(1)
UNION ALL
SELECT MaNhaTro, TongLike, TongDislike FROM dbo.fn_DemDanhGia(12);

IF NOT EXISTS (SELECT 1 FROM dbo.fn_DemDanhGia(1)  WHERE TongLike = 4 AND TongDislike = 1)
    OR NOT EXISTS (SELECT 1 FROM dbo.fn_DemDanhGia(12) WHERE TongLike = 0 AND TongDislike = 0)
    RAISERROR(N'Lỗi kiểm thử: fn_DemDanhGia trả về kết quả không khớp kỳ vọng.', 16, 1);
GO
