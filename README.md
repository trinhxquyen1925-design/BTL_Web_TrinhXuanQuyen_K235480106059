# BÀI TẬP LỚN — Phát triển ứng dụng trên nền Web

## 1. Thông tin sinh viên

| Nội dung | Chi tiết |
|---|---|
| Họ và tên | Trịnh Xuân Quyền |
| Mã sinh viên | K235480106059 |
| Lớp | K59KTP.K01 |
| Học phần | Lập trình Web |
| Đề tài | Hạ tầng máy chủ và triển khai đa tên miền (Multi-domain Hosting) + Node-RED RESTful API |
| Repository | https://github.com/trinhxquyen1925-design/BTL_Web_TrinhXuanQuyen_K235480106059 |

## 2. Các tên miền đã triển khai

| Tên miền | Nội dung |
|---|---|
| https://web1.trinhquyen.id.vn | Website 1: Hạ tầng máy chủ và triển khai đa tên miền |
| https://web2.trinhquyen.id.vn | Website 2: API Xếp loại và Học bổng |
| https://db.trinhquyen.id.vn | phpMyAdmin, quản trị cơ sở dữ liệu `btl_web` |
| https://nodered.trinhquyen.id.vn | Node-RED Editor, flow API |

Tên miền `trinhquyen.id.vn` đã ở trạng thái Active trên Cloudflare. Cả 4 tên miền phụ đều được định tuyến công khai qua một Cloudflare Tunnel duy nhất, tên `btl-web`.

## 3. Kiến trúc hệ thống

```
Trình duyệt
  -> Cloudflare Tunnel (btl-web, 4 route)
  -> Nginx (cổng 80, định tuyến theo Host)
    -> site1 / site2 (tệp tĩnh)
    -> Node-RED (cổng 1880, qua location /api/)
    -> phpMyAdmin (cổng 80 nội bộ)
  -> MariaDB (cổng 3306, cơ sở dữ liệu btl_web)
```

| Dịch vụ | Image | Cổng | Vai trò |
|---|---|---|---|
| nginx | nginx:alpine | 80:80 | Reverse Proxy, Virtual Host |
| nodered | nodered/node-red:latest | 1880:1880 | RESTful API |
| mariadb | mariadb:11 | 3306:3306 | Cơ sở dữ liệu |
| phpmyadmin | phpmyadmin:latest | 8080:80 | Quản trị cơ sở dữ liệu |
| cloudflared | cloudflare/cloudflared:latest | — | Tunnel ra Internet, profile `tunnel` |

## 4. Cấu trúc thư mục

```
BTL_Web_TrinhXuanQuyen_K235480106059/
├── README.md
├── .gitignore
├── .env.example
├── docker-compose.yml
├── nginx/nginx.conf
├── site1/index.html
├── site2/index.html
├── node-red/flows.json
├── mariadb/init.sql
└── images/
```

Tệp `.env` chứa mật khẩu và token Tunnel, đã được đưa vào `.gitignore` và không đưa lên GitHub. Tệp `.env.example` chỉ ghi tên biến và giá trị mẫu để người khác tự điền.

# BÀI TẬP 1: Môi trường ảo hóa Linux, Docker và Nginx

## 4.1. Môi trường làm việc

Máy chủ chạy Windows, sử dụng WSL2 với bản phân phối Ubuntu. Docker Desktop phiên bản 4.92.0, Docker Engine đang chạy, Docker Compose v5.5.1. Mã nguồn được quản lý bằng Git và GitHub CLI (`gh`), đăng nhập bằng device code vì GitHub không còn chấp nhận mật khẩu cho thao tác Git.

Cài đặt Git và GitHub CLI. Kiểm tra phiên bản Git, sau đó cài đặt GitHub CLI bằng apt; phiên bản `gh` là 2.46.0-4. Đăng nhập bằng lệnh `gh auth login`, chọn GitHub.com, giao thức HTTPS, đăng nhập bằng trình duyệt với mã thiết bị, vì GitHub không còn chấp nhận mật khẩu thường cho thao tác Git. Kết quả đăng nhập hiển thị `Logged in as trinhxquyen1925-design`. Repository công khai `BTL_Web_TrinhXuanQuyen_K235480106059` được tạo trên GitHub, sau đó clone repository trống về máy làm việc.

~~~bash
git --version
sudo apt install -y gh
gh --version
gh auth login
git clone https://github.com/trinhxquyen1925-design/BTL_Web_TrinhXuanQuyen_K235480106059.git
~~~

Repository công khai đã tạo xong, trang repository còn trống:

![Repository trống trên GitHub](images/14-repo-trong.png)

Bước đầu tiên là clone repository trống về máy:

![Clone repository](images/01-git-clone.png)

## 4.2. docker-compose.yml

Tệp `docker-compose.yml` khai báo đồng thời 5 dịch vụ trên một network chung `btl_web_net`, dùng volume `mariadb-data` để giữ dữ liệu MariaDB. Dịch vụ `cloudflared` chỉ chạy khi dùng profile `tunnel`.

~~~yaml
services:
  nginx:
    image: nginx:alpine
    container_name: btl-nginx
    ports:
      - "80:80"
    volumes:
      - ./nginx/nginx.conf:/etc/nginx/conf.d/default.conf:ro
      - ./site1:/usr/share/nginx/html/site1:ro
      - ./site2:/usr/share/nginx/html/site2:ro
    depends_on:
      - nodered
      - phpmyadmin
  nodered:
    image: nodered/node-red:latest
    container_name: btl-nodered
    ports:
      - "1880:1880"
    environment:
      - TZ=Asia/Ho_Chi_Minh
    volumes:
      - ./node-red/flows.json:/data/flows.json
  mariadb:
    image: mariadb:11
    container_name: btl-mariadb
    ports:
      - "3306:3306"
    environment:
      - MARIADB_ROOT_PASSWORD=${MARIADB_ROOT_PASSWORD:-root123456}
      - MARIADB_DATABASE=btl_web
      - MARIADB_USER=${MARIADB_USER:-btl_user}
      - MARIADB_PASSWORD=${MARIADB_PASSWORD:-btl123456}
    volumes:
      - mariadb-data:/var/lib/mysql
      - ./mariadb/init.sql:/docker-entrypoint-initdb.d/init.sql:ro
    healthcheck:
      test: ["CMD", "mariadb-admin", "ping", "-h", "localhost"]
      interval: 10s
      timeout: 5s
      retries: 5
  phpmyadmin:
    image: phpmyadmin:latest
    container_name: btl-phpmyadmin
    ports:
      - "8080:80"
    environment:
      - PMA_HOST=mariadb
      - UPLOAD_LIMIT=64M
    depends_on:
      mariadb:
        condition: service_healthy
  cloudflared:
    image: cloudflare/cloudflared:latest
    container_name: btl-cloudflared
    profiles: ["tunnel"]
    command: tunnel --no-autoupdate run --token ${CLOUDFLARE_TUNNEL_TOKEN}
    depends_on:
      - nginx
~~~

Kiểm tra cấu hình bằng lệnh `docker compose config -q`, kết quả in ra `COMPOSE_OK`.

## 4.3. nginx.conf: Reverse Proxy và Virtual Host

Nginx định tuyến theo tên Host trong yêu cầu. Mỗi tên miền phụ có một khối `server` riêng, cùng lắng nghe cổng 80. Các yêu cầu tới `/api/` được chuyển tiếp sang Node-RED, yêu cầu tới tên miền `db` chuyển sang phpMyAdmin, yêu cầu tới tên miền `nodered` chuyển sang Node-RED Editor kèm header WebSocket.

~~~nginx
upstream nodered_upstream {
    server nodered:1880;
}
upstream phpmyadmin_upstream {
    server phpmyadmin:80;
}
server {
    listen 80;
    server_name ~^web1\..+;
    root /usr/share/nginx/html/site1;
    index index.html;
    location / {
        try_files $uri $uri/ =404;
    }
    location /api/ {
        proxy_pass http://nodered_upstream;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
~~~

Kiểm tra bằng lệnh `grep -n "server_name" nginx/nginx.conf`, kết quả đủ 5 khối: `web1`, `web2`, `db`, `nodered` và khối mặc định.

Kiểm tra cú pháp của tệp cấu hình Nginx ngay trong container bằng lệnh `docker compose exec nginx nginx -t`. Kết quả trả về `syntax is ok` và `test is successful`, chứng tỏ cấu hình hợp lệ và Nginx có thể nạp cấu hình mà không gặp lỗi.

~~~bash
docker compose exec nginx nginx -t
# nginx: the configuration file /etc/nginx/nginx.conf syntax is ok
# nginx: configuration file /etc/nginx/nginx.conf test is successful
~~~

![Nginx server_name](images/02-nginx-server-name.png)

## 4.4. Cloudflare Tunnel

Tên miền `trinhquyen.id.vn` được đăng ký tại TENTEN, trạng thái Hoạt động, ngày bắt đầu 2026-09-28 và ngày hết hạn 2028-09-28. Ảnh chụp toàn màn hình trang quản lý tên miền của TENTEN dưới đây cho thấy tên miền, trạng thái và thời hạn sử dụng.

![Tên miền TENTEN](images/12-tenten-moi.png)

Tên miền sau đó được thêm vào tài khoản Cloudflare gói Free và hiển thị trạng thái Active, không cần thay đổi nameserver tại TENTEN.

![Tên miền Active trên Cloudflare](images/13-cloudflare-active.png)

Tunnel `btl-web` được tạo trên Cloudflare Zero Trust, trạng thái Healthy, 1 connector. Thêm 4 route, mỗi route trỏ tới `http://nginx:80`, gồm `web1`, `web2`, `db`, `nodered`. Khi chạy, dùng lệnh sau trong thư mục dự án:

~~~bash
docker compose --profile tunnel up -d
docker ps
~~~

Kết quả `docker ps` cho thấy đủ 5 container `btl-nginx`, `btl-nodered`, `btl-mariadb` (healthy), `btl-phpmyadmin` và `btl-cloudflared` đang chạy. Log của `btl-cloudflared` báo TCP Connectivity PASS, Cloudflare API PASS và chuyển sang HTTP/2 do QUIC bị chặn, Tunnel vẫn kết nối bình thường. Định tuyến của Tunnel và bản ghi DNS phải đồng bộ với nhau: khi route trong Tunnel và bản ghi DNS không khớp, tên miền báo lỗi 1033 hoặc 1016 dù container vẫn chạy bình thường; sau khi xóa rồi thêm lại các route `web1` và `web2` trong Tunnel `btl-web`, Cloudflare tạo lại bản ghi đúng dạng Tunnel và các tên miền hoạt động bình thường.

![Docker ps](images/03-docker-ps.png)

![Tunnel Routes](images/04-tunnel-routes.png)

## 4.5. Kiểm tra Website 1 qua tên miền

Mở `https://web1.trinhquyen.id.vn` trên trình duyệt, trang hiển thị đầy đủ thông tin sinh viên, sơ đồ 5 thành phần hệ thống và danh sách 4 tên miền. Nút chuyển tên miền phụ đổi tiền tố `web2`, `db`, `nodered` và nút kiểm tra gọi `fetch("/api/ping")`.

![Website 1](images/05-web1.png)

Nội dung tệp `site1/index.html` hiển thị đúng tiêu đề, bảng thông tin sinh viên và các nút kiểm tra:

![Kiểm tra nội dung site1/index.html](images/15-site1-noi-dung.png)

## 4.6. Tổng kết và bài học kinh nghiệm — Bài tập 1

- Khi triển khai trên máy đã có sẵn container, cần kiểm tra cổng và dừng các container cũ trước khi chạy bộ container mới, tránh xung đột cổng 80, 1880, 3306, 8080.
- Quyền truy cập Docker socket trong WSL cần được cấu hình đúng nhóm người dùng, nếu không lệnh Docker chỉ chạy được với sudo.
- Định tuyến Cloudflare Tunnel cần đồng bộ giữa route trong Tunnel và bản ghi DNS; khi route và DNS không khớp, tên miền báo lỗi 1033/1016 dù container vẫn chạy bình thường. Sau khi đồng bộ lại route, tên miền hoạt động bình thường.
- Bài học: kiểm tra từng tầng riêng biệt — container, Nginx local, Tunnel, DNS — để xác định đúng tầng gây lỗi, thay vì sửa đồng thời nhiều chỗ.

# BÀI TẬP 2: Node-RED RESTful API — Thuật toán Xếp loại và Học bổng

## 5.1. Thuật toán tự thiết kế

Dữ liệu đầu vào gồm 10 sinh viên, mỗi sinh viên có mã số, họ tên, điểm trung bình, điểm rèn luyện và số tín chỉ. Dữ liệu này được dùng chung trong Node-RED và trong tệp `mariadb/init.sql`, để đối chiếu API với cơ sở dữ liệu.

Quy tắc xếp loại:

- Điểm trung bình từ 9 trở lên: Xuất sắc; từ 8: Giỏi; từ 7: Khá; từ 5: Trung bình; còn lại: Yếu.
- Nếu điểm rèn luyện dưới 50 thì hạ một bậc xếp loại.
- Học bổng chỉ xét khi số tín chỉ từ 15 trở lên và điểm rèn luyện từ 80 trở lên: Xuất sắc được 100%, tương đương 1.500.000 đồng; Giỏi được 50%, tương đương 750.000 đồng.
- Sắp xếp giảm dần theo điểm trung bình, trường hợp bằng điểm thì điểm rèn luyện cao hơn xếp trước, sau đó gán thứ hạng.
- Kết quả trả về kèm thống kê: tổng số sinh viên, điểm trung bình chung, điểm cao nhất, điểm thấp nhất, số sinh viên đạt học bổng và tổng tiền học bổng.

Ba endpoint được xây dựng bằng các node `http in`, `function` và `http response`:

| Endpoint | Phương thức | Chức năng |
|---|---|---|
| `/api/hocbong` | GET | Trả danh sách đã xếp loại, có lọc theo `search`, `xeploai`, `min`, `limit` |
| `/api/tinh-diem` | POST | Tính xếp loại và học bổng cho một sinh viên, sai miền giá trị trả HTTP 400 |
| `/api/ping` | GET | Kiểm tra API đang chạy |

Mỗi endpoint tương ứng với một node `http in` có phương thức và đường dẫn riêng; mỗi luồng đều đi theo thứ tự `http in` rồi `function` rồi `http response`.

| Luồng | Node http in | Phương thức | Đường dẫn |
|---|---|---|---|
| 1 | http in | GET | `/api/hocbong` |
| 2 | http in | POST | `/api/tinh-diem` |
| 3 | http in | GET | `/api/ping` |

Tệp `node-red/flows.json` được kiểm tra bằng `python3 -m json.tool`, kết quả `JSON_OK`, đếm được 3 node `http in`, 3 node `function`, 3 node `http response`, các đường dẫn `/api/hocbong`, `/api/tinh-diem`, `/api/ping` đúng vị trí.

![Flows JSON](images/06-flows-json.png)

## 5.2. Cơ sở dữ liệu MariaDB

Tệp `mariadb/init.sql` tạo cơ sở dữ liệu `btl_web` và bảng `sinhvien` khi volume dữ liệu còn trống, nạp 10 sinh viên khớp với mảng dữ liệu trong Node-RED.

~~~sql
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
INSERT INTO sinhvien (mssv, hoten, lop, diem_tb, diem_rl, tin_chi) VALUES
  ('K235480106059', 'Trinh Xuan Quyen', 'K59KTP.K01', 8.60, 92, 18),
  ('K235480106001', 'Nguyen Van An', 'K59KTP.K01', 9.10, 88, 18),
  ('K235480106006', 'Do Thi Hoa', 'K59KTP.K01', 9.40, 95, 19);
~~~

![init.sql](images/07-init-sql.png)

## 5.3. Website 2: giao diện gọi API

Website 2 gọi API bằng `fetch` tới cùng origin qua Nginx, không gặp lỗi CORS hay Mixed Content vì trang và API cùng chạy qua HTTPS trên cùng tên miền. Đoạn mã chính trong `site2/index.html`:

~~~javascript
fetch("/api/hocbong?" + new URLSearchParams({ search, xeploai, min }))
  .then(r => r.json())
  .then(data => { /* vẽ bảng, thống kê và JSON thô */ });
~~~

Trang có bộ lọc tìm kiếm, xếp loại và điểm tối thiểu, bảng kết quả, 5 ô thống kê và khối JSON thô để đối chiếu. Mở `https://web2.trinhquyen.id.vn`, trang tải được 10 sinh viên, HTTP 200, điểm trung bình chung 7.61, cao nhất 9.4, thấp nhất 4.6, 4 sinh viên đạt học bổng, tổng tiền 4.500.000 đồng. Bộ lọc tìm kiếm đối chiếu theo tên và mã số sinh viên; bộ lọc xếp loại chỉ giữ các sinh viên thuộc đúng xếp loại đã chọn; trường điểm tối thiểu loại các sinh viên dưới ngưỡng. Khối JSON thô hiển thị toàn bộ phản hồi của API để đối chiếu trực tiếp với bảng và các ô thống kê.

![Website 2](images/08-web2.png)

Nội dung tệp `site2/index.html` hiển thị đúng form gọi API, bảng kết quả và khối JSON thô:

![Kiểm tra nội dung site2/index.html](images/16-site2-noi-dung.png)

## 5.4. Kiểm tra phpMyAdmin và Node-RED Editor

Mở `https://db.trinhquyen.id.vn`, đăng nhập phpMyAdmin, bảng `btl_web.sinhvien` hiển thị đủ 10 dòng, khớp với dữ liệu API trả về. Thứ tự và giá trị của 10 dòng khớp với danh sách API trả về, dùng làm căn cứ đối chiếu khi kiểm tra tính đúng đắn của thuật toán.

![phpMyAdmin](images/09-phpmyadmin.png)

Mở `https://nodered.trinhquyen.id.vn`, Node-RED Editor hiển thị flow `BTL Web API` với đủ 3 cặp node `http in`, `function`, `http response` cho 3 endpoint trên. Mỗi flow hiển thị đúng phương thức và đường dẫn của endpoint tương ứng.

![Node-RED](images/10-nodered.png)

## 5.5. Kiểm tra endpoint POST

Form tính điểm gửi POST tới `/api/tinh-diem`. Kiểm tra bằng curl qua Nginx trên máy:

~~~bash
curl -s -X POST -H "Content-Type: application/json" \
  -d '{"name":"Test","diemTB":8.5,"diemRL":90,"tinChi":18}' \
  http://127.0.0.1/api/tinh-diem
# {"ok":1,"msg":"thành công","diemTB":8.5,"diemRL":90,"tinChi":18,"xeploai":"Gioi","hocBong":"50%","money":750000}
~~~

Trường hợp sai miền giá trị, ví dụ `diemTB` bằng 99, API trả HTTP 400 kèm `{"ok":0,"msg":"diemTB phải trong 0-10 và diemRL trong 0-100"}`. Gửi cùng dữ liệu hợp lệ qua form trên Website 2 cho cùng kết quả. Trường hợp `diemRL` ngoài 0–100 cũng trả HTTP 400 với thông báo tương tự.

![POST test](images/11-post-test.png)

## 5.6. Tổng kết và bài học kinh nghiệm — Bài tập 2

- Dữ liệu dùng chung giữa Node-RED và MariaDB cần được kiểm tra khớp trước khi chạy, để kết quả API và kết quả phpMyAdmin đối chiếu được với nhau.
- API qua tên miền phụ thuộc vào định tuyến Tunnel và DNS; kiểm tra local đúng chưa đủ, cần kiểm tra lại qua tên miền sau khi thay đổi route.
- Endpoint POST cần kiểm tra cả trường hợp hợp lệ và trường hợp ngoài miền giá trị, đảm bảo trả đúng mã HTTP và thông báo lỗi.
- Bài học: kiểm tra dữ liệu biên — điểm rèn luyện, số tín chỉ, miền giá trị — ngay khi viết thuật toán, không chỉ kiểm tra trường hợp đúng.

## 6. Cách chạy lại dự án

~~~bash
cd ~/BTL_Web_TrinhXuanQuyen_K235480106059
cp .env.example .env
# Điền mật khẩu MariaDB và token Tunnel vào tệp .env trên máy, không đưa tệp này lên GitHub
docker compose --profile tunnel up -d
docker ps
curl -H "Host: web1.trinhquyen.id.vn" http://127.0.0.1/
curl http://127.0.0.1/api/ping
curl "http://127.0.0.1/api/hocbong?limit=2"
~~~

## 6.1. Kiểm tra từng tầng khi có lỗi

Khi tên miền không trả về kết quả đúng, kiểm tra lần lượt từ trong ra ngoài để xác định đúng tầng gây lỗi, thay vì sửa đồng thời nhiều chỗ.

- **Tầng container:** `docker ps` phải thấy đủ 5 container `btl-*`, MariaDB ở trạng thái healthy; xem log của từng container để biết dịch vụ nào dừng.
- **Tầng Nginx local:** `curl` kèm header Host phải trả đúng tiêu đề của từng website; `nginx -t` phải báo cú pháp hợp lệ.
- **Tầng Tunnel:** log của `btl-cloudflared` phải báo kết nối tới Cloudflare thành công và Tunnel `btl-web` ở trạng thái Healthy với đủ 4 route.
- **Tầng DNS:** bản ghi của từng tên miền phụ phải trỏ về đúng Tunnel đang chạy; khi bản ghi còn trỏ về Tunnel đã xóa, tên miền báo lỗi 1033 hoặc 1016.

## 7. Kết quả kiểm tra

- 5 container `btl-*` đều ở trạng thái Up, MariaDB ở trạng thái healthy.
- Kiểm tra local: 2 trang web trả đúng tiêu đề, `/api/ping` trả `ok:1`, `/api/hocbong` trả 10 sinh viên, điểm trung bình chung 7.61, 4 học bổng, tổng 4.500.000 đồng.
- Kiểm tra qua tên miền: `web1`, `web2`, `db`, `nodered` đều mở được trên trình duyệt, bảng phpMyAdmin đủ 10 dòng, Node-RED Editor đủ 3 flow.
- Kiểm tra POST: dữ liệu hợp lệ trả xếp loại Giỏi, học bổng 50%, 750.000 đồng; dữ liệu sai trả HTTP 400.
- Kiểm tra local bằng `curl`: hai website trả đúng tiêu đề khác nhau, `/api/hocbong?limit=2` trả `count` bằng 2 với cùng thống kê 10 sinh viên, điểm trung bình chung 7.61.
- Kiểm tra trên Website 2: bộ lọc tìm kiếm, xếp loại và điểm tối thiểu đều lọc đúng danh sách; form tính điểm gửi POST cho cùng kết quả như kiểm tra bằng `curl`.

Kết quả kiểm tra local bằng `curl` hiển thị đủ tiêu đề của 2 website và JSON của `/api/hocbong`:

![Kiểm tra curl local](images/17-curl-local.png)
