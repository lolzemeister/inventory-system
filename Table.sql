CREATE TABLE category (
    category_id INT PRIMARY KEY,
    category_name VARCHAR(100) NOT NULL,
    category_total_sales INT NOT NULL,

    CONSTRAINT chk_category_sales_nonnegative CHECK (category_total_sales >= 0)
) ENGINE=InnoDB;

CREATE TABLE supplier (
    supplier_id INT PRIMARY KEY,
    supplier_name VARCHAR(100) NOT NULL,
    contact_email VARCHAR(100),
    contact_phone VARCHAR(15),
    website_url VARCHAR(100)
) ENGINE=InnoDB;

CREATE TABLE product (
    product_id INT PRIMARY KEY,
    product_name VARCHAR(100) NOT NULL,
    supplier_id INT NOT NULL,
    category_id INT NOT NULL,
    selling_price DECIMAL(10, 2) NOT NULL CHECK (selling_price >= 0),
    stock_quantity INT NOT NULL CHECK (stock_quantity >= 0),
    total_product_sales INT NOT NULL CHECK (total_product_sales >= 0),

    FOREIGN KEY (supplier_id) REFERENCES supplier(supplier_id),
    FOREIGN KEY (category_id) REFERENCES category(category_id)
) ENGINE=InnoDB;

CREATE TABLE sale (
    sale_id INT PRIMARY KEY,
    sale_date DATETIME NOT NULL,
    total_amount DECIMAL(10, 2) NOT NULL CHECK (total_amount >= 0)
) ENGINE=InnoDB;

CREATE TABLE sale_item (
    sale_item_id INT PRIMARY KEY,
    sale_id INT NOT NULL,
    product_id INT NOT NULL,
    quantity INT NOT NULL CHECK (quantity > 0),
    unit_price DECIMAL(10, 2) NOT NULL CHECK (unit_price >= 0),

    FOREIGN KEY (sale_id) REFERENCES sale(sale_id),
    FOREIGN KEY (product_id) REFERENCES product(product_id)
) ENGINE=InnoDB;

CREATE TABLE stock_receipt (
    stock_receipt_id INT PRIMARY KEY,
    receipt_date DATETIME NOT NULL,
    supplier_id INT NOT NULL,
    total_cost DECIMAL(10, 2) NOT NULL CHECK (total_cost >= 0),

    FOREIGN KEY (supplier_id) REFERENCES supplier(supplier_id)
) ENGINE=InnoDB;


CREATE TABLE stock_receipt_item (
    stock_receipt_item_id INT PRIMARY KEY,
    stock_receipt_id INT NOT NULL,
    product_id INT NOT NULL,
    quantity INT NOT NULL CHECK (quantity > 0),
    unit_cost DECIMAL(10, 2) NOT NULL,

    CONSTRAINT chk_receipt_item_unit_cost_nonnegative CHECK (unit_cost >= 0),
    FOREIGN KEY (stock_receipt_id) REFERENCES stock_receipt(stock_receipt_id),
    FOREIGN KEY (product_id) REFERENCES product(product_id)
) ENGINE=InnoDB;

CREATE TABLE inventory (
    inventory_id INT PRIMARY KEY,
    inventory_name VARCHAR(100),
    total_quantity_in_stock INT NOT NULL,
    total_inventory_sales INT NOT NULL,
    total_inventory_value DECIMAL(10,2) NOT NULL,
    total_revenue DECIMAL(10,2) NOT NULL,
    total_expenses DECIMAL(10,2) NOT NULL,

    CONSTRAINT chk_inventory_stock_nonnegative CHECK (total_quantity_in_stock >= 0),
    CONSTRAINT chk_inventory_sales_nonnegative CHECK (total_inventory_sales >= 0),
    CONSTRAINT chk_inventory_value_nonnegative CHECK (total_inventory_value >= 0),
    CONSTRAINT chk_inventory_revenue_nonnegative CHECK (total_revenue >= 0),
    CONSTRAINT chk_inventory_expenses_nonnegative CHECK (total_expenses >= 0)
) ENGINE=InnoDB;
