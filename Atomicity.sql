DELIMITER //

CREATE PROCEDURE record_sale(
    IN p_sale_id INT,
    IN p_line_id INT,
    IN p_product_id INT,
    IN p_quantity INT
)
BEGIN
    DECLARE v_category_id INT;
    DECLARE v_unit_price DECIMAL(10, 2);
    DECLARE v_total DECIMAL(10, 2);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK; -- Rollback the transaction in case of an error
        RESIGNAL; -- Rethrow the exception to propagate the error
    END;

    START TRANSACTION;
    UPDATE product
    SET stock_quantity = stock_quantity - p_quantity, total_product_sales = total_product_sales + p_quantity
    WHERE product_id = p_product_id
    AND p_quantity > 0
    AND stock_quantity >= p_quantity;

    IF ROW_COUNT() <> 1 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Unknown product, invalid quantity, or insufficient stock';
    END IF;

    SELECT category_id, selling_price
    INTO v_category_id, v_unit_price
    FROM product
    WHERE product_id = p_product_id;

    SET v_total = p_quantity * v_unit_price;

    INSERT INTO sale (sale_id, sale_date, total_amount)
    VALUES (p_sale_id, NOW(), v_total);

    UPDATE category
    SET category_total_sales = category_total_sales + p_quantity
    WHERE category_id = v_category_id;

    UPDATE inventory
    SET total_quantity_in_stock = total_quantity_in_stock - p_quantity,
        total_inventory_sales = total_inventory_sales + p_quantity,
        total_inventory_value = total_inventory_value - v_total,
        total_revenue = total_revenue + v_total
    WHERE inventory_id = 1;

    IF ROW_COUNT() <> 1 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Store inventory row is missing';
    END IF;

    INSERT INTO sale_item (sale_item_id, sale_id, product_id, quantity, unit_price)
    VALUES (p_line_id, p_sale_id, p_product_id, p_quantity, v_unit_price);

    COMMIT;
END//
DELIMITER ;