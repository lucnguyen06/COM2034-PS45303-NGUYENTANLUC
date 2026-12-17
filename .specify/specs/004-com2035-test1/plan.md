# Technical Plan: COM2035 Bảo vệ — Test 1 (`COM2035_PS45303_NguyenTanLuc_bv`)

## 1. Architecture & Deliverables
- `bvc/COM2035_PS45303_Test1.sql` — Toàn bộ lời giải T-SQL thuần (không chú thích `--`/`/* */`, không `PRINT`), lưu định dạng UTF-8 BOM để mở trên SSMS không lỗi font tiếng Việt.
- `bvc/GiaiThich_COM2035_PS45303_Test1.md` — Giải thích chi tiết từng bài, phân tích các điểm kỹ thuật và hướng dẫn mở Database Diagram (Model EER) trong SSMS.
- `bvc/EER_COM2035_PS45303_NguyenTanLuc_bv.drawio` — Sơ đồ Model EER định dạng Draw.io (Crow's Foot `0..1 — 0..*`) mô tả 2 bảng `phong_ban` và `Nhan_vien`.
- `bvc/EER_COM2035_PS45303_NguyenTanLuc_bv.png` — Hình ảnh sơ đồ EER độ phân giải cao để xem nhanh hoặc chèn báo cáo.

## 2. Key Technical Decisions
1. **Unicode tiếng Việt trên SQL Server (`SQL_Latin1_General_CP1_CI_AS`):**
   - Đề ghi `Varchar(50)` theo phong cách MySQL, nhưng trên SQL Server cần dùng `NVARCHAR(50)` cho `Ten_PB`, `Ho_NV`, `Ten_NV` kèm tiền tố `N'...'` trong `INSERT INTO` để giữ nguyên dấu tiếng Việt.
2. **Xử lý cột `Ngay_Vao` thiếu trong bảng dữ liệu mẫu trang 2:**
   - Giữ đúng định nghĩa cột `Ngay_Vao DATE NULL` từ trang 1 và cung cấp dữ liệu `Ngay_Vao` chuẩn `YYYY-MM-DD` (kết hợp `SET DATEFORMAT ymd;`) cho 7 nhân viên mẫu để Stored Procedure Bài 2.1 (`Ngay_Vao > @Ngay_Vao`) có dữ liệu kiểm thử rõ ràng.
3. **Khóa ngoại cho phép `NULL` (`0..1 — 0..*`):**
   - Cột `Nhan_vien.MaPB VARCHAR(5) NULL` gắn khóa ngoại `FK_Nhan_vien_phong_ban` tham chiếu `dbo.phong_ban(MaPB)`. Nhờ cho phép `NULL`, các nhân viên chưa điều động (`NV06`, `NV07`) hợp lệ ở khóa ngoại trong khi mọi giá trị khác `NULL` vẫn được đảm bảo toàn vẹn tham chiếu.
4. **Kiểm tra lương `> 5,000,000` hoàn toàn qua Trigger `AFTER INSERT`:**
   - Không đặt `CHECK (Luong > 5000000)` ở cấp bảng vì `CHECK` chạy trước `AFTER INSERT` trigger và không tương thích với dữ liệu mẫu `Luong = NULL` của `NV06`, `NV07`.
   - Trigger `dbo.trg_KiemTraLuongNhanVien` dùng điều kiện `IF EXISTS (SELECT 1 FROM inserted WHERE Luong IS NULL OR Luong <= 5000000)` để kiểm tra theo tập (set-based), xử lý cả giá trị biên `= 5000000` và `NULL`.
   - Câu `INSERT` vi phạm trong khối kiểm thử được bọc trong `BEGIN TRY ... END TRY BEGIN CATCH ... END CATCH` để hiển thị rõ thông báo lỗi mà không dừng phần còn lại của script.
5. **View `dbo.NV_ChuaDieuDong` có thể `UPDATE`:**
   - Chọn đầy đủ 6 cột của `dbo.Nhan_vien` với `WHERE MaPB IS NULL` (bao quát cả nhân viên hiện tại lẫn nhân viên mới chưa điều động trong tương lai) và **không** đặt `WITH CHECK OPTION` để lệnh `UPDATE dbo.NV_ChuaDieuDong SET MaPB = 'PKT', Luong = 9500000 WHERE MaNV = 'NV06' AND MaPB IS NULL AND Luong IS NULL;` thực thi thành công.
6. **Scalar Function `dbo.fn_TongLuongPhongBan` trả về `BIGINT`:**
   - Dùng `ISNULL(SUM(CAST(Luong AS BIGINT)), 0)` để tránh tràn kiểu `INT` khi cộng tổng lương tiền VND và đảm bảo phòng ban chưa có nhân viên trả về `0`.

## 3. Verification Strategy
- Thực thi `bvc/COM2035_PS45303_Test1.sql` trực tiếp trên `.\SQLEXPRESS` bằng `SQLCMD.EXE -S ".\SQLEXPRESS" -E -C -f 65001` **hai lần liên tiếp** để xác nhận tính idempotent và đối chiếu từng bảng kết quả đầu ra với Acceptance Criteria.
- Kiểm tra byte BOM (`EF BB BF`) của file `.sql` và mở kiểm tra trực quan file ảnh `bvc/EER_COM2035_PS45303_NguyenTanLuc_bv.png` bằng `read_file`.
