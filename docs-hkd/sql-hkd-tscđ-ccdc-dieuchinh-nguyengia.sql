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
-- mst_materials			Vật tư hàng hóa
-- mst_unit					Đơn vị đo lường
-- mst_warehouse_location	Vị trí lưu trữ
-- acct_warehouse			Phiếu kho
-- mst_warehouse			master kho


-- Phiếu điều chỉnh nguyên giá/sửa chữa
-- acct_asset_operation_document          A. Phiếu điều chỉnh/sửa chữa
-- acct_asset_operation_document_detail   B. Chi tiết tài sản/vật tư điều chỉnh/sửa chữa

-- pos_file_attachment					  file đính kèm(PURCHASE_INVOICE/PURCHASE_RETURN/ASSET_ITEMS/ASSET_OPERATION/WAREHOUSE_RECEIPT/SALES_ORDER/OTHER)


-- A. Phiếu điều chỉnh nguyên giá/sửa chữa tài sản
CREATE TABLE IF NOT EXISTS acct_asset_operation_document (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT				COMMENT '', 
    mst_branch_id BIGINT UNSIGNED NULL						COMMENT 'Chi nhánh',

	-- A. Thông tin phiếu
    operation_code VARCHAR(50) NOT NULL								COMMENT 'Số phiếu nghiệp vụ',
    operation_type VARCHAR(30) NOT NULL DEFAULT 'QUANTITY_INCREASE'	COMMENT 'QUANTITY_INCREASE/COST_ADJUSTMENT/REPAIR_MAINTENANCE: ghi tăng số lượng, điều chỉnh nguyên giá, sửa chữa',
    operation_document_date DATE NOT NULL						COMMENT 'Ngày chứng từ / điều chỉnh',
	-- chứng từ nguồn --
    operation_source_type VARCHAR(30) NULL						COMMENT 'Nguồn hình thành: PURCHASE_INVOICE/WAREHOUSE_RECEIPT/OTHER',
    operation_source_document_code VARCHAR(100) NULL			COMMENT 'Số hóa nguồn: đơn mua/phiếu nhập kho/khác',
    -- Người phụ trách
    hr_employee_id BIGINT UNSIGNED NULL							COMMENT 'Người phụ trách',
    hr_employee_name VARCHAR(255) NULL							COMMENT 'Tên người phụ trách snapshot',
    operation_description VARCHAR(1000) NULL					COMMENT 'Diễn giải chung',
    operation_note VARCHAR(1000) NULL							COMMENT 'Ghi chú chung',
	
	
	-- B. Tài sản sẽ hình thành
	asset_items_type VARCHAR(20) NOT NULL DEFAULT 'FIXED_ASSET' COMMENT 'Loại: FIXED_ASSET/TOOL',
	asset_items_nature_type VARCHAR(20) NOT NULL DEFAULT 'TANGIBLE' COMMENT 'Tính chất tài sản: TANGIBLE/INTANGIBLE';
	asset_items_increase_reason VARCHAR(255) NULL 			COMMENT 'Lý do tăng: Mua mới/Khác',
	mst_asset_items_group_id BIGINT UNSIGNED NULL 			COMMENT 'Nhóm tài sản hoặc nhóm CCDC',
	asset_items_code VARCHAR(50) NOT NULL					COMMENT 'Mã tài sản TSCD-001, CCDC-001',
    asset_items_name VARCHAR(255) NOT NULL 					COMMENT 'Tên tài sản', 
	asset_items_quantity INT NOT NULL DEFAULT 1 			COMMENT 'Số lượng ghi tăng', 
	-- đơn vị
	mst_unit_id BIGINT UNSIGNED NULL 						COMMENT 'mã đơn vị',	
	unit_name VARCHAR(100) NULL 							COMMENT 'Cái/Hộp/Thùng/Kg snapshot',
	
	-- Nguyên giá & Khấu hao / Phân bổ
	asset_items_purchase_date DATE NOT NULL 						COMMENT 'Ngày ghi nhận/mua', 
	depreciation_date DATE NOT NULL									COMMENT 'Ngày bắt đầu tính khấu hao',
		-- Giá trị tài sản
    original_cost DECIMAL(19,4) NOT NULL DEFAULT 0 					COMMENT 'Nguyên giá ban đầu (₫)*', 
	original_current_cost DECIMAL(19,4) NOT NULL DEFAULT 0 			COMMENT 'Nguyên giá hiện tại (đã phát sinh thay đổi) (₫)*', 
	depreciated_amount DECIMAL(19,4) NULL DEFAULT 0 				COMMENT 'GT đã khấu hao (₫)', 
    remaining_amount DECIMAL(19,4) NULL DEFAULT 0 					COMMENT 'Giá trị còn lại (₫)',
		-- khấu hao 
	depreciation_period_months INT NOT NULL DEFAULT 0 				COMMENT 'Thời hạn KH (tháng) *',
	depreciation_amount_months DECIMAL(19,4) NOT NULL DEFAULT 0 	COMMENT 'khấu hao/tháng (₫)',
	depreciation_method VARCHAR(30) NOT NULL DEFAULT 'STRAIGHT_LINE' COMMENT 'Phương pháp: STRAIGHT_LINE, DECLINING_BALANCE hoặc PRODUCTION',
	description VARCHAR(1000) NULL 									COMMENT 'Diễn giải nguyên giá',
	
	
	-- THÔNG TIN NGUỒN -- 
	acct_asset_items_id BIGINT UNSIGNED NULL 				COMMENT 'Tài sản mẹ',
	mst_materials_id BIGINT UNSIGNED NULL 					COMMENT 'Id snapshot',
	mst_materials_code VARCHAR(50) NULL						COMMENT 'vật tư code snapshot',
	-- chứng từ nguồn --
	

    -- Tổng hợp nguyên giá
    total_original_cost_old DECIMAL(19,4) NOT NULL DEFAULT 0	COMMENT 'Tổng nguyên giá cũ',
	total_original_cost_new DECIMAL(19,4) NOT NULL DEFAULT 0	COMMENT 'Tổng nguyên giá mới',
    total_adjustment_amount DECIMAL(19,4) NOT NULL DEFAULT 0	COMMENT 'Tổng chênh lệch tăng/giảm nguyên giá',
    
    -- E. Tài khoản kế toán
    mst_accounting_entry_debit_id BIGINT UNSIGNED NULL			COMMENT 'Tài khoản Nợ Id',
    mst_accounting_entry_debit_code VARCHAR(30) NULL			COMMENT 'Tài khoản Nợ snapshot: 331/333',
    mst_accounting_entry_credit_id BIGINT UNSIGNED NULL			COMMENT 'Tài khoản Có Id',
    mst_accounting_entry_credit_code VARCHAR(30) NULL			COMMENT 'Tài khoản Có snapshot: 111/112',

    -- Trạng thái
    posting_status VARCHAR(20) NOT NULL DEFAULT 'NOT_POSTED'	COMMENT 'NOT_POSTED/POSTED',

    -- Thông tin hệ thống
    created_date DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    created_by VARCHAR(100) NOT NULL,
    updated_date DATETIME(3) NULL,
    updated_by VARCHAR(100) NULL,
    is_deleted BOOLEAN NOT NULL DEFAULT FALSE,

    PRIMARY KEY (id)
) ENGINE=InnoDB COMMENT='Phiếu điều chỉnh nguyên giá/sửa chữa tài sản';

-- B. Chi tiết vật tư tài sản - của phiếu điều chỉnh/sửa chữa
CREATE TABLE IF NOT EXISTS acct_asset_operation_detail (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT					COMMENT '',

    acct_asset_operation_document_id BIGINT UNSIGNED NOT NULL	COMMENT 'Id',
	acct_asset_items_id BIGINT UNSIGNED NOT NULL				COMMENT 'Tài sản Id snapshot',
	-- Tài sản nguồn
	acct_asset_item_details_id BIGINT UNSIGNED NOT NULL			COMMENT 'Tài sản chi tiết ID snapshot',
    acct_asset_item_details_code VARCHAR(50) NOT NULL			COMMENT 'Mã tài sản snapshot',
    acct_asset_item_details_name VARCHAR(255) NOT NULL			COMMENT 'Tên tài sản snapshot',
	
    operation_detail_no INT UNSIGNED NOT NULL					COMMENT 'STT',
    -- Vật tư/phụ kiện thể null
    mst_materials_id BIGINT UNSIGNED NULL						COMMENT 'Vật tư hoặc phụ kiện Id',
    mst_materials_code VARCHAR(50) NULL							COMMENT 'Mã vật tư snapshot', 
	
	operation_code VARCHAR(50) NOT NULL 						COMMENT 'Mã tài sản: TSCD-0019-01, TSCD-0019-02...',
	operation_serial_no VARCHAR(100) NULL 						COMMENT 'Serial NSX',
	operation_quantity INT NOT NULL DEFAULT 1 					COMMENT 'Số lượng',
	-- Trạng thái
	asset_status VARCHAR(20) NULL DEFAULT 'ACTIVE' 				COMMENT 'Trạng thái: ACTIVE, MAINTENANCE, DISPOSED, EXPIRED, LOST',
	
	-- Nơi sử dụng và người quản lý
	mst_branch_id BIGINT UNSIGNED NULL 							COMMENT 'Chi nhánh',
	mst_branch_code VARCHAR(50) NULL 							COMMENT 'code snapshot',
	mst_branch_name VARCHAR(255) NOT NULL 						COMMENT 'Tên snapshot',
	mst_department_id BIGINT UNSIGNED NULL 						COMMENT 'Bộ phận',
	mst_department_code VARCHAR(50) NULL 						COMMENT 'code snapshot',
	mst_department_name VARCHAR(255) NOT NULL 					COMMENT 'Tên snapshot',

	hr_employee_id BIGINT UNSIGNED NULL 						COMMENT 'Người quản lý',
	hr_employee_name VARCHAR(255) NULL 							COMMENT 'Tên snapshot',
	
	-- Thời gian sử dụng và khấu hao/phân bổ
	usage_start_date DATE NULL 									COMMENT 'Ngày bắt đầu sử dụng',
	depreciation_date DATE NULL 								COMMENT 'Ngày bắt đầu khấu hao / phân bổ',
	depreciation_period_months INT UNSIGNED NOT NULL DEFAULT 0 	COMMENT 'Thời hạn KH (tháng)',
	-- Nguyên giá và khấu hao/phân bổ
	original_cost DECIMAL(19,4) NOT NULL DEFAULT 0 				COMMENT 'Nguyên giá (₫)',  
	remaining_amount DECIMAL(19,4) NOT NULL DEFAULT 0 			COMMENT 'GT còn lại (₫)',
	
	
	-- THÔNG TIN LOẠI ĐIỀU CHỈNH NGUYÊN GIÁ 
    original_current_cost DECIMAL(19,4) NOT NULL DEFAULT 0			COMMENT 'Nguyên giá hiện tại (₫)',  
	remaining_amount_old DECIMAL(19,4) NOT NULL DEFAULT 0 			COMMENT 'GT hiện tại (₫)',
    -- Giá trị điều chỉnh
    adjustment_direction VARCHAR(20) NOT NULL DEFAULT 'INCREASE'	COMMENT 'Hình thức điều chỉnh (tăng/giảm): INCREASE/DECREASE',
    actual_cost DECIMAL(19,4) NOT NULL DEFAULT 0					COMMENT 'Chi phí thực tế (₫)',
    adjustment_amount DECIMAL(19,4) NOT NULL DEFAULT 0				COMMENT 'GT tăng/giảm (₫)',
	remaining_amount_new DECIMAL(19,4) NOT NULL DEFAULT 0 			COMMENT 'GT nguyên giá mới (₫)',

    -- Thông tin hệ thống
    created_date DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    created_by VARCHAR(100) NOT NULL,
    updated_date DATETIME(3) NULL,
    updated_by VARCHAR(100) NULL,
    is_deleted BOOLEAN NOT NULL DEFAULT FALSE,

    PRIMARY KEY (id),
    UNIQUE KEY uq_asset_operation_document_detail_no (
        acct_asset_operation_document_id,
        operation_detail_no
    ),
    KEY ix_asset_operation_document_detail_document (
        acct_asset_operation_document_id,
        is_deleted
    ),
    KEY ix_asset_operation_document_detail_asset (
        acct_asset_items_id,
        is_deleted
    )
) ENGINE=InnoDB COMMENT='Chi tiết vật tư tài sản - của phiếu điều chỉnh/sửa chữa';

CREATE TABLE IF NOT EXISTS pos_file_attachment (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT 	COMMENT '',

    mst_company_id BIGINT UNSIGNED NULL 		COMMENT 'Công ty', 
    mst_branch_id BIGINT UNSIGNED NOT NULL 		COMMENT 'Chi nhánh', 
    acct_module VARCHAR(100) NOT NULL 			COMMENT 'PURCHASE_INVOICE/PURCHASE_RETURN/ASSET_ITEMS/ASSET_OPERATION/WAREHOUSE_RECEIPT/SALES_ORDER/OTHER...',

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
    KEY ix_pos_file_attachment_module (
        acct_module,
        acct_module_id,
        is_deleted
    ), 
    KEY ix_pos_file_attachment_company_branch (
        mst_company_id,
        mst_branch_id
    ) 
) ENGINE=InnoDB COMMENT='File đính kèm';







