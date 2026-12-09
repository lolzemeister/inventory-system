-- triggers.sql
-- implement triggers to update inventory when product is sold or item received


USE store;
DELIMITER //

-- when item sold
CREATE TRIGGER item_sold
    AFTER INSERT ON sale_item
    FOR EACH ROW
    BEGIN
         UPDATE product
         SET stock_quantity = stock_quantity - NEW.quantity
         WHERE product_id = NEW.product_id;

         UPDATE inventory
         SET total_quantity_in_stock = total_quantity_in_stock - NEW.quantity
         WHERE inventory_id = 1;
    END //


-- when stock received
CREATE TRIGGER item_received
    AFTER INSERT on stock_receipt_item
    FOR EACH ROW
    BEGIN
        UPDATE product
        SET stock_quantity = stock_quantity + NEW.quantity
        WHERE product_id = NEW.product_id;

        UPDATE inventory
        SET total_quantity_in_stock = total_quantity_in_stock + NEW.quantity
        WHERE inventory_id = 1;
    END //

    DELIMITER ;

    SHOW TRIGGERS;