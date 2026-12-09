DELIMITER //

-- Compare each saved header total with the sum of its saved line amounts.
CREATE PROCEDURE assert_sale_total(IN p_sale_id INT)
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM sale AS s
        WHERE s.sale_id = p_sale_id
          AND s.total_amount = (
              SELECT COALESCE(SUM(si.quantity * si.unit_price), 0)
              FROM sale_item AS si
              WHERE si.sale_id = s.sale_id
          )
    ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Sale missing or total does not match its line items';
    END IF;
END//

CREATE PROCEDURE assert_receipt_total(IN p_receipt_id INT)
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM stock_receipt AS r
        WHERE r.stock_receipt_id = p_receipt_id
          AND r.total_cost = (
              SELECT COALESCE(SUM(ri.quantity * ri.unit_cost), 0)
              FROM stock_receipt_item AS ri
              WHERE ri.stock_receipt_id = r.stock_receipt_id
          )
    ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Receipt missing or total does not match its line items';
    END IF;
END//

CREATE PROCEDURE record_sale(
    IN p_sale_id INT,
    IN p_line_id INT,
    IN p_product_id INT,
    IN p_quantity INT
)
BEGIN
    DECLARE v_stock_quantity INT;
    DECLARE v_category_id INT;
    DECLARE v_unit_price DECIMAL(10, 2);
    DECLARE v_total DECIMAL(10, 2);

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_stock_quantity = NULL;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK; -- Rollback the transaction in case of an error
        RESIGNAL; -- Rethrow the exception to propagate the error
    END;

    START TRANSACTION;

    -- Lock the product row until checkout commits or rolls back.
    SELECT stock_quantity, category_id, selling_price
    INTO v_stock_quantity, v_category_id, v_unit_price
    FROM product
    WHERE product_id = p_product_id
    FOR UPDATE;

    IF v_stock_quantity IS NULL OR p_quantity IS NULL
       OR p_quantity <= 0 OR v_stock_quantity < p_quantity THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Unknown product, invalid quantity, or insufficient stock';
    END IF;

    UPDATE product
    SET stock_quantity = stock_quantity - p_quantity,
        total_product_sales = total_product_sales + p_quantity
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

    CALL assert_sale_total(p_sale_id);
    COMMIT;
END//

CREATE PROCEDURE record_receipt(
    IN p_receipt_id INT,
    IN p_line_id INT,
    IN p_product_id INT,
    IN p_quantity INT,
    IN p_unit_cost DECIMAL(10, 2)
)
BEGIN
    DECLARE v_supplier_id INT;
    DECLARE v_retail_price DECIMAL(10, 2);
    DECLARE v_total DECIMAL(10, 2);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    UPDATE product
    SET stock_quantity = stock_quantity + p_quantity
    WHERE product_id = p_product_id
      AND p_quantity > 0;

    IF ROW_COUNT() <> 1 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Unknown product or invalid quantity';
    END IF;

    SELECT supplier_id, selling_price
    INTO v_supplier_id, v_retail_price
    FROM product
    WHERE product_id = p_product_id;

    SET v_total = p_quantity * p_unit_cost;

    INSERT INTO stock_receipt (stock_receipt_id, receipt_date, supplier_id, total_cost)
    VALUES (p_receipt_id, NOW(), v_supplier_id, v_total);

    UPDATE inventory
    SET total_quantity_in_stock = total_quantity_in_stock + p_quantity,
        total_inventory_value = total_inventory_value + p_quantity * v_retail_price,
        total_expenses = total_expenses + v_total
    WHERE inventory_id = 1;

    IF ROW_COUNT() <> 1 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Store inventory row is missing';
    END IF;

    INSERT INTO stock_receipt_item (stock_receipt_item_id, stock_receipt_id, product_id, quantity, unit_cost)
    VALUES (p_line_id, p_receipt_id, p_product_id, p_quantity, p_unit_cost);

    CALL assert_receipt_total(p_receipt_id);
    COMMIT;
END//

DELIMITER ;
