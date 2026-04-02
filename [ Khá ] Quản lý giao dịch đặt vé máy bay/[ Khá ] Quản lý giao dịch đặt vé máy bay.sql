CREATE TABLE flights (
	flight_id SERIAL PRIMARY KEY,
	flight_name VARCHAR(100),
	available_seats INT
);

CREATE TABLE bookings (
	booking_id SERIAL PRIMARY KEY,
	flight_id INT REFERENCES flights(flight_id),
	customer_name VARCHAR(100)
);

INSERT INTO flights (flight_name, available_seats)
VALUES ('VN123', 3), ('VN456', 2);

-- 1. Tạo Transaction đặt vé thành công
BEGIN; 
	UPDATE flights 
	SET available_seats = available_seats - 1 
	WHERE flight_name = 'VN123'
	AND available_seats > 0;

	INSERT INTO bookings(flight_id, customer_name) VALUES
	(1, 'Nguyen Van A');
COMMIT;

SELECT * from flights;
SELECT * from bookings;

-- 2. Mô phỏng lỗi và Rollback
BEGIN; 
	UPDATE flights 
	SET available_seats = available_seats - 1 
	WHERE flight_name = 'VN123'
	AND available_seats > 0;

	INSERT INTO bookings(flight_id, customer_name) VALUES
	(3, 'Nguyen Van A');
ROLLBACK;