CREATE TABLE customers (
	customer_id SERIAL PRIMARY KEY,
	name VARCHAR(100),
	balance NUMERIC(12, 2)
);

CREATE TABLE products (
	product_id SERIAL PRIMARY KEY,
	product_name VARCHAR(100),
	stock INT,
	price NUMERIC(10, 2)
);

CREATE TABLE orders (
	order_id SERIAL PRIMARY KEY,
	customer_id INT REFERENCES customers(customer_id),
	total_amount NUMERIC(12, 2),
	created_at TIMESTAMP DEFAULT NOW(),
	status VARCHAR(20) DEFAULT 'PENDING'
);

CREATE TABLE order_items (
	item_id SERIAL PRIMARY KEY,
	order_id INT REFERENCES orders(order_id),
	product_id INT REFERENCES products(product_id),
	quantity INT,
	subtotal NUMERIC(10, 2)
);

INSERT INTO customers("name", balance) VALUES ('Tran Thi B', 10000000.00);

INSERT INTO products(product_name, stock, price) VALUES
('Máy lạnh', 10, 5000.00),
('Máy quạt', 10, 1500.00),
('Điều hoà', 10, 1000.00);

-- 1. Viết Transaction hoàn chỉnh thực hiện toàn bộ quy trình trên với khách hàng "Tran Thi B"
BEGIN;

DO $$
DECLARE
    v_order_id INT;
BEGIN
    -- tạo order
    INSERT INTO orders(customer_id, total_amount, status)
    VALUES (1, 0, 'PENDING')
    RETURNING order_id INTO v_order_id;

    -- ===== SP1 =====
    BEGIN
        UPDATE products
        SET stock = stock - 1
        WHERE product_id = 1 AND stock >= 1;

        IF NOT FOUND THEN
            RAISE EXCEPTION 'SP1 hết hàng';
        END IF;

        INSERT INTO order_items(order_id, product_id, quantity, subtotal)
        SELECT v_order_id, 1, 1, price FROM products WHERE product_id = 1;

    EXCEPTION
        WHEN OTHERS THEN
            RAISE NOTICE 'Bỏ qua SP1';
    END;

    -- ===== SP3 =====
    BEGIN
        UPDATE products
        SET stock = stock - 2
        WHERE product_id = 3 AND stock >= 2;

        IF NOT FOUND THEN
            RAISE EXCEPTION 'SP3 không đủ';
        END IF;

        INSERT INTO order_items(order_id, product_id, quantity, subtotal)
        SELECT v_order_id, 3, 2, price * 2 FROM products WHERE product_id = 3;

    EXCEPTION
        WHEN OTHERS THEN
            RAISE NOTICE 'Bỏ qua SP3';
    END;

    -- update total
    UPDATE orders
    SET total_amount = (
        SELECT COALESCE(SUM(subtotal),0)
        FROM order_items
        WHERE order_id = v_order_id
    )
    WHERE order_id = v_order_id;

    -- status
    UPDATE orders
    SET status = CASE 
        WHEN total_amount > 0 THEN 'COMPLETED'
        ELSE 'FAILED'
    END
    WHERE order_id = v_order_id;

END $$;

COMMIT;

-- 2. Mô phỏng lỗi thực tế
UPDATE products
SET stock = 0 WHERE product_id = 1;
-- chạy lại transaction
-- NOTICE:  Bỏ qua SP1
-- COMMIT
