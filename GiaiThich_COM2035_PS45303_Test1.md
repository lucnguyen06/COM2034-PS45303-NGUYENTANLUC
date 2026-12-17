# Giải thích & Ghi chú — COM2035 Đề Bảo Vệ Test 1

- **Môn học:** COM2035 — SQL Server (Đề Bảo Vệ Test 1)
- **Sinh viên:** Nguyễn Tấn Lực · **MSSV:** `PS45303`
- **Tên CSDL:** `COM2035_PS45303_NguyenTanLuc_bv` (trên `.\SQLEXPRESS`)
- **File SQL thuần:** `bvc/COM2035_PS45303_Test1.sql` (định dạng UTF-8 BOM, chạy lại nhiều lần không lỗi)
- **Model EER:** `bvc/EER_COM2035_PS45303_NguyenTanLuc_bv.drawio` · `bvc/EER_COM2035_PS45303_NguyenTanLuc_bv.png`

---

## Bài 1: Tạo CSDL, Tạo Bảng, Model EER & Nhập Dữ Liệu Mẫu

### 1.1. Tạo CSDL `COM2035_PS45303_NguyenTanLuc_bv`
- Đề yêu cầu tên theo mẫu `COM2035_MaSV_TV`, đặt tên `COM2035_PS45303_NguyenTanLuc_bv` (kèm hậu tố `_bv` để tách biệt với CSDL Test 4).
- Kiểm tra nếu CSDL đã tồn tại thì chuyển `SINGLE_USER WITH ROLLBACK IMMEDIATE` và `DROP DATABASE` để có thể chạy lại script nhiều lần (idempotent) không báo lỗi.
- Tạo mới `COM2035_PS45303_NguyenTanLuc_bv`, chuyển ngữ cảnh bằng `USE`, bật `SET ANSI_NULLS ON`, `SET QUOTED_IDENTIFIER ON` và `SET DATEFORMAT ymd` để các chuỗi ngày `'YYYY-MM-DD'` luôn được phân tích chính xác.

### 1.2. Tạo bảng & Khóa ngoại (phục vụ tạo Model EER / Database Diagram)
- **Bảng `dbo.phong_ban` (Phòng ban):**
  - `MaPB VARCHAR(5) NOT NULL` — Khóa chính `PK_phong_ban` (đáp ứng `UQ, NN` và in đậm gạch chân).
  - `Ten_PB NVARCHAR(50) NOT NULL` (`NN`).
  - *Lưu ý kỹ thuật:* SQL Server mặc định collation `SQL_Latin1_General_CP1_CI_AS`, nên dùng `NVARCHAR(50)` kèm tiền tố `N'...'` khi `INSERT` để lưu chính xác dấu tiếng Việt (`Phòng Giám đốc`, `Phòng Tổ chức`, `Phòng Kế toán`, `Đội Xây dựng`).
- **Bảng `dbo.Nhan_vien` (Nhân viên):**
  - `MaNV VARCHAR(5) NOT NULL` — Khóa chính `PK_Nhan_vien` (đáp ứng `UQ, NN`).
  - `Ho_NV NVARCHAR(50) NOT NULL`, `Ten_NV NVARCHAR(50) NOT NULL`.
  - `MaPB VARCHAR(5) NULL` — Khóa ngoại `FK_Nhan_vien_phong_ban` tham chiếu `dbo.phong_ban(MaPB)`. Phải cho phép `NULL` vì nhân viên `NV06` và `NV07` chưa được điều động phòng ban (`MaPB = NULL`), tạo quan hệ `0..1 — 0..*` trong Model EER.
  - `Luong INT NULL` — Cho phép `NULL` để nạp được `NV06`, `NV07`. Không đặt ràng buộc `CHECK (Luong > 5000000)` ở cấp bảng để Trigger ở Bài 2.3 chịu trách nhiệm kiểm tra và có thể kiểm thử trực tiếp khi `INSERT`.
  - `Ngay_Vao DATE NULL` — Lưu ngày vào làm.

### 1.3. Nhập dữ liệu mẫu bằng `INSERT INTO`
- Nạp đủ **4 dòng** vào `dbo.phong_ban` (`BGD`, `PTC`, `PKT`, `DXD`).
- Nạp đủ **7 dòng** vào `dbo.Nhan_vien` (`NV01`..`NV07`), giữ nguyên `NULL` cho `MaPB` và `Luong` của `NV06` (`Hà Thị Thu`) và `NV07` (`Võ Anh Tuấn`).
- *Lưu ý về cột `Ngay_Vao`:* Bảng dữ liệu mẫu ở trang 2 của đề không in cột `Ngay_Vao`, nhưng bảng cấu trúc ở trang 1 có cột `Ngay_Vao DATE` và Bài 2.1 yêu cầu lọc `Ngay_Vao > @Ngay_Vao`. Do đó script bổ sung các ngày vào làm mẫu hợp lý (từ `2020-03-15` đến `2023-08-25`) cho 7 nhân viên để Stored Procedure ở Bài 2.1 chạy trả về kết quả trực quan khi bảo vệ.

---

## Bài 2: Stored Procedure, Function, Trigger & View

### 2.1. Stored Procedure `dbo.sp_HienThiNhanVienTheoNgayVao`
- Nhận tham số `@Ngay_Vao DATE`, truy vấn `dbo.Nhan_vien` với điều kiện `WHERE Ngay_Vao > @Ngay_Vao`, hiển thị đúng 4 cột: `MaNV`, `Ho_NV`, `Ten_NV`, `Ngay_Vao` (sắp xếp theo `Ngay_Vao`, `MaNV`).
- Kiểm thử thực thi (`EXEC`):
  - `EXEC dbo.sp_HienThiNhanVienTheoNgayVao @Ngay_Vao = '2022-01-01';` → trả về 4 dòng (`NV04`, `NV05`, `NV06`, `NV07`).
  - `EXEC dbo.sp_HienThiNhanVienTheoNgayVao @Ngay_Vao = '2021-01-01';` → trả về 6 dòng (`NV02`..`NV07`, loại `NV01` vào ngày `2020-03-15`).

### 2.2. Scalar Function `dbo.fn_TongLuongPhongBan`
- Nhận tham số `@MaPB VARCHAR(5)`, trả về `BIGINT` bằng `ISNULL(SUM(CAST(Luong AS BIGINT)), 0)` để tránh tràn kiểu `INT` khi cộng tổng lương tiền VND và trả về `0` nếu phòng ban chưa có nhân viên.
- Truy vấn hiển thị tất cả 4 phòng ban gồm `MaPB`, `Ten_PB`, `TongLuong` (tính bằng `dbo.fn_TongLuongPhongBan(MaPB)`):
  - `BGD` (Phòng Giám đốc): `15,000,000`
  - `DXD` (Đội Xây dựng): `11,000,000`
  - `PKT` (Phòng Kế toán): `12,000,000`
  - `PTC` (Phòng Tổ chức): `24,000,000` (`12,500,000 + 11,500,000`)

### 2.3. Trigger `dbo.trg_KiemTraLuongNhanVien`
- Trigger `AFTER INSERT` trên `dbo.Nhan_vien`, kiểm tra theo tập (`IF EXISTS (SELECT 1 FROM inserted WHERE Luong IS NULL OR Luong <= 5000000)`):
  - Xử lý chính xác cả trường hợp `INSERT` 1 dòng, nhiều dòng, giá trị biên `= 5,000,000`, và `Luong = NULL`.
  - Nếu vi phạm thì gọi `ROLLBACK TRANSACTION` và `RAISERROR` thông báo lỗi.
- Hai kịch bản kiểm thử trong script:
  1. **Trường hợp vi phạm (`Luong = 4,500,000 <= 5,000,000`):** Câu `INSERT` bọc trong `TRY...CATCH` bị Trigger chặn & rollback, hiển thị thông báo lỗi ở cột `ThongBaoLoi`.
  2. **Trường hợp hợp lệ (`Luong = 8,000,000 > 5,000,000`):** Thêm thành công nhân viên `NV08` (`Phạm Minh Quân`, phòng `DXD`) và truy vấn lại `dbo.Nhan_vien` (8 dòng) để xác nhận.

### 2.4. View `dbo.NV_ChuaDieuDong` & Cập nhật qua View
- Định nghĩa View `dbo.NV_ChuaDieuDong` chọn đủ 6 cột của `dbo.Nhan_vien` với điều kiện `WHERE MaPB IS NULL`.
- *Lưu ý kỹ thuật:*
  - Dùng `WHERE MaPB IS NULL` vừa lấy đúng 2 nhân viên chưa điều động hiện tại (`NV06`, `NV07`), vừa bao quát cả nhân viên mới chưa gán phòng ban trong tương lai (khi Trigger Bài 2.3 đã yêu cầu `Luong > 5,000,000`).
  - **Không** dùng `WITH CHECK OPTION` để lệnh `UPDATE MaPB = 'PKT', Luong = 9500000` thông qua View thực thi thành công mà không bị lỗi Msg 550.
- Trình tự kiểm thử trong script:
  1. Xem View `dbo.NV_ChuaDieuDong` **trước khi cập nhật** (gồm `NV06` và `NV07`).
  2. Cập nhật `MaPB = 'PKT'`, `Luong = 9500000` cho `MaNV = 'NV06'` (`MaPB IS NULL AND Luong IS NULL`) qua View `dbo.NV_ChuaDieuDong`.
  3. Xem lại View `dbo.NV_ChuaDieuDong` **sau khi cập nhật** (`NV06` đã rời khỏi danh sách chưa điều động, chỉ còn `NV07`).
  4. Kiểm chứng trực tiếp trên bảng gốc `dbo.Nhan_vien` (`WHERE MaNV = 'NV06'`) xác nhận `MaPB = 'PKT'`, `Luong = 9500000`.

---

## Hướng dẫn mở Model EER (Database Diagram) trong SSMS
1. Kết nối vào `.\SQLEXPRESS` trên SSMS.
2. Mở rộng `Databases` → `COM2035_PS45303_NguyenTanLuc_bv`.
3. Chuột phải vào **Database Diagrams** → chọn **New Database Diagram** (chọn **Yes** nếu SSMS hỏi tạo đối tượng hỗ trợ diagram).
4. Chọn cả 2 bảng `phong_ban` và `Nhan_vien` → bấm **Add** → SSMS sẽ tự vẽ quan hệ khóa ngoại `1 — ∞` nối từ `phong_ban.MaPB` sang `Nhan_vien.MaPB`.
