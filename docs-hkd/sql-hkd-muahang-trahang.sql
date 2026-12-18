CREATE SCHEMA IF NOT EXISTS hkd;
SET search_path TO hkd;

-- Danh muc/thuc the ngoai phan he duoc tai su dung:
-- mst_company, mst_branch, mst_app_user, mst_supplier, mst_item,
-- mst_unit_of_measure, mst_expense, mst_account, mst_bank_account,


-- Danh mục
-- mst_bank_account/pg_bank_infos	Tài khoản ngân hàng
-- mst_branch/pos_branches			Chi nhánh 

-- mst_company				Công ty 
-- mst_supplier				Nhà cung cấp
-- mst_accounting_account	Tài khoản kế toán	
-- mst_accounting_entry		Định khoản kế toán	

-- mst_expense_type			Danh mục Chi phí		
-- mst_materials			Vật tư hàng hóa
-- mst_unit					Đơn vị đo lường
-- mst_warehouse_location	Vị trí lưu trữ
-- acct_warehouse			Phiếu kho
-- mst_warehouse			master kho




-- Mua hàng
-- acct_purchase_invoice    -- Phiếu mua hàng
-- acct_purchase_detail		-- chi tiết đơn hàng
-- acct_purchase_payment	-- chi tiết thanh toán: phiếu chi/giấy báo nợ
-- acct_purchase_cost		-- bảng chi phí thanh toán thêm
-- acct_purchase_inventory  -- nhập kho
-- pos_file_attachment		-- file đính kèm(PURCHASE_INVOICE/PURCHASE_RETURN/ASSET_ITEMS/ASSET_OPERATION/WAREHOUSE_RECEIPT/SALES_ORDER/SALES_RETURN/OTHER)

CREATE TABLE IF NOT EXISTS acct_purchase_invoice (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT, 
  
  mst_branch_id BIGINT UNSIGNED NULL 								COMMENT 'Chi nhánh mua hàng',
  purchase_code VARCHAR(50) NOT NULL,
  purchase_date DATE NOT NULL									    COMMENT 'Ngày hóa đơn',
  purchase_posting_date DATE NOT NULL 								COMMENT 'Ngày hạch toán',
  description VARCHAR(1000) NULL								  	COMMENT 'Mô tả/diễn giải',
  note VARCHAR(1000) NULL										    COMMENT 'Ghi chú',
  purchase_posting_status VARCHAR(20) NOT NULL DEFAULT 'NOT_POSTED' COMMENT 'Ghi sổ NOT_POSTED/POSTED', -- Ghi sổ
  
  -- Nhân viên phụ trách
  hr_employee_id BIGINT UNSIGNED NULL 					COMMENT 'nv lập phiếu/muahang',
  hr_employee_code VARCHAR(50) NULL						COMMENT 'Mã snapshot',
  hr_employee_name VARCHAR(255) NULL					COMMENT 'Tên snapshot',

  -- NCC hóa đơn điện tử
  mst_supplier_id BIGINT UNSIGNED NOT NULL							COMMENT 'NCC',
  supplier_tax_code VARCHAR(30) NULL  								COMMENT 'Mã số thuế NCC', 
  supplier_invoice_no VARCHAR(100) NULL								COMMENT 'Số hóa đơn NCC',
  supplier_invoice_date DATE NULL, 
  supplier_invoice_status VARCHAR(20) NOT NULL DEFAULT 'NOT_RECEIVED' COMMENT 'NOT_RECEIVED/RECEIVED/VALIDATED/INVALID',	-- kiểm tra hóa đơn: VALIDATED/INVALID
  -- NCC snapshot
  supplier_name VARCHAR(255) NOT NULL							  	COMMENT '', 
  supplier_invoice_code VARCHAR(50) NULL 							COMMENT '',
  supplier_address VARCHAR(500) NULL,
  supplier_contact VARCHAR(255) NULL							  	COMMENT 'sđt/email', 
  tax_payment_reference VARCHAR(30) NULL  							COMMENT 'mã nộp thuế - đồng bộ từ thuế', 
  tax_payment_date DATE NULL										COMMENT 'ngày nộp thuế',
	
  -- tiền tệ
  currency_code CHAR(3) NOT NULL DEFAULT 'VND' 						COMMENT 'VND, USD, EUR/ mặc định -> cài đặt',
  exchange_rate DECIMAL(19,8) NOT NULL DEFAULT 1 					COMMENT 'Tỷ giá quy đổi: 26000/usd (vnđ)', 

  -- phương thức thanh toán
  payment_method VARCHAR(20) NOT NULL							    COMMENT 'Tiền mặt/BANK/QR-VNPay/OTHER', 
  mst_bank_account_id BIGINT UNSIGNED NULL 							COMMENT 'tk nh: NULL nếu thanh toán tiền mặt', 
  
  payment_status VARCHAR(20) NOT NULL DEFAULT 'UNPAID'  			COMMENT 'UNPAID/PARTIAL/PAID -- truy vấn nhanh',	      -- truy vấn nhanh
  
  -- thông tin tổng tiền
  total_amount DECIMAL(19,4) NOT NULL DEFAULT 0					COMMENT 'Tổng tiền (vnđ) sau chiết khấu, thuế...',
  subtotal_amount DECIMAL(19,4) NOT NULL DEFAULT 0				COMMENT 'Tổng tiền (vnđ) trước chiết khấu, thuế...',
  discount_amount DECIMAL(19,4) NOT NULL DEFAULT 0				COMMENT 'Tổng tiền (vnđ) chiết khấu - có nhập tay hoặc tính toán từ bảng sản phẩm chi tiết - chiết khấu cho từng sản phẩm',
  tax_amount DECIMAL(19,4) NOT NULL DEFAULT 0					COMMENT 'Tổng tiền (vnđ) thuế/vat',
  cost_amount DECIMAL(19,4) NOT NULL DEFAULT 0					COMMENT 'Tổng tiền (vnđ) bổ sung: vận chuyển, bốc xếp, bảo hiểm...', 
  special_tax_rate DECIMAL(9,6) NOT NULL DEFAULT 0      		COMMENT 'Thuế Tiêu thụ đặc biệt%  -- truy vấn nhanh',		-- truy vấn nhanh
  special_tax_amount DECIMAL(19,4) NOT NULL DEFAULT 0   		COMMENT 'Tiền thuế tiêu thụ đặc biệt  -- truy vấn nhanh',	-- truy vấn nhanh

  paid_amount DECIMAL(19,4) NOT NULL DEFAULT 0					COMMENT 'Số tiền đã thanh toán (vnđ) -- truy vấn nhanh',	-- truy vấn nhanh
  open_amount DECIMAL(19,4) NOT NULL DEFAULT 0					COMMENT 'Số tiền công nợ còn mở: TotalAmount - PaidAmount (vnđ) -- truy vấn nhanh',	-- truy vấn nhanh

  -- trạng thái kho
  -- Kiêm phiếu xuất kho? / (Kiêm phiếu thu/Giấy báo có) - trạng thái chọn trên màn hình
  include_inventory_document BOOLEAN NOT NULL DEFAULT FALSE		COMMENT 'Kiêm phiếu xuất kho?',
  inventory_status VARCHAR(20) NOT NULL DEFAULT 'NOT_PROCESSED'	COMMENT 'kho NOT_PROCESSED/PARTIAL/COMPLETED -- truy vấn nhanh', 				    -- truy vấn nhanh


  created_date DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  created_by VARCHAR(100) NOT NULL,
  updated_date DATETIME(3) NULL,
  updated_by VARCHAR(100) NULL,
  is_deleted BOOLEAN NOT NULL DEFAULT FALSE, 

  PRIMARY KEY (id)
) ENGINE=InnoDB COMMENT='Mua hàng';

-- chi tiết đơn hàng
CREATE TABLE IF NOT EXISTS acct_purchase_detail (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  acct_purchase_invoice_id BIGINT UNSIGNED NOT NULL,
  acct_purchase_invoice_code VARCHAR(50) NOT NULL			COMMENT 'Code - tham chiếu nhanh snapshot',
  
  invoice_detail_no INT UNSIGNED NOT NULL 			    	COMMENT 'STT',   

  -- sản phẩm snapshot
  mst_materials_id BIGINT UNSIGNED NULL 				    COMMENT 'mã sản phẩm',
  material_code VARCHAR(50) NULL 					        COMMENT 'code snapshot',
  material_name VARCHAR(255) NOT NULL 				        COMMENT 'name snapshot', 
  
  quantity_ordered INT NOT NULL DEFAULT 1 					COMMENT 'Số lượng mua',
  quantity_received INT NOT NULL DEFAULT 0 					COMMENT 'Số lượng Đã nhận',
  quantity_unreceived INT NOT NULL DEFAULT 0 				COMMENT 'Số lượng chưa nhận',
  quantity_pending_warehouse INT NOT NULL DEFAULT 0			COMMENT 'Số lượng chưa nhập kho - truy vấn nhanh khi nhập kho hoặc nghiệp vụ khác',	-- Số lượng chưa nhận 
  
  -- đơn vị
  mst_unit_id BIGINT UNSIGNED NULL 					        COMMENT 'mã đơn vị',	
  unit_name VARCHAR(100) NULL 						        COMMENT 'Cái/Hộp/Thùng/Kg snapshot',

  -- Tổng tiền
  unit_price DECIMAL(19,4) NOT NULL DEFAULT 0 		  		COMMENT 'Đơn giá vd: 10usd/1 quantity hoặc 20.000/1 quantity',
  gross_amount DECIMAL(19,4) NOT NULL DEFAULT 0 	  		COMMENT 'Tổng tiền = material_quantity * unit_price',
  discount_rate DECIMAL(9,6) NOT NULL DEFAULT 0 	  		COMMENT 'chiết khấu%',		            -- có thể nhập tay - nhập rate thì tự động tính = discount
  discount_amount DECIMAL(19,4) NOT NULL DEFAULT 0 			COMMENT 'tiền chiết khấu',	          -- có thể nhập tay - nhập discount thì rate = 0
  tax_rate DECIMAL(9,6) NOT NULL DEFAULT 0 			    	COMMENT 'Thuế VAT%',		              -- nhập tay
  tax_amount DECIMAL(19,4) NOT NULL DEFAULT 0 		  		COMMENT 'Tiền thuế tax_amount = (gross_amount - discount_amount) × tax_rate / 100',
  special_tax_rate DECIMAL(9,6) NOT NULL DEFAULT 0  		COMMENT 'Thuế Tiêu thụ đặc biệt%',		-- nhập tay
  special_tax_amount DECIMAL(19,4) NOT NULL DEFAULT 0 		COMMENT 'Tiền thuế tiêu thụ đặc biệt',
  
  total_amount DECIMAL(19,4) NOT NULL DEFAULT 0 	  		COMMENT 'Thành tiền = gross_amount - discount_amount + tax_amount',

  -- Tài khoản hạch toán/chứng từ / định khoản kế toán
  mst_accounting_entry_debit_id BIGINT UNSIGNED NULL 		COMMENT 'Mã Id nợ, 331 - Phải trả NCC / ...',
  mst_accounting_entry_debit_code VARCHAR(30) NULL 			COMMENT 'Tài khoản Nợ snapshot: 331/333',
  
  mst_accounting_entry_credit_id BIGINT UNSIGNED NULL		COMMENT 'Mã Id có, 111 - Tiền mặt / 112 - Tiền gửi ngân hàng',  
  mst_accounting_entry_credit_code VARCHAR(30) NULL			COMMENT 'tài khoản Có snapshot: 111 / 112',

  created_date DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  created_by VARCHAR(100) NOT NULL,
  updated_date DATETIME(3) NULL,
  updated_by VARCHAR(100) NULL,
  is_deleted BOOLEAN NOT NULL DEFAULT FALSE, 

  PRIMARY KEY (id)
) ENGINE=InnoDB COMMENT='Chi tiết đơn hàng';

-- => cân nhắc những mặt hàng đặc biệt mới có - mở rộng sau này có thể dùng
CREATE TABLE IF NOT EXISTS acct_purchase_detail_tax (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT, 
  acct_purchase_detail_id BIGINT UNSIGNED NOT NULL 				COMMENT '',

  tax_type VARCHAR(30) NOT NULL 							    COMMENT 'Loại thuế: EXCISE/IMPORT/ENVIRONMENT/OTHER', -- dành cho rượu bia thuốc lá, nhập khẩu
  tax_name VARCHAR(255) NOT NULL 							    COMMENT 'Tên snapshot: Thuế tiêu thụ đặc biệt, Thuế nhập khẩu...', 
  calculation_method VARCHAR(20) NOT NULL DEFAULT 'PERCENT' 	COMMENT 'PERCENT/ABSOLUTE',  -- ABSOLUTE: mức thuế tuyệt đối

  -- cân nhắc thêm hoặc bỏ taxable_amount khác acct_purchase_detail.gross_amount 
  -- trong nước 
  -- 			taxable_amount = gross_amount - discount_amount
  -- nhập khẩu bổ sung 
  -- 			taxable_amount = (gross_amount - discount_amount) + Thuế nhập khẩu 
  taxable_amount DECIMAL(19,4) NULL 						  	COMMENT 'taxable_amount = (gross_amount - discount_amount) + Thuế nhập khẩu => đánh thuế trên tiền này', 	

  tax_rate DECIMAL(9,6) NULL 								  	COMMENT 'thuế theo PERCENT 75%',  		
  tax_amount_per_unit DECIMAL(19,4) NULL 				  		COMMENT 'Mức thuế tuyệt đối trên một đơn vị sản phẩm / bao, điếu, lít, kg',
  tax_amount DECIMAL(19,4) NOT NULL DEFAULT 0 					COMMENT 'Tổng số tiền thuế',

  created_date DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  created_by VARCHAR(100) NOT NULL,
  updated_date DATETIME(3) NULL,
  updated_by VARCHAR(100) NULL,
  is_deleted BOOLEAN NOT NULL DEFAULT FALSE,

  PRIMARY KEY (id)
) ENGINE=InnoDB COMMENT='Thuế đặc biệt/nhập khẩu...';

CREATE TABLE IF NOT EXISTS acct_purchase_cost (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  acct_purchase_invoice_id BIGINT UNSIGNED NOT NULL   	COMMENT '',

  purchase_cost_no INT UNSIGNED NOT NULL	            COMMENT 'Số thứ tự',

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
) ENGINE=InnoDB COMMENT='Chi phí mua hàng';

CREATE TABLE IF NOT EXISTS acct_purchase_payment (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  acct_purchase_invoice_id BIGINT UNSIGNED NOT NULL		COMMENT '',
  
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
) ENGINE=InnoDB COMMENT='Phiếu chi/Giấy báo nợ';

CREATE TABLE IF NOT EXISTS acct_purchase_inventory (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,

  acct_purchase_invoice_id BIGINT UNSIGNED NOT NULL		COMMENT '',
  acct_purchase_detail_id BIGINT UNSIGNED NOT NULL 		COMMENT '',
  
  -- Phiếu nhập kho
  acct_warehouse_id BIGINT UNSIGNED NOT NULL 			COMMENT 'Phiếu kho id',
  acct_warehouse_code VARCHAR(50) NULL 					COMMENT 'Mã phiếu nhập kho snapshot: NK-2025-0012 snapshot',
  
  -- sản phẩm snapshot
  mst_materials_id BIGINT UNSIGNED NULL 				COMMENT 'mã sản phẩm',
  material_code VARCHAR(50) NULL 						COMMENT 'code snapshot',
  material_name VARCHAR(255) NOT NULL 					COMMENT 'name snapshot', 
  quantity INT NOT NULL DEFAULT 1 					COMMENT 'Số lượng',
  material_expire_date DATETIME(3) NULL					COMMENT 'Hạn sử dụng',
  lot_number VARCHAR(50) NULL							COMMENT 'Số lô',

 
  -- vị trí nhập kho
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
) ENGINE=InnoDB COMMENT='Phần đầu phiếu nhập kho phát sinh từ hóa đơn mua hàng';



-- Hoàn hàng 
-- acct_purchase_return		        -- chi tiết đơn hàng
-- acct_purchase_return_detail		-- chi tiết thanh toán: phiếu chi/giấy báo nợ
-- acct_purchase_return_refund		-- bảng chi phí hoàn tiền
-- acct_purchase_return_inventory	-- xuất kho 
-- acct_purchase_return_cost		-- bảng chi phí thanh toán thêm
-- pos_file_attachment				-- file đính kèm(PURCHASE_INVOICE/PURCHASE_RETURN/ASSET_ITEMS/ASSET_OPERATION/WAREHOUSE_RECEIPT/SALES_ORDER/SALES_RETURN/OTHER)

CREATE TABLE IF NOT EXISTS acct_purchase_return (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,

  -- Hóa đơn mua gốc
  acct_purchase_invoice_id BIGINT UNSIGNED NOT NULL 			COMMENT 'Hóa đơn mua hàng gốc', 
  mst_branch_id BIGINT UNSIGNED NULL                			COMMENT 'Chi nhánh trả hàng',

  code VARCHAR(50) NOT NULL                         			COMMENT 'THNCC-2025-001',  
  return_date DATE NOT NULL										COMMENT 'Ngày hóa đơn/trả hàng',
  posting_date DATE NOT NULL 									COMMENT 'Ngày hạch toán',
  return_reason VARCHAR(500) NOT NULL  							COMMENT 'Lý do trả hàng: sai hàng, hàng lỗi, hết hạn, không đạt chất lượng...',
  description VARCHAR(1000) NULL								COMMENT 'Mô tả/diễn giải',
  note VARCHAR(1000) NULL										COMMENT 'Ghi chú',
  posting_status VARCHAR(20) NOT NULL DEFAULT 'NOT_POSTED' 		COMMENT 'NOT_POSTED/POSTED', -- Ghi sổ
  
  -- Nhân viên phụ trách
  hr_employee_id BIGINT UNSIGNED NULL 							COMMENT 'nv lập phiếu/hoanhang',
  hr_employee_code VARCHAR(50) NULL								COMMENT 'Mã snapshot',
  hr_employee_name VARCHAR(255) NULL							COMMENT 'Tên snapshot',
  
  -- NCC hóa đơn điện tử
  mst_supplier_id BIGINT UNSIGNED NOT NULL						COMMENT 'NCC',
  supplier_tax_code VARCHAR(30) NULL  							COMMENT 'Mã số thuế', 
  supplier_return_no VARCHAR(100) NULL							COMMENT 'Số hóa đơn điều chỉnh/thay thế liên quan đến trả hàng',
  supplier_return_date DATE NULL								COMMENT 'Ngày hóa đơn điều chỉnh/thay thế',
  supplier_return_status VARCHAR(20) NOT NULL DEFAULT 'NOT_RECEIVED' COMMENT 'NOT_RECEIVED/RECEIVED/VALIDATED/INVALID',	-- kiểm tra hóa đơn: VALIDATED/INVALID
  -- NCC snapshot
  supplier_name VARCHAR(255) NOT NULL							COMMENT '', 
  supplier_return_code VARCHAR(50) NULL 						COMMENT '',
  supplier_address VARCHAR(500) NULL,
  supplier_contact VARCHAR(255) NULL							COMMENT 'sđt/email',

  -- tiền tệ
  currency_code CHAR(3) NOT NULL DEFAULT 'VND'      			COMMENT 'VND, USD, EUR/ mặc định -> cài đặt',
  exchange_rate DECIMAL(19,8) NOT NULL DEFAULT 1    			COMMENT 'Tỷ giá quy đổi: 26000/usd (vnđ)', 

  -- phương thức thanh toán
  payment_method VARCHAR(20) NOT NULL               			COMMENT 'Tiền mặt/BANK/QR-VNPay/OTHER', 
  mst_bank_account_id BIGINT UNSIGNED NULL 						COMMENT 'tk nh: NULL nếu thanh toán tiền mặt',
  payment_status VARCHAR(20) NOT NULL DEFAULT 'UNPAID' 	  		COMMENT 'UNPAID/PARTIAL/PAID -- truy vấn nhanh',	-- truy vấn nhanh

  -- thông tin tổng tiền cần hoàn chứng từ
  total_amount DECIMAL(19,4) NOT NULL DEFAULT 0					COMMENT 'Tổng tiền trả hàng (vnđ)',
  subtotal_amount DECIMAL(19,4) NOT NULL DEFAULT 0				COMMENT 'Tổng tiền trả hàng (vnđ) trước chiết khấu, thuế...',
  discount_amount DECIMAL(19,4) NOT NULL DEFAULT 0				COMMENT 'Tổng tiền cần hoàn lại (vnđ) chiết khấu - có nhập tay hoặc tính toán từ bảng sản phẩm chi tiết - chiết khấu cho từng sản phẩm',
  tax_amount DECIMAL(19,4) NOT NULL DEFAULT 0					COMMENT 'Tổng tiền VAT cần hoàn (vnđ)',
  special_tax_amount DECIMAL(19,4) NOT NULL DEFAULT 0			COMMENT 'Tổng thuế tiêu thụ đặc biệt cần hoàn (vnđ)',
  cost_amount DECIMAL(19,4) NOT NULL DEFAULT 0					COMMENT 'Tổng tiền bị âm bổ sung: vận chuyển, bốc xếp, bảo hiểm... (vnđ)',

  refunded_amount DECIMAL(19,4) NOT NULL DEFAULT 0				COMMENT 'Số tiền đã hoàn (vnđ) -- truy vấn nhanh',	-- truy vấn nhanh
  open_refund_amount DECIMAL(19,4) NOT NULL DEFAULT 0			COMMENT 'Số tiền công nợ còn mở: total_amount - refunded_amount (vnđ) -- truy vấn nhanh',	-- truy vấn nhanh

  refund_status VARCHAR(20) NOT NULL DEFAULT 'NOT_REFUNDED'		COMMENT 'hoàn tiền/cần trừ NOT_REFUNDED/PARTIAL/REFUNDED -- truy vấn nhanh', 				-- truy vấn nhanh

  -- trạng thái kho
  -- Kiêm phiếu nhập kho? / (Kiêm phiếu chi/Giấy báo nợ) - trạng thái chọn trên màn hình
  include_inventory_document BOOLEAN NOT NULL DEFAULT FALSE		COMMENT 'Có lập kèm phiếu nhập kho ?',
  inventory_status VARCHAR(20) NOT NULL DEFAULT 'NOT_PROCESSED'	COMMENT 'NOT_PROCESSED/PARTIAL/COMPLETED -- truy vấn nhanh',
  

  created_date DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  created_by VARCHAR(100) NOT NULL,
  updated_date DATETIME(3) NULL,
  updated_by VARCHAR(100) NULL,
  is_deleted BOOLEAN NOT NULL DEFAULT FALSE,

  PRIMARY KEY (id)
) ENGINE=InnoDB COMMENT='Phiếu trả hàng NCC';

CREATE TABLE IF NOT EXISTS acct_purchase_return_detail (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT, 

  acct_purchase_return_id BIGINT UNSIGNED NOT NULL 		COMMENT 'Phiếu trả hàng',      -- Phiếu trả hàng 
  acct_purchase_detail_id BIGINT UNSIGNED NOT NULL 		COMMENT 'hàng mua gốc được trả lại',

  return_detail_no INT UNSIGNED NOT NULL		       	COMMENT 'STT',

  -- sản phẩm snapshot
  mst_materials_id BIGINT UNSIGNED NOT NULL 		    COMMENT 'Sản phẩm được trả lại',
  material_code VARCHAR(50) NULL 					    COMMENT 'code snapshot',
  material_name VARCHAR(255) NOT NULL 				    COMMENT 'name snapshot', 
  return_quantity INT NOT NULL DEFAULT 1  				COMMENT 'Số lượng thực tế trả',

  -- đơn vị
  mst_unit_id BIGINT UNSIGNED NULL 					    COMMENT 'mã đơn vị',	
  unit_name VARCHAR(100) NULL 						    COMMENT 'Cái/Hộp/Thùng/Kg snapshot',

  -- Tổng tiền
  unit_price DECIMAL(19,4) NOT NULL DEFAULT 0 		  	COMMENT 'Đơn giá vd: 10usd/1 quantity hoặc 20.000/1 quantity',
  gross_amount DECIMAL(19,4) NOT NULL DEFAULT 0 	  	COMMENT 'Tổng tiền = material_quantity * unit_price',
  discount_rate DECIMAL(9,6) NOT NULL DEFAULT 0 	  	COMMENT 'chiết khấu%',		-- có thể nhập tay - nhập rate thì tự động tính = discount
  discount_amount DECIMAL(19,4) NOT NULL DEFAULT 0 		COMMENT 'tiền chiết khấu',	-- có thể nhập tay - nhập discount thì rate = 0
  tax_rate DECIMAL(9,6) NOT NULL DEFAULT 0 			    COMMENT 'Thuế VAT%',				-- nhập tay
  tax_amount DECIMAL(19,4) NOT NULL DEFAULT 0 		  	COMMENT 'Tiền thuế tax_amount = (gross_amount - discount_amount) × tax_rate / 100',
  special_tax_rate DECIMAL(9,6) NOT NULL DEFAULT 0  	COMMENT 'Thuế Tiêu thụ đặc biệt%',	-- nhập tay
  special_tax_amount DECIMAL(19,4) NOT NULL DEFAULT 0 	COMMENT 'Tiền thuế tiêu thụ đặc biệt',
  
  total_amount DECIMAL(19,4) NOT NULL DEFAULT 0 	  	COMMENT 'Thành tiền = gross_amount - discount_amount + special_tax_amount + tax_amount',
 
  -- Tài khoản hạch toán/chứng từ / định khoản kế toán
  mst_accounting_entry_debit_id BIGINT UNSIGNED NULL 		COMMENT 'Mã Id nợ, 331 - Phải trả NCC / ...',
  mst_accounting_entry_debit_code VARCHAR(30) NULL 			COMMENT 'Tài khoản Nợ snapshot: 331/333',
  
  mst_accounting_entry_credit_id BIGINT UNSIGNED NULL		COMMENT 'Mã Id có, 111 - Tiền mặt / 112 - Tiền gửi ngân hàng',  
  mst_accounting_entry_credit_code VARCHAR(30) NULL			COMMENT 'tài khoản Có snapshot: 111 / 112',

  created_date DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  created_by VARCHAR(100) NOT NULL,
  updated_date DATETIME(3) NULL,
  updated_by VARCHAR(100) NULL,
  is_deleted BOOLEAN NOT NULL DEFAULT FALSE,

  PRIMARY KEY (id)
) ENGINE=InnoDB COMMENT='Sản phẩm hoàn trả';

CREATE TABLE IF NOT EXISTS acct_purchase_return_refund (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT, 
  acct_purchase_return_id BIGINT UNSIGNED NOT NULL COMMENT 'Phiếu trả hàng',      -- Phiếu trả hàng 

  -- Phiếu Tiền
  acct_money_id BIGINT UNSIGNED NOT NULL				    COMMENT 'Id Tiền - Phiếu thu ở mục tiền',
  acct_money_code VARCHAR(50) NOT NULL					    COMMENT 'Mã phiếu Tiền snapshot: PC-2025-0012',

  refund_amount DECIMAL(19,4) NOT NULL DEFAULT 0      		COMMENT 'Số tiền ncc hoàn hoặc cần trừ',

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
) ENGINE=InnoDB COMMENT='NCC hoàn tiền Phiếu thu/Giấy báo có';

CREATE TABLE IF NOT EXISTS acct_purchase_return_inventory (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,

  acct_purchase_return_id BIGINT UNSIGNED NOT NULL            	COMMENT '',      -- Phiếu trả hàng  
  acct_purchase_return_detail_id BIGINT UNSIGNED NOT NULL     	COMMENT '-- truy vấn nhanh',
  acct_purchase_detail_id BIGINT UNSIGNED NOT NULL            	COMMENT 'hàng mua gốc được trả lại',

  -- sản phẩm snapshot
  mst_materials_id BIGINT UNSIGNED NULL 					    COMMENT 'mã sản phẩm',
  material_code VARCHAR(50) NULL 						      	COMMENT 'code snapshot',
  material_name VARCHAR(255) NOT NULL 					      	COMMENT 'name snapshot', 
  return_quantity INT NOT NULL DEFAULT 0            			COMMENT 'Số lượng xuất kho',

  -- Phiếu xuất kho
  acct_warehouse_id BIGINT UNSIGNED NOT NULL 			    	COMMENT 'Phiếu kho id - Phiếu trả hàng tại bảng warehouse',
  acct_warehouse_code VARCHAR(50) NULL 					    	COMMENT 'Mã phiếu xuất kho snapshot, ví dụ XK-2025-0012',
  
  -- vị trí xuất kho
  mst_warehouse_location_id BIGINT UNSIGNED NOT NULL			COMMENT 'vị trí kho id - đã có thể lấy được kho id',
  mst_warehouse_id BIGINT UNSIGNED NOT NULL 			    	COMMENT 'kho id',
  mst_warehouse_location_code VARCHAR(50) NULL			  		COMMENT 'code vị trí snapshot: VT-K01-A1',
  mst_warehouse_location_name VARCHAR(255) NOT NULL				COMMENT 'Tên vị trí snapshot: Kho Q1 — Kệ A, Ngăn 1',

  -- Tài khoản hạch toán / định khoản kế toán
  mst_accounting_entry_debit_id BIGINT UNSIGNED NULL 			COMMENT 'Mã Id nợ, 331 - Phải trả NCC / ...',
  mst_accounting_entry_debit_code VARCHAR(30) NULL 				COMMENT 'Tài khoản Nợ snapshot: 331/333',
  mst_accounting_entry_credit_id BIGINT UNSIGNED NULL			COMMENT 'Mã Id có, 111 - Tiền mặt / 112 - Tiền gửi ngân hàng',  
  mst_accounting_entry_credit_code VARCHAR(30) NULL				COMMENT 'tài khoản Có snapshot: 111 / 112',
  -- Nhóm Định khoản chính = (mst_accounting_entry_debit_id == mst_accounting_entry_credit_id)

  created_date DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  created_by VARCHAR(100) NOT NULL,
  updated_date DATETIME(3) NULL,
  updated_by VARCHAR(100) NULL,
  is_deleted BOOLEAN NOT NULL DEFAULT FALSE,

  PRIMARY KEY (id)
) ENGINE=InnoDB COMMENT='Liên kết trả hàng với phiếu xuất kho';

CREATE TABLE IF NOT EXISTS acct_purchase_return_cost (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,

  acct_purchase_return_id BIGINT UNSIGNED NOT NULL  		COMMENT '',
  return_cost_no INT UNSIGNED NOT NULL              		COMMENT 'STT',

  -- Danh mục chi phí và snapshot
  mst_expense_type_id BIGINT UNSIGNED NULL 	          		COMMENT 'id',
  expense_code VARCHAR(50) NULL 			                COMMENT 'Mã snapshot: CP001',
  expense_name VARCHAR(255) NOT NULL		              	COMMENT 'Tên chi phí snapshot: vận chuyển/bốc xếp/bảo hiểm',

  -- Tiền chi phí
  cost_amount DECIMAL(19,4) NOT NULL DEFAULT 0        		COMMENT 'Tiền chi phí',

  created_date DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  created_by VARCHAR(100) NOT NULL,
  updated_date DATETIME(3) NULL,
  updated_by VARCHAR(100) NULL,
  is_deleted BOOLEAN NOT NULL DEFAULT FALSE,

  PRIMARY KEY (id) 
) ENGINE=InnoDB COMMENT='Các chi phí phát sinh khi trả hàng';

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







