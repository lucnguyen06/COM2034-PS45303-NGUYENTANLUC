USE master;
GO

IF DB_ID(N'COM2035_PS45303_NguyenTanLuc') IS NOT NULL
BEGIN
    ALTER DATABASE [COM2035_PS45303_NguyenTanLuc] SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE [COM2035_PS45303_NguyenTanLuc];
END;
GO

CREATE DATABASE [COM2035_PS45303_NguyenTanLuc];
GO

USE [COM2035_PS45303_NguyenTanLuc];
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
SET DATEFORMAT ymd;
GO

CREATE TABLE dbo.the_thu_vien
(
    Mathe   VARCHAR(5)   NOT NULL,
    Ho_ten  NVARCHAR(50) NOT NULL,
    Dia_chi NVARCHAR(50) NULL,
    CONSTRAINT PK_the_thu_vien PRIMARY KEY (Mathe)
);
GO

CREATE TABLE dbo.phieu_muon_sach
(
    So_phieu  INT        NOT NULL,
    Ngay_muon DATETIME   NOT NULL,
    Ngay_tra  DATETIME   NULL,
    SL_muon   INT        NOT NULL,
    mathe     VARCHAR(5) NOT NULL,
    CONSTRAINT PK_phieu_muon_sach PRIMARY KEY (So_phieu),
    CONSTRAINT FK_phieu_muon_sach_the_thu_vien
        FOREIGN KEY (mathe) REFERENCES dbo.the_thu_vien (Mathe)
);
GO

SET DATEFORMAT ymd;

INSERT INTO dbo.the_thu_vien (Mathe, Ho_ten, Dia_chi)
VALUES
    ('The01', N'Hồ Thị Chung',    N'Quận 5'),
    ('The02', N'Đỗ Thị Thu',      N'Quận Tân Phú'),
    ('The03', N'Trần Thị Hương',  N'Quận 12'),
    ('The04', N'Nguyễn Thị Hiếu', NULL),
    ('The05', N'Lê Thị Loan',     N'Huyện Củ Chi'),
    ('The06', N'Nguyễn Thị Thủy', NULL),
    ('The07', N'Hoàng Thị Tuyến', NULL);

INSERT INTO dbo.phieu_muon_sach (So_phieu, Ngay_muon, Ngay_tra, SL_muon, mathe)
VALUES
    (1, '2021-07-06', '2021-08-09', 2, 'The01'),
    (2, '2021-07-12', '2021-08-22', 3, 'The03'),
    (3, '2021-08-04', NULL,         1, 'The01'),
    (4, '2021-08-09', NULL,         1, 'The02'),
    (5, '2021-08-22', '2022-08-22', 4, 'The03'),
    (6, '2021-12-22', '2021-12-29', 2, 'The05');

SELECT * FROM dbo.the_thu_vien ORDER BY Mathe;
SELECT * FROM dbo.phieu_muon_sach ORDER BY So_phieu;
GO

CREATE OR ALTER PROCEDURE dbo.sp_HienThiBanDocTheoSLMuon
    @SL_muon INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        tv.Mathe,
        tv.Ho_ten,
        pm.SL_muon
    FROM dbo.the_thu_vien AS tv
    INNER JOIN dbo.phieu_muon_sach AS pm
        ON tv.Mathe = pm.mathe
    WHERE pm.SL_muon > @SL_muon
    ORDER BY tv.Mathe, pm.SL_muon;
END;
GO

EXEC dbo.sp_HienThiBanDocTheoSLMuon @SL_muon = 2;
EXEC dbo.sp_HienThiBanDocTheoSLMuon @SL_muon = 1;
GO

CREATE OR ALTER FUNCTION dbo.fn_TongSLSachMuon
(
    @Mathe VARCHAR(5)
)
RETURNS INT
AS
BEGIN
    DECLARE @TongSL INT;

    SELECT @TongSL = ISNULL(SUM(SL_muon), 0)
    FROM dbo.phieu_muon_sach
    WHERE mathe = @Mathe;

    RETURN @TongSL;
END;
GO

SELECT
    Mathe,
    Ho_ten,
    dbo.fn_TongSLSachMuon(Mathe) AS TongSL_SachMuon
FROM dbo.the_thu_vien
ORDER BY Mathe;
GO

CREATE OR ALTER TRIGGER dbo.trg_KiemTraSLMuon
ON dbo.phieu_muon_sach
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM inserted WHERE SL_muon > 5)
    BEGIN
        ROLLBACK TRANSACTION;
        RAISERROR(N'Lỗi: Số lượng sách mượn (SL_muon) phải nhỏ hơn hoặc bằng 5!', 16, 1);
        RETURN;
    END;
END;
GO

SET DATEFORMAT ymd;
BEGIN TRY
    INSERT INTO dbo.phieu_muon_sach (So_phieu, Ngay_muon, Ngay_tra, SL_muon, mathe)
    VALUES (7, '2023-06-01', NULL, 6, 'The04');
END TRY
BEGIN CATCH
    SELECT ERROR_MESSAGE() AS ThongBaoLoi;
END CATCH;
GO

SET DATEFORMAT ymd;
INSERT INTO dbo.phieu_muon_sach (So_phieu, Ngay_muon, Ngay_tra, SL_muon, mathe)
VALUES (7, '2023-06-01', NULL, 4, 'The04');

SELECT * FROM dbo.phieu_muon_sach ORDER BY So_phieu;
GO

CREATE OR ALTER VIEW dbo.BanDocChuaTra
AS
    SELECT
        So_phieu,
        Ngay_muon,
        Ngay_tra,
        SL_muon,
        mathe
    FROM dbo.phieu_muon_sach
    WHERE Ngay_tra IS NULL;
GO

SELECT * FROM dbo.BanDocChuaTra ORDER BY So_phieu;

SET DATEFORMAT ymd;
UPDATE dbo.BanDocChuaTra
SET Ngay_tra = '2023-06-03'
WHERE mathe = 'The02'
  AND Ngay_tra IS NULL;

SELECT * FROM dbo.BanDocChuaTra ORDER BY So_phieu;
SELECT * FROM dbo.phieu_muon_sach WHERE mathe = 'The02';
GO
