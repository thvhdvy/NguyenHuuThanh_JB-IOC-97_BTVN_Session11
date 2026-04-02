CREATE TABLE accounts (
	account_id SERIAL PRIMARY KEY,
	customer_name VARCHAR(100),
	balance NUMERIC(12,2)
);

CREATE TABLE transactions (
	trans_id SERIAL PRIMARY KEY,
	account_id INT REFERENCES accounts(account_id),
	amount NUMERIC(12,2),
	trans_type VARCHAR(20),
	created_at TIMESTAMP DEFAULT NOW()
);
INSERT INTO accounts(customer_name, balance) VALUES
('Nguyen Van Nam', 10000000.00);

-- 1. Viết Transaction thực hiện rút tiền
BEGIN;
DO $$
DECLARE 
	v_balance NUMERIC;
BEGIN
	SELECT balance INTO v_balance FROM accounts WHERE account_id = 1;
	-- giả sử rút 5000.00
	IF v_balance < 5000.00 THEN
		RAISE EXCEPTION 'Số dư tài khoản không đủ';
	END IF;

	-- trừ số dư
	UPDATE accounts 
	SET balance = balance - 5000.00
	WHERE account_id = 1;

	-- ghi log
	INSERT INTO transactions(account_id, amount, trans_type) VALUES
	(1, 5000.00, 'WITHDRAW');

EXCEPTION 
	WHEN OTHERS THEN 
		RAISE NOTICE 'Lỗi: %',SQLERRM;
		ROLLBACK;
END $$;
COMMIT;

SELECT * FROM transactions;

-- 2.  chèn sai account_id khi ghi logs
BEGIN;
DO $$
DECLARE 
	v_balance NUMERIC;
BEGIN
	SELECT balance INTO v_balance FROM accounts WHERE account_id = 1;
	-- giả sử rút 5000.00
	IF v_balance < 5000.00 THEN
		RAISE EXCEPTION 'Số dư tài khoản không đủ';
	END IF;

	-- trừ số dư
	UPDATE accounts 
	SET balance = balance - 5000.00
	WHERE account_id = 1;

	-- ghi log
	INSERT INTO transactions(account_id, amount, trans_type) VALUES
	(2, 5000.00, 'WITHDRAW');

EXCEPTION 
	WHEN OTHERS THEN 
		RAISE NOTICE 'Lỗi: %',SQLERRM
		ROLLBACK;
END $$;
COMMIT;
-- NOTICE:  Lỗi: insert or update on table "transactions" violates foreign key constraint "transactions_account_id_fkey"
-- ERROR:  invalid transaction termination

-- 3. Kiểm tra tính toàn vẹn dữ liệu
BEGIN;
DO $$
DECLARE 
	v_balance NUMERIC;
BEGIN
	SELECT balance INTO v_balance FROM accounts WHERE account_id = 1;
	-- giả sử rút 5000.00
	IF v_balance < 5000.00 THEN
		RAISE EXCEPTION 'Số dư tài khoản không đủ';
	END IF;

	-- trừ số dư
	UPDATE accounts 
	SET balance = balance - 5000.00
	WHERE account_id = 1;

	-- ghi log
	INSERT INTO transactions(account_id, amount, trans_type) VALUES
	(1, 5000.00, 'WITHDRAW');

EXCEPTION 
	WHEN OTHERS THEN 
		RAISE NOTICE 'Lỗi: %',SQLERRM
		ROLLBACK;
END $$;
COMMIT;

SELECT * FROM transactions;

BEGIN;
DO $$
DECLARE 
	v_balance NUMERIC;
BEGIN
	SELECT balance INTO v_balance FROM accounts WHERE account_id = 1;
	-- giả sử rút 5000.00
	IF v_balance < 5000.00 THEN
		RAISE EXCEPTION 'Số dư tài khoản không đủ';
	END IF;

	-- trừ số dư
	UPDATE accounts 
	SET balance = balance - 5000.00
	WHERE account_id = 1;

	-- ghi log
	INSERT INTO transactions(account_id, amount, trans_type) VALUES
	(1, 5000.00, 'DEPOSIT');

EXCEPTION 
	WHEN OTHERS THEN 
		RAISE NOTICE 'Lỗi: %',SQLERRM
		ROLLBACK;
END $$;
COMMIT;

SELECT * FROM transactions;
select * FROM accounts;