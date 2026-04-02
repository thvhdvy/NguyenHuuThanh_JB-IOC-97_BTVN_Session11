-- Bảng tài khoản ngân hàng
CREATE TABLE tai_khoan (
    id VARCHAR(10) PRIMARY KEY,
    ten_tai_khoan VARCHAR(100) NOT NULL,
    so_du DECIMAL(15,2) NOT NULL DEFAULT 0,
    trang_thai VARCHAR(20) DEFAULT 'ACTIVE',
    ngay_tao TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Bảng giao dịch
CREATE TABLE giao_dich (
    id SERIAL PRIMARY KEY,
    tai_khoan_nguoi_gui VARCHAR(10),
    tai_khoan_nguoi_nhan VARCHAR(10),
    so_tien DECIMAL(15,2),
    loai_giao_dich VARCHAR(50),
    thoi_gian TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    trang_thai VARCHAR(20),
    mo_ta TEXT
);

-- Bảng vé xem phim (cho phần Isolation Levels)
CREATE TABLE ve_phim (
    id SERIAL PRIMARY KEY,
    suat_chieu_id VARCHAR(10),
    ten_phim VARCHAR(100),
    so_luong_con INT NOT NULL,
    gia_ve DECIMAL(10,2),
    ngay_chieu DATE
);

-- Thêm dữ liệu tài khoản
INSERT INTO tai_khoan (id, ten_tai_khoan, so_du, trang_thai) VALUES 
('TK001', 'Nguyen Van A', 5000000, 'ACTIVE'),
('TK002', 'Tran Thi B', 3000000, 'ACTIVE'),
('TK003', 'Le Van C', 1000000, 'LOCKED'),
('TK004', 'Pham Thi D', 2000000, 'ACTIVE'),
('TK005', 'Bank Fee Account', 0, 'ACTIVE');

-- Thêm dữ liệu vé phim
INSERT INTO ve_phim (suat_chieu_id, ten_phim, so_luong_con, gia_ve, ngay_chieu) VALUES 
('SC001', 'Avengers: Endgame', 5, 80000, '2024-01-15'),
('SC002', 'Spider-Man: No Way Home', 3, 75000, '2024-01-16'),
('SC003', 'The Batman', 1, 85000, '2024-01-17'); 

-- PHẦN 1: TRANSACTION CƠ BẢN - CHUYỂN KHOẢN NGÂN HÀNG 
-- Bài 1.1: Vấn đề không dùng Transaction
-- Tình huống: Chuyển 1.000.000đ từ TK001 sang TK002
-- Code có vấn đề (KHÔNG an toàn):
UPDATE tai_khoan SET so_du = so_du - 1000000 WHERE id = 'TK001';
-- Giả sử dòng này bị lỗi syntax hoặc mất điện
UPDAT tai_khoan SET so_du = so_du + 1000000 WHERE id = 'TK002';  -- Lỗi cố ý

-- 1. Chạy các lệnh trên và quan sát kết quả
-- 2. Kiểm tra số dư TK001 và TK002 sau khi chạy
SELECT * FROM tai_khoan
-- số dư của TK001 giảm 1000000
-- 3. Giải thích vấn đề xảy ra và tại sao đây là vấn đề "sống còn" trong ngân hàng?
-- Khi chạy lệnh 1, tài khoản 1 trừ tiền, kết thúc, nhưng khi chạy lệnh 2 bị lỗi thì tài khoản 2 không được nhận tiền, 
-- số tiền sẽ mất đi gây ra lỗ hổng

-- Bài 1.2: Giải pháp với Transaction
BEGIN;
DO $$
DECLARE
	v_so_du_gui DECIMAL;
	v_so_du_nhan DECIMAL;
	v_so_tien DECIMAL := 1000.00;
BEGIN
	-- Khoá tài khoản 
	SELECT so_du INTO v_so_du_gui FROM tai_khoan WHERE id = 'TK001' AND trang_thai = 'ACTIVE' FOR UPDATE;
	SELECT so_du INTO v_so_du_nhan FROM tai_khoan WHERE id = 'TK002' AND trang_thai = 'ACTIVE' FOR UPDATE;
	-- Kiểm tra tk tồn tại, ACTIVE
	IF v_so_du_gui IS NULL THEN
		RAISE EXCEPTION 'Tài khoản gửi không tồn tại hoặc không ACTIVE';
	END IF;
	IF v_so_du_gui IS NULL THEN
		RAISE EXCEPTION 'Tài khoản nhận không tồn tại hoặc không ACTIVE';
	END IF;
	-- Kiểm tra số dư
	IF v_so_du_gui < v_so_tien THEN
		RAISE EXCEPTION 'Số dư gửi không đủ';
	END IF;

	-- Trừ tiền tk gửi
	UPDATE tai_khoan SET so_du = v_so_du_gui - v_so_tien WHERE id = 'TK001';
	-- Cộng tiền tk nhận
	UPDATE tai_khoan SET so_du = v_so_du_nhan + v_so_tien WHERE id = 'TK002';
	-- Ghi giao dịch
	INSERT INTO giao_dich(tai_khoan_nguoi_gui, tai_khoan_nguoi_nhan, so_tien, loai_giao_dich, trang_thai, mo_ta) 
	VALUES ('TK001', 'TK002', v_so_tien, 'CHUYEN_TIEN', 'SUCCESS', 'A chuyen tien B');

EXCEPTION
	WHEN OTHERS THEN
		INSERT INTO giao_dich(tai_khoan_nguoi_gui, tai_khoan_nguoi_nhan, so_tien, loai_giao_dich, trang_thai, mo_ta) 
		VALUES ('TK001', 'TK002', v_so_tien, 'CHUYEN_TIEN', 'FAILED', 'A chuyen tien B');
		RAISE NOTICE 'Giao dịch không thành công: %', SQLERRM;
END $$;
COMMIT;

SELECT * FROM tai_khoan;
SELECT * FROM giao_dich;

-- PHẦN 2: STORED PROCEDURE VỚI TRANSACTION 
-- Bài 2.1: Tạo Procedure chuyển khoản hoàn chỉnh
CREATE OR REPLACE FUNCTION chuyen_khoan_an_toan(p_tk_nguoi_gui VARCHAR(10), p_tk_nguoi_nhan VARCHAR(10), p_so_tien DECIMAL)
RETURNS VARCHAR 
LANGUAGE plpgsql
AS $$
DECLARE
	v_so_du_gui DECIMAL;
	v_so_du_nhan DECIMAL;
BEGIN
	-- Khoá tài khoản 
	SELECT so_du INTO v_so_du_gui FROM tai_khoan WHERE id = p_tk_nguoi_gui AND trang_thai = 'ACTIVE' FOR UPDATE;
	SELECT so_du INTO v_so_du_nhan FROM tai_khoan WHERE id = p_tk_nguoi_nhan AND trang_thai = 'ACTIVE' FOR UPDATE;
	-- Kiểm tra tk tồn tại, ACTIVE
	IF v_so_du_gui IS NULL THEN
		RAISE EXCEPTION 'Tài khoản gửi không tồn tại hoặc không ACTIVE';
	END IF;
	IF v_so_du_gui IS NULL THEN
		RAISE EXCEPTION 'Tài khoản nhận không tồn tại hoặc không ACTIVE';
	END IF;
	-- Kiểm tra số dư
	IF v_so_du_gui < p_so_tien THEN
		RAISE EXCEPTION 'Số dư gửi không đủ';
	END IF;

	-- Trừ tiền tk gửi
	UPDATE tai_khoan SET so_du = v_so_du_gui - p_so_tien WHERE id = p_tk_nguoi_gui;
	-- Cộng tiền tk nhận
	UPDATE tai_khoan SET so_du = v_so_du_nhan + p_so_tien WHERE id = p_tk_nguoi_nhan;
	-- Ghi giao dịch
	INSERT INTO giao_dich(tai_khoan_nguoi_gui, tai_khoan_nguoi_nhan, so_tien, loai_giao_dich, trang_thai, mo_ta) 
	VALUES (p_tk_nguoi_gui, p_tk_nguoi_nhan, p_so_tien, 'CHUYEN_TIEN', 'SUCCESS', NULL);
	RETURN 'Chuyển tiền thành công';
EXCEPTION
	WHEN OTHERS THEN
		INSERT INTO giao_dich(tai_khoan_nguoi_gui, tai_khoan_nguoi_nhan, so_tien, loai_giao_dich, trang_thai, mo_ta) 
		VALUES (p_tk_nguoi_gui, p_tk_nguoi_nhan, p_so_tien, 'CHUYEN_TIEN', 'FAILED', 'A chuyen tien B');
		RETURN 'Chuyển tiền thất bại: ' || SQLERRM;
		RAISE;
END;
$$;

-- Bài 2.2: Test các trường hợp thực tế

-- Yêu cầu: Chạy các test case sau và ghi nhận kết quả:

-- TH1: Chuyển thành công

SELECT chuyen_khoan_an_toan('TK001', 'TK002', 500000);

-- TH2: Số dư không đủ

SELECT chuyen_khoan_an_toan('TK001', 'TK002', 10000000);

-- TH3: Tài khoản bị khóa

SELECT chuyen_khoan_an_toan('TK003', 'TK001', 100000);

-- TH4: Tài khoản không tồn tại

SELECT chuyen_khoan_an_toan('TK999', 'TK001', 100000);

-- Kiểm tra dữ liệu sau mỗi lần test:

SELECT * FROM tai_khoan ORDER BY id;
SELECT * FROM giao_dich ORDER BY thoi_gian DESC;

-- PHẦN 3: ISOLATION LEVELS - BÀI TOÁN BÁN VÉ & CẠNH TRANH DỮ LIỆU 

-- Bài 3.1: Mô phỏng "Race Condition" trong bán vé

-- Tình huống: 2 khách hàng cùng mua vé cuối cùng của suất chiếu SC003
-- Cửa sổ 1 (User A):
-- Mở Terminal/Cửa sổ kết nối PostgreSQL thứ nhất
BEGIN;
-- Bước 1: Kiểm tra số lượng vé
SELECT so_luong_con FROM ve_phim WHERE suat_chieu_id = 'SC003';
-- Bước 2: Giả sử User A quyết định mua, nhưng chưa UPDATE ngay
-- (Đợi 10 giây để User B kịp chạy)
SELECT pg_sleep(10);
-- Bước 3: Trừ vé
UPDATE ve_phim SET so_luong_con = so_luong_con - 1 
WHERE suat_chieu_id = 'SC003' AND so_luong_con > 0;
COMMIT;

-- Cửa sổ 2 (User B - chạy NGAY SAU khi User A bắt đầu):
-- Mở Terminal/Cửa sổ kết nối PostgreSQL thứ hai
BEGIN;
-- Bước 1: Cũng kiểm tra số lượng vé (cùng thời điểm với User A)
SELECT so_luong_con FROM ve_phim WHERE suat_chieu_id = 'SC003';
-- Bước 2: User B quyết định mua ngay lập tức
UPDATE ve_phim SET so_luong_con = so_luong_con - 1 
WHERE suat_chieu_id = 'SC003' AND so_luong_con > 0;
COMMIT;

-- --Yêu cầu:
-- Chạy tuần tự theo hướng dẫn trên
-- Quan sát kết quả cuối cùng của so_luong_con
SELECT so_luong_con FROM ve_phim WHERE suat_chieu_id = 'SC003';
-- Giải thích hiện tượng xảy ra và cho biết đây là "hiện tượng lạ" nào?
-- Hiện tượng Race Condition, hai khối lệnh tranh nhau tài nguyên dựa trên dữ liệu đã lỗi thời

-- Bài 3.2: Giải quyết với Isolation Level phù hợp
-- Yêu cầu: Sửa code ở Bài 3.1 bằng cách thay đổi Isolation Level để ngăn chặn hiện tượng trên:
-- SERIALIZABLE
-- Cửa sổ A
SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
BEGIN;
SELECT so_luong_con 
FROM ve_phim 
WHERE suat_chieu_id = 'SC003';
SELECT pg_sleep(10);
UPDATE ve_phim 
SET so_luong_con = so_luong_con - 1
WHERE suat_chieu_id = 'SC003' AND so_luong_con > 0;
COMMIT;

-- 1. Em chọn Isolation Level nào? Tại sao?
-- SERIALIZABLE là mức cao nhất, đảm bảo: Các transaction chạy giống như tuần tự (one-by-one)
-- 2 người mua vé cùng lúc → DB sẽ phát hiện xung đột
-- Một transaction sẽ bị rollback (báo lỗi)

-- 2. Giải thích sự khác biệt giữa READ COMMITTED và REPEATABLE READ trong tình huống này
-- READ COMMITTED (mặc định PostgreSQL)
-- Mỗi lần SELECT thấy dữ liệu mới nhất đã commit. Không ngăn được race condition

-- 3. Khi nào nên dùng SERIALIZABLE?
-- REPEATABLE READ
-- Giữ snapshot cố định trong transaction. Nhưng vẫn không chặn hoàn toàn việc update tranh chấp

-- PHẦN 4: XỬ LÝ LỖI PHỨC TẠP VỚI SAVEPOINT
-- Bài 4.1: Nghiệp vụ "CHUYỂN TIỀN VÀ MUA VÉ"
CREATE OR REPLACE FUNCTION chuyen_tien_va_mua_ve() 
RETURNS VARCHAR
LANGUAGE plpgsql
AS $$
DECLARE 
    v_so_du_gui DECIMAL;
    v_so_du_nhan DECIMAL;
    v_so_du_ngan_hang DECIMAL;
    v_so_tien_chuyen DECIMAL := 1000000.00;
    v_phi DECIMAL := 5000.00;
    v_sl_ve INT;
BEGIN

-- 1. Khoá tài khoản
    SELECT so_du INTO v_so_du_gui 
    FROM tai_khoan 
    WHERE id = 'TK004' AND trang_thai = 'ACTIVE' 
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Tài khoản gửi không tồn tại';
    END IF;

    SELECT so_du INTO v_so_du_nhan 
    FROM tai_khoan 
    WHERE id = 'TK001' AND trang_thai = 'ACTIVE' 
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Tài khoản nhận không tồn tại';
    END IF;

    SELECT so_du INTO v_so_du_ngan_hang 
    FROM tai_khoan 
    WHERE id = 'TK005' AND trang_thai = 'ACTIVE' 
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Tài khoản ngân hàng không tồn tại';
    END IF;

-- ================= SAVEPOINT 0 =================
    SAVEPOINT sp_0;

-- 2. Check tiền
    IF v_so_du_gui < v_so_tien_chuyen + v_phi THEN
        RAISE EXCEPTION 'Không đủ số dư';
    END IF;

-- 3. Chuyển tiền
    BEGIN
        UPDATE tai_khoan 
        SET so_du = so_du - v_so_tien_chuyen 
        WHERE id = 'TK004';

        UPDATE tai_khoan 
        SET so_du = so_du + v_so_tien_chuyen 
        WHERE id = 'TK001';

        RAISE NOTICE 'Chuyển tiền thành công';

    EXCEPTION
        WHEN OTHERS THEN
            ROLLBACK TO sp_0;
            RAISE NOTICE 'Lỗi chuyển tiền: %', SQLERRM;
            RETURN 'Fail ở bước chuyển tiền';
    END;

-- ================= SAVEPOINT 1 =================
    SAVEPOINT sp_1;

-- 4. Trừ phí
    BEGIN
        UPDATE tai_khoan 
        SET so_du = so_du - v_phi 
        WHERE id = 'TK004';

        UPDATE tai_khoan 
        SET so_du = so_du + v_phi 
        WHERE id = 'TK005';

        RAISE NOTICE 'Trừ phí thành công';

    EXCEPTION
        WHEN OTHERS THEN
            ROLLBACK TO sp_1;
            RAISE NOTICE 'Lỗi trừ phí: %', SQLERRM;
            -- vẫn tiếp tục mua vé
    END;

-- ================= SAVEPOINT 2 =================
    SAVEPOINT sp_2;

-- 5. Mua vé
    BEGIN
        SELECT so_luong_con INTO v_sl_ve 
        FROM ve_phim 
        WHERE suat_chieu_id = 'SC001' 
        FOR UPDATE;

        IF v_sl_ve < 2 THEN
            RAISE EXCEPTION 'Không đủ vé';
        END IF;

        UPDATE ve_phim 
        SET so_luong_con = so_luong_con - 2 
        WHERE suat_chieu_id = 'SC001';

        RAISE NOTICE 'Mua vé thành công';

    EXCEPTION
        WHEN OTHERS THEN
            ROLLBACK TO sp_2;
            RAISE NOTICE 'Lỗi mua vé: %', SQLERRM;
            -- không rollback tiền
    END;

    RETURN 'Hoàn tất giao dịch';

END;
$$;

-- Bài 4.2: Test nghiệp vụ phức tạp

-- Yêu cầu:

-- Chạy procedure và quan sát kết quả
-- Kiểm tra dữ liệu ở cả 3 bảng: tai_khoan, giao_dich, ve_phim
-- Thử tạo tình huống lỗi (ví dụ: không đủ vé) để kiểm tra rollback