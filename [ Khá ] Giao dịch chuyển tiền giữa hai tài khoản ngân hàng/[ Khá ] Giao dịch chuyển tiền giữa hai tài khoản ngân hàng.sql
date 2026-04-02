CREATE TABLE accounts (
	account_id SERIAL PRIMARY KEY,
	owner_name VARCHAR(100),
	balance NUMERIC(10,2)
);

INSERT INTO accounts (owner_name, balance)
VALUES ('A', 500.00), ('B', 300.00);
-- 1. Thực hiện giao dịch chuyển tiền hợp lệ
BEGIN;
	UPDATE accounts 
	SET balance =  balance - 100.00
	WHERE owner_name = 'A';

	UPDATE accounts 
	SET balance =  balance + 100.00
	WHERE owner_name = 'B';
COMMIT;

SELECT * FROM accounts;
-- 2. Thử mô phỏng lỗi và Rollback
BEGIN;
	UPDATE accounts 
	SET balance =  balance - 100.00
	WHERE owner_name = 'A';

	UPDATE accounts 
	SET balance =  balance + 100.00
	WHERE owner_name = 'B_saiid';
ROLLBACK;