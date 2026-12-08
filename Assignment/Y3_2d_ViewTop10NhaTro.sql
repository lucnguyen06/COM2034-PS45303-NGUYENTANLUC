USE [QLNHATRO_LucNTPS45303];
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID(N'dbo.vw_Top10NhaTro', N'V') IS NOT NULL
    DROP VIEW dbo.vw_Top10NhaTro;
GO

CREATE VIEW dbo.vw_Top10NhaTro
AS
SELECT TOP (10)
    nt.MaNhaTro,
    nt.DienTich,
    nt.Gia,
    nt.MoTa,
    nt.NgayDang,
    nd.HoTen AS TenNguoiLienHe,
    nt.SoNha + N' ' + nt.Duong + N', ' + nt.Phuong + N', ' + nt.Quan AS DiaChi,
    nd.SoNha + N' ' + nd.Duong + N', ' + nd.Phuong + N', ' + nd.Quan AS DiaChiLienHe,
    nd.DienThoai,
    nd.Email,
    ISNULL(lk.TongLike, 0) AS TongLike
FROM dbo.NHATRO AS nt
INNER JOIN dbo.NGUOIDUNG AS nd ON nd.MaND = nt.MaLienHe
LEFT JOIN (
    SELECT MaNhaTro, COUNT_BIG(*) AS TongLike
    FROM dbo.DANHGIA
    WHERE TrangThai = 'LIKE'
    GROUP BY MaNhaTro
) AS lk ON lk.MaNhaTro = nt.MaNhaTro
ORDER BY ISNULL(lk.TongLike, 0) DESC, nt.NgayDang DESC, nt.MaNhaTro ASC;
GO

SET NOCOUNT ON;
PRINT N'=== KIỂM THỬ Y3.2d: vw_Top10NhaTro ===';

SELECT * FROM dbo.vw_Top10NhaTro;

IF (SELECT COUNT(*) FROM dbo.vw_Top10NhaTro) <> 10
    RAISERROR(N'Lỗi kiểm thử: vw_Top10NhaTro phải trả về đúng 10 dòng.', 16, 1);
GO
