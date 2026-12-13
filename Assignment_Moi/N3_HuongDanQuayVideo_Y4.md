# Hướng dẫn thực hiện Video Y4 (N3) & Đóng gói nộp bài LMS (Phiên bản mở rộng 8 bảng)

**Môn học:** COM2034 — Quản trị Cơ sở dữ liệu với SQL Server  
**Sinh viên:** Nguyễn Tấn Lực · **MSSV:** PS45303 · **Tài khoản đăng nhập:** `LucNTPS45303`  
**CSDL thực hành:** `QLNHATRO_LucNTPS45303` trên `.\SQLEXPRESS` (8 bảng, 9 FK, 12 chỉ mục, 10 SP, 2 Hàm, 3 View, 2 Trigger)

---

## Phần 1: Chuẩn bị tên máy tính (Bắt buộc theo trang 8 đề bài)

Đề bài yêu cầu: *"Sinh viên thay đổi tên máy tính là tên đăng nhập của mình và thực hiện quay video trên máy tính đó."*

1. Mở **PowerShell (Run as Administrator)** và kiểm tra tên máy hiện tại (hiện đang là `lcnguy`):
   ```powershell
   hostname
   ```
2. Đổi tên máy tính sang `LucNTPS45303` và khởi động lại máy:
   ```powershell
   Rename-Computer -NewName "LucNTPS45303" -Restart
   ```
3. Sau khi máy khởi động lại, mở PowerShell kiểm tra chắc chắn `hostname` hiển thị `LucNTPS45303`, và dịch vụ `SQL Server (SQLEXPRESS)` đang ở trạng thái `Running`:
   ```powershell
   hostname
   Get-Service 'MSSQL$SQLEXPRESS'
   ```
4. Nếu cần cập nhật tên instance nội bộ trong SQL Server sau khi đổi tên máy, mở SSMS bằng **Windows Authentication** vào `.\SQLEXPRESS` và kiểm tra:
   ```sql
   SELECT @@SERVERNAME AS TenInstanceHienTai, SERVERPROPERTY('MachineName') AS TenMayTinh;
   ```

---

## Phần 2: Kịch bản quay Video thao tác Y4 trên SSMS (~3–5 phút)

Mở phần mềm quay màn hình (OBS Studio, Camtasia hoặc Xbox Game Bar), bắt đầu ghi hình toàn màn hình và thực hiện lần lượt 4 bước sau:

### Bước 1: Chứng minh tên máy & tổng quan CSDL 8 bảng
- Mở PowerShell/CMD gõ `hostname` (hiển thị `LucNTPS45303`).
- Mở **SQL Server Management Studio (SSMS)**, kết nối `.\SQLEXPRESS` bằng **Windows Authentication**.
- Mở rộng **Databases → QLNHATRO_LucNTPS45303**:
  - **Tables**: cho thấy đủ 8 bảng (`LOAINHA`, `NGUOIDUNG`, `NHATRO`, `DANHGIA` và 4 bảng mở rộng `TIENICH`, `NHATRO_TIENICH`, `HINHANH_NHATRO`, `LICHHEN_XEMPHONG`).
  - **Views**: `vw_Top10NhaTro`, `vw_ThongKeNhaTroTheoQuan`, `vw_ChiTietNhaTroDayDu`.
  - **Programmability → Stored Procedures & Functions**: 10 SP và 2 Hàm (`fn_MaNguoiDung`, `fn_DemDanhGia`).

### Bước 2: Trình bày & chạy lại `Y4_1_TaoNguoiDung_PhanQuyen.sql`
- Mở tệp `Assignment_Moi\Y4_1_TaoNguoiDung_PhanQuyen.sql` trong SSMS và nhấn **F5 (Execute)** để chứng minh tạo & phân quyền 2 tài khoản:
  - `Admin_LucNTPS45303` (Mật khẩu: `Admin@LucNT45303!`)
  - `User_LucNTPS45303` (Mật khẩu: `User@LucNT45303!`)
- Trong **Object Explorer**:
  - Mở **Security → Logins**: cho thấy `Admin_LucNTPS45303` và `User_LucNTPS45303`.
  - Mở **Databases → QLNHATRO_LucNTPS45303 → Security → Users**: mở **Properties** từng user để trình bày:
    - `Admin_LucNTPS45303` thuộc role `db_owner` duy nhất trong `QLNHATRO_LucNTPS45303`, không có server role `sysadmin`.
    - `User_LucNTPS45303` được cấp quyền `SELECT/INSERT/UPDATE/DELETE/REFERENCES` trên 8 bảng, `SELECT` trên 3 View + `fn_DemDanhGia`, và `EXECUTE` trên 10 SP + `fn_MaNguoiDung`.

### Bước 3: Kết nối bằng tài khoản Thứ nhất (`Admin_LucNTPS45303`) & Sao lưu CSDL
- Bấm **Connect → Database Engine**:
  - Server name: `.\SQLEXPRESS`
  - Authentication: **SQL Server Authentication**
  - Login: `Admin_LucNTPS45303` · Password: `Admin@LucNT45303!`
- Kiểm chứng phạm vi quyền:
  - Mở Query trên `QLNHATRO_LucNTPS45303`: chạy `SELECT TOP 10 * FROM dbo.vw_ChiTietNhaTroDayDu;` thành công.
  - Thử mở một CSDL khác (ví dụ `QLNHATRO` hoặc `msdb`) → thấy SQL Server từ chối truy cập.
- Mở tệp `Assignment_Moi\Y4_2_SaoLuuCSDL.sql` **trong tab đang đăng nhập bằng `Admin_LucNTPS45303`**, nhấn **F5 (Execute)** (hoặc chuột phải vào CSDL → **Tasks → Back Up...**).
- Cho thấy thông báo sao lưu thành công (`BACKUP DATABASE successfully processed ...`) và tệp `QLNHATRO_LucNTPS45303_Backup.bak`.

### Bước 4: Kết nối bằng tài khoản Thứ hai (`User_LucNTPS45303`) & Kiểm chứng quyền
- Kết nối phiên SSMS mới với Login `User_LucNTPS45303` · Password `User@LucNT45303!`.
- Mở Query mới trên `QLNHATRO_LucNTPS45303` và chạy đoạn kiểm chứng:
  ```sql
  -- 1. Thao tác nghiệp vụ được cấp quyền (Thành công)
  EXEC dbo.usp_TimNhaTro @Quan = N'Cầu Giấy';
  SELECT * FROM dbo.fn_DemDanhGia(1);
  SELECT * FROM dbo.vw_Top10NhaTro;
  SELECT * FROM dbo.vw_ThongKeNhaTroTheoQuan;

  -- 2. Thử lệnh quản trị / sao lưu không được cấp quyền (Bị từ chối Msg 262)
  CREATE TABLE dbo.TestKhongCoQuyen (Id int);
  BACKUP DATABASE [QLNHATRO_LucNTPS45303] TO DISK = N'test.bak';
  ```
- Dừng quay video và lưu tệp `.mp4` (ví dụ `Assignment_Moi\N3_Video_Y4_LucNTPS45303.mp4`, khuyến nghị dung lượng < 25 MB để tổng gói zip < 50 MB).

---

## Phần 3: Đóng gói tự động nộp bài lên LMS

Sau khi có tệp video `.mp4`, mở PowerShell và chạy công cụ đóng gói tự động có sẵn trong `Assignment_Moi\`:

1. **Kiểm tra trước (Dry-Run):**
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\Assignment_Moi\DongGoi_NopBai_LMS.ps1 -VideoPath ".\Assignment_Moi\N3_Video_Y4_LucNTPS45303.mp4" -DryRun
   ```
2. **Đóng gói tạo file `.zip` nộp LMS:**
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\Assignment_Moi\DongGoi_NopBai_LMS.ps1 -VideoPath ".\Assignment_Moi\N3_Video_Y4_LucNTPS45303.mp4"
   ```
3. Script tự động:
   - Gom đủ 13 tệp `.sql`, `ERD_QLNHATRO.drawio`, thư mục `N1_CSDL\` (`.mdf`, `_log.ldf`, `_Backup.bak`), báo cáo gốc `N2_BaoCao_COM2034_LucNTPS45303.docx` và video `.mp4`.
   - Loại trừ tuyệt đối `COM2034_Assignment.pdf`, các file `.ps1` và `.md`.
   - Kiểm tra tổng dung lượng gói nén **< 50 MB** và tạo ra `COM2034_LucNTPS45303_Assignment.zip` (hoặc truyền `-OutputName "LucNTPS45303_Assignment.zip"` nếu giảng viên lớp yêu cầu mẫu ở trang 1 đề bài).
