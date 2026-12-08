USE [QLNHATRO_LucNTPS45303];
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID(N'dbo.fn_MaNguoiDung', N'FN') IS NOT NULL
    DROP FUNCTION dbo.fn_MaNguoiDung;
GO

CREATE FUNCTION dbo.fn_MaNguoiDung
(
    @MaND      int          = NULL,
    @HoTen     nvarchar(60) = NULL,
    @GioiTinh  nchar(1)     = NULL,
    @DienThoai varchar(15)  = NULL,
    @SoNha     nvarchar(15) = NULL,
    @Duong     nvarchar(80) = NULL,
    @Phuong    nvarchar(50) = NULL,
    @Quan      nvarchar(40) = NULL,
    @Email     varchar(120) = NULL
)
RETURNS int
AS
BEGIN
    IF @MaND IS NULL AND @HoTen IS NULL AND @GioiTinh IS NULL
        AND @DienThoai IS NULL AND @SoNha IS NULL AND @Duong IS NULL
        AND @Phuong IS NULL AND @Quan IS NULL AND @Email IS NULL
        RETURN NULL;

    DECLARE @KetQua int;

    SELECT TOP (1) @KetQua = MaND
    FROM dbo.NGUOIDUNG
    WHERE (@MaND      IS NULL OR MaND      = @MaND)
      AND (@HoTen     IS NULL OR HoTen     = @HoTen)
      AND (@GioiTinh  IS NULL OR GioiTinh  = @GioiTinh)
      AND (@DienThoai IS NULL OR DienThoai = @DienThoai)
      AND (@SoNha     IS NULL OR SoNha     = @SoNha)
      AND (@Duong     IS NULL OR Duong     = @Duong)
      AND (@Phuong    IS NULL OR Phuong    = @Phuong)
      AND (@Quan      IS NULL OR Quan      = @Quan)
      AND (@Email     IS NULL OR Email     = @Email)
    ORDER BY MaND ASC;

    RETURN @KetQua;
END;
GO

SET NOCOUNT ON;
PRINT N'=== KIỂM THỬ Y3.2b: fn_MaNguoiDung ===';

DECLARE @MaTraVe int;
SET @MaTraVe = dbo.fn_MaNguoiDung(
    NULL,
    N'Nguyễn Văn Thắng',
    N'M',
    '0912345601',
    N'12',
    N'Trần Duy Hưng',
    N'Trung Hòa',
    N'Cầu Giấy',
    'thang.nv@gmail.com'
);

SELECT @MaTraVe AS MaNguoiDungTimThay;

IF ISNULL(@MaTraVe, -1) <> 1
    RAISERROR(N'Lỗi kiểm thử: fn_MaNguoiDung phải trả về 1.', 16, 1);
GO
