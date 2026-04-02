CREATE TABLE products (
	product_id SERIAL PRIMARY KEY,
	product_name VARCHAR(100),
	stock INT,
	price NUMERIC(10, 2)
);

CREATE TABLE orders (
	order_id SERIAL PRIMARY KEY,
	customer_name VARCHAR(100),
	total_amount NUMERIC(10, 2),
	created_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE order_items (
	order_item_id SERIAL PRIMARY KEY,
	order_id INT REFERENCES orders(order_id),
	product_id INT REFERENCES products(product_id),
	quantity INT,
	subtotal NUMERIC(10, 2)
);

INSERT INTO products (product_name, stock, price)
VALUES
('Laptop Dell', 10, 1500.00),
('MacBook Pro', 5, 2500.00);

SELECT * FROM products;
SELECT * FROM orders;
SELECT * FROM order_items;

-- 1. Viết Transaction thực hiện toàn bộ quy trình đặt hàng cho khách "Nguyen Van A"
BEGIN;
DO $$
DECLARE 
	v_stock1 INT;
	v_stock2 INT;
	v_order_id INT;
BEGIN
	-- check stock 1
	SELECT stock INTO v_stock1 FROM products WHERE product_id = 1;
	IF v_stock1 < 2 THEN
		RAISE EXCEPTION 'Sản phẩm 1 không đủ hàng';
	END IF;
	-- check stock 2
	SELECT stock INTO v_stock2 FROM products WHERE product_id = 2;
	IF v_stock1 < 1 THEN
		RAISE EXCEPTION 'Sản phẩm 2 không đủ hàng';
	END IF;
	-- trừ stock 1
	UPDATE products
	SET stock = stock - 2
	WHERE product_id = 1;
	-- trừ stock 2
	UPDATE products
	SET stock = stock - 1
	WHERE product_id = 2;
	-- thêm orders 
	INSERT INTO orders(customer_name, total_amount) VALUES
	('Nguyen Van A', 0)
	RETURNING order_id INTO v_order_id; 
	-- thêm 2 detail
	INSERT INTO order_items(order_id, product_id, subtotal, quantity) VALUES
	(v_order_id, 1, 0, 2), (v_order_id, 2, 0, 1);
	-- UPDATE subtotal 2 detail
	UPDATE order_items oi 
	SET subtotal = p.price * oi.quantity
	FROM products p
	WHERE oi.product_id = p.product_id
	AND oi.order_id = v_order_id;
	-- UPDATE total_amount order
	UPDATE orders
	SET total_amount = (SELECT SUM(subtotal) FROM order_items WHERE order_id = v_order_id)
	WHERE order_id = v_order_id;
END $$;
COMMIT;

-- 2. Mô phỏng lỗi:
UPDATE products
SET stock = 0 
WHERE product_id = 1;

-- ERROR:  Sản phẩm 1 không đủ hàng
-- CONTEXT:  PL/pgSQL function inline_code_block line 10 at RAISE 

