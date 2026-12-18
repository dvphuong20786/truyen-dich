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
-- acct_sales_order    			-- bán hàng
-- acct_sales_order_details		-- bán hàng chi tiết SP
-- acct_sales_cost				-- Chi phí bán phát sinh
-- acct_sales_payment			-- Thông tin thanh toán - Phiếu thu/Giấy báo có
-- acct_sales_inventory			-- Kèm phiếu xuất kho
-- pos_file_attachment			-- file đính kèm(PURCHASE_INVOICE/PURCHASE_RETURN/ASSET_ITEMS/ASSET_OPERATION/WAREHOUSE_RECEIPT/SALES_ORDER/SALES_RETURN/OTHER)


-- Hóa đơn / bán hàng
CREATE TABLE IF NOT EXISTS acct_sales_order (
	id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT				
	mst_company_id BIGINT UNSIGNED NOT NULL					COMMENT 'Công ty',
	mst_branch_id BIGINT UNSIGNED NOT NULL					COMMENT 'Chi nhánh',

	-- Thông tin hóa đơn
	order_code VARCHAR(50) NOT NULL							COMMENT 'Mã đơn hàng: HDBH-0001235',
	order_type VARCHAR(30) NOT NULL DEFAULT 'SALES_INVOICE'	COMMENT 'SALES_INVOICE/POS_ORDER',
	order_date DATE NOT NULL								COMMENT 'Ngày hóa đơn *',
	order_posting_date DATE NOT NULL						COMMENT 'Ngày hạch toán *',
	description VARCHAR(1000) NULL							COMMENT 'Diễn giải',
	note VARCHAR(1000) NULL									COMMENT 'Ghi chú chung',

	-- chứng từ tham chiếu
	reference_type VARCHAR(30) NULL							COMMENT 'SALES_ORDER/POS_ORDER/DELIVERY/OTHER',
	reference_document_code VARCHAR(100) NULL				COMMENT 'Mã chứng từ snapshot',

	-- Thông tin khách hàng
	mst_customer_id BIGINT UNSIGNED NULL					COMMENT 'NULL với "khách lẻ/công ty/vãng lai"',
	mst_customer_code VARCHAR(50) NULL						COMMENT 'Mã snapshot',
	mst_customer_name VARCHAR(255) NOT NULL					COMMENT 'Tên snapshot: Công ty CP Hoa Mai',
	mst_customer_tax_code VARCHAR(30) NULL					COMMENT 'Mã số thuế snapshot: 0312345678',
	mst_customer_address VARCHAR(500) NULL					COMMENT 'Địa chỉ snapshot: 45 Lý Tự Trọng, Quận 1',
	mst_customer_contact VARCHAR(255) NULL					COMMENT 'SĐT/email snapshot',

	-- Nhân viên phụ trách
	hr_employee_id BIGINT UNSIGNED NULL 					COMMENT 'nv lập phiếu/muahang',
	hr_employee_code VARCHAR(50) NULL						COMMENT 'Mã snapshot',
	hr_employee_name VARCHAR(255) NULL						COMMENT 'Tên snapshot',

	-- Thông tin POS
	pos_order_id BIGINT UNSIGNED NULL						COMMENT 'Id POS cũ',
	pos_order_code VARCHAR(50) NULL							COMMENT 'Mã POS snapshot',
	pos_ordered_at DATETIME(3) NULL							COMMENT 'ngày đơn hàng',
	pos_table_id BIGINT UNSIGNED NULL						COMMENT 'Bàn',
	pos_table_code VARCHAR(50) NULL							COMMENT 'Mã bàn snapshot: BAN14',
	pos_table_name VARCHAR(100) NULL						COMMENT 'Tên bàn snapshot:Bàn 14',
	sales_channel VARCHAR(30) NULL							COMMENT 'POS/ONLINE/SHOPEE/TIKTOK/OTHER',
	service_type VARCHAR(30) NULL							COMMENT 'DINE_IN/TAKE_AWAY/DELIVERY',
	order_status VARCHAR(30) NOT NULL DEFAULT 'CREATED'		COMMENT 'CREATED/PROCESSING/READY/SERVED/COMPLETED/AWAITING_DELIVERY/CANCELLED: Đã tạo/Đang chế biến/Đã chế biến xong/Đã phục vụ/Hoàn thành/Chờ giao hàng',

	-- Tiền tệ
	currency_code CHAR(3) NOT NULL DEFAULT 'VND'			COMMENT 'VND, USD, EUR/ mặc định -> cài đặt',
	exchange_rate DECIMAL(19,8) NOT NULL DEFAULT 1			COMMENT 'Tỷ giá quy đổi: 26000/usd (vnđ)', 

	-- Thông tin tổng tiền
	total_amount DECIMAL(19,4) NOT NULL DEFAULT 0			COMMENT 'Tổng tiền (vnđ) sau chiết khấu, thuế...',
	subtotal_amount DECIMAL(19,4) NOT NULL DEFAULT 0		COMMENT 'Tổng tiền (vnđ) trước chiết khấu, thuế...',
	discount_amount DECIMAL(19,4) NOT NULL DEFAULT 0		COMMENT 'Tổng tiền (vnđ) chiết khấu - có nhập tay hoặc tính toán từ bảng sản phẩm chi tiết - chiết khấu cho từng sản phẩm',
	tax_amount DECIMAL(19,4) NOT NULL DEFAULT 0				COMMENT 'Tổng tiền (vnđ) thuế/vat',
	cost_amount DECIMAL(19,4) NOT NULL DEFAULT 0			COMMENT 'Tổng tiền (vnđ) bổ sung: vận chuyển, bốc xếp, bảo hiểm...', 
	special_tax_rate DECIMAL(9,6) NOT NULL DEFAULT 0      	COMMENT 'Thuế Tiêu thụ đặc biệt%  		-- truy vấn nhanh',		-- truy vấn nhanh
	special_tax_amount DECIMAL(19,4) NOT NULL DEFAULT 0   	COMMENT 'Tiền thuế tiêu thụ đặc biệt  	-- truy vấn nhanh',		-- truy vấn nhanh
	-- Công nợ
	paid_amount DECIMAL(19,4) NOT NULL DEFAULT 0			COMMENT 'Số tiền đã thanh toán (vnđ) 	-- truy vấn nhanh',								            -- truy vấn nhanh
	open_amount DECIMAL(19,4) NOT NULL DEFAULT 0			COMMENT 'Số tiền công nợ còn mở: TotalAmount - PaidAmount (vnđ) -- truy vấn nhanh',	-- truy vấn nhanh

	-- Phương thức thanh toán
	payment_method VARCHAR(20) NOT NULL						COMMENT 'Tiền mặt/BANK/QR-VNPay/OTHER', 
	mst_bank_account_id BIGINT UNSIGNED NULL 				COMMENT 'tk nh: NULL nếu thanh toán tiền mặt', 
	payment_status VARCHAR(20) NOT NULL DEFAULT 'UNPAID'	COMMENT 'UNPAID/PARTIAL/PAID/OVERDUE	-- truy vấn nhanh',		-- phụ thuộc vào công nợ

	-- Ghi sổ
	order_posting_status VARCHAR(20) NOT NULL DEFAULT 'NOT_POSTED'	COMMENT 'NOT_POSTED/POSTED',

	-- trạng thái kho
    -- Kiêm phiếu xuất kho? / (Kiêm phiếu thu/Giấy báo có) - trạng thái chọn trên màn hình
	include_inventory_document BOOLEAN NOT NULL DEFAULT FALSE		COMMENT 'Kiêm phiếu xuất kho?',
	inventory_status VARCHAR(20) NOT NULL DEFAULT 'NOT_PROCESSED'	COMMENT 'kho NOT_PROCESSED/PARTIAL/COMPLETED -- truy vấn nhanh',

	-- Hóa đơn điện tử
	electronic_invoice_type VARCHAR(30) NOT NULL DEFAULT 'NEW'			COMMENT 'NEW/ADJUSTMENT/REPLACEMENT: Hóa đơn mới/Hóa đơn điều chỉnh/Hóa đơn thay thế',
	original_acct_sales_order_id BIGINT UNSIGNED NULL					COMMENT 'Id hđ gốc khi bị điều chỉnh/thay thế', -- trường hợp bị điều chỉnh/ thay thế
	original_invoice_code VARCHAR(50) NULL								COMMENT 'Mã hđ gốc snapshot',

	electronic_invoice_status VARCHAR(30) NOT NULL DEFAULT 'NOT_ISSUED'	COMMENT 'NOT_ISSUED/ISSUED/REPLACED/ADJUSTED/CANCELLED',
	electronic_invoice_no VARCHAR(100) NULL					COMMENT 'Số hđ điện tử',
	electronic_invoice_series VARCHAR(50) NULL				COMMENT 'Ký hiệu hđ điện tử',
	electronic_invoice_issued_date DATETIME(3) NULL			COMMENT 'ngày phát hành hđ điện tử', 
	electronic_invoice_lookup_code VARCHAR(100) NULL		COMMENT 'Mã tra cứu hđ điện tử',
	
	tax_authority_status VARCHAR(30) NOT NULL DEFAULT 'NOT_SUBMITTED'	COMMENT 'NOT_SUBMITTED/SUBMITTED/APPROVED/ERROR/CANCELLED',
	tax_authority_error_code VARCHAR(100) NULL							COMMENT 'Mã lỗi từ cơ quan thuế',
	tax_authority_error_message VARCHAR(1000) NULL						COMMENT 'Nội dung lỗi từ cơ quan thuế',


	created_date DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
	created_by VARCHAR(100) NOT NULL,
	updated_date DATETIME(3) NULL,
	updated_by VARCHAR(100) NULL,
	is_deleted BOOLEAN NOT NULL DEFAULT FALSE				COMMENT 'Xóa mềm', 

	PRIMARY KEY (id) 
) ENGINE=InnoDB COMMENT='hóa đơn bán hàng';

-- Chi tiết hóa đơn bán hàng
CREATE TABLE IF NOT EXISTS acct_sales_order_details (
	id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT, 
	acct_sales_order_id BIGINT UNSIGNED NOT NULL,
	
	order_details_no INT UNSIGNED NOT NULL			COMMENT 'STT',

	-- Sản phẩm/hàng hóa
	mst_product_id BIGINT UNSIGNED NULL,
	mst_product_code VARCHAR(50) NULL				COMMENT 'Mã snapshot',
	mst_product_name VARCHAR(255) NOT NULL			COMMENT 'Tên snapshot',

	-- Đơn vị tính
	mst_unit_id BIGINT UNSIGNED NULL 					    COMMENT 'mã đơn vị',	
	unit_name VARCHAR(100) NULL 						    COMMENT 'Cái/Hộp/Thùng/Kg snapshot',
	-- Số lượng
	quantity DECIMAL(19,6) NOT NULL DEFAULT 1				COMMENT 'Số lượng',

	-- Giá bán
	unit_price DECIMAL(19,4) NOT NULL DEFAULT 0 		  	COMMENT 'Đơn giá vd: 10usd/1 quantity hoặc 20.000/1 quantity',
	gross_amount DECIMAL(19,4) NOT NULL DEFAULT 0 	  		COMMENT 'Tổng tiền = quantity * unit_price',
	discount_rate DECIMAL(9,6) NOT NULL DEFAULT 0 	  		COMMENT 'chiết khấu%',		            -- có thể nhập tay - nhập rate thì tự động tính = discount
	discount_amount DECIMAL(19,4) NOT NULL DEFAULT 0 		COMMENT 'tiền chiết khấu',	          -- có thể nhập tay - nhập discount thì rate = 0
	tax_rate DECIMAL(9,6) NOT NULL DEFAULT 0 			    COMMENT 'Thuế VAT%',		              -- nhập tay
	tax_amount DECIMAL(19,4) NOT NULL DEFAULT 0 		  	COMMENT 'Tiền thuế tax_amount = (gross_amount - discount_amount) × tax_rate / 100',
	special_tax_rate DECIMAL(9,6) NOT NULL DEFAULT 0  		COMMENT 'Thuế Tiêu thụ đặc biệt%',		-- nhập tay
	special_tax_amount DECIMAL(19,4) NOT NULL DEFAULT 0 	COMMENT 'Tiền thuế tiêu thụ đặc biệt',
  
	total_amount DECIMAL(19,4) NOT NULL DEFAULT 0 	  		COMMENT 'Thành tiền = gross_amount - discount_amount + tax_amount',

	-- Tài khoản hạch toán/chứng từ / định khoản kế toán
	mst_accounting_entry_debit_id BIGINT UNSIGNED NULL 		COMMENT 'Mã Id nợ, 331 - Phải trả NCC / ...',
	mst_accounting_entry_debit_code VARCHAR(30) NULL 		COMMENT 'Tài khoản Nợ snapshot: 331/333',
	  
	mst_accounting_entry_credit_id BIGINT UNSIGNED NULL		COMMENT 'Mã Id có, 111 - Tiền mặt / 112 - Tiền gửi ngân hàng',  
	mst_accounting_entry_credit_code VARCHAR(30) NULL		COMMENT 'tài khoản Có snapshot: 111 / 112',
 
 
	-- POS cũ
	product_option_text VARCHAR(1000) NULL					COMMENT 'Tùy chọn món snapshot: Đường 75%, Đá 75%',
	product_option_json JSON NULL							COMMENT 'Topping',

	-- Giá vốn
	unit_cost DECIMAL(19,4) NOT NULL DEFAULT 0				COMMENT 'Giá vốn snapshot',
	cost_amount DECIMAL(19,4) NOT NULL DEFAULT 0			COMMENT 'cost_amount = unit_cost * quantity',


	created_date DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
	created_by VARCHAR(100) NOT NULL,
	updated_date DATETIME(3) NULL,
	updated_by VARCHAR(100) NULL,
	is_deleted BOOLEAN NOT NULL DEFAULT FALSE				COMMENT 'Xóa mềm', 
	
	PRIMARY KEY (id) 
	
) ENGINE=InnoDB COMMENT='Chi tiết hóa đơn bán hàng';

-- Chi phí bán phát sinh
CREATE TABLE IF NOT EXISTS acct_sales_cost (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  acct_sales_order_id BIGINT UNSIGNED NOT NULL   		COMMENT '',

  sales_order_cost_no INT UNSIGNED NOT NULL	            COMMENT 'STT',

  -- Danh mục chi phí phát sinh và snapshot
  mst_expense_type_id BIGINT UNSIGNED NULL 	          	COMMENT 'id',
  expense_code VARCHAR(50) NULL 			            COMMENT 'Mã snapshot: CP001',
  expense_name VARCHAR(255) NOT NULL		            COMMENT 'Tên chi phí snapshot: vận chuyển/bốc xếp/bảo hiểm',

  -- Tiền chi phí
  cost_amount DECIMAL(19,4) NOT NULL DEFAULT 0        	COMMENT 'Tiền chi phí',

  created_date DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  created_by VARCHAR(100) NOT NULL,
  updated_date DATETIME(3) NULL,
  updated_by VARCHAR(100) NULL,
  is_deleted BOOLEAN NOT NULL DEFAULT FALSE,

  PRIMARY KEY (id)
) ENGINE=InnoDB COMMENT='Chi phí bán phát sinh';

-- Thông tin thanh toán - Phiếu thu/Giấy báo có
CREATE TABLE IF NOT EXISTS acct_sales_payment (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  acct_sales_order_id BIGINT UNSIGNED NOT NULL			COMMENT '',
  
  -- Phiếu Tiền
  acct_money_id BIGINT UNSIGNED NOT NULL				COMMENT 'Id Tiền - Phiếu thu ở mục tiền',
  acct_money_code VARCHAR(50) NOT NULL					COMMENT 'Mã phiếu Tiền snapshot: PC-2025-0012',

  payment_amount DECIMAL(19,4) NOT NULL DEFAULT 0		COMMENT 'Số tiền thanh toán vnđ',

  -- Tài khoản hạch toán / định khoản kế toán
  mst_accounting_entry_debit_id BIGINT UNSIGNED NULL 	COMMENT 'Mã Id nợ, 331 - Phải trả NCC / ...',
  mst_accounting_entry_debit_code VARCHAR(30) NULL 		COMMENT 'Tài khoản Nợ snapshot: 331/333',
  
  mst_accounting_entry_credit_id BIGINT UNSIGNED NULL	COMMENT 'Mã Id có, 111 - Tiền mặt / 112 - Tiền gửi ngân hàng',  
  mst_accounting_entry_credit_code VARCHAR(30) NULL		COMMENT 'tài khoản Có snapshot: 111 / 112',
 -- Nhóm Định khoản chính = (mst_accounting_entry_debit_id == mst_accounting_entry_credit_id)
 
  created_date DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  created_by VARCHAR(100) NOT NULL,
  updated_date DATETIME(3) NULL,
  updated_by VARCHAR(100) NULL,
  is_deleted BOOLEAN NOT NULL DEFAULT FALSE,

  PRIMARY KEY (id)
) ENGINE=InnoDB COMMENT='thông tin thanh toán - Phiếu thu/Giấy báo có';

-- Kèm phiếu xuất kho
CREATE TABLE IF NOT EXISTS acct_sales_inventory (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,

  acct_sales_order_id BIGINT UNSIGNED NOT NULL,
  acct_sales_order_details_id BIGINT UNSIGNED NOT NULL,
  
  -- Phiếu xuất kho
  acct_warehouse_id BIGINT UNSIGNED NOT NULL 			COMMENT 'Phiếu xuất kho',
  acct_warehouse_code VARCHAR(50) NULL 					COMMENT 'Mã phiếu xuất kho snapshot: XK-2025-0012 snapshot',
  
  -- sản phẩm snapshot
  mst_product_id BIGINT UNSIGNED NULL 				COMMENT 'mã sản phẩm',
  mst_product_code VARCHAR(50) NULL 				COMMENT 'code snapshot',
  mst_product_name VARCHAR(255) NOT NULL 			COMMENT 'name snapshot', 
  quantity INT NOT NULL DEFAULT 1 					COMMENT 'Số lượng XK',
  product_expire_date DATETIME(3) NULL				COMMENT 'Hạn sử dụng',
  product_lot_number VARCHAR(50) NULL				COMMENT 'Số lô',

 
  -- vị trí xuất kho
  mst_warehouse_location_id BIGINT UNSIGNED NOT NULL	COMMENT 'vị trí kho id - đã có thể lấy được kho id',
  mst_warehouse_id BIGINT UNSIGNED NOT NULL 			COMMENT 'kho id',
  mst_warehouse_location_code VARCHAR(50) NULL			COMMENT 'code vị trí snapshot: VT-K01-A1',
  mst_warehouse_location_name VARCHAR(255) NOT NULL		COMMENT 'Tên vị trí snapshot: Kho Q1 — Kệ A, Ngăn 1',

  -- Tài khoản hạch toán / định khoản kế toán
  mst_accounting_entry_debit_id BIGINT UNSIGNED NULL 	COMMENT 'Mã Id nợ, 331 - Phải trả NCC / ...',
  mst_accounting_entry_debit_code VARCHAR(30) NULL 		COMMENT 'Tài khoản Nợ snapshot: 331/333',

  mst_accounting_entry_credit_id BIGINT UNSIGNED NULL	COMMENT 'Mã Id có, 111 - Tiền mặt / 112 - Tiền gửi ngân hàng',  
  mst_accounting_entry_credit_code VARCHAR(30) NULL		COMMENT 'tài khoản Có snapshot: 111 / 112',
 -- Nhóm Định khoản chính = (mst_accounting_entry_debit_id == mst_accounting_entry_credit_id)

  created_date DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  created_by VARCHAR(100) NOT NULL,
  updated_date DATETIME(3) NULL,
  updated_by VARCHAR(100) NULL,
  is_deleted BOOLEAN NOT NULL DEFAULT FALSE,

  PRIMARY KEY (id) 
) ENGINE=InnoDB COMMENT='Kèm phiếu xuất kho';

-- file đính kèm
CREATE TABLE IF NOT EXISTS pos_file_attachment (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT 	COMMENT '',

    mst_company_id BIGINT UNSIGNED NULL 		COMMENT 'Công ty', 
    mst_branch_id BIGINT UNSIGNED NOT NULL 		COMMENT 'Chi nhánh', 
    acct_module VARCHAR(100) NOT NULL 			COMMENT 'PURCHASE_INVOICE/PURCHASE_RETURN/ASSET_ITEMS/ASSET_OPERATION/WAREHOUSE_RECEIPT/SALES_ORDER/SALES_RETURN/OTHER',

    acct_module_id BIGINT UNSIGNED NOT NULL 	COMMENT 'ID acct_module', 
    attachment_no INT UNSIGNED NOT NULL 		COMMENT 'STT', 
    file_name VARCHAR(255) NOT NULL 			COMMENT 'Tên file', 
    file_path VARCHAR(1000) NOT NULL 			COMMENT '',

    file_size BIGINT UNSIGNED NOT NULL DEFAULT 0 COMMENT 'byte',

    created_date DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3), 
    created_by VARCHAR(100) NOT NULL, 
    updated_date DATETIME(3) NULL, 
    updated_by VARCHAR(100) NULL, 
    is_deleted BOOLEAN NOT NULL DEFAULT FALSE,

    PRIMARY KEY (id), 
    KEY ix_acct_file_attachment_module (
        acct_module,
        acct_module_id,
        is_deleted
    ), 
    KEY ix_acct_file_attachment_company_branch (
        mst_company_id,
        mst_branch_id
    ) 
) ENGINE=InnoDB COMMENT='File đính kèm';







