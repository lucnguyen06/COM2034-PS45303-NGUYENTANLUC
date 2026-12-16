/*
================================================================================
  MÔN HỌC  : COM2034 — Quản trị Cơ sở dữ liệu với SQL Server
  SINH VIÊN: Nguyễn Tấn Lực · MSSV: PS45303 · Login: LucNTPS45303
  TỆP      : Y3_2c_HamDemLikeDislike.sql (Y3.2c — Hàm đếm tổng LIKE và DISLIKE)
  CSDL     : QLNHATRO_LucNTPS45303
  MÔ TẢ    :
    - Tạo Inline Table-Valued Function dbo.fn_DemDanhGia(@MaNhaTro) để trả về
      tổng số LIKE và DISLIKE của nhà trọ, tối ưu kế hoạch thực thi và luôn
      trả về (0, 0) khi nhà trọ chưa có đánh giá.
    - Kiểm thử trên tin #1 (4 LIKE, 1 DISLIKE), #3 (1 LIKE, 3 DISLIKE) và #12 (0, 0).
================================================================================
*/

USE [QLNHATRO_LucNTPS45303];
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID(N'dbo.fn_DemDanhGia') IS NOT NULL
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

-- ============================================================================
-- PHẦN KIỂM THỬ Y3.2c (TIN CÓ ĐÁNH GIÁ & TIN CHƯA CÓ ĐÁNH GIÁ)
-- ============================================================================
SET NOCOUNT ON;
PRINT N'=== KIỂM THỬ Y3.2c: fn_DemDanhGia ===';

SELECT MaNhaTro, TongLike, TongDislike FROM dbo.fn_DemDanhGia(1)
UNION ALL
SELECT MaNhaTro, TongLike, TongDislike FROM dbo.fn_DemDanhGia(3)
UNION ALL
SELECT MaNhaTro, TongLike, TongDislike FROM dbo.fn_DemDanhGia(12);

IF NOT EXISTS (SELECT 1 FROM dbo.fn_DemDanhGia(1)  WHERE TongLike = 4 AND TongDislike = 1)
    OR NOT EXISTS (SELECT 1 FROM dbo.fn_DemDanhGia(3)  WHERE TongLike = 1 AND TongDislike = 3)
    OR NOT EXISTS (SELECT 1 FROM dbo.fn_DemDanhGia(12) WHERE TongLike = 0 AND TongDislike = 0)
    RAISERROR(N'Lỗi kiểm thử: fn_DemDanhGia trả về kết quả không khớp kỳ vọng.', 16, 1);
GO
