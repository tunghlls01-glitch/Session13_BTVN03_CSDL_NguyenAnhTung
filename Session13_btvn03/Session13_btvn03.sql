USE SS13_dataALL;
-- Phân tích & Giải pháp: Đề xuất cấu trúc bảng Price_Changes_Log. Xác định thời điểm kích hoạt Trigger và mô tả luồng logic xử lý (OLD/NEW) cho các trường hợp.
/*
-- bảng Price_Changes_Log gồm id, medicine_id, old_price, new_price, status, difference_amount, changed_at
-- thời điểm kích hoạt Trigger em sẽ dùng 2 trigger 
Trigger BEFORE UPDATE: 
em dùng đễ check điều kiện update giá không âm trước mới bắt đầu tới
Trigger AFTER UPDATE
-- để ghi log thay đổi giá sau khi cập nhật thành công hay thất bại.
-- luồng hoạt động logic xử lý OLD / NEW
nếu giá tăng 
thì phải giá mới cập nhật lớn hơn giá cũ 
nếu giảm 
thì giá mới nhỏ hơn giá cũ
không thay đổi thì sửa tên thuốc, tồn kho và không log ra gì.
giá mà không hợp lệ chặn update.
*/
-- tạo bảng lưu 
CREATE TABLE Price_Changes_Log (
	id INT PRIMARY KEY AUTO_INCREMENT,
    medicine_id INT NOT NULL,
    old_price DECIMAL(18,2) NOT NULL,
    new_price DECIMAL(18,2) NOT NULL,
    status VARCHAR(20) NOT NULL,
    difference_amount DECIMAL(18,2) NOT NULL,
    changed_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (medicine_id) REFERENCES Medicines(medicine_id)
);

-- trigge ngăn không cho giá âm
DELIMITER $$
CREATE TRIGGER check_price
BEFORE UPDATE 
ON medicines
FOR EACH ROW 
BEGIN 
	-- hiện báo lỗi khi cập nhật giá bị âm
    IF NEW.price <= 0 THEN
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Lỗi: Giá thuốc mới không hợp lệ';
    END IF;
END $$
DELIMITER ;
-- update giá sau khi check điều kiện
DELIMITER $$
CREATE TRIGGER log_price_new
AFTER UPDATE 
ON medicines
FOR EACH ROW 
BEGIN 
	-- cập nhật giá thay đổi
	IF NEW.price <> OLD.price THEN 
		-- giá tăng
		IF NEW.price > OLD.price THEN
			INSERT INTO Price_Changes_Log (
				medicine_id, 
				old_price, 
				new_price, 
				status, 
				difference_amount, 
				changed_at
			)
			VALUES (
				OLD.medicine_id,
				OLD.price,
				NEW.price,
                'Giá tăng',
				NEW.price - OLD.price,
                NOW()
			);
		ELSE
            INSERT INTO Price_Changes_Log (
				medicine_id, 
				old_price, 
				new_price, 
				status, 
				difference_amount, 
				changed_at
			)
			VALUES (
				OLD.medicine_id,
				OLD.price,
				NEW.price,
                'Giá giảm',
				OLD.price - NEW.price,
                NOW()
			);
		END IF;
    END IF; 	
END $$
DELIMITER ;

-- Kiểm thử: Sử dụng 4 câu lệnh UPDATE trên bảng Medicines để kiểm thử cho các trường hợp: Tăng giá hợp lệ, Giảm giá hợp lệ, Cập nhật tồn kho (giá không đổi - không sinh log), và chặn + thông báo lỗi đúng khi gõ giá mới là số âm.
SELECT * FROM medicines;
SELECT * FROM Price_Changes_Log;
-- giá tăng
UPDATE medicines
SET price = 12002020
WHERE medicine_id = 1;
-- giảm
UPDATE medicines
SET price = 12002
WHERE medicine_id = 1;
-- cập nhật kho
UPDATE medicines
SET stock = 2
WHERE medicine_id = 1;
-- giá âm 
UPDATE medicines
SET price = -12002
WHERE medicine_id = 1;

