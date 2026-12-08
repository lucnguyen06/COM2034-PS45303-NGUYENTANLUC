USE [QLNHATRO_LucNTPS45303];
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID(N'dbo.usp_TimNhaTro', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_TimNhaTro;
GO

CREATE PROCEDURE dbo.usp_TimNhaTro
    @Quan        nvarchar(40)   = NULL,
    @DienTichTu  decimal(6, 2)  = NULL,
    @DienTichDen decimal(6, 2)  = NULL,
    @NgayTu      date           = NULL,
    @NgayDen     date           = NULL,
    @GiaTu       int            = NULL,
    @GiaDen      int            = NULL,
    @MaLoai      tinyint        = NULL,
    @TenLoai     nvarchar(50)   = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @DienTichTu > @DienTichDen
        OR @NgayTu > @NgayDen
        OR @GiaTu > @GiaDen
        OR @DienTichTu < 0
        OR @DienTichDen < 0
        OR @GiaTu < 0
        OR @GiaDen < 0
    BEGIN
        PRINT N'Lỗi [Tìm kiếm]: Khoảng diện tích, ngày đăng hoặc khoảng giá không hợp lệ.';
        RETURN 1;
    END;

    SELECT
        N'Cho thuê phòng trọ tại ' + nt.SoNha + N' ' + nt.Duong + N', ' + nt.Phuong + N', ' + nt.Quan AS DiaChiNhaTro,
        REPLACE(REPLACE(REPLACE(
            LEFT(f.DienTichGoc, LEN(f.DienTichGoc) - CASE
                WHEN RIGHT(f.DienTichGoc, 3) = '.00' THEN 3
                WHEN RIGHT(f.DienTichGoc, 1) = '0'   THEN 1
                ELSE 0
            END),
            ',', '#'), '.', ','), '#', '.') + N' m2' AS DienTich,
        REPLACE(REPLACE(CONVERT(varchar(30), CONVERT(money, nt.Gia), 1), '.00', ''), ',', '.') AS Gia,
        nt.MoTa,
        CONVERT(varchar(10), nt.NgayDang, 105) AS NgayDang,
        CASE nd.GioiTinh WHEN N'M' THEN N'A. ' ELSE N'C. ' END + nd.HoTen AS NguoiLienHe,
        nd.DienThoai,
        nd.SoNha + N' ' + nd.Duong + N', ' + nd.Phuong + N', ' + nd.Quan AS DiaChiLienHe
    FROM dbo.NHATRO AS nt
    INNER JOIN dbo.LOAINHA   AS ln ON ln.MaLoai = nt.MaLoai
    INNER JOIN dbo.NGUOIDUNG AS nd ON nd.MaND   = nt.MaLienHe
    CROSS APPLY (
        SELECT CONVERT(varchar(30), CONVERT(money, nt.DienTich), 1) AS DienTichGoc
    ) AS f
    WHERE (@Quan        IS NULL OR nt.Quan     = @Quan)
      AND (@MaLoai      IS NULL OR nt.MaLoai   = @MaLoai)
      AND (@TenLoai     IS NULL OR ln.TenLoai  = @TenLoai)
      AND (@DienTichTu  IS NULL OR nt.DienTich >= @DienTichTu)
      AND (@DienTichDen IS NULL OR nt.DienTich <= @DienTichDen)
      AND (@NgayTu      IS NULL OR nt.NgayDang >= @NgayTu)
      AND (@NgayDen     IS NULL OR nt.NgayDang <= @NgayDen)
      AND (@GiaTu       IS NULL OR nt.Gia      >= @GiaTu)
      AND (@GiaDen      IS NULL OR nt.Gia      <= @GiaDen)
    ORDER BY nt.NgayDang DESC, nt.MaNhaTro ASC
    OPTION (RECOMPILE);
END;
GO

SET NOCOUNT ON;
PRINT N'=== KIỂM THỬ Y3.2a: usp_TimNhaTro (2 LỜI GỌI) ===';

EXEC dbo.usp_TimNhaTro
    @Quan        = N'Cầu Giấy',
    @DienTichTu  = 20.00,
    @DienTichDen = 35.00,
    @NgayTu      = '20261001',
    @NgayDen     = '20261130',
    @GiaTu       = 1500000,
    @GiaDen      = 3500000,
    @MaLoai      = 1;

EXEC dbo.usp_TimNhaTro
    @Quan    = N'Thanh Xuân',
    @TenLoai = N'Căn hộ chung cư';
GO
