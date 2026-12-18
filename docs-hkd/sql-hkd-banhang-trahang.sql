CREATE SCHEMA IF NOT EXISTS hkd;
SET search_path TO hkd;


-- Danh mục
-- mst_bank_account/pg_bank_infos	Tài khoản ngân hàng
-- mst_branch/pos_branches			Chi nhánh 

-- mst_company				Công ty 
-- mst_supplier				Nhà cung cấp
-- mst_accounting_account	Tài khoản kế toán	
-- mst_accounting_entry		Định khoản kế toán	

-- mst_expense_type			Danh mục Chi phí		
-- mst_product				Sản phẩm
-- mst_unit					Đơn vị đo lường
-- mst_warehouse_location	Vị trí lưu trữ
-- acct_warehouse			Phiếu kho
-- mst_warehouse			master kho

-- Bán hàng
-- acct_sales_return    		-- trả hàng
-- acct_sales_return_details	-- trả hàng chi tiết
-- acct_sales_return_cost		-- Các chi phí phát sinh khi trả hàng
-- acct_purchase_return_refund	-- Thông tin thanh toán - Phiếu thu/Giấy báo có
-- acct_sales_inventory			-- Kèm phiếu xuất kho
-- pos_file_attachment			-- file đính kèm(PURCHASE_INVOICE/PURCHASE_RETURN/ASSET_ITEMS/ASSET_OPERATION/WAREHOUSE_RECEIPT/SALES_ORDER/SALES_RETURN/OTHER)

-- Phiếu khách hàng trả lại hàng
CREATE TABLE IF NOT EXISTS acct_sales_return (
	id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT				
	mst_company_id BIGINT UNSIGNED NOT NULL					COMMENT 'Công ty',
	mst_branch_id BIGINT UNSIGNED NOT NULL					COMMENT 'Chi nhánh',
 
	acct_sales_order_id BIGINT UNSIGNED NOT NULL,
	acct_sales_order_code VARCHAR(50) NOT NULL				COMMENT 'Mã snapshot',

	-- Thông tin phiếu trả hàng
	return_code VARCHAR(50) NOT NULL						COMMENT 'Mã: HTBH-2026-0001',
	return_date DATE NOT NULL									COMMENT 'Ngày hóa đơn *',
	return_posting_date DATE NOT NULL							COMMENT 'Ngày hạch toán *',
	return_reason VARCHAR(500) NOT NULL  						COMMENT 'Lý do trả hàng: sai hàng, hàng lỗi, hết hạn, không đạt chất lượng...',
	description VARCHAR(1000) NULL								COMMENT 'Diễn giải',
	note VARCHAR(1000) NULL										COMMENT 'Ghi chú',
	
	-- Nhân viên phụ trách
	hr_employee_id BIGINT UNSIGNED NULL							COMMENT 'nv lập phiếu/hoanhang',
	hr_employee_code VARCHAR(50) NULL							COMMENT 'Mã snapshot',
	hr_employee_name VARCHAR(255) NULL							COMMENT 'Tên snapshot',

	-- Thông tin khách hàng
	mst_customer_id BIGINT UNSIGNED NULL					COMMENT 'NULL với "khách lẻ/công ty/vãng lai"',
	mst_customer_code VARCHAR(50) NULL						COMMENT 'Mã snapshot',
	mst_customer_name VARCHAR(255) NOT NULL					COMMENT 'Tên snapshot: Công ty CP Hoa Mai',
	mst_customer_tax_code VARCHAR(30) NULL					COMMENT 'Mã số thuế snapshot: 0312345678',
	mst_customer_address VARCHAR(500) NULL					COMMENT 'Địa chỉ snapshot: 45 Lý Tự Trọng, Quận 1',
	mst_customer_contact VARCHAR(255) NULL					COMMENT 'SĐT/email snapshot',

	-- Tiền tệ
	currency_code CHAR(3) NOT NULL DEFAULT 'VND'			COMMENT 'VND, USD, EUR/ mặc định -> cài đặt',
	exchange_rate DECIMAL(19,8) NOT NULL DEFAULT 1			COMMENT 'Tỷ giá quy đổi: 26000/usd (vnđ)', 

	-- Tổng tiền trả hàng
	total_amount DECIMAL(19,4) NOT NULL DEFAULT 0			COMMENT 'Tổng tiền (vnđ) sau chiết khấu, thuế...',
	subtotal_amount DECIMAL(19,4) NOT NULL DEFAULT 0		COMMENT 'Tổng tiền (vnđ) trước chiết khấu, thuế...',
	discount_amount DECIMAL(19,4) NOT NULL DEFAULT 0		COMMENT 'Tổng tiền (vnđ) chiết khấu - có nhập tay hoặc tính toán từ bảng sản phẩm chi tiết - chiết khấu cho từng sản phẩm',
	tax_amount DECIMAL(19,4) NOT NULL DEFAULT 0				COMMENT 'Tổng tiền VAT cần hoàn (vnđ)',
	special_tax_amount DECIMAL(19,4) NOT NULL DEFAULT 0		COMMENT 'Tổng thuế tiêu thụ đặc biệt điều chỉnh',
	cost_amount DECIMAL(19,4) NOT NULL DEFAULT 0			COMMENT 'Tổng tiền bị âm bổ sung: vận chuyển, bốc xếp, bảo hiểm... (vnđ)',
	
	-- Hoàn tiền hoặc giảm công nợ
	refunded_amount DECIMAL(19,4) NOT NULL DEFAULT 0			COMMENT 'Số tiền đã hoàn (vnđ) -- truy vấn nhanh',	-- truy vấn nhanh
	open_refund_amount DECIMAL(19,4) NOT NULL DEFAULT 0			COMMENT 'Số tiền công nợ còn mở: total_amount - refunded_amount (vnđ) -- truy vấn nhanh',	-- truy vấn nhanh
	refund_status VARCHAR(20) NOT NULL DEFAULT 'NOT_REFUNDED'	COMMENT 'hoàn tiền/cần trừ NOT_REFUNDED/PARTIAL/REFUNDED -- truy vấn nhanh',	-- truy vấn nhanh

	-- Phương thức thanh toán
	payment_method VARCHAR(20) NOT NULL						COMMENT 'Tiền mặt/BANK/QR-VNPay/OTHER', 
	mst_bank_account_id BIGINT UNSIGNED NULL 				COMMENT 'tk nh: NULL nếu thanh toán tiền mặt', 
	payment_status VARCHAR(20) NOT NULL DEFAULT 'UNPAID'	COMMENT 'UNPAID/PARTIAL/PAID/OVERDUE	-- truy vấn nhanh',		-- phụ thuộc vào công nợ
	
	-- trạng thái kho
    -- Kiêm phiếu nhập kho? / (Kiêm phiếu chi/Giấy báo nợ) - trạng thái chọn trên màn hình
	include_inventory_document BOOLEAN NOT NULL DEFAULT FALSE		COMMENT 'Có lập kèm phiếu nhập kho ?',
	inventory_status VARCHAR(20) NOT NULL DEFAULT 'NOT_PROCESSED'	COMMENT 'NOT_PROCESSED/PARTIAL/COMPLETED -- truy vấn nhanh',

	-- Trạng thái ghi sổ
	return_posting_status VARCHAR(20) NOT NULL DEFAULT 'NOT_POSTED'	COMMENT 'NOT_POSTED/POSTED',

	created_date DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
	created_by VARCHAR(100) NOT NULL,
	updated_date DATETIME(3) NULL,
	updated_by VARCHAR(100) NULL,
	is_deleted BOOLEAN NOT NULL DEFAULT FALSE					COMMENT 'Xóa mềm',

	PRIMARY KEY (id)
) ENGINE=InnoDB COMMENT='Phiếu khách hàng trả lại hàng';

-- Chi tiết hàng bán bị trả lại
CREATE TABLE IF NOT EXISTS acct_sales_return_details (
	id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,

	-- Phiếu trả hàng 
	acct_sales_return_id BIGINT UNSIGNED NOT NULL			COMMENT 'Phiếu trả hàng',
	acct_sales_order_details_id BIGINT UNSIGNED NOT NULL 	COMMENT 'hàng mua gốc được trả lại',
	
	return_details_no INT UNSIGNED NOT NULL					COMMENT 'STT',

	-- Sản phẩm snapshot
	mst_product_id BIGINT UNSIGNED NULL						COMMENT 'Sản phẩm/hàng hóa',
	mst_product_code VARCHAR(50) NULL						COMMENT 'Mã snapshot',
	mst_product_name VARCHAR(255) NOT NULL					COMMENT 'Tên snapshot',
	return_quantity INT NOT NULL DEFAULT 1  				COMMENT 'Số lượng trả',
	
	-- đơn vị
	mst_unit_id BIGINT UNSIGNED NULL 					    COMMENT 'mã đơn vị',	
	unit_name VARCHAR(100) NULL 						    COMMENT 'Cái/Hộp/Thùng/Kg snapshot',
  
	-- Tổng tiền trả lại
	unit_price DECIMAL(19,4) NOT NULL DEFAULT 0				COMMENT 'Đơn giá vd: 10usd/1 quantity hoặc 20.000/1 quantity',
	gross_amount DECIMAL(19,4) NOT NULL DEFAULT 0			COMMENT 'Tổng tiền trả = return_quantity × unit_price',
	discount_rate DECIMAL(9,6) NOT NULL DEFAULT 0 	  		COMMENT 'chiết khấu%',		-- có thể nhập tay - nhập rate thì tự động tính = discount
	discount_amount DECIMAL(19,4) NOT NULL DEFAULT 0 		COMMENT 'tiền chiết khấu',	-- có thể nhập tay - nhập discount thì rate = 0
	tax_rate DECIMAL(9,6) NOT NULL DEFAULT 0 			    COMMENT 'Thuế VAT%',				-- nhập tay
	tax_amount DECIMAL(19,4) NOT NULL DEFAULT 0 		  	COMMENT 'Tiền thuế VAT tax_amount = (gross_amount - discount_amount) × tax_rate / 100',
	special_tax_rate DECIMAL(9,6) NOT NULL DEFAULT 0  		COMMENT 'Thuế Tiêu thụ đặc biệt%',	-- nhập tay
	special_tax_amount DECIMAL(19,4) NOT NULL DEFAULT 0 	COMMENT 'Tiền thuế tiêu thụ đặc biệt',
	
	total_amount DECIMAL(19,4) NOT NULL DEFAULT 0			COMMENT 'Thành tiền trả = gross_amount - discount_amount + special_tax_amount + tax_amount',

	-- Tài khoản hạch toán/chứng từ / định khoản kế toán
	mst_accounting_entry_debit_id BIGINT UNSIGNED NULL 		COMMENT 'Mã Id nợ, 331 - Phải trả NCC / ...',
	mst_accounting_entry_debit_code VARCHAR(30) NULL 			COMMENT 'Tài khoản Nợ snapshot: 331/333',
  
	mst_accounting_entry_credit_id BIGINT UNSIGNED NULL		COMMENT 'Mã Id có, 111 - Tiền mặt / 112 - Tiền gửi ngân hàng',  
	mst_accounting_entry_credit_code VARCHAR(30) NULL			COMMENT 'tài khoản Có snapshot: 111 / 112',

	created_date DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
	created_by VARCHAR(100) NOT NULL,
	updated_date DATETIME(3) NULL,
	updated_by VARCHAR(100) NULL,
	is_deleted BOOLEAN NOT NULL DEFAULT FALSE					COMMENT 'Xóa mềm',

	PRIMARY KEY (id) 
) ENGINE=InnoDB COMMENT='Chi tiết hàng bán bị trả lại';

-- Các chi phí phát sinh khi trả hàng
CREATE TABLE IF NOT EXISTS acct_sales_return_cost (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,

  acct_sales_return_id BIGINT UNSIGNED NOT NULL,
  return_cost_no INT UNSIGNED NOT NULL              	COMMENT 'STT',

  -- Danh mục chi phí và snapshot
  mst_expense_type_id BIGINT UNSIGNED NULL 	          	COMMENT 'id',
  expense_code VARCHAR(50) NULL 			            COMMENT 'Mã snapshot: CP001',
  expense_name VARCHAR(255) NOT NULL		            COMMENT 'Tên chi phí snapshot: vận chuyển/bốc xếp/bảo hiểm',

  -- Tiền chi phí
  cost_amount DECIMAL(19,4) NOT NULL DEFAULT 0        		COMMENT 'Tiền chi phí',

  created_date DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  created_by VARCHAR(100) NOT NULL,
  updated_date DATETIME(3) NULL,
  updated_by VARCHAR(100) NULL,
  is_deleted BOOLEAN NOT NULL DEFAULT FALSE,

  PRIMARY KEY (id) 
) ENGINE=InnoDB COMMENT='Các chi phí phát sinh khi trả hàng';

-- Các đợt hoàn tiền cho khách hàng
CREATE TABLE IF NOT EXISTS acct_sales_return_refund (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT, 
  acct_sales_return_id BIGINT UNSIGNED NOT NULL 			COMMENT 'Phiếu trả hàng',      -- Phiếu trả hàng 

  -- Phiếu Tiền
  acct_money_id BIGINT UNSIGNED NOT NULL				    COMMENT 'Id Tiền - Phiếu thu ở mục tiền',
  acct_money_code VARCHAR(50) NOT NULL					    COMMENT 'Mã phiếu Tiền snapshot: PC-2025-0012',

  refund_amount DECIMAL(19,4) NOT NULL DEFAULT 0      		COMMENT 'Số tiền hoàn trả',

  -- Tài khoản hạch toán / định khoản kế toán
  mst_accounting_entry_debit_id BIGINT UNSIGNED NULL 		COMMENT 'Mã Id nợ, 331 - Phải trả NCC / ...',
  mst_accounting_entry_debit_code VARCHAR(30) NULL 			COMMENT 'Tài khoản Nợ snapshot: 331/333',
  
  mst_accounting_entry_credit_id BIGINT UNSIGNED NULL		COMMENT 'Mã Id có, 111 - Tiền mặt / 112 - Tiền gửi ngân hàng',  
  mst_accounting_entry_credit_code VARCHAR(30) NULL			COMMENT 'tài khoản Có snapshot: 111 / 112',
  -- Nhóm Định khoản chính = (mst_accounting_entry_debit_id == mst_accounting_entry_credit_id)

  created_date DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  created_by VARCHAR(100) NOT NULL,
  updated_date DATETIME(3) NULL,
  updated_by VARCHAR(100) NULL,
  is_deleted BOOLEAN NOT NULL DEFAULT FALSE,

  PRIMARY KEY (id) 
) ENGINE=InnoDB COMMENT='Các đợt hoàn tiền cho khách hàng';

-- Kèm phiếu nhập kho
CREATE TABLE IF NOT EXISTS acct_sales_return_inventory (
	id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,

	acct_sales_return_id BIGINT UNSIGNED NOT NULL,      			-- Phiếu trả hàng  
	acct_sales_return_details_id BIGINT UNSIGNED NOT NULL   COMMENT '-- truy vấn nhanh',
	acct_sales_order_details_id BIGINT UNSIGNED NOT NULL    COMMENT 'hàng bán gốc được trả lại',

	-- sản phẩm snapshot
	mst_product_id BIGINT UNSIGNED NULL						COMMENT 'Sản phẩm/hàng hóa',
	mst_product_code VARCHAR(50) NULL						COMMENT 'Mã snapshot',
	mst_product_name VARCHAR(255) NOT NULL					COMMENT 'Tên snapshot',
	return_quantity INT NOT NULL DEFAULT 0            		COMMENT 'Số lượng nhập kho',

	-- Phiếu nhập kho
	acct_warehouse_id BIGINT UNSIGNED NOT NULL 			    COMMENT 'Nhập kho id - Phiếu trả hàng tại bảng warehouse',
	acct_warehouse_code VARCHAR(50) NULL 					COMMENT 'Mã nhập kho snapshot, ví dụ NK-2025-0012',
  
	-- vị trí nhập kho
	mst_warehouse_location_id BIGINT UNSIGNED NOT NULL		COMMENT 'vị trí kho id - đã có thể lấy được kho id',
	mst_warehouse_id BIGINT UNSIGNED NOT NULL 			    COMMENT 'kho id',
	mst_warehouse_location_code VARCHAR(50) NULL			COMMENT 'code vị trí snapshot: VT-K01-A1',
	mst_warehouse_location_name VARCHAR(255) NOT NULL		COMMENT 'Tên vị trí snapshot: Kho Q1 — Kệ A, Ngăn 1',

	-- Tài khoản hạch toán / định khoản kế toán
	mst_accounting_entry_debit_id BIGINT UNSIGNED NULL 		COMMENT 'Mã Id nợ, 331 - Phải trả NCC / ...',
	mst_accounting_entry_debit_code VARCHAR(30) NULL 		COMMENT 'Tài khoản Nợ snapshot: 331/333',
	mst_accounting_entry_credit_id BIGINT UNSIGNED NULL		COMMENT 'Mã Id có, 111 - Tiền mặt / 112 - Tiền gửi ngân hàng',  
	mst_accounting_entry_credit_code VARCHAR(30) NULL		COMMENT 'tài khoản Có snapshot: 111 / 112',
	-- Nhóm Định khoản chính = (mst_accounting_entry_debit_id == mst_accounting_entry_credit_id)

	created_date DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
	created_by VARCHAR(100) NOT NULL,
	updated_date DATETIME(3) NULL,
	updated_by VARCHAR(100) NULL,
	is_deleted BOOLEAN NOT NULL DEFAULT FALSE,

  PRIMARY KEY (id)
) ENGINE=InnoDB COMMENT='Kèm phiếu nhập kho';




