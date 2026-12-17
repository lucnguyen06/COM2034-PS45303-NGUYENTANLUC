USE master;
GO

IF DB_ID(N'COM2035_PS45303_NguyenTanLuc_bv') IS NOT NULL
BEGIN
    ALTER DATABASE [COM2035_PS45303_NguyenTanLuc_bv] SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE [COM2035_PS45303_NguyenTanLuc_bv];
END;
GO

CREATE DATABASE [COM2035_PS45303_NguyenTanLuc_bv];
GO

USE [COM2035_PS45303_NguyenTanLuc_bv];
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
SET DATEFORMAT ymd;
GO

CREATE TABLE dbo.phong_ban
(
    MaPB   VARCHAR(5)   NOT NULL,
    Ten_PB NVARCHAR(50) NOT NULL,
    CONSTRAINT PK_phong_ban PRIMARY KEY (MaPB)
);
GO

CREATE TABLE dbo.Nhan_vien
(
    MaNV     VARCHAR(5)   NOT NULL,
    Ho_NV    NVARCHAR(50) NOT NULL,
    Ten_NV   NVARCHAR(50) NOT NULL,
    MaPB     VARCHAR(5)   NULL,
    Luong    INT          NULL,
    Ngay_Vao DATE         NULL,
    CONSTRAINT PK_Nhan_vien PRIMARY KEY (MaNV),
    CONSTRAINT FK_Nhan_vien_phong_ban
        FOREIGN KEY (MaPB) REFERENCES dbo.phong_ban (MaPB)
);
GO

SET DATEFORMAT ymd;

INSERT INTO dbo.phong_ban (MaPB, Ten_PB)
VALUES
    ('BGD', N'Phòng Giám đốc'),
    ('PTC', N'Phòng Tổ chức'),
    ('PKT', N'Phòng Kế toán'),
    ('DXD', N'Đội Xây dựng');

INSERT INTO dbo.Nhan_vien (MaNV, Ho_NV, Ten_NV, MaPB, Luong, Ngay_Vao)
VALUES
    ('NV01', N'Lê Thảo',    N'Nguyên', 'BGD', 15000000, '2020-03-15'),
    ('NV02', N'Nguyễn Hải', N'Yến',    'PKT', 12000000, '2021-06-01'),
    ('NV03', N'Trần',       N'Hải',    'DXD', 11000000, '2021-11-20'),
    ('NV04', N'Nguyễn',     N'Bảo',    'PTC', 12500000, '2022-04-10'),
    ('NV05', N'Vũ Anh',     N'Đào',    'PTC', 11500000, '2022-09-05'),
    ('NV06', N'Hà Thị',     N'Thu',    NULL,  NULL,     '2023-02-18'),
    ('NV07', N'Võ Anh',     N'Tuấn',   NULL,  NULL,     '2023-08-25');

SELECT * FROM dbo.phong_ban ORDER BY MaPB;
SELECT * FROM dbo.Nhan_vien ORDER BY MaNV;
GO

CREATE OR ALTER PROCEDURE dbo.sp_HienThiNhanVienTheoNgayVao
    @Ngay_Vao DATE
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        MaNV,
        Ho_NV,
        Ten_NV,
        Ngay_Vao
    FROM dbo.Nhan_vien
    WHERE Ngay_Vao > @Ngay_Vao
    ORDER BY Ngay_Vao, MaNV;
END;
GO

SET DATEFORMAT ymd;
EXEC dbo.sp_HienThiNhanVienTheoNgayVao @Ngay_Vao = '2022-01-01';
EXEC dbo.sp_HienThiNhanVienTheoNgayVao @Ngay_Vao = '2021-01-01';
GO

CREATE OR ALTER FUNCTION dbo.fn_TongLuongPhongBan
(
    @MaPB VARCHAR(5)
)
RETURNS BIGINT
AS
BEGIN
    DECLARE @TongLuong BIGINT;

    SELECT @TongLuong = ISNULL(SUM(CAST(Luong AS BIGINT)), 0)
    FROM dbo.Nhan_vien
    WHERE MaPB = @MaPB;

    RETURN @TongLuong;
END;
GO

SELECT
    MaPB,
    Ten_PB,
    dbo.fn_TongLuongPhongBan(MaPB) AS TongLuong
FROM dbo.phong_ban
ORDER BY MaPB;
GO

CREATE OR ALTER TRIGGER dbo.trg_KiemTraLuongNhanVien
ON dbo.Nhan_vien
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM inserted WHERE Luong IS NULL OR Luong <= 5000000)
    BEGIN
        ROLLBACK TRANSACTION;
        RAISERROR(N'Lỗi: Lương nhân viên thêm mới phải lớn hơn 5,000,000!', 16, 1);
        RETURN;
    END;
END;
GO

SET DATEFORMAT ymd;
BEGIN TRY
    INSERT INTO dbo.Nhan_vien (MaNV, Ho_NV, Ten_NV, MaPB, Luong, Ngay_Vao)
    VALUES ('NV08', N'Phạm Minh', N'Quân', 'DXD', 4500000, '2024-03-01');
END TRY
BEGIN CATCH
    SELECT ERROR_MESSAGE() AS ThongBaoLoi;
END CATCH;
GO

SET DATEFORMAT ymd;
INSERT INTO dbo.Nhan_vien (MaNV, Ho_NV, Ten_NV, MaPB, Luong, Ngay_Vao)
VALUES ('NV08', N'Phạm Minh', N'Quân', 'DXD', 8000000, '2024-03-01');

SELECT * FROM dbo.Nhan_vien ORDER BY MaNV;
GO

CREATE OR ALTER VIEW dbo.NV_ChuaDieuDong
AS
    SELECT
        MaNV,
        Ho_NV,
        Ten_NV,
        MaPB,
        Luong,
        Ngay_Vao
    FROM dbo.Nhan_vien
    WHERE MaPB IS NULL;
GO

SELECT * FROM dbo.NV_ChuaDieuDong ORDER BY MaNV;

UPDATE dbo.NV_ChuaDieuDong
SET MaPB = 'PKT',
    Luong = 9500000
WHERE MaNV = 'NV06'
  AND MaPB IS NULL
  AND Luong IS NULL;

SELECT * FROM dbo.NV_ChuaDieuDong ORDER BY MaNV;
SELECT * FROM dbo.Nhan_vien WHERE MaNV = 'NV06';
GO
