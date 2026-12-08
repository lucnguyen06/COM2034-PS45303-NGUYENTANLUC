# Feature Specification: COM2034 Assignment (`QLNHATRO_LucNTPS45303`)

**Feature Branch**: `001-qlnhatro-assignment`  
**Created**: 2026-12-08  
**Status**: Approved  
**Source**: `Assignment/COM2034_Assignment.pdf`, `Assignment/ERD_QLNHATRO.drawio`

## Student & Target Context
- **Student**: Nguyễn Tấn Lực · MSSV `PS45303` · Login: `LucNTPS45303`
- **Database**: `QLNHATRO_LucNTPS45303` on `.\SQLEXPRESS`

## Requirements

### Y1 — Thiết kế và cài đặt CSDL
- **Y1.1**: Database named `QLNHATRO_LucNTPS45303`.
- **Y1.2**:
  - Full FK relationships linking the 4 tables: `LOAINHA`, `NGUOIDUNG`, `NHATRO`, `DANHGIA`.
  - Memory-efficient data types supporting Vietnamese Unicode (`nvarchar` for Vietnamese text, `varchar`/`nchar(1)`/`tinyint`/`decimal(6,2)`/`int`/`date` where appropriate).
  - Meaningful `CHECK` constraints (positive area & price, non-blank strings, binary gender `'M'`/`'F'`, 10–15 digit phone, basic email syntax, binary status `'LIKE'`/`'DISLIKE'`, non-blank non-null review content).
  - Appropriate `NULL` / `NOT NULL` column definitions (`NoiDung` nullable; core attributes `NOT NULL`).
  - Targeted non-clustered indexes for search, date deletion, and review aggregation.

### Y2 — Bộ dữ liệu mẫu
- `LOAINHA`: >= 3 records (implementing 4 Hanoi housing types).
- `NGUOIDUNG`: >= 10 records (implementing 12 realistic Hanoi members).
- `NHATRO`: >= 10 records (implementing 12 realistic Hanoi rental listings spanning `2026-10-01` to `2026-11-15`).
- `DANHGIA`: >= 10 records (implementing 22 reviews covering LIKE/DISLIKE distributions, `NoiDung = NULL`, boundary DISLIKE counts, and 1 listing with 0 reviews).

### Y3 — Chức năng T-SQL
- **Y3.1 (3 Insert SPs)**:
  - `dbo.usp_ThemNguoiDung`, `dbo.usp_ThemNhaTro`, `dbo.usp_ThemDanhGia`.
  - Check every NOT NULL parameter; if missing/blank, print Vietnamese prompt and abort insert.
  - Validate domain bounds, lengths, FKs, and uniqueness with friendly error messages.
  - Provide 2 test calls per SP: 1 valid insert + 1 missing-parameter error case.
- **Y3.2a (`dbo.usp_TimNhaTro`)**:
  - Optional search filters: district (`@Quan`), area range (`@DienTichTu`, `@DienTichDen`), date range (`@NgayTu`, `@NgayDen`), price range (`@GiaTu`, `@GiaDen`), housing type (`@MaLoai`, `@TenLoai`).
  - Output exactly 8 formatted columns:
    1. `N'Cho thuê phòng trọ tại ' + SoNha + ' ' + Duong + ', ' + Phuong + ', ' + Quan`
    2. Vietnamese decimal area + ` m2` (e.g., `30,5 m2`)
    3. Vietnamese currency/number price (e.g., `1.700.000`)
    4. `MoTa`
    5. Vietnamese date `dd-MM-yyyy` (e.g., `01-10-2026`)
    6. `A. <HoTen>` for male (`M`), `C. <HoTen>` for female (`F`)
    7. `DienThoai`
    8. Contact address (`SoNha + ' ' + Duong + ', ' + Phuong + ', ' + Quan`)
  - Write 2 test calls.
- **Y3.2b (`dbo.fn_MaNguoiDung`)**: Scalar UDF accepting all `NGUOIDUNG` columns and returning matching `MaND`.
- **Y3.2c (`dbo.fn_DemDanhGia`)**: Inline TVF accepting `@MaNhaTro` and returning total `LIKE` and `DISLIKE` (returns `0, 0` when unreviewed).
- **Y3.2d (`dbo.vw_Top10NhaTro`)**: View returning TOP 10 listings with highest LIKE count, including area, price, description, post date, contact name, address, phone, email (plus `MaNhaTro`, `DiaChiLienHe`, `TongLike`).
- **Y3.2e (`dbo.usp_XemDanhGia`)**: SP accepting `@MaNhaTro`, returning `MaNhaTro`, reviewer name, `LIKE`/`DISLIKE` status, and review content.
- **Y3.3.1 (`dbo.usp_XoaNhaTroTheoDislike`)**: SP accepting `int` `@SoDislike`, atomically deleting reviews (`DANHGIA`) and listings (`NHATRO`) where `DISLIKE` count `> @SoDislike`, using explicit transaction + `TRY...CATCH`.
- **Y3.3.2 (`dbo.usp_XoaNhaTroTheoNgay`)**: SP accepting `@TuNgay`, `@DenNgay`, atomically deleting reviews (`DANHGIA`) and listings (`NHATRO`) posted within the date range, using explicit transaction + `TRY...CATCH`.

### Y4 — Quản trị & Bảo mật CSDL
- Create 2 SQL Server logins and database users:
  1. `Admin_LucNTPS45303`: `db_owner` strictly scoped to `QLNHATRO_LucNTPS45303` only (no server-level admin or access to other DBs).
  2. `User_LucNTPS45303`: `SELECT, INSERT, UPDATE, DELETE, REFERENCES` on all 4 tables, `SELECT` on `vw_Top10NhaTro` & `fn_DemDanhGia`, `EXECUTE` on all 7 SPs & `fn_MaNguoiDung`. No `BACKUP DATABASE` or DDL rights.
- Connect as `Admin_LucNTPS45303` and perform a verified database backup (`BACKUP DATABASE` + `RESTORE VERIFYONLY`).

### N1–N3 Deliverables
- **N1**: `Assignment/01_ThietKe_DuLieu.sql`, `Y3_1_ThemThongTin.sql`, `Y3_2a_TimKiemNhaTro.sql`, `Y3_2b_HamMaNguoiDung.sql`, `Y3_2c_HamDemLikeDislike.sql`, `Y3_2d_ViewTop10NhaTro.sql`, `Y3_2e_XemDanhGiaNhaTro.sql`, `Y3_3_1_XoaNhaTroTheoDislike.sql`, `Y3_3_2_XoaNhaTroTheoNgay.sql`, `Y4_1_TaoNguoiDung_PhanQuyen.sql`, `Y4_2_SaoLuuCSDL.sql`, `Assignment/ERD_QLNHATRO.drawio`, and exported `.mdf` / `.ldf` / `.bak` under `Assignment/N1_CSDL/`.
- **N2**: Native `.docx` report `Assignment/N2_BaoCao_COM2034_LucNTPS45303.docx`.
- **N3**: Video recording checklist & walkthrough `Assignment/N3_HuongDanQuayVideo_Y4.md`.

## Edge Cases & Acceptance Criteria
- Re-running scripts `01` through `04` produces zero errors and zero duplicate seed records.
- `usp_TimNhaTro` rejects invalid ranges (`Tu > Den` or negative values) cleanly.
- `fn_DemDanhGia(12)` returns `(0, 0)` for a listing with zero reviews.
- `usp_XoaNhaTroTheoDislike @SoDislike = 2` deletes listings with strictly `> 2` dislikes (deletes #3 with 3 dislikes, preserves #5 with 2 dislikes).
- `User_LucNTPS45303` can query/execute allowed objects and is denied `CREATE TABLE` / `BACKUP DATABASE`.
- `Admin_LucNTPS45303` succeeds on `05_SaoLuu.sql` and is denied access to `QLNHATRO`.
