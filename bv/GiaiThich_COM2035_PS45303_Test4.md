# Giải thích & Ghi chú — COM2035 Đề Bảo Vệ Test 4

- **Môn học:** COM2035 — SQL Server (Đề Bảo Vệ Test 4)
- **Sinh viên:** Nguyễn Tấn Lực · **MSSV:** `PS45303`
- **Tên CSDL:** `COM2035_PS45303_NguyenTanLuc` (trên `.\SQLEXPRESS`)
- **File SQL thuần:** `bv/COM2035_PS45303_Test4.sql`
- **Model EER:** `bv/EER_COM2035_PS45303_NguyenTanLuc.drawio` · `bv/EER_COM2035_PS45303_NguyenTanLuc.png`

---

## Bài 1: Tạo CSDL, Tạo Bảng, Model EER & Nhập Dữ Liệu Mẫu

### 1.1. Tạo CSDL `COM2035_PS45303_NguyenTanLuc`
- Kiểm tra nếu CSDL `COM2035_PS45303_NguyenTanLuc` đã tồn tại thì chuyển `SINGLE_USER WITH ROLLBACK IMMEDIATE` và `DROP DATABASE` để có thể chạy lại script nhiều lần (idempotent) không báo lỗi.
- Tạo mới `COM2035_PS45303_NguyenTanLuc`, chuyển ngữ cảnh bằng `USE`, bật `SET ANSI_NULLS ON`, `SET QUOTED_IDENTIFIER ON` và `SET DATEFORMAT ymd` để mọi chuỗi ngày `YYYY-MM-DD` được phân tích chính xác.

### 1.2. Tạo bảng & Khóa ngoại (phục vụ tạo Model EER / Database Diagram)
- **Bảng `dbo.the_thu_vien` (Thẻ thư viện):**
  - `Mathe VARCHAR(5) NOT NULL` — Khóa chính `PK_the_thu_vien` (đáp ứng `UQ, NN`).
  - `Ho_ten NVARCHAR(50) NOT NULL`, `Dia_chi NVARCHAR(50) NULL`.
  - *Lưu ý kỹ thuật:* SQL Server mặc định collation `SQL_Latin1_General_CP1_CI_AS`, nên dùng `NVARCHAR(50)` kèm tiền tố `N'...'` khi `INSERT` để lưu chính xác dấu tiếng Việt (Unicode).
- **Bảng `dbo.phieu_muon_sach` (Phiếu mượn sách):**
  - `So_phieu INT NOT NULL` — Khóa chính `PK_phieu_muon_sach` (không dùng `IDENTITY` vì dữ liệu mẫu truyền trực tiếp `1..6`).
  - `Ngay_muon DATETIME NOT NULL`, `Ngay_tra DATETIME NULL`, `SL_muon INT NOT NULL`.
  - `mathe VARCHAR(5) NOT NULL` — Khóa ngoại `FK_phieu_muon_sach_the_thu_vien` tham chiếu `dbo.the_thu_vien(Mathe)` để SSMS tự vẽ liên kết `1 — ∞` trong Database Diagram.
  - *Lưu ý kỹ thuật:* Không đặt ràng buộc `CHECK (SL_muon <= 5)` ở cấp bảng để Trigger ở Bài 2.3 chịu trách nhiệm kiểm tra và có thể kiểm thử trực tiếp khi `INSERT`.

### 1.3. Nhập dữ liệu mẫu bằng `INSERT INTO`
- Nạp đủ **7 dòng** vào `dbo.the_thu_vien` (`The01`..`The07`, giữ `NULL` cho `Dia_chi` của `The04`, `The06`, `The07`).
- Nạp đủ **6 dòng** vào `dbo.phieu_muon_sach` (`So_phieu` `1`..`6`, giữ `NULL` cho `Ngay_tra` của phiếu `3` và `4`).
- Truy vấn `SELECT *` kiểm tra dữ liệu mẫu của cả hai bảng sau khi nạp.

---

## Bài 2: Stored Procedure, Function, Trigger & View

### 2.1. Stored Procedure `dbo.sp_HienThiBanDocTheoSLMuon`
- Nhận tham số `@SL_muon INT`, kết nối `the_thu_vien` với `phieu_muon_sach` qua `Mathe = mathe`, lọc `pm.SL_muon > @SL_muon` và trả về 3 cột: `Mathe`, `Ho_ten`, `SL_muon`.
- Kiểm thử thực thi (`EXEC`):
  - `EXEC dbo.sp_HienThiBanDocTheoSLMuon @SL_muon = 2;` → trả về 2 dòng (`The03` – Trần Thị Hương: `3` và `4`).
  - `EXEC dbo.sp_HienThiBanDocTheoSLMuon @SL_muon = 1;` → trả về 4 dòng (`The01`: `2`, `The03`: `3`, `The03`: `4`, `The05`: `2`).

### 2.2. Scalar Function `dbo.fn_TongSLSachMuon`
- Nhận tham số `@Mathe VARCHAR(5)`, trả về `INT` bằng `ISNULL(SUM(SL_muon), 0)` để bạn đọc chưa mượn sách trả về `0` thay vì `NULL`.
- Truy vấn hiển thị tất cả 7 bạn đọc gồm `Mathe`, `Ho_ten`, `TongSL_SachMuon` (tính bằng `dbo.fn_TongSLSachMuon(Mathe)`):
  - `The01 = 3`, `The02 = 1`, `The03 = 7`, `The04 = 0`, `The05 = 2`, `The06 = 0`, `The07 = 0`.

### 2.3. Trigger `dbo.trg_KiemTraSLMuon`
- Trigger `AFTER INSERT` trên `dbo.phieu_muon_sach`, kiểm tra theo tập (`IF EXISTS (SELECT 1 FROM inserted WHERE SL_muon > 5)`), nếu vi phạm thì `ROLLBACK TRANSACTION` và gọi `RAISERROR` thông báo lỗi.
- Hai trường hợp kiểm thử trong script:
  1. **Trường hợp vi phạm (`SL_muon = 6 > 5`):** Câu `INSERT` bọc trong `TRY...CATCH` bị Trigger chặn & rollback, trả về thông báo lỗi ở cột `ThongBaoLoi`.
  2. **Trường hợp hợp lệ (`SL_muon = 4 <= 5`):** Thêm thành công phiếu `So_phieu = 7` cho `The04` và hiển thị lại bảng `phieu_muon_sach` để xác nhận.

### 2.4. View `dbo.BanDocChuaTra` & Cập nhật qua View
- Định nghĩa View `dbo.BanDocChuaTra` chọn toàn bộ 5 cột của `dbo.phieu_muon_sach` với điều kiện `WHERE Ngay_tra IS NULL`.
- *Lưu ý kỹ thuật:* Không dùng `WITH CHECK OPTION` để câu lệnh `UPDATE Ngay_tra` thông qua View thực thi thành công.
- Trình tự câu lệnh kiểm thử trong script:
  1. Xem dữ liệu `dbo.BanDocChuaTra` **trước khi cập nhật** (gồm phiếu `3`, `4`, `7`).
  2. Thực hiện cập nhật ngày trả là `'2023-06-03'` cho mã thẻ `'The02'` (`Ngay_tra IS NULL`) thông qua View `dbo.BanDocChuaTra`.
  3. Xem lại View `dbo.BanDocChuaTra` **sau khi cập nhật** (phiếu `4` của `The02` không còn nằm trong danh sách chưa trả).
  4. Kiểm chứng trực tiếp trên bảng gốc `dbo.phieu_muon_sach` (`WHERE mathe = 'The02'`) xác nhận `Ngay_tra = 2023-06-03 00:00:00.000`.

---

## Hướng dẫn mở Model EER (Database Diagram) trong SSMS
1. Kết nối vào `.\SQLEXPRESS` trên SSMS.
2. Mở rộng `Databases` → `COM2035_PS45303_NguyenTanLuc`.
3. Chuột phải vào **Database Diagrams** → chọn **New Database Diagram** (chọn **Yes** nếu SSMS hỏi tạo đối tượng hỗ trợ diagram).
4. Chọn cả 2 bảng `the_thu_vien` và `phieu_muon_sach` → bấm **Add** → SSMS sẽ tự vẽ quan hệ khóa ngoại `1 — ∞` giữa `Mathe` và `mathe`.
