/*
================================================================================
  MÔN HỌC  : COM2034 — Quản trị Cơ sở dữ liệu với SQL Server
  SINH VIÊN: Nguyễn Tấn Lực · MSSV: PS45303 · Login: LucNTPS45303
  TỆP      : 01_ThietKe_DuLieu.sql (Y1 & Y2 — Thiết kế CSDL mở rộng & Dữ liệu mẫu)
  CSDL     : QLNHATRO_LucNTPS45303 trên .\SQLEXPRESS
  MÔ TẢ    :
    - Tạo mới sạch hoàn toàn CSDL QLNHATRO_LucNTPS45303 (xóa bản cũ nếu tồn tại).
    - Xây dựng 8 bảng chuẩn 3NF gồm 4 bảng cốt lõi (LOAINHA, NGUOIDUNG, NHATRO,
      DANHGIA) và 4 bảng mở rộng đạt tiêu chí cộng điểm (TIENICH, NHATRO_TIENICH,
      HINHANH_NHATRO, LICHHEN_XEMPHONG) với 9 khóa ngoại và ràng buộc CHECK/UQ/DF.
    - Tạo 12 chỉ mục (11 non-clustered index + 1 filtered unique index) tối ưu
      cho truy vấn tìm kiếm, lọc theo ngày/trạng thái và tổng hợp đánh giá.
    - Nạp bộ dữ liệu mẫu thực tế tại Hà Nội (4, 12, 12, 22, 12, 30, 18, 12 dòng).
================================================================================
*/

USE master;
GO

-- ============================================================================
-- PHẦN 1: TẠO MỚI SẠCH CSDL QLNHATRO_LucNTPS45303 (Y1.1)
-- ============================================================================
IF DB_ID(N'QLNHATRO_LucNTPS45303') IS NOT NULL
BEGIN
    ALTER DATABASE [QLNHATRO_LucNTPS45303] SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE [QLNHATRO_LucNTPS45303];
END;
GO

CREATE DATABASE [QLNHATRO_LucNTPS45303];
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

    -- ========================================================================
    -- PHẦN 2: TẠO CẤU TRÚC 8 BẢNG QUAN HỆ & RÀNG BUỘC TOÀN VẸN (Y1.2 & MỞ RỘNG)
    -- ========================================================================

    -- 2.1. Bảng LOAINHA: Danh mục loại hình nhà trọ cho thuê
    IF OBJECT_ID(N'dbo.LOAINHA', N'U') IS NULL
    BEGIN
        CREATE TABLE dbo.LOAINHA
        (
            MaLoai  tinyint       IDENTITY(1, 1) NOT NULL CONSTRAINT PK_LOAINHA PRIMARY KEY,
            TenLoai nvarchar(50)  NOT NULL CONSTRAINT UQ_LOAINHA_Ten UNIQUE,
            MoTa    nvarchar(200) NULL,
            CONSTRAINT CK_LOAINHA_Ten  CHECK (LEN(LTRIM(RTRIM(TenLoai))) > 0),
            CONSTRAINT CK_LOAINHA_MoTa CHECK (MoTa IS NULL OR LEN(LTRIM(RTRIM(MoTa))) > 0)
        );
    END;

    -- 2.2. Bảng NGUOIDUNG: Thành viên đăng tin, đánh giá và đặt lịch xem phòng
    IF OBJECT_ID(N'dbo.NGUOIDUNG', N'U') IS NULL
    BEGIN
        CREATE TABLE dbo.NGUOIDUNG
        (
            MaND        int          IDENTITY(1, 1) NOT NULL CONSTRAINT PK_NGUOIDUNG PRIMARY KEY,
            HoTen       nvarchar(60) NOT NULL,
            GioiTinh    nchar(1)     NOT NULL,
            DienThoai   varchar(15)  NOT NULL CONSTRAINT UQ_NGUOIDUNG_DienThoai UNIQUE,
            SoNha       nvarchar(15) NOT NULL,
            Duong       nvarchar(80) NOT NULL,
            Phuong      nvarchar(50) NOT NULL,
            Quan        nvarchar(40) NOT NULL,
            Email       varchar(120) NOT NULL CONSTRAINT UQ_NGUOIDUNG_Email UNIQUE,
            NgayDangKy  date         NOT NULL CONSTRAINT DF_NGUOIDUNG_NgayDangKy DEFAULT (CONVERT(date, GETDATE())),
            TrangThaiTK varchar(10)  NOT NULL CONSTRAINT DF_NGUOIDUNG_TrangThaiTK DEFAULT ('ACTIVE'),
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
            ),
            CONSTRAINT CK_NGUOIDUNG_NgayDangKy CHECK (NgayDangKy >= '2020-01-01'),
            CONSTRAINT CK_NGUOIDUNG_TrangThaiTK CHECK (
                TrangThaiTK COLLATE Latin1_General_BIN2 IN ('ACTIVE', 'LOCKED')
                AND DATALENGTH(TrangThaiTK) = LEN(TrangThaiTK)
            )
        );
    END;

    -- 2.3. Bảng NHATRO: Thông tin chi tiết phòng trọ cho thuê
    IF OBJECT_ID(N'dbo.NHATRO', N'U') IS NULL
    BEGIN
        CREATE TABLE dbo.NHATRO
        (
            MaNhaTro     int           IDENTITY(1, 1) NOT NULL CONSTRAINT PK_NHATRO PRIMARY KEY,
            MaLoai       tinyint       NOT NULL CONSTRAINT FK_NHATRO_LOAINHA REFERENCES dbo.LOAINHA(MaLoai),
            DienTich     decimal(6, 2) NOT NULL,
            Gia          int           NOT NULL,
            TienCoc      int           NULL,
            SoNguoiToiDa tinyint       NOT NULL CONSTRAINT DF_NHATRO_SoNguoiToiDa DEFAULT (2),
            SoNha        nvarchar(15)  NOT NULL,
            Duong        nvarchar(80)  NOT NULL,
            Phuong       nvarchar(50)  NOT NULL,
            Quan         nvarchar(40)  NOT NULL,
            MoTa         nvarchar(500) NOT NULL,
            NgayDang     date          NOT NULL CONSTRAINT DF_NHATRO_NgayDang DEFAULT (CONVERT(date, GETDATE())),
            TrangThaiTin varchar(12)   NOT NULL CONSTRAINT DF_NHATRO_TrangThaiTin DEFAULT ('CON_PHONG'),
            LuotXem      int           NOT NULL CONSTRAINT DF_NHATRO_LuotXem DEFAULT (0),
            MaLienHe     int           NOT NULL CONSTRAINT FK_NHATRO_NGUOIDUNG REFERENCES dbo.NGUOIDUNG(MaND),
            CONSTRAINT CK_NHATRO_DienTich     CHECK (DienTich > 0),
            CONSTRAINT CK_NHATRO_Gia          CHECK (Gia > 0),
            CONSTRAINT CK_NHATRO_TienCoc      CHECK (TienCoc IS NULL OR TienCoc >= 0),
            CONSTRAINT CK_NHATRO_SoNguoiToiDa CHECK (SoNguoiToiDa BETWEEN 1 AND 20),
            CONSTRAINT CK_NHATRO_DiaChi       CHECK (
                LEN(LTRIM(RTRIM(SoNha))) > 0
                AND LEN(LTRIM(RTRIM(Duong))) > 0
                AND LEN(LTRIM(RTRIM(Phuong))) > 0
                AND LEN(LTRIM(RTRIM(Quan))) > 0
            ),
            CONSTRAINT CK_NHATRO_MoTa         CHECK (LEN(LTRIM(RTRIM(MoTa))) > 0),
            CONSTRAINT CK_NHATRO_NgayDang     CHECK (NgayDang >= '2020-01-01'),
            CONSTRAINT CK_NHATRO_TrangThaiTin CHECK (
                TrangThaiTin COLLATE Latin1_General_BIN2 IN ('CON_PHONG', 'DA_THUE', 'AN_TIN')
                AND DATALENGTH(TrangThaiTin) = LEN(TrangThaiTin)
            ),
            CONSTRAINT CK_NHATRO_LuotXem      CHECK (LuotXem >= 0)
        );
    END;

    -- 2.4. Bảng DANHGIA: Đánh giá LIKE/DISLIKE của thành viên đối với nhà trọ (N-N)
    IF OBJECT_ID(N'dbo.DANHGIA', N'U') IS NULL
    BEGIN
        CREATE TABLE dbo.DANHGIA
        (
            MaNhaTro    int           NOT NULL CONSTRAINT FK_DANHGIA_NHATRO REFERENCES dbo.NHATRO(MaNhaTro),
            MaND        int           NOT NULL CONSTRAINT FK_DANHGIA_NGUOIDUNG REFERENCES dbo.NGUOIDUNG(MaND),
            TrangThai   varchar(7)    NOT NULL,
            NoiDung     nvarchar(500) NULL,
            NgayDanhGia datetime2(0)  NOT NULL CONSTRAINT DF_DANHGIA_NgayDanhGia DEFAULT (SYSDATETIME()),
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

    -- 2.5. Bảng TIENICH (Mở rộng 1): Danh mục tiện ích phòng trọ chuẩn hóa
    IF OBJECT_ID(N'dbo.TIENICH', N'U') IS NULL
    BEGIN
        CREATE TABLE dbo.TIENICH
        (
            MaTienIch   tinyint      IDENTITY(1, 1) NOT NULL CONSTRAINT PK_TIENICH PRIMARY KEY,
            TenTienIch  nvarchar(60) NOT NULL CONSTRAINT UQ_TIENICH_Ten UNIQUE,
            NhomTienIch nvarchar(30) NOT NULL,
            CONSTRAINT CK_TIENICH_Ten  CHECK (LEN(LTRIM(RTRIM(TenTienIch))) > 0),
            CONSTRAINT CK_TIENICH_Nhom CHECK (LEN(LTRIM(RTRIM(NhomTienIch))) > 0)
        );
    END;

    -- 2.6. Bảng NHATRO_TIENICH (Mở rộng 2): Bảng kết hợp N-N giữa nhà trọ và tiện ích
    IF OBJECT_ID(N'dbo.NHATRO_TIENICH', N'U') IS NULL
    BEGIN
        CREATE TABLE dbo.NHATRO_TIENICH
        (
            MaNhaTro  int           NOT NULL CONSTRAINT FK_NHATRO_TIENICH_NHATRO REFERENCES dbo.NHATRO(MaNhaTro),
            MaTienIch tinyint       NOT NULL CONSTRAINT FK_NHATRO_TIENICH_TIENICH REFERENCES dbo.TIENICH(MaTienIch),
            GhiChu    nvarchar(120) NULL,
            CONSTRAINT PK_NHATRO_TIENICH PRIMARY KEY (MaNhaTro, MaTienIch),
            CONSTRAINT CK_NHATRO_TIENICH_GhiChu CHECK (GhiChu IS NULL OR LEN(LTRIM(RTRIM(GhiChu))) > 0)
        );
    END;

    -- 2.7. Bảng HINHANH_NHATRO (Mở rộng 3): Thư viện ảnh phòng trọ (mỗi tin tối đa 1 ảnh bìa)
    IF OBJECT_ID(N'dbo.HINHANH_NHATRO', N'U') IS NULL
    BEGIN
        CREATE TABLE dbo.HINHANH_NHATRO
        (
            MaHinhAnh   int           IDENTITY(1, 1) NOT NULL CONSTRAINT PK_HINHANH_NHATRO PRIMARY KEY,
            MaNhaTro    int           NOT NULL CONSTRAINT FK_HINHANH_NHATRO REFERENCES dbo.NHATRO(MaNhaTro),
            DuongDanAnh varchar(255)  NOT NULL,
            LaAnhBia    bit           NOT NULL CONSTRAINT DF_HINHANH_LaAnhBia DEFAULT (0),
            ThuTu       tinyint       NOT NULL CONSTRAINT DF_HINHANH_ThuTu DEFAULT (1),
            MoTaAnh     nvarchar(150) NULL,
            CONSTRAINT CK_HINHANH_ThuTu CHECK (ThuTu >= 1),
            CONSTRAINT UQ_HINHANH_MaNhaTro_ThuTu UNIQUE (MaNhaTro, ThuTu),
            CONSTRAINT CK_HINHANH_DuongDan CHECK (
                LEN(LTRIM(RTRIM(DuongDanAnh))) > 0
                AND DuongDanAnh NOT LIKE '% %'
            ),
            CONSTRAINT CK_HINHANH_MoTa CHECK (MoTaAnh IS NULL OR LEN(LTRIM(RTRIM(MoTaAnh))) > 0)
        );
    END;

    -- 2.8. Bảng LICHHEN_XEMPHONG (Mở rộng 4): Quản lý lịch hẹn xem phòng thực tế
    IF OBJECT_ID(N'dbo.LICHHEN_XEMPHONG', N'U') IS NULL
    BEGIN
        CREATE TABLE dbo.LICHHEN_XEMPHONG
        (
            MaLichHen    int           IDENTITY(1, 1) NOT NULL CONSTRAINT PK_LICHHEN_XEMPHONG PRIMARY KEY,
            MaNhaTro     int           NOT NULL CONSTRAINT FK_LICHHEN_NHATRO REFERENCES dbo.NHATRO(MaNhaTro),
            MaNguoiHen   int           NOT NULL CONSTRAINT FK_LICHHEN_NGUOIDUNG REFERENCES dbo.NGUOIDUNG(MaND),
            ThoiGianHen  datetime2(0)  NOT NULL,
            TrangThaiHen varchar(15)   NOT NULL CONSTRAINT DF_LICHHEN_TrangThai DEFAULT ('CHO_XAC_NHAN'),
            GhiChu       nvarchar(250) NULL,
            CONSTRAINT CK_LICHHEN_ThoiGian CHECK (ThoiGianHen >= '2026-01-01'),
            CONSTRAINT CK_LICHHEN_TrangThai CHECK (
                TrangThaiHen COLLATE Latin1_General_BIN2 IN ('CHO_XAC_NHAN', 'DA_XAC_NHAN', 'DA_XEM', 'DA_HUY')
                AND DATALENGTH(TrangThaiHen) = LEN(TrangThaiHen)
            ),
            CONSTRAINT CK_LICHHEN_GhiChu CHECK (GhiChu IS NULL OR LEN(LTRIM(RTRIM(GhiChu))) > 0)
        );
    END;

    -- ========================================================================
    -- PHẦN 3: TẠO 12 CHỈ MỤC TỐI ƯU TRUY VẤN (NON-CLUSTERED & UNIQUE FILTERED)
    -- ========================================================================
    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.NHATRO') AND name = N'IX_NHATRO_Quan_Loai_Ngay')
        EXEC sys.sp_executesql N'CREATE INDEX IX_NHATRO_Quan_Loai_Ngay ON dbo.NHATRO(Quan, MaLoai, NgayDang) INCLUDE (DienTich, Gia, TrangThaiTin);';

    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.NHATRO') AND name = N'IX_NHATRO_NgayDang')
        EXEC sys.sp_executesql N'CREATE INDEX IX_NHATRO_NgayDang ON dbo.NHATRO(NgayDang);';

    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.NHATRO') AND name = N'IX_NHATRO_MaLoai')
        EXEC sys.sp_executesql N'CREATE INDEX IX_NHATRO_MaLoai ON dbo.NHATRO(MaLoai);';

    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.NHATRO') AND name = N'IX_NHATRO_MaLienHe')
        EXEC sys.sp_executesql N'CREATE INDEX IX_NHATRO_MaLienHe ON dbo.NHATRO(MaLienHe);';

    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.NHATRO') AND name = N'IX_NHATRO_TrangThaiTin')
        EXEC sys.sp_executesql N'CREATE INDEX IX_NHATRO_TrangThaiTin ON dbo.NHATRO(TrangThaiTin, NgayDang DESC);';

    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.DANHGIA') AND name = N'IX_DANHGIA_TrangThai_NhaTro')
        EXEC sys.sp_executesql N'CREATE INDEX IX_DANHGIA_TrangThai_NhaTro ON dbo.DANHGIA(TrangThai, MaNhaTro);';

    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.DANHGIA') AND name = N'IX_DANHGIA_MaND')
        EXEC sys.sp_executesql N'CREATE INDEX IX_DANHGIA_MaND ON dbo.DANHGIA(MaND);';

    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.NHATRO_TIENICH') AND name = N'IX_NHATRO_TIENICH_MaTienIch')
        EXEC sys.sp_executesql N'CREATE INDEX IX_NHATRO_TIENICH_MaTienIch ON dbo.NHATRO_TIENICH(MaTienIch, MaNhaTro);';

    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.HINHANH_NHATRO') AND name = N'IX_HINHANH_MaNhaTro')
        EXEC sys.sp_executesql N'CREATE INDEX IX_HINHANH_MaNhaTro ON dbo.HINHANH_NHATRO(MaNhaTro, ThuTu);';

    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.HINHANH_NHATRO') AND name = N'UX_HINHANH_AnhBia')
        EXEC sys.sp_executesql N'CREATE UNIQUE INDEX UX_HINHANH_AnhBia ON dbo.HINHANH_NHATRO(MaNhaTro) WHERE LaAnhBia = 1;';

    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.LICHHEN_XEMPHONG') AND name = N'IX_LICHHEN_MaNhaTro')
        EXEC sys.sp_executesql N'CREATE INDEX IX_LICHHEN_MaNhaTro ON dbo.LICHHEN_XEMPHONG(MaNhaTro, ThoiGianHen);';

    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.LICHHEN_XEMPHONG') AND name = N'IX_LICHHEN_MaNguoiHen')
        EXEC sys.sp_executesql N'CREATE INDEX IX_LICHHEN_MaNguoiHen ON dbo.LICHHEN_XEMPHONG(MaNguoiHen, ThoiGianHen);';

    -- ========================================================================
    -- PHẦN 4: NẠP DỮ LIỆU MẪU THỰC TẾ TẠI NỘI THÀNH HÀ NỘI (Y2)
    -- ========================================================================
    IF NOT EXISTS (SELECT 1 FROM dbo.LOAINHA)
       AND NOT EXISTS (SELECT 1 FROM dbo.NGUOIDUNG)
       AND NOT EXISTS (SELECT 1 FROM dbo.NHATRO)
       AND NOT EXISTS (SELECT 1 FROM dbo.DANHGIA)
    BEGIN
        -- 4.1. LOAINHA (4 bản ghi >= tối thiểu 3)
        SET IDENTITY_INSERT dbo.LOAINHA ON;
        INSERT INTO dbo.LOAINHA (MaLoai, TenLoai, MoTa)
        VALUES
            (1, N'Phòng trọ khép kín', N'Phòng độc lập có khu vệ sinh riêng bên trong, phù hợp sinh viên và người đi làm.'),
            (2, N'Căn hộ chung cư',    N'Căn hộ gia đình từ 1 đến 3 phòng ngủ tại các tòa chung cư thương mại hoặc tập thể.'),
            (3, N'Nhà riêng',          N'Nhà nguyên căn nhiều tầng trong ngõ hoặc mặt phố, phù hợp ở nhóm hoặc hộ gia đình.'),
            (4, N'Chung cư mini',      N'Tòa nhà nhiều tầng xây mới chuyên cho thuê, có thang máy và khóa vân tay.');
        SET IDENTITY_INSERT dbo.LOAINHA OFF;

        -- 4.2. NGUOIDUNG (12 bản ghi >= tối thiểu 10)
        SET IDENTITY_INSERT dbo.NGUOIDUNG ON;
        INSERT INTO dbo.NGUOIDUNG (MaND, HoTen, GioiTinh, DienThoai, SoNha, Duong, Phuong, Quan, Email, NgayDangKy, TrangThaiTK)
        VALUES
            (1,  N'Nguyễn Văn Thắng', N'M', '0912345601', N'12',  N'Trần Duy Hưng',   N'Trung Hòa',     N'Cầu Giấy',     'thang.nv@gmail.com', '20260801', 'ACTIVE'),
            (2,  N'Trần Thị Lan',     N'F', '0912345602', N'35',  N'Nguyễn Trãi',     N'Thượng Đình',   N'Thanh Xuân',   'lan.tt@gmail.com',   '20260804', 'ACTIVE'),
            (3,  N'Lê Quang Minh',    N'M', '0912345603', N'18',  N'Chùa Láng',       N'Láng Thượng',   N'Đống Đa',      'minh.lq@gmail.com',  '20260808', 'ACTIVE'),
            (4,  N'Phạm Thu Hương',   N'F', '0912345604', N'23',  N'Bạch Mai',        N'Bạch Mai',      N'Hai Bà Trưng', 'huong.pt@gmail.com', '20260812', 'ACTIVE'),
            (5,  N'Hoàng Hải Nam',    N'M', '0912345605', N'50',  N'Đội Cấn',         N'Đội Cấn',       N'Ba Đình',      'nam.hh@gmail.com',   '20260815', 'ACTIVE'),
            (6,  N'Vũ Ngọc Hà',       N'F', '0912345606', N'31',  N'Xuân La',         N'Xuân La',       N'Tây Hồ',       'ha.vn@gmail.com',    '20260820', 'ACTIVE'),
            (7,  N'Đỗ Tuấn Phong',    N'M', '0912345607', N'19',  N'Nguyễn Văn Cừ',   N'Bồ Đề',         N'Long Biên',    'phong.dt@gmail.com', '20260825', 'ACTIVE'),
            (8,  N'Bùi Thùy Trang',   N'F', '0912345608', N'64',  N'Trần Phú',        N'Văn Quán',      N'Hà Đông',      'trang.bt@gmail.com', '20260901', 'ACTIVE'),
            (9,  N'Ngô Minh Đức',     N'M', '0912345609', N'27',  N'Phạm Hùng',       N'Mỹ Đình 2',     N'Nam Từ Liêm',  'duc.nm@gmail.com',   '20260906', 'ACTIVE'),
            (10, N'Đặng Tuyết Mai',   N'F', '0912345610', N'11',  N'Hoàng Quốc Việt', N'Nghĩa Đô',      N'Cầu Giấy',     'mai.dt@gmail.com',   '20260910', 'ACTIVE'),
            (11, N'Trịnh Quốc Bảo',   N'M', '0987654311', N'88',  N'Giải Phóng',      N'Giáp Bát',      N'Hoàng Mai',    'bao.tq@gmail.com',   '20260915', 'ACTIVE'),
            (12, N'Phan Khánh Linh',  N'F', '0987654312', N'102', N'Láng Hạ',         N'Láng Hạ',       N'Đống Đa',      'linh.pk@gmail.com',  '20260920', 'ACTIVE');
        SET IDENTITY_INSERT dbo.NGUOIDUNG OFF;

        -- 4.3. NHATRO (12 bản ghi >= tối thiểu 10)
        SET IDENTITY_INSERT dbo.NHATRO ON;
        INSERT INTO dbo.NHATRO (MaNhaTro, MaLoai, DienTich, Gia, TienCoc, SoNguoiToiDa, SoNha, Duong, Phuong, Quan, MoTa, NgayDang, TrangThaiTin, LuotXem, MaLienHe)
        VALUES
            (1,  1, 30.50, 1700000, 1700000, 2, N'8A',  N'Duy Tân',         N'Dịch Vọng Hậu', N'Cầu Giấy',     N'Phòng mới sạch sẽ, có gác lửng, chỗ để xe miễn phí, gần ĐH Quốc Gia.',  '20261001', 'CON_PHONG', 142, 1),
            (2,  2, 55.00, 6500000, 6500000, 4, N'22',  N'Nguyễn Trãi',     N'Thượng Đình',   N'Thanh Xuân',   N'Căn hộ hai phòng ngủ, nội thất cơ bản, gần ga tàu điện trên cao.',      '20261003', 'CON_PHONG', 118, 2),
            (3,  1, 22.25, 2400000, 2400000, 2, N'48',  N'Chùa Láng',       N'Láng Thượng',   N'Đống Đa',      N'Phòng khép kín có cửa sổ thoáng, gần ĐH Ngoại Thương.',                 '20261005', 'CON_PHONG',  64, 3),
            (4,  3, 68.00, 8500000, 8500000, 6, N'16',  N'Bạch Mai',        N'Bạch Mai',      N'Hai Bà Trưng', N'Nhà riêng hai tầng, ngõ rộng yên tĩnh, phù hợp nhóm sinh viên.',        '20261007', 'CON_PHONG',  95, 4),
            (5,  1, 18.00, 2000000, 2000000, 1, N'45',  N'Đội Cấn',         N'Đội Cấn',       N'Ba Đình',      N'Phòng trọ gọn gàng cho 1-2 người ở, giờ giấc tự do.',                   '20261009', 'CON_PHONG',  53, 5),
            (6,  2, 64.00, 7900000, 7900000, 4, N'60',  N'Xuân La',         N'Xuân La',       N'Tây Hồ',       N'Căn hộ có ban công view thoáng, bảo vệ 24/7 và thang máy.',             '20261011', 'CON_PHONG', 107, 6),
            (7,  1, 26.75, 2300000, 2300000, 2, N'13',  N'Nguyễn Văn Cừ',   N'Bồ Đề',         N'Long Biên',    N'Phòng khép kín có kệ bếp, bình nóng lạnh và vệ sinh riêng.',            '20261013', 'CON_PHONG',  71, 7),
            (8,  3, 80.00, 9200000, 9200000, 6, N'75',  N'Trần Phú',        N'Văn Quán',      N'Hà Đông',      N'Nhà riêng ba phòng ngủ, có sân để xe rộng, gần các trường ĐH.',         '20261015', 'CON_PHONG',  89, 8),
            (9,  2, 48.50, 5700000, 5700000, 3, N'32',  N'Phạm Hùng',       N'Mỹ Đình 2',     N'Nam Từ Liêm',  N'Căn hộ một phòng ngủ, đầy đủ điều hòa, máy giặt, tủ lạnh.',             '20261017', 'CON_PHONG',  76, 9),
            (10, 4, 28.00, 3200000, 3200000, 2, N'10',  N'Hoàng Quốc Việt', N'Nghĩa Đô',      N'Cầu Giấy',     N'Chung cư mini có thang máy, khóa vân tay, gần điểm xe buýt.',           '20261020', 'CON_PHONG', 124, 10),
            (11, 4, 25.50, 2900000, 2900000, 2, N'88',  N'Giải Phóng',      N'Giáp Bát',      N'Hoàng Mai',    N'Chung cư mini thoáng mát, có điều hòa, nóng lạnh, gần Bách Khoa.',      '20261102', 'DA_THUE',    82, 11),
            (12, 1, 20.00, 2100000, 2100000, 2, N'102', N'Láng Hạ',         N'Láng Hạ',       N'Đống Đa',      N'Phòng trọ khép kín yên tĩnh, có tủ quần áo và internet tốc độ cao.',    '20261115', 'CON_PHONG',  45, 12);
        SET IDENTITY_INSERT dbo.NHATRO OFF;

        -- 4.4. DANHGIA (22 bản ghi; không có người tự đánh giá tin của mình;
        --      tin #1 có 4 LIKE + 1 DISLIKE + 1 NULL; tin #3 có 3 DISLIKE; tin #5 có 2 DISLIKE; tin #11, #12 có 0 đánh giá)
        INSERT INTO dbo.DANHGIA (MaNhaTro, MaND, TrangThai, NoiDung, NgayDanhGia)
        VALUES
            (1,  2,  'LIKE',    N'Giá hợp lý, phòng sạch sẽ.',            '2026-10-02 09:15:00'),
            (1,  3,  'LIKE',    N'Chỗ để xe rộng rãi, an ninh tốt.',      '2026-10-02 14:20:00'),
            (1,  4,  'LIKE',    NULL,                                     '2026-10-03 08:30:00'),
            (1,  6,  'LIKE',    N'Chủ nhà thân thiện, gần trường.',       '2026-10-04 19:05:00'),
            (1,  5,  'DISLIKE', N'Ngõ vào giờ cao điểm hơi hẹp.',         '2026-10-05 18:10:00'),
            (2,  1,  'LIKE',    N'Đi bộ ra ga tàu điện rất thuận tiện.',   '2026-10-04 10:00:00'),
            (2,  3,  'LIKE',    N'Phòng thoáng, nội thất đầy đủ.',        '2026-10-05 16:40:00'),
            (2,  10, 'LIKE',    N'Khu dân cư văn minh, yên tĩnh.',        '2026-10-06 11:25:00'),
            (3,  2,  'DISLIKE', N'Buổi tối hơi ồn vì gần mặt ngõ.',       '2026-10-06 20:15:00'),
            (3,  4,  'DISLIKE', N'Cầu thang lên tầng khá hẹp.',           '2026-10-07 09:45:00'),
            (3,  7,  'DISLIKE', N'Phí gửi xe hơi cao.',                   '2026-10-08 15:30:00'),
            (3,  5,  'LIKE',    N'Cửa sổ đón nắng buổi sáng đẹp.',        '2026-10-09 08:15:00'),
            (4,  5,  'LIKE',    N'Khu phố yên tĩnh, nhà rộng.',           '2026-10-08 17:00:00'),
            (4,  11, 'LIKE',    N'Phù hợp ở ghép tiết kiệm chi phí.',     '2026-10-09 19:20:00'),
            (5,  6,  'DISLIKE', N'Phòng hơi nhỏ so với giá.',             '2026-10-10 13:10:00'),
            (5,  8,  'DISLIKE', N'Thiếu chỗ phơi đồ.',                    '2026-10-11 16:50:00'),
            (6,  7,  'LIKE',    N'Ban công thoáng mát, thang máy êm.',    '2026-10-12 10:35:00'),
            (6,  12, 'LIKE',    N'Bảo vệ trực 24/7 rất an tâm.',          '2026-10-13 14:45:00'),
            (7,  8,  'LIKE',    N'Khu bếp riêng sạch sẽ, dễ nấu ăn.',     '2026-10-14 09:20:00'),
            (8,  9,  'LIKE',    N'Sân rộng để được nhiều xe.',            '2026-10-16 11:15:00'),
            (9,  10, 'DISLIKE', N'Đường Phạm Hùng giờ tan tầm hay ùn tắc.', '2026-10-18 18:30:00'),
            (10, 1,  'LIKE',    N'Khóa vân tay an toàn, gần bến buýt.',   '2026-10-21 08:55:00');

        -- 4.5. TIENICH (12 bản ghi >= tối thiểu 10)
        SET IDENTITY_INSERT dbo.TIENICH ON;
        INSERT INTO dbo.TIENICH (MaTienIch, TenTienIch, NhomTienIch)
        VALUES
            (1,  N'Điều hòa',                 N'Nội thất'),
            (2,  N'Bình nóng lạnh',           N'Nội thất'),
            (3,  N'Wifi tốc độ cao',          N'Hạ tầng'),
            (4,  N'Thang máy',                N'Tòa nhà'),
            (5,  N'Khóa vân tay',             N'An ninh'),
            (6,  N'Chỗ để xe miễn phí',       N'Tòa nhà'),
            (7,  N'Ban công / Cửa sổ thoáng', N'Không gian'),
            (8,  N'Máy giặt',                 N'Nội thất'),
            (9,  N'Bếp nấu ăn riêng',         N'Nội thất'),
            (10, N'Bảo vệ 24/7',              N'An ninh'),
            (11, N'Gác lửng',                 N'Không gian'),
            (12, N'Giờ giấc tự do',           N'Tiện ích chung');
        SET IDENTITY_INSERT dbo.TIENICH OFF;

        -- 4.6. NHATRO_TIENICH (30 bản ghi >= tối thiểu 10; bao phủ toàn bộ 12 nhà trọ)
        INSERT INTO dbo.NHATRO_TIENICH (MaNhaTro, MaTienIch, GhiChu)
        VALUES
            (1,  2,  N'Bình nóng lạnh Ariston 20L'),
            (1,  6,  N'Tầng 1 để được 2 xe máy/phòng'),
            (1,  11, N'Gác lửng lát sàn gỗ cao 1,8m'),
            (2,  1,  N'2 điều hòa Inverter'),
            (2,  4,  N'Thang máy thẻ từ'),
            (2,  8,  N'Máy giặt cửa ngang'),
            (2,  9,  N'Khu bếp tách biệt'),
            (3,  3,  N'Cáp quang 150Mbps'),
            (3,  7,  N'Cửa sổ hướng Đông Nam'),
            (4,  6,  N'Sân trước để tối đa 6 xe'),
            (4,  9,  N'Bếp tầng 1 rộng rãi'),
            (4,  12, N'Chủ ở riêng, tự do đi lại'),
            (5,  3,  N'Wifi dùng chung theo tầng'),
            (5,  12, N'Không chung chủ'),
            (6,  1,  N'Điều hòa 2 chiều'),
            (6,  4,  N'2 thang máy tốc độ cao'),
            (6,  7,  N'Ban công view Hồ Tây'),
            (6,  10, N'Bảo vệ trực 3 ca'),
            (7,  2,  N'Nóng lạnh sẵn'),
            (7,  9,  N'Kệ bếp + bồn rửa riêng'),
            (8,  6,  N'Sân cổng riêng 20m2'),
            (8,  8,  N'Sẵn máy giặt trên tầng 3'),
            (9,  1,  N'Điều hòa mới lắp'),
            (9,  8,  N'Máy giặt + tủ lạnh'),
            (10, 4,  N'Thang máy 6 tầng'),
            (10, 5,  N'Cửa ra vào vân tay 2 lớp'),
            (10, 6,  N'Hầm để xe rộng'),
            (11, 1,  N'Điều hòa phòng ngủ'),
            (11, 2,  N'Bình nóng lạnh trực tiếp'),
            (12, 3,  N'Internet riêng từng phòng');

        -- 4.7. HINHANH_NHATRO (18 bản ghi >= tối thiểu 10; mỗi nhà trọ có 1 ảnh bìa LaAnhBia = 1)
        SET IDENTITY_INSERT dbo.HINHANH_NHATRO ON;
        INSERT INTO dbo.HINHANH_NHATRO (MaHinhAnh, MaNhaTro, DuongDanAnh, LaAnhBia, ThuTu, MoTaAnh)
        VALUES
            (1,  1,  '/images/nhatro/nt01_cover.jpg',   1, 1, N'Toàn cảnh phòng trọ 8A Duy Tân có gác lửng'),
            (2,  1,  '/images/nhatro/nt01_parking.jpg', 0, 2, N'Khu vực để xe tầng 1 miễn phí'),
            (3,  2,  '/images/nhatro/nt02_cover.jpg',   1, 1, N'Phòng khách căn hộ Nguyễn Trãi'),
            (4,  2,  '/images/nhatro/nt02_kitchen.jpg', 0, 2, N'Khu bếp căn hộ hai phòng ngủ'),
            (5,  3,  '/images/nhatro/nt03_cover.jpg',   1, 1, N'Phòng trọ khép kín Chùa Láng'),
            (6,  4,  '/images/nhatro/nt04_cover.jpg',   1, 1, N'Mặt tiền nhà riêng 16 Bạch Mai'),
            (7,  4,  '/images/nhatro/nt04_room.jpg',    0, 2, N'Phòng ngủ tầng 2 thoáng sáng'),
            (8,  5,  '/images/nhatro/nt05_cover.jpg',   1, 1, N'Phòng trọ gọn gàng tại Đội Cấn'),
            (9,  6,  '/images/nhatro/nt06_cover.jpg',   1, 1, N'Ban công căn hộ Xuân La nhìn ra Hồ Tây'),
            (10, 6,  '/images/nhatro/nt06_living.jpg',  0, 2, N'Không gian sinh hoạt chung'),
            (11, 7,  '/images/nhatro/nt07_cover.jpg',   1, 1, N'Phòng khép kín Nguyễn Văn Cừ'),
            (12, 8,  '/images/nhatro/nt08_cover.jpg',   1, 1, N'Nhà riêng 3 tầng khu Văn Quán'),
            (13, 8,  '/images/nhatro/nt08_yard.jpg',    0, 2, N'Sân để xe rộng phía trước'),
            (14, 9,  '/images/nhatro/nt09_cover.jpg',   1, 1, N'Căn hộ đầy đủ nội thất Phạm Hùng'),
            (15, 10, '/images/nhatro/nt10_cover.jpg',   1, 1, N'Chung cư mini Hoàng Quốc Việt'),
            (16, 10, '/images/nhatro/nt10_gate.jpg',    0, 2, N'Cổng khóa vân tay và thang máy'),
            (17, 11, '/images/nhatro/nt11_cover.jpg',   1, 1, N'Phòng chung cư mini Giải Phóng'),
            (18, 12, '/images/nhatro/nt12_cover.jpg',   1, 1, N'Phòng trọ khép kín 102 Láng Hạ');
        SET IDENTITY_INSERT dbo.HINHANH_NHATRO OFF;

        -- 4.8. LICHHEN_XEMPHONG (12 bản ghi >= tối thiểu 10; không tự hẹn phòng của mình;
        --      tin #11 trạng thái DA_THUE chỉ có lịch hẹn đã hoàn tất DA_XEM)
        SET IDENTITY_INSERT dbo.LICHHEN_XEMPHONG ON;
        INSERT INTO dbo.LICHHEN_XEMPHONG (MaLichHen, MaNhaTro, MaNguoiHen, ThoiGianHen, TrangThaiHen, GhiChu)
        VALUES
            (1,  1,  2,  '2026-10-03 09:00:00', 'DA_XEM',       N'Đã xem thực tế cùng bạn.'),
            (2,  1,  7,  '2026-10-25 14:30:00', 'DA_XAC_NHAN',  N'Chủ nhà xác nhận đón tại ngõ 8A.'),
            (3,  2,  1,  '2026-10-05 10:00:00', 'DA_XEM',       N'Xem phòng khách và hợp đồng mẫu.'),
            (4,  3,  5,  '2026-10-08 16:00:00', 'DA_HUY',       N'Khách bận lịch học đột xuất.'),
            (5,  4,  9,  '2026-10-12 09:30:00', 'CHO_XAC_NHAN', N'Nhóm 4 sinh viên muốn xem vào cuối tuần.'),
            (6,  6,  11, '2026-10-15 15:00:00', 'DA_XAC_NHAN',  N'Xem căn hộ và kiểm tra chỗ gửi xe.'),
            (7,  7,  4,  '2026-10-18 11:00:00', 'DA_XEM',       N'Hài lòng với khu bếp riêng.'),
            (8,  8,  3,  '2026-10-20 17:30:00', 'CHO_XAC_NHAN', N'Hẹn xem sau giờ làm việc.'),
            (9,  9,  6,  '2026-10-22 10:15:00', 'DA_XAC_NHAN',  N'Kiểm tra máy giặt và điều hòa.'),
            (10, 10, 12, '2026-10-24 14:00:00', 'CHO_XAC_NHAN', N'Hỏi thêm chi phí điện nước sinh hoạt.'),
            (11, 11, 8,  '2026-11-04 09:00:00', 'DA_XEM',       N'Đã xem và chốt cọc thuê phòng.'),
            (12, 12, 1,  '2026-11-18 16:30:00', 'CHO_XAC_NHAN', N'Kiểm tra tốc độ mạng internet.');
        SET IDENTITY_INSERT dbo.LICHHEN_XEMPHONG OFF;
    END;

    COMMIT TRANSACTION;
    PRINT N'Khởi tạo CSDL QLNHATRO_LucNTPS45303 (8 bảng, 12 chỉ mục) và dữ liệu mẫu thành công.';
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO
