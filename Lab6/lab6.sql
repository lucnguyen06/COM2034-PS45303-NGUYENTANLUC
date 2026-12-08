
USE QLNHATRO_ps45512;
GO

-- Xoa trigger neu da ton tai
IF OBJECT_ID('trg_KiemTraNhaTro', 'TR') IS NOT NULL
    DROP TRIGGER trg_KiemTraNhaTro;
GO

-- Tao trigger kiem tra gia phong va dien tich
CREATE TRIGGER trg_KiemTraNhaTro
ON NHATRO
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Kiem tra gia phong phai >= 1.000.000
    IF EXISTS (
        SELECT 1
        FROM inserted
        WHERE GiaPhong < 1000000
    )
    BEGIN
        ROLLBACK TRANSACTION;
        RAISERROR(N'Giá phòng phải lớn hơn hoặc bằng 1.000.000 đồng!', 16, 1);
        RETURN;
    END;

    -- Kiem tra dien tich phai > 6
    IF EXISTS (
        SELECT 1
        FROM inserted
        WHERE DienTich <= 6
    )
    BEGIN
        ROLLBACK TRANSACTION;
        RAISERROR(N'Diện tích phải lớn hơn 6m2!', 16, 1);
        RETURN;
    END;
END;
GO


IF COL_LENGTH('dbo.NHATRO', N'Dịch vụ') is NULL
BEGIN
    ALTER TABLE dbo.NHATRO
    ADD [Dịch vụ] AS
    (
        CASE
            WHEN DienTich > 60 AND GiaPhong > 6000000
                THEN 200000
            ELSE 0
        END
    ) PERSISTED;
END;
GO

select * from NHATRO

INSERT INTO NHATRO
(MaLoaiNha, DienTich, GiaPhong, SoNha, TenDuong,
 Phuong, Quan, MoTa, NgayDang, MaNguoiLienHe)
VALUES
(1, 20, 500000, N'1', N'Nguyễn Trãi',
 N'Phường 2', N'Quận 5', N'Test giá', GETDATE(), 1);

 INSERT INTO NHATRO
(MaLoaiNha, DienTich, GiaPhong, SoNha, TenDuong,
 Phuong, Quan, MoTa, NgayDang, MaNguoiLienHe)
VALUES
(1, 5, 2000000, N'2', N'Nguyễn Trãi',
 N'Phường 2', N'Quận 5', N'Test diện tích', GETDATE(), 1);

 INSERT INTO NHATRO
(MaLoaiNha, DienTich, GiaPhong, SoNha, TenDuong,
 Phuong, Quan, MoTa, NgayDang, MaNguoiLienHe)
VALUES
(1, 20, 2000000, N'3', N'Nguyễn Trãi',
 N'Phường 2', N'Quận 5', N'Test thành công', GETDATE(), 1);