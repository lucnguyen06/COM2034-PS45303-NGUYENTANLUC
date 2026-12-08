# Feature Specification: COM2034 Assignment v2 (`QLNHATRO_LucNTPS45303`)

**Feature Branch**: `002-qlnhatro-assignment-v2`  
**Created**: 2026-12-08  
**Status**: Approved  
**Target Directory**: `Assignment_Moi/` (keeping `Assignment/`, `Lab2/`–`Lab6/`, and `QLNHATRO` untouched)  
**Source**: `Assignment/COM2034_Assignment.pdf`

## Student & Target Context
- **Student**: Nguyễn Tấn Lực · MSSV `PS45303` · Login: `LucNTPS45303`
- **Database**: `QLNHATRO_LucNTPS45303` on `.\SQLEXPRESS`

## Requirements

### Y1 — Thiết kế và cài đặt CSDL (8 bảng: 4 bảng lõi + 4 bảng mở rộng cộng điểm)
- **Y1.1**: Database named `QLNHATRO_LucNTPS45303` (dropped and recreated cleanly).
- **Y1.2 & Bonus Extensions (Page 4 of assignment PDF)**:
  - **4 core tables + 4 bonus tables = 8 tables, 9 foreign key constraints**:
    1. `dbo.LOAINHA`: `MaLoai` (`tinyint IDENTITY PK`), `TenLoai` (`nvarchar(50) NOT NULL UQ`, CK non-blank), `MoTa` (`nvarchar(200) NULL`, CK NULL or non-blank).
    2. `dbo.NGUOIDUNG`: `MaND` (`int IDENTITY PK`), `HoTen` (`nvarchar(60) NOT NULL`, CK non-blank), `GioiTinh` (`nchar(1) NOT NULL`, CK binary `N'M'`/`N'F'`), `DienThoai` (`varchar(15) NOT NULL UQ`, CK 10–15 ASCII digits), `SoNha` (`nvarchar(15) NOT NULL`), `Duong` (`nvarchar(80) NOT NULL`), `Phuong` (`nvarchar(50) NOT NULL`), `Quan` (`nvarchar(40) NOT NULL`), `Email` (`varchar(120) NOT NULL UQ`, CK `%_@_%._%`, no spaces, no double `@`), `NgayDangKy` (`date NOT NULL DF CONVERT(date, GETDATE())`, CK `>= '2020-01-01'`), `TrangThaiTK` (`varchar(10) NOT NULL DF 'ACTIVE'`, CK binary `'ACTIVE'`/`'LOCKED'`).
    3. `dbo.NHATRO`: `MaNhaTro` (`int IDENTITY PK`), `MaLoai` (`tinyint NOT NULL FK -> LOAINHA`), `DienTich` (`decimal(6,2) NOT NULL`, CK `> 0`), `Gia` (`int NOT NULL`, CK `> 0`), `TienCoc` (`int NULL`, CK `IS NULL OR >= 0`), `SoNguoiToiDa` (`tinyint NOT NULL DF 2`, CK `BETWEEN 1 AND 20`), `SoNha` (`nvarchar(15) NOT NULL`), `Duong` (`nvarchar(80) NOT NULL`), `Phuong` (`nvarchar(50) NOT NULL`), `Quan` (`nvarchar(40) NOT NULL`), `MoTa` (`nvarchar(500) NOT NULL`), `NgayDang` (`date NOT NULL DF CONVERT(date, GETDATE())`, CK `>= '2020-01-01'`), `TrangThaiTin` (`varchar(12) NOT NULL DF 'CON_PHONG'`, CK binary `'CON_PHONG'`/`'DA_THUE'`/`'AN_TIN'`), `LuotXem` (`int NOT NULL DF 0`, CK `>= 0`), `MaLienHe` (`int NOT NULL FK -> NGUOIDUNG(MaND)`).
    4. `dbo.DANHGIA`: `MaNhaTro` (`int NOT NULL FK -> NHATRO`), `MaND` (`int NOT NULL FK -> NGUOIDUNG`), `TrangThai` (`varchar(7) NOT NULL`, CK binary `'LIKE'`/`'DISLIKE'`), `NoiDung` (`nvarchar(500) NULL`, CK NULL or non-blank), `NgayDanhGia` (`datetime2(0) NOT NULL DF SYSDATETIME()`), composite `PK (MaNhaTro, MaND)`.
    5. `dbo.TIENICH` *(Bonus)*: `MaTienIch` (`tinyint IDENTITY PK`), `TenTienIch` (`nvarchar(60) NOT NULL UQ`, CK non-blank), `NhomTienIch` (`nvarchar(30) NOT NULL`, CK non-blank).
    6. `dbo.NHATRO_TIENICH` *(Bonus)*: `MaNhaTro` (`int NOT NULL FK -> NHATRO`), `MaTienIch` (`tinyint NOT NULL FK -> TIENICH`), `GhiChu` (`nvarchar(120) NULL`, CK NULL or non-blank), composite `PK (MaNhaTro, MaTienIch)`.
    7. `dbo.HINHANH_NHATRO` *(Bonus)*: `MaHinhAnh` (`int IDENTITY PK`), `MaNhaTro` (`int NOT NULL FK -> NHATRO`), `DuongDanAnh` (`varchar(255) NOT NULL`, CK non-blank & no space), `LaAnhBia` (`bit NOT NULL DF 0`), `ThuTu` (`tinyint NOT NULL DF 1`, CK `>= 1`), `MoTaAnh` (`nvarchar(150) NULL`, CK NULL or non-blank), `UQ (MaNhaTro, ThuTu)`.
    8. `dbo.LICHHEN_XEMPHONG` *(Bonus)*: `MaLichHen` (`int IDENTITY PK`), `MaNhaTro` (`int NOT NULL FK -> NHATRO`), `MaNguoiHen` (`int NOT NULL FK -> NGUOIDUNG`), `ThoiGianHen` (`datetime2(0) NOT NULL`, CK `>= '2026-01-01'`), `TrangThaiHen` (`varchar(15) NOT NULL DF 'CHO_XAC_NHAN'`, CK binary `'CHO_XAC_NHAN'`/`'DA_XAC_NHAN'`/`'DA_XEM'`/`'DA_HUY'`), `GhiChu` (`nvarchar(250) NULL`, CK NULL or non-blank).
  - **12 Targeted Indexes** (`11` non-clustered + `1` filtered unique index `UX_HINHANH_AnhBia`).

### Y2 — Bộ dữ liệu mẫu (Đầy đủ >= 10 dòng cho các bảng mở rộng)
- `LOAINHA`: **4** rows (`1..4`)
- `NGUOIDUNG`: **12** rows (`1..12`)
- `NHATRO`: **12** rows (`1..12`, #11 has `TrangThaiTin = 'DA_THUE'`, dates `2026-10-01`..`2026-11-15`)
- `DANHGIA`: **22** rows (no self-reviews; #1 has 4 LIKE + 1 DISLIKE + 1 `NoiDung = NULL`; #3 has 3 DISLIKE + 1 LIKE; #5 has 2 DISLIKE; #11 and #12 have 0 reviews)
- `TIENICH`: **12** rows (`1..12`, including #4 Thang máy)
- `NHATRO_TIENICH`: **30** rows (covering #1..#12; #6 and #10 include #4 Thang máy)
- `HINHANH_NHATRO`: **18** rows (every listing has 1 cover photo `LaAnhBia = 1, ThuTu = 1`, 6 listings have a 2nd photo)
- `LICHHEN_XEMPHONG`: **12** rows (no self-booking; any appointment on #11 has `TrangThaiHen = 'DA_XEM'`)

### Y3 & Y3.4 — Chức năng T-SQL đầy đủ và mở rộng
- **Y3.1 (`Y3_1_ThemThongTin.sql`)**: `usp_ThemNguoiDung`, `usp_ThemNhaTro`, `usp_ThemDanhGia` with NOT NULL checks, domain/FK/uniqueness checks, self-review check, `TRY...CATCH`, and 9 embedded transactional tests (valid, missing NOT NULL, CHECK/FK violation per SP).
- **Y3.2a (`Y3_2a_TimKiemNhaTro.sql`)**: `usp_TimNhaTro` supporting 9 core optional filters + `@MaTienIch` + `@TrangThaiTin`, trimming whitespace to `NULL`, `TRY...CATCH`, exact 8 Vietnamese-formatted columns, `OPTION (RECOMPILE)`, and 4 embedded tests.
- **Y3.2b (`Y3_2b_HamMaNguoiDung.sql`)**: `fn_MaNguoiDung` scalar UDF accepting all 11 columns of `NGUOIDUNG`; tests for match (`1`) and miss (`NULL`).
- **Y3.2c (`Y3_2c_HamDemLikeDislike.sql`)**: `fn_DemDanhGia` inline TVF returning `(MaNhaTro, TongLike, TongDislike)`; tests for `#1 (4,1)`, `#3 (1,3)`, `#12 (0,0)`.
- **Y3.2d (`Y3_2d_ViewTop10NhaTro.sql`)**: `vw_Top10NhaTro` returning top 10 listings by LIKE count; verified 10 rows & `#1` ranked first.
- **Y3.2e (`Y3_2e_XemDanhGiaNhaTro.sql`)**: `usp_XemDanhGia` with `TRY...CATCH`, validation, zero-review notice, exact 4 columns; tests `#1`, `#12`, `#9999`, `-5`.
- **Y3.3.1 (`Y3_3_1_XoaNhaTroTheoDislike.sql`)**: `usp_XoaNhaTroTheoDislike` using transaction/savepoint + `XLOCK`/`UPDLOCK, HOLDLOCK`, deleting from all 4 child tables (`DANHGIA`, `HINHANH_NHATRO`, `NHATRO_TIENICH`, `LICHHEN_XEMPHONG`) before `NHATRO`; rollback tests for `@SoDislike = 2` and invalid `-1`.
- **Y3.3.2 (`Y3_3_2_XoaNhaTroTheoNgay.sql`)**: `usp_XoaNhaTroTheoNgay` using transaction/savepoint + `XLOCK, HOLDLOCK`, deleting from all 4 child tables before `NHATRO`; rollback tests for `'20261015'..'20261020'` and invalid range.
- **Y3.4 (`Y3_4_MoRong_NghiepVu.sql`)**: 2 Triggers (`TR_DANHGIA_KhongTuDanhGia`, `TR_LICHHEN_KiemTraHopLe`), 3 SPs (`usp_DatLichXemPhong`, `usp_CapNhatTrangThaiNhaTro`, `usp_ThemHinhAnhNhaTro`), 2 Views (`vw_ThongKeNhaTroTheoQuan`, `vw_ChiTietNhaTroDayDu`), with full transactional verification.

### Y4 — Quản trị, Phân quyền & Sao lưu
- **Y4.1 (`Y4_1_TaoNguoiDung_PhanQuyen.sql`)**: `Admin_LucNTPS45303` (`db_owner` scoped strictly to `QLNHATRO_LucNTPS45303`), `User_LucNTPS45303` (`SELECT/INSERT/UPDATE/DELETE/REFERENCES` on 8 tables, `SELECT` on 3 views + `fn_DemDanhGia`, `EXECUTE` on 10 SPs + `fn_MaNguoiDung`).
- **Y4.2 (`Y4_2_SaoLuuCSDL.sql`)**: Requires `ORIGINAL_LOGIN() = 'Admin_LucNTPS45303'` and executes `BACKUP DATABASE ... WITH FORMAT, INIT, CHECKSUM`.
- **Master Runner (`00_ChayToanBo_KiemThu.sql`)**: `:r` runner executing `01` through `Y4_1` and verifying exact table & object counts.

### N1–N3 Deliverables (`Assignment_Moi/`)
- **N1**: `00_ChayToanBo_KiemThu.sql`, `01_ThietKe_DuLieu.sql`, `Y3_1`..`Y3_4`, `Y4_1`, `Y4_2`, `ERD_QLNHATRO.drawio`, and `N1_CSDL/` (`.mdf`, `_log.ldf`, `_Backup.bak`).
- **N2**: `N2_BaoCao_COM2034_LucNTPS45303.docx` (native Word report with cover page, TOC, 1NF–3NF analysis, both Chen & Crow's Foot ERDs, SSMS GUI + T-SQL guides, live verification tables, Grade A/B/C rubric checklist, references).
- **N3**: `N3_HuongDanQuayVideo_Y4.md` + `DongGoi_NopBai_LMS.ps1` (automated zip packager excluding `.pdf`/`.ps1`/`.md`, verifying `< 50 MB`).
