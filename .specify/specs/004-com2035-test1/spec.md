# Feature Specification: COM2035 Bảo vệ — Test 1 (`COM2035_PS45303_NguyenTanLuc_bv`)

**Source Document:** `bvc/BayTT_COM2035_Test 1.pdf`  
**Student:** Nguyễn Tấn Lực · **MSSV:** `PS45303`  
**DBMS Target:** Microsoft SQL Server (`.\SQLEXPRESS`)

## 1. Requirements

### Bài 1: Tạo CSDL, Tạo Bảng, Model EER & Nhập Dữ Liệu Mẫu
1. **Tạo CSDL:** Tên `COM2035_PS45303_NguyenTanLuc_bv` (theo mẫu `COM2035_MaSV_TV` kèm hậu tố `_bv` để tách biệt với CSDL Test 4).
2. **Tạo 2 bảng và quan hệ 0..1 — 0..* (cho Model EER / Database Diagram):**
   - `dbo.phong_ban` (Phòng ban):
     - `MaPB VARCHAR(5) NOT NULL` — `PRIMARY KEY` (ràng buộc `UQ, NN`, in đậm gạch chân trong đề).
     - `Ten_PB NVARCHAR(50) NOT NULL` — Tên phòng ban (`NN`; dùng `NVARCHAR(50)` trên SQL Server collation `SQL_Latin1_General_CP1_CI_AS` để lưu đúng Unicode tiếng Việt).
   - `dbo.Nhan_vien` (Nhân viên):
     - `MaNV VARCHAR(5) NOT NULL` — `PRIMARY KEY` (ràng buộc `UQ, NN`, in đậm gạch chân trong đề).
     - `Ho_NV NVARCHAR(50) NOT NULL` — Họ nhân viên (`NN`).
     - `Ten_NV NVARCHAR(50) NOT NULL` — Tên nhân viên (`NN`).
     - `MaPB VARCHAR(5) NULL` — Mã phòng ban, `FOREIGN KEY` tham chiếu `dbo.phong_ban(MaPB)`, cho phép `NULL` vì `NV06` và `NV07` chưa được điều động (`MaPB = NULL`).
     - `Luong INT NULL` — Lương nhân viên, cho phép `NULL` vì `NV06` và `NV07` có `Luong = NULL`; không đặt `CHECK (Luong > 5000000)` ở cấp bảng để Trigger ở Bài 2.3 chịu trách nhiệm kiểm tra và có thể kiểm thử trực tiếp.
     - `Ngay_Vao DATE NULL` — Ngày vào làm.
3. **Nhập dữ liệu mẫu (`INSERT INTO`):**
   - `phong_ban`: 4 bản ghi (`BGD`, `PTC`, `PKT`, `DXD`) đúng chính tả tiếng Việt theo trang 2 PDF.
   - `Nhan_vien`: 7 bản ghi (`NV01`..`NV07`) đúng dữ liệu `MaNV`, `Ho_NV`, `Ten_NV`, `MaPB`, `Luong` theo trang 2 PDF (giữ `NULL` cho `MaPB` và `Luong` của `NV06`, `NV07`).
   - *Xử lý edge case dữ liệu mẫu thiếu cột `Ngay_Vao`:* Bảng dữ liệu mẫu trên trang 2 PDF không in cột `Ngay_Vao`, nhưng bảng cấu trúc trang 1 có `Ngay_Vao DATE` và Bài 2.1 lọc theo `Ngay_Vao > @Ngay_Vao`. Do đó bổ sung dữ liệu `Ngay_Vao` hợp lý (giai đoạn 2020–2023) cho 7 nhân viên để Stored Procedure ở Bài 2.1 trả về kết quả kiểm thử có nghĩa.

### Bài 2: Stored Procedure, Function, Trigger, View
1. **Stored Procedure (`dbo.sp_HienThiNhanVienTheoNgayVao`):**
   - Tham số đầu vào: `@Ngay_Vao DATE`.
   - Hiển thị thông tin nhân viên có `Ngay_Vao > @Ngay_Vao`, gồm đúng 4 cột: `MaNV`, `Ho_NV`, `Ten_NV`, `Ngay_Vao`.
   - Kèm câu lệnh `EXEC` kiểm thử.
2. **Scalar Function (`dbo.fn_TongLuongPhongBan`):**
   - Tham số đầu vào: `@MaPB VARCHAR(5)`.
   - Trả về `BIGINT`: tổng lương của phòng ban đó (`ISNULL(SUM(CAST(Luong AS BIGINT)), 0)` để tránh tràn số `INT` và trả `0` nếu phòng ban chưa có nhân viên hoặc lương `NULL`).
   - Truy vấn hiển thị **tất cả** phòng ban gồm `MaPB`, `Ten_PB`, `TongLuong`, trong đó `TongLuong` tính bằng `dbo.fn_TongLuongPhongBan(MaPB)`.
3. **Trigger (`dbo.trg_KiemTraLuongNhanVien`):**
   - Trigger `AFTER INSERT` trên `dbo.Nhan_vien`, yêu cầu nhân viên mới thêm phải có `Luong > 5000000`.
   - Thiết kế set-based (`IF EXISTS (SELECT 1 FROM inserted WHERE Luong IS NULL OR Luong <= 5000000)`) để xử lý đúng cả `INSERT` 1 dòng, nhiều dòng, biên `= 5000000`, và `NULL`; khi vi phạm thực hiện `ROLLBACK TRANSACTION` và phát thông báo lỗi bằng `RAISERROR`.
   - Kèm truy vấn `INSERT INTO` kiểm thử cả 2 kịch bản: vi phạm (`Luong = 4500000` -> bị Trigger chặn) và hợp lệ (`Luong = 8000000` -> thêm thành công `NV08`).
4. **View (`dbo.NV_ChuaDieuDong`) & UPDATE qua View:**
   - Gồm tất cả 6 cột của `dbo.Nhan_vien` (`MaNV, Ho_NV, Ten_NV, MaPB, Luong, Ngay_Vao`) với điều kiện `WHERE MaPB IS NULL` (không dùng `WITH CHECK OPTION` để lệnh `UPDATE` qua View thực thi thành công).
   - Câu lệnh cập nhật `MaPB = 'PKT'`, `Luong = 9500000` cho `MaNV = 'NV06'` (`MaPB` và `Luong` đang là `NULL`) thông qua View `dbo.NV_ChuaDieuDong`.

## 2. Acceptance Criteria
- Script `bvc/COM2035_PS45303_Test1.sql` lưu định dạng UTF-8 BOM, không chứa comment `--`/`/* */` hay `PRINT` (theo phong cách script nộp sạch của `bv/`), chạy thành công không lỗi ngoài ý muốn trên `.\SQLEXPRESS` và chạy lặp lại nhiều lần (idempotent).
- `phong_ban` có đủ 4 dòng; `Nhan_vien` có đủ 7 dòng ban đầu với dấu tiếng Việt nguyên vẹn, `NV06` và `NV07` có `MaPB = NULL`, `Luong = NULL`.
- `EXEC dbo.sp_HienThiNhanVienTheoNgayVao @Ngay_Vao = '2022-01-01'` trả về đúng 4 nhân viên (`NV04`, `NV05`, `NV06`, `NV07`); với `'2021-01-01'` trả về 6 nhân viên (`NV02`..`NV07`).
- Truy vấn hàm `dbo.fn_TongLuongPhongBan` trả về đủ 4 phòng ban với tổng chính xác: `BGD = 15000000`, `DXD = 11000000`, `PKT = 12000000`, `PTC = 24000000`.
- Trigger chặn bản ghi vi phạm (`Luong = 4500000`, rollback, không tồn tại trong bảng) và cho phép bản ghi hợp lệ (`NV08`, `Luong = 8000000`, tồn tại trong bảng).
- `UPDATE dbo.NV_ChuaDieuDong SET MaPB = 'PKT', Luong = 9500000 WHERE MaNV = 'NV06' AND MaPB IS NULL AND Luong IS NULL` cập nhật thành công 1 dòng; `NV06` không còn xuất hiện trong `dbo.NV_ChuaDieuDong` (chỉ còn `NV07`) và trên bảng gốc `dbo.Nhan_vien` có `MaPB = 'PKT'`, `Luong = 9500000`.
- Sơ đồ EER (`bvc/EER_COM2035_PS45303_NguyenTanLuc_bv.drawio` và `bvc/EER_COM2035_PS45303_NguyenTanLuc_bv.png`) và tài liệu giải thích (`bvc/GiaiThich_COM2035_PS45303_Test1.md`) đầy đủ, chính xác và kiểm tra trực quan.
