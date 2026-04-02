CREATE TABLE accounts (
	account_id SERIAL PRIMARY KEY,
	owner_name VARCHAR(100),
	balance NUMERIC(12, 2),
	status VARCHAR(10) DEFAULT 'ACTIVE'
);

CREATE TABLE transactions (
	trans_id SERIAL PRIMARY KEY,
	from_account INT REFERENCES accounts(account_id),
	to_account INT REFERENCES accounts(account_id),
	amount NUMERIC(12,2),
	status VARCHAR(20) DEFAULT 'PENDING',
	created_at TIMESTAMP DEFAULT NOW()
);

INSERT INTO accounts (owner_name, balance) VALUES
('Nguyen Van A', 1500.00),
('Ngo Gia B', 2500.00),
('Quyen Chi C', 3500.00);

-- 1. Viết Transaction hoàn chỉnh thực hiện chuyển 500.00 từ tài khoản A (id=1) sang B (id=2):
-- Dùng SELECT ... FOR UPDATE để khóa cả hai tài khoản
-- Thực hiện các kiểm tra hợp lệ
-- Cập nhật số dư và ghi log giao dịch
-- COMMIT nếu thành công, ROLLBACK nếu bất kỳ điều kiện nào sai

BEGIN;
DO $$
DECLARE 	
	v_balance_from NUMERIC;
	v_balance_to NUMERIC;
	v_amount NUMERIC := 500.00;
BEGIN
	-- khoá tài khoản A
	SELECT balance INTO v_balance_from FROM accounts WHERE account_id = 1 FOR UPDATE;
	-- khoá tài khoản b
	SELECT balance INTO v_balance_to FROM accounts WHERE account_id = 2 FOR UPDATE;
	-- Kiểm tra tồn tại 2 tài khoản
	IF v_balance_from IS NULL THEN
		RAISE EXCEPTION 'Tài khoản gửi không tồn tại';
	END IF;
	IF v_balance_to IS NULL THEN
		RAISE EXCEPTION 'Tài khoản nhận không tồn tại';
	END IF;
	-- Kiểm tra trạng thái 2 tài khoản
	IF (SELECT status FROM accounts WHERE account_id = 1) != 'ACTIVE' THEN
		RAISE EXCEPTION 'Tài khoản gửi không hoạt động';
	END IF;
	IF (SELECT status FROM accounts WHERE account_id = 2) != 'ACTIVE' THEN
		RAISE EXCEPTION 'Tài khoản nhận không hoạt động';
	END IF;
	-- Kiểm tra số dư
	IF v_balance_from < v_amount THEN
		RAISE EXCEPTION 'Số dư gửi không đủ';
	END IF;
	-- Trừ tiền người gửi
	UPDATE accounts SET balance = v_balance_from - v_amount WHERE account_id = 1;
	-- Cộng tiền người nhận
	UPDATE accounts SET balance = v_balance_to + v_amount WHERE account_id = 2;
	-- Ghi log
	INSERT INTO transactions (from_account, to_account, amount, status) VALUES
	(1, 2, v_amount, 'SUCCESS');
EXCEPTION
	WHEN OTHERS THEN
		INSERT INTO transactions (from_account, to_account, amount, status) VALUES
		(1, 2, v_amount, 'FAILED');
		RAISE NOTICE 'Giao dịch thất bại: %', SQLERRM;
END $$;

COMMIT;

SELECT * FROM accounts;
SELECT * FROM transactions;

-- 2. Mô phỏng lỗi thực tế
UPDATE accounts SET status = 'LOCKED' WHERE account_id = 1;
-- chạy lại transaction
-- NOTICE:  Giao dịch thất bại: Tài khoản gửi không hoạt động
-- COMMIT
SELECT * FROM accounts;
SELECT * FROM transactions;
