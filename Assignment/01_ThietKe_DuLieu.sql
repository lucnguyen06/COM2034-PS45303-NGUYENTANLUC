/*==============================================================================
  COM2034 - Quản trị Cơ sở dữ liệu với SQL Server
  Assignment - Yêu cầu Y1 & Y2: Thiết kế CSDL, ràng buộc, chỉ mục và dữ liệu mẫu
  Sinh viên : Nguyễn Tấn Lực
  MSSV      : PS45303
  Tài khoản : LucNTPS45303
  CSDL      : QLNHATRO_LucNTPS45303
==============================================================================*/

USE master;
GO

IF DB_ID(N'QLNHATRO_LucNTPS45303') IS NULL
BEGIN
    CREATE DATABASE [QLNHATRO_LucNTPS45303];
END;
GO

USE [QLNHATRO_LucNTPS45303];
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRY
    BEGIN TRANSACTION;

    /*--------------------------------------------------------------------------
      1. Bảng LOAINHA: Lưu các loại hình nhà trọ cho thuê
    --------------------------------------------------------------------------*/
    IF OBJECT_ID(N'dbo.LOAINHA', N'U') IS NULL
    BEGIN
        CREATE TABLE dbo.LOAINHA
        (
            MaLoai  tinyint      IDENTITY(1, 1) NOT NULL CONSTRAINT PK_LOAINHA PRIMARY KEY,
            TenLoai nvarchar(50) NOT NULL CONSTRAINT UQ_LOAINHA_Ten UNIQUE,
            CONSTRAINT CK_LOAINHA_Ten CHECK (LEN(LTRIM(RTRIM(TenLoai))) > 0)
        );
    END;

    /*--------------------------------------------------------------------------
      2. Bảng NGUOIDUNG: Lưu thông tin thành viên đăng tin và đánh giá
    --------------------------------------------------------------------------*/
    IF OBJECT_ID(N'dbo.NGUOIDUNG', N'U') IS NULL
    BEGIN
        CREATE TABLE dbo.NGUOIDUNG
        (
            MaND      int          IDENTITY(1, 1) NOT NULL CONSTRAINT PK_NGUOIDUNG PRIMARY KEY,
            HoTen     nvarchar(60) NOT NULL,
            GioiTinh  nchar(1)     NOT NULL, -- 'M': Nam, 'F': Nữ
            DienThoai varchar(15)  NOT NULL,
            SoNha     nvarchar(15) NOT NULL,
            Duong     nvarchar(80) NOT NULL,
            Phuong    nvarchar(50) NOT NULL,
            Quan      nvarchar(40) NOT NULL,
            Email     varchar(120) NOT NULL CONSTRAINT UQ_NGUOIDUNG_Email UNIQUE,
            CONSTRAINT CK_NGUOIDUNG_HoTen CHECK (LEN(LTRIM(RTRIM(HoTen))) > 0),
            CONSTRAINT CK_NGUOIDUNG_GioiTinh CHECK (
                GioiTinh COLLATE Latin1_General_BIN2 IN (N'M', N'F')
            ),
            CONSTRAINT CK_NGUOIDUNG_DienThoai CHECK (
                LEN(DienThoai) BETWEEN 10 AND 15
                AND DATALENGTH(DienThoai) = LEN(DienThoai)
                AND DienThoai COLLATE Latin1_General_BIN2 NOT LIKE '%[^0-9]%'
            ),
            CONSTRAINT CK_NGUOIDUNG_DiaChi CHECK (
                LEN(LTRIM(RTRIM(SoNha))) > 0
                AND LEN(LTRIM(RTRIM(Duong))) > 0
                AND LEN(LTRIM(RTRIM(Phuong))) > 0
                AND LEN(LTRIM(RTRIM(Quan))) > 0
            ),
            CONSTRAINT CK_NGUOIDUNG_Email CHECK (
                Email LIKE '%_@_%._%'
                AND Email NOT LIKE '% %'
                AND Email NOT LIKE '%@%@%'
            )
        );
    END;

    /*--------------------------------------------------------------------------
      3. Bảng NHATRO: Lưu tin cho thuê nhà trọ tại nội thành Hà Nội
    --------------------------------------------------------------------------*/
    IF OBJECT_ID(N'dbo.NHATRO', N'U') IS NULL
    BEGIN
        CREATE TABLE dbo.NHATRO
        (
            MaNhaTro int           IDENTITY(1, 1) NOT NULL CONSTRAINT PK_NHATRO PRIMARY KEY,
            MaLoai   tinyint       NOT NULL CONSTRAINT FK_NHATRO_LOAINHA REFERENCES dbo.LOAINHA(MaLoai),
            DienTich decimal(6, 2) NOT NULL,
            Gia      int           NOT NULL,
            SoNha    nvarchar(15)  NOT NULL,
            Duong    nvarchar(80)  NOT NULL,
            Phuong   nvarchar(50)  NOT NULL,
            Quan     nvarchar(40)  NOT NULL,
            MoTa     nvarchar(500) NOT NULL,
            NgayDang date          NOT NULL CONSTRAINT DF_NHATRO_NgayDang DEFAULT (CONVERT(date, GETDATE())),
            MaLienHe int           NOT NULL CONSTRAINT FK_NHATRO_NGUOIDUNG REFERENCES dbo.NGUOIDUNG(MaND),
            CONSTRAINT CK_NHATRO_DienTich CHECK (DienTich > 0),
            CONSTRAINT CK_NHATRO_Gia      CHECK (Gia > 0),
            CONSTRAINT CK_NHATRO_DiaChi   CHECK (
                LEN(LTRIM(RTRIM(SoNha))) > 0
                AND LEN(LTRIM(RTRIM(Duong))) > 0
                AND LEN(LTRIM(RTRIM(Phuong))) > 0
                AND LEN(LTRIM(RTRIM(Quan))) > 0
            ),
            CONSTRAINT CK_NHATRO_MoTa     CHECK (LEN(LTRIM(RTRIM(MoTa))) > 0)
        );
    END;

    /*--------------------------------------------------------------------------
      4. Bảng DANHGIA: Lưu lượt LIKE / DISLIKE và bình luận của thành viên
    --------------------------------------------------------------------------*/
    IF OBJECT_ID(N'dbo.DANHGIA', N'U') IS NULL
    BEGIN
        CREATE TABLE dbo.DANHGIA
        (
            MaNhaTro  int           NOT NULL CONSTRAINT FK_DANHGIA_NHATRO REFERENCES dbo.NHATRO(MaNhaTro),
            MaND      int           NOT NULL CONSTRAINT FK_DANHGIA_NGUOIDUNG REFERENCES dbo.NGUOIDUNG(MaND),
            TrangThai varchar(7)    NOT NULL,
            NoiDung   nvarchar(500) NULL,
            CONSTRAINT PK_DANHGIA PRIMARY KEY (MaNhaTro, MaND),
            CONSTRAINT CK_DANHGIA_TrangThai CHECK (
                TrangThai COLLATE Latin1_General_BIN2 IN ('LIKE', 'DISLIKE')
                AND DATALENGTH(TrangThai) = LEN(TrangThai)
            ),
            CONSTRAINT CK_DANHGIA_NoiDung CHECK (
                NoiDung IS NULL OR LEN(LTRIM(RTRIM(NoiDung))) > 0
            )
        );
    END;

    /*--------------------------------------------------------------------------
      5. Chỉ mục (Non-clustered Indexes) tối ưu tìm kiếm, xóa và tổng hợp
    --------------------------------------------------------------------------*/
    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.NHATRO') AND name = N'IX_NHATRO_Quan_Loai_Ngay')
        EXEC sys.sp_executesql N'CREATE INDEX IX_NHATRO_Quan_Loai_Ngay ON dbo.NHATRO(Quan, MaLoai, NgayDang) INCLUDE (DienTich, Gia);';

    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.NHATRO') AND name = N'IX_NHATRO_NgayDang')
        EXEC sys.sp_executesql N'CREATE INDEX IX_NHATRO_NgayDang ON dbo.NHATRO(NgayDang);';

    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.NHATRO') AND name = N'IX_NHATRO_MaLoai')
        EXEC sys.sp_executesql N'CREATE INDEX IX_NHATRO_MaLoai ON dbo.NHATRO(MaLoai);';

    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.NHATRO') AND name = N'IX_NHATRO_MaLienHe')
        EXEC sys.sp_executesql N'CREATE INDEX IX_NHATRO_MaLienHe ON dbo.NHATRO(MaLienHe);';

    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.DANHGIA') AND name = N'IX_DANHGIA_TrangThai_NhaTro')
        EXEC sys.sp_executesql N'CREATE INDEX IX_DANHGIA_TrangThai_NhaTro ON dbo.DANHGIA(TrangThai, MaNhaTro);';

    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.DANHGIA') AND name = N'IX_DANHGIA_MaND')
        EXEC sys.sp_executesql N'CREATE INDEX IX_DANHGIA_MaND ON dbo.DANHGIA(MaND);';

    /*--------------------------------------------------------------------------
      6. Bộ dữ liệu mẫu (Y2): LOAINHA >= 3, các bảng còn lại >= 10 bản ghi
    --------------------------------------------------------------------------*/
    IF NOT EXISTS (SELECT 1 FROM dbo.LOAINHA)
       AND NOT EXISTS (SELECT 1 FROM dbo.NGUOIDUNG)
       AND NOT EXISTS (SELECT 1 FROM dbo.NHATRO)
       AND NOT EXISTS (SELECT 1 FROM dbo.DANHGIA)
    BEGIN
        -- 6.1 LOAINHA (4 bản ghi)
        SET IDENTITY_INSERT dbo.LOAINHA ON;
        INSERT INTO dbo.LOAINHA (MaLoai, TenLoai)
        VALUES
            (1, N'Phòng trọ khép kín'),
            (2, N'Căn hộ chung cư'),
            (3, N'Nhà riêng'),
            (4, N'Chung cư mini');
        SET IDENTITY_INSERT dbo.LOAINHA OFF;

        -- 6.2 NGUOIDUNG (12 bản ghi)
        SET IDENTITY_INSERT dbo.NGUOIDUNG ON;
        INSERT INTO dbo.NGUOIDUNG (MaND, HoTen, GioiTinh, DienThoai, SoNha, Duong, Phuong, Quan, Email)
        VALUES
            (1,  N'Nguyễn Văn Thắng', N'M', '0912345601', N'12',  N'Trần Duy Hưng',   N'Trung Hòa',     N'Cầu Giấy',     'thang.nv@gmail.com'),
            (2,  N'Trần Thị Lan',     N'F', '0912345602', N'35',  N'Nguyễn Trãi',     N'Thượng Đình',   N'Thanh Xuân',   'lan.tt@gmail.com'),
            (3,  N'Lê Quang Minh',    N'M', '0912345603', N'18',  N'Chùa Láng',       N'Láng Thượng',   N'Đống Đa',      'minh.lq@gmail.com'),
            (4,  N'Phạm Thu Hương',   N'F', '0912345604', N'23',  N'Bạch Mai',        N'Bạch Mai',      N'Hai Bà Trưng', 'huong.pt@gmail.com'),
            (5,  N'Hoàng Hải Nam',    N'M', '0912345605', N'50',  N'Đội Cấn',         N'Đội Cấn',       N'Ba Đình',      'nam.hh@gmail.com'),
            (6,  N'Vũ Ngọc Hà',       N'F', '0912345606', N'31',  N'Xuân La',         N'Xuân La',       N'Tây Hồ',       'ha.vn@gmail.com'),
            (7,  N'Đỗ Tuấn Phong',    N'M', '0912345607', N'19',  N'Nguyễn Văn Cừ',   N'Bồ Đề',         N'Long Biên',    'phong.dt@gmail.com'),
            (8,  N'Bùi Thùy Trang',   N'F', '0912345608', N'64',  N'Trần Phú',        N'Văn Quán',      N'Hà Đông',      'trang.bt@gmail.com'),
            (9,  N'Ngô Minh Đức',     N'M', '0912345609', N'27',  N'Phạm Hùng',       N'Mỹ Đình 2',     N'Nam Từ Liêm',  'duc.nm@gmail.com'),
            (10, N'Đặng Tuyết Mai',   N'F', '0912345610', N'11',  N'Hoàng Quốc Việt', N'Nghĩa Đô',      N'Cầu Giấy',     'mai.dt@gmail.com'),
            (11, N'Trịnh Quốc Bảo',   N'M', '0987654311', N'88',  N'Giải Phóng',      N'Giáp Bát',      N'Hoàng Mai',    'bao.tq@gmail.com'),
            (12, N'Phan Khánh Linh',  N'F', '0987654312', N'102', N'Láng Hạ',         N'Láng Hạ',       N'Đống Đa',      'linh.pk@gmail.com');
        SET IDENTITY_INSERT dbo.NGUOIDUNG OFF;

        -- 6.3 NHATRO (12 bản ghi)
        SET IDENTITY_INSERT dbo.NHATRO ON;
        INSERT INTO dbo.NHATRO (MaNhaTro, MaLoai, DienTich, Gia, SoNha, Duong, Phuong, Quan, MoTa, NgayDang, MaLienHe)
        VALUES
            (1,  1, 30.50, 1700000, N'8A',  N'Duy Tân',         N'Dịch Vọng Hậu', N'Cầu Giấy',     N'Phòng mới sạch sẽ, có gác lửng, chỗ để xe miễn phí, gần ĐH Quốc Gia.',       '20261001', 1),
            (2,  2, 55.00, 6500000, N'22',  N'Nguyễn Trãi',     N'Thượng Đình',   N'Thanh Xuân',   N'Căn hộ hai phòng ngủ, nội thất cơ bản, gần ga tàu điện trên cao.',           '20261003', 2),
            (3,  1, 22.25, 2400000, N'48',  N'Chùa Láng',       N'Láng Thượng',   N'Đống Đa',      N'Phòng khép kín có cửa sổ thoáng, gần ĐH Ngoại Thương.',                      '20261005', 3),
            (4,  3, 68.00, 8500000, N'16',  N'Bạch Mai',        N'Bạch Mai',      N'Hai Bà Trưng', N'Nhà riêng hai tầng, ngõ rộng yên tĩnh, phù hợp nhóm sinh viên.',             '20261007', 4),
            (5,  1, 18.00, 2000000, N'45',  N'Đội Cấn',         N'Đội Cấn',       N'Ba Đình',      N'Phòng trọ gọn gàng cho 1-2 người ở, giờ giấc tự do.',                        '20261009', 5),
            (6,  2, 64.00, 7900000, N'60',  N'Xuân La',         N'Xuân La',       N'Tây Hồ',       N'Căn hộ có ban công view thoáng, bảo vệ 24/7 và thang máy.',                  '20261011', 6),
            (7,  1, 26.75, 2300000, N'13',  N'Nguyễn Văn Cừ',   N'Bồ Đề',         N'Long Biên',    N'Phòng khép kín có kệ bếp, bình nóng lạnh và vệ sinh riêng.',                 '20261013', 7),
            (8,  3, 80.00, 9200000, N'75',  N'Trần Phú',        N'Văn Quán',      N'Hà Đông',      N'Nhà riêng ba phòng ngủ, có sân để xe rộng, gần các trường ĐH.',              '20261015', 8),
            (9,  2, 48.50, 5700000, N'32',  N'Phạm Hùng',       N'Mỹ Đình 2',     N'Nam Từ Liêm',  N'Căn hộ một phòng ngủ, đầy đủ điều hòa, máy giặt, tủ lạnh.',                  '20261017', 9),
            (10, 4, 28.00, 3200000, N'10',  N'Hoàng Quốc Việt', N'Nghĩa Đô',      N'Cầu Giấy',     N'Chung cư mini có thang máy, khóa vân tay, gần điểm xe buýt.',                '20261020', 10),
            (11, 4, 25.50, 2900000, N'88',  N'Giải Phóng',      N'Giáp Bát',      N'Hoàng Mai',    N'Chung cư mini thoáng mát, có điều hòa, nóng lạnh, gần Bách Khoa.',           '20261102', 11),
            (12, 1, 20.00, 2100000, N'102', N'Láng Hạ',         N'Láng Hạ',       N'Đống Đa',      N'Phòng trọ khép kín yên tĩnh, có tủ quần áo và internet tốc độ cao.',         '20261115', 12);
        SET IDENTITY_INSERT dbo.NHATRO OFF;

        -- 6.4 DANHGIA (22 bản ghi; MaNhaTro=1 có NoiDung NULL, MaNhaTro=3 có 3 DISLIKE, MaNhaTro=5 có 2 DISLIKE, MaNhaTro=12 chưa có đánh giá)
        INSERT INTO dbo.DANHGIA (MaNhaTro, MaND, TrangThai, NoiDung)
        VALUES
            (1,  2,  'LIKE',    N'Giá hợp lý, phòng sạch sẽ.'),
            (1,  3,  'LIKE',    N'Chỗ để xe rộng rãi, an ninh tốt.'),
            (1,  4,  'LIKE',    NULL),
            (1,  6,  'LIKE',    N'Chủ nhà thân thiện, gần trường.'),
            (1,  5,  'DISLIKE', N'Ngõ vào giờ cao điểm hơi hẹp.'),
            (2,  1,  'LIKE',    N'Đi bộ ra ga tàu điện rất thuận tiện.'),
            (2,  3,  'LIKE',    N'Phòng thoáng, nội thất đầy đủ.'),
            (2,  10, 'LIKE',    N'Khu dân cư văn minh, yên tĩnh.'),
            (3,  2,  'DISLIKE', N'Buổi tối hơi ồn vì gần mặt ngõ.'),
            (3,  4,  'DISLIKE', N'Cầu thang lên tầng khá hẹp.'),
            (3,  7,  'DISLIKE', N'Phí gửi xe hơi cao.'),
            (3,  5,  'LIKE',    N'Cửa sổ đón nắng buổi sáng đẹp.'),
            (4,  5,  'LIKE',    N'Khu phố yên tĩnh, nhà rộng.'),
            (4,  11, 'LIKE',    N'Phù hợp ở ghép tiết kiệm chi phí.'),
            (5,  6,  'DISLIKE', N'Phòng hơi nhỏ so với giá.'),
            (5,  8,  'DISLIKE', N'Thiếu chỗ phơi đồ.'),
            (6,  7,  'LIKE',    N'Ban công thoáng mát, thang máy êm.'),
            (6,  12, 'LIKE',    N'Bảo vệ trực 24/7 rất an tâm.'),
            (7,  8,  'LIKE',    N'Khu bếp riêng sạch sẽ, dễ nấu ăn.'),
            (8,  9,  'LIKE',    N'Sân rộng để được nhiều xe.'),
            (9,  10, 'DISLIKE', N'Đường Phạm Hùng giờ tan tầm hay ùn tắc.'),
            (10, 1,  'LIKE',    N'Khóa vân tay an toàn, gần bến buýt.');
    END;

    COMMIT TRANSACTION;
    PRINT N'Khởi tạo CSDL QLNHATRO_LucNTPS45303 và dữ liệu mẫu thành công.';
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO
