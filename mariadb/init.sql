-- BTL_Web_K235480106059 / mariadb/init.sql
-- Chỉ chạy 1 lần duy nhất khi volume mariadb-data còn trống (lần đầu up).
-- Muốn chạy lại: docker compose down -v  (XÓA HẾT dữ liệu) rồi up lại.
CREATE DATABASE IF NOT EXISTS btl_web;
USE btl_web;

CREATE TABLE IF NOT EXISTS sinhvien (
  id INT AUTO_INCREMENT PRIMARY KEY,
  mssv VARCHAR(20) NOT NULL UNIQUE,
  hoten VARCHAR(100) NOT NULL,
  lop VARCHAR(30) NOT NULL,
  diem_tb DECIMAL(4,2) NOT NULL,
  diem_rl INT NOT NULL,
  tin_chi INT NOT NULL
);

-- Dữ liệu này KHỚP với mảng dssv trong Node-RED (node-red/flows.json),
-- để đối chiếu API <-> phpMyAdmin trong báo cáo.
INSERT INTO sinhvien (mssv, hoten, lop, diem_tb, diem_rl, tin_chi) VALUES
  ('K235480106059', 'Trinh Xuan Quyen', 'K59KTP.K01', 8.60, 92, 18),
  ('K235480106001', 'Nguyen Van An',   'K59KTP.K01', 9.10, 88, 18),
  ('K235480106002', 'Tran Thi Binh',   'K59KTP.K01', 7.80, 85, 17),
  ('K235480106003', 'Le Van Cuong',    'K59KTP.K01', 6.90, 76, 16),
  ('K235480106004', 'Pham Thi Dung',   'K59KTP.K01', 8.20, 79, 15),
  ('K235480106005', 'Hoang Van Em',    'K59KTP.K01', 5.40, 64, 15),
  ('K235480106006', 'Do Thi Hoa',      'K59KTP.K01', 9.40, 95, 19),
  ('K235480106007', 'Vu Van Giang',    'K59KTP.K01', 7.20, 48, 16),
  ('K235480106008', 'Bui Thi Ha',      'K59KTP.K01', 8.90, 90, 18),
  ('K235480106009', 'Dang Van Hung',   'K59KTP.K01', 4.60, 55, 14)
ON DUPLICATE KEY UPDATE hoten = VALUES(hoten);
