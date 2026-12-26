CREATE DATABASE IF NOT EXISTS petroleum_data_quality
    CHARACTER SET utf8mb4 COLLATE utf8mb4_bin;
USE petroleum_data_quality;

-- One row represents one input line. Repeated sale IDs remain available for audit.
CREATE TABLE IF NOT EXISTS raw_sales (
    source_row  INT UNSIGNED NOT NULL,
    sale_id     VARCHAR(64),
    sold_on     VARCHAR(64),
    station_raw VARCHAR(64),
    product_raw VARCHAR(64),
    litres_raw  VARCHAR(64),
    price_ghs   VARCHAR(64),
    amount_raw  VARCHAR(64),
    PRIMARY KEY (source_row),
    INDEX ix_sales_occurrence (sale_id, source_row)
) ENGINE=InnoDB;

-- A station code identifies a single location.
CREATE TABLE IF NOT EXISTS stations (
    station_id VARCHAR(64) NOT NULL,
    town       VARCHAR(120) NOT NULL,
    area_name  VARCHAR(120) NOT NULL,
    PRIMARY KEY (station_id)
) ENGINE=InnoDB;

-- Multiple input codes may refer to the same approved product.
CREATE TABLE IF NOT EXISTS sku_map (
    input_code VARCHAR(64) NOT NULL,
    product_id VARCHAR(64) NOT NULL,
    PRIMARY KEY (input_code)
) ENGINE=InnoDB;

-- Only valid dates belong in the reference calendar.
CREATE TABLE IF NOT EXISTS calendar (
    sale_day DATE NOT NULL,
    month_id CHAR(7) NOT NULL,
    PRIMARY KEY (sale_day)
) ENGINE=InnoDB;

-- Each product has one approved selling price and cost per reporting month.
CREATE TABLE IF NOT EXISTS rates (
    month_id       CHAR(7) NOT NULL,
    product_id     VARCHAR(64) NOT NULL,
    unit_price_ghs DECIMAL(12,2) NOT NULL,
    unit_cost_ghs  DECIMAL(12,2) NOT NULL,
    PRIMARY KEY (month_id, product_id)
) ENGINE=InnoDB;

-- Inspect the actual definitions, including any pre-existing tables.
SELECT table_name, ordinal_position, column_name, column_type,
       is_nullable, column_key
FROM information_schema.columns
WHERE table_schema = DATABASE()
  AND table_name IN ('raw_sales','stations','sku_map','calendar','rates')
ORDER BY table_name, ordinal_position;