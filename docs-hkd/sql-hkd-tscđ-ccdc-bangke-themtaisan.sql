CREATE SCHEMA IF NOT EXISTS hkd;
SET search_path TO hkd;

-- danh mục
-- hr_department			Phòng ban
-- mst_unit/pos_units		Đơn vị đo lường

-- mst_asset_items_group	Nhóm tài sản
-- mst_materials			Vật tư hàng hóa
-- mst_supplier				Nhà cung cấp
-- mst_branch 				Chi nhánh
-- hr_employee				Nhân viên
-- hr_department			Phòng ban
-- mst_accounting_account	Tài khoản kế toán	
-- mst_accounting_entry		Định khoản kế toán	



-- Tài sản cố định & công cụ dụng cụ
-- acct_asset_items					A. Tài sản
-- acct_asset_item_details			B. Chi tiết tài sản/Vật tư
-- acct_asset_item_materials 		C. Phụ tùng kèm theo
-- acct_asset_item_allocation		H. Thiết lập phân bổ (Bộ phận nào, Theo tỷ lệ bao nhiêu, Vào tài khoản chi phí nào, Thuộc danh mục chi phí nào.)
-- pos_file_attachment				I. file đính kèm(PURCHASE_RETURN/PURCHASE/ASSET_ITEMS/INVENTORY_RECEIPT)
-- acct_asset_item_history			J. Lịch sử nghiệp vụ tài sản

-- A. Tài sản
CREATE TABLE IF NOT EXISTS acct_asset_items (
	parent_id BIGINT UNSIGNED NOT NULL 						COMMENT '',
	id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT 				COMMENT '',

    -- Công ty và chi nhánh
	is_parent BOOLEAN NOT NULL DEFAULT FALSE				COMMENT 'Là tài sản mẹ?. (những lần điều chỉnh sau cho tài sản vật tư này lần sau đều là con)',
    mst_branch_id BIGINT UNSIGNED NULL 						COMMENT 'Chi nhánh',

    -- A. Thông tin tài sản
	asset_type VARCHAR(20) NOT NULL DEFAULT 'FIXED_ASSET' 	COMMENT 'Loại: FIXED_ASSET/TOOL',
	asset_nature_type VARCHAR(20) NOT NULL DEFAULT 'TANGIBLE' COMMENT 'Hữu hình/Vô hình: TANGIBLE/INTANGIBLE';
	increase_reason VARCHAR(255) NULL 						COMMENT 'Lý do tăng: Mua mới/Khác',
	mst_asset_items_group_id BIGINT UNSIGNED NULL 			COMMENT 'Nhóm tài sản hoặc nhóm CCDC',
	code VARCHAR(50) NOT NULL								COMMENT 'Mã tài sản TSCD-001, CCDC-001',
    name VARCHAR(255) NOT NULL 								COMMENT 'Tên tài sản', 
		-- Số lượng và đơn vị 
	quantity INT NOT NULL DEFAULT 1 						COMMENT 'Số lượng ghi tăng',
	mst_unit_id BIGINT UNSIGNED NULL 						COMMENT 'mã đơn vị',	
	mst_unit_name VARCHAR(100) NULL 						COMMENT 'Cái/Hộp/Thùng/Kg snapshot',
		-- Trạng thái ghi sổ
    posting_status VARCHAR(20) NULL DEFAULT 'NOT_POSTED' 	COMMENT 'Trạng thái ghi sổ: NOT_POSTED/POSTED',
	
	-- THÔNG TIN NGUỒN -- 
	mst_materials_id BIGINT UNSIGNED NULL 					COMMENT 'Id - snapshot',
	mst_materials_code VARCHAR(50) NULL						COMMENT 'vật tư code snapshot',



	-- C. Nguyên giá & Khấu hao / Phân bổ
	purchase_date DATE NOT NULL 									COMMENT 'Ngày ghi nhận/mua',
	depreciation_date DATE NOT NULL									COMMENT 'Ngày bắt đầu tính khấu hao',
		-- Giá trị tài sản
    original_cost DECIMAL(19,4) NOT NULL DEFAULT 0 					COMMENT 'Nguyên giá ban đầu (₫)*', 
	original_current_cost DECIMAL(19,4) NOT NULL DEFAULT 0 			COMMENT 'Nguyên giá hiện tại (đã phát sinh thay đổi) (₫)*', 
	depreciated_amount DECIMAL(19,4) NULL DEFAULT 0 				COMMENT 'GT đã khấu hao (₫)', 
    remaining_amount DECIMAL(19,4) NULL DEFAULT 0 					COMMENT 'Giá trị còn lại (₫)',
		-- khấu hao
	depreciation_period_months INT NOT NULL DEFAULT 0 				COMMENT 'Thời hạn KH (tháng) *',
	depreciation_amount_months DECIMAL(19,4) NOT NULL DEFAULT 0 	COMMENT 'khấu hao/tháng (₫)',
	depreciation_method VARCHAR(30) NOT NULL DEFAULT 'STRAIGHT_LINE' COMMENT 'Phương pháp KH: STRAIGHT_LINE, DECLINING_BALANCE hoặc PRODUCTION',
	depreciation_adjustment_factor INT NOT NULL DEFAULT 1 			COMMENT 'Tỉ lệ điều chỉnh: dành cho PP K.Hao giảm dần',
	description VARCHAR(1000) NULL 									COMMENT 'Diễn giải nguyên giá',

	-- F. Tài khoản kế toán
	mst_accounting_entry_asset_id BIGINT UNSIGNED NOT NULL 			COMMENT 'Tài khoản tài sản. Id',
	mst_accounting_entry_asset_code VARCHAR(30) NOT NULL 			COMMENT 'TK tài sản: 211 snapshot',
	mst_accounting_entry_depreciation_id BIGINT UNSIGNED NOT NULL	COMMENT 'TK khấu hao. Id',  
	mst_accounting_entry_depreciation_code VARCHAR(30) NOT NULL		COMMENT 'TK khấu hao: 214 snapshot',
	mst_accounting_entry_expense_id BIGINT UNSIGNED NULL			COMMENT 'TK chi phí khấu hao. Id',  
	mst_accounting_entry_expense_code VARCHAR(30) NULL				COMMENT 'TK CP khấu hao: 642 snapshot',

	-- G. Thông tin bổ sung/NCC
	manufacturer VARCHAR(255) NULL 					COMMENT 'Nhà sản xuất',
	manufacture_year SMALLINT UNSIGNED NULL 		COMMENT 'Năm sản xuất',
	mst_supplier_id BIGINT UNSIGNED NULL 			COMMENT 'Nhà cung cấp',
	supplier_name VARCHAR(255) NULL 				COMMENT 'Tên NCC snapshot',
	
	warranty_period_months INT UNSIGNED NULL 				COMMENT 'Thời gian bảo hành/tháng', 
	condition_status VARCHAR(5) NULL DEFAULT 'NEW' 			COMMENT 'Tình trạng ghi tăng: NEW/OLD',
	handover_no VARCHAR(100) NULL 							COMMENT 'Số biên bản giao nhận', 
	note VARCHAR(1000) NULL 								COMMENT 'Ghi chú',
	
	hr_employee_id BIGINT UNSIGNED NOT NULL 				COMMENT 'Người quản lý',
	hr_employee_name VARCHAR(255) NULL 						COMMENT 'Tên snapshot',
	asset_status VARCHAR(20) NULL DEFAULT 'ACTIVE' 			COMMENT 'Trạng thái sử dụng: ACTIVE, MAINTENANCE, DISPOSED, EXPIRED, LOST',

    -- H. PHÂN BỔ KHẤU HAO


    -- Thông tin hệ thống
    created_date DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
	created_by VARCHAR(100) NOT NULL,
	updated_date DATETIME(3) NULL,
	updated_by VARCHAR(100) NULL,
	is_deleted BOOLEAN NOT NULL DEFAULT FALSE,

    PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='A. Tài sản cố định - công cụ dụng cụ';

-- H. Thiết lập phân bổ
CREATE TABLE IF NOT EXISTS acct_asset_item_allocation (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  
  acct_asset_items_id BIGINT UNSIGNED NOT NULL 	COMMENT '',

  -- Chi nhánh/Bộ phận nhận chi phí
  mst_branch_id BIGINT UNSIGNED NOT NULL 		COMMENT 'Chi nhánh',
  hr_department_id BIGINT UNSIGNED NULL 		COMMENT 'Bộ phận',
  department_code VARCHAR(50) NULL 				COMMENT 'code snapshot',
  department_name VARCHAR(255) NOT NULL 		COMMENT 'Tên snapshot',

  -- Tỷ lệ phân bổ
  allocation_percent DECIMAL(9,6) NOT NULL DEFAULT 100 		COMMENT 'Tỷ lệ (%), ví dụ 30',
  -- Tài khoản chi phí
  mst_accounting_entry_expense_id BIGINT UNSIGNED NULL 		COMMENT 'TK chi phí',
  mst_accounting_entry_expense_code VARCHAR(30) NOT NULL 	COMMENT 'code tk 627, 641 hoặc 642',

  -- Danh mục chi phí
  mst_expense_type_id BIGINT UNSIGNED NULL 		COMMENT 'Danh mục chi phí',
  expense_code VARCHAR(50) NULL 			    COMMENT 'Mã snapshot: CP001',
  expense_name VARCHAR(255) NOT NULL		    COMMENT 'Tên chi phí snapshot: vận chuyển/bốc xếp/bảo hiểm',

  created_date DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  created_by VARCHAR(100) NOT NULL,
  updated_date DATETIME(3) NULL,
  updated_by VARCHAR(100) NULL,
  is_deleted BOOLEAN NOT NULL DEFAULT FALSE,

  PRIMARY KEY (id)
) ENGINE=InnoDB COMMENT='H. Thiết lập phân bổ';

-- C. Phụ tùng kèm theo
CREATE TABLE IF NOT EXISTS acct_asset_item_materials (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT 		COMMENT '',
  acct_asset_items_id BIGINT UNSIGNED NOT NULL 		COMMENT '', 
  
  -- Liên kết danh mục vật tư nếu có
  mst_materials_id BIGINT UNSIGNED NULL 			COMMENT 'vật tư id: có thể null',
  mst_material_code VARCHAR(50) NULL 				COMMENT 'Mã snapshot',
  mst_material_name VARCHAR(255) NOT NULL 			COMMENT 'Tên snapshot',

  -- đơn vị
  mst_unit_id BIGINT UNSIGNED NULL 					COMMENT 'mã đơn vị',	
  mst_unit_name VARCHAR(100) NULL 					COMMENT 'Cái/Hộp/Thùng/Kg snapshot',

  quantity INT NOT NULL DEFAULT 1 					COMMENT 'Số lượng',
  material_amount DECIMAL(19,4) NOT NULL DEFAULT 0 	COMMENT 'Giá trị',
  applicable_asset_codes VARCHAR(1000) NULL 		COMMENT 'Áp dụng cho ALL/Code tài sản, cách nhau dấu phẩy';

  created_date DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  created_by VARCHAR(100) NOT NULL,
  updated_date DATETIME(3) NULL,
  updated_by VARCHAR(100) NULL,
  is_deleted BOOLEAN NOT NULL DEFAULT FALSE,

  PRIMARY KEY (id)
) ENGINE=InnoDB COMMENT='C. Phụ tùng kèm theo';

-- B. Chi tiết tài sản/Vật tư
CREATE TABLE IF NOT EXISTS acct_asset_item_details (
	id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT 					COMMENT '',

	-- Liên kết hồ sơ tài sản
	acct_asset_items_parent_id BIGINT UNSIGNED NOT NULL 		COMMENT 'Hồ sơ mẹ ban đầu id: POS001',
	acct_asset_items_id BIGINT UNSIGNED NOT NULL 				COMMENT 'ID: POS001-1/POS001-2',
	asset_detail_no INT UNSIGNED NOT NULL 						COMMENT 'STT dòng quản lý trong hồ sơ tài sản',

	-- vật tư có thể null-- 
	mst_materials_id BIGINT UNSIGNED NULL 						COMMENT 'Id - snapshot',
	mst_materials_code VARCHAR(50) NULL							COMMENT 'vật tư code snapshot',
    
	-- Thông tin nhận diện
	code VARCHAR(50) NOT NULL 									COMMENT 'Mã tài sản: TSCD-0019-01, TSCD-0019-02...',
	serial_no VARCHAR(100) NULL 								COMMENT 'Serial NSX',
	quantity INT NOT NULL DEFAULT 1 							COMMENT 'Số lượng',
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
	original_cost DECIMAL(19,4) NOT NULL DEFAULT 0 				COMMENT 'Nguyên giá',  
	remaining_amount DECIMAL(19,4) NOT NULL DEFAULT 0 			COMMENT 'GT còn lại (₫)',
	
  
	-- Thông tin hệ thống
	created_date DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
	created_by VARCHAR(100) NOT NULL,
	updated_date DATETIME(3) NULL,
	updated_by VARCHAR(100) NULL,
	is_deleted BOOLEAN NOT NULL DEFAULT FALSE,

	PRIMARY KEY (id),

	UNIQUE KEY uq_asset_item_details_parent_no (
		acct_asset_items_id,
		asset_detail_no
	),
	UNIQUE KEY uq_asset_item_details_parent_code (
		acct_asset_items_id,
		code
	),
	KEY ix_asset_item_details_asset_items (
		acct_asset_items_id,
		is_deleted
	),
	KEY ix_asset_item_details_location (
		mst_branch_id,
		mst_department_id,
		asset_status
	),
	KEY ix_asset_item_details_serial (
		serial_no
	),
	CONSTRAINT ck_asset_item_details_quantity
		CHECK (quantity > 0),
	CONSTRAINT ck_asset_item_details_cost
		CHECK (
			original_cost >= 0
			AND current_cost >= 0
			AND depreciated_amount >= 0
			AND remaining_amount >= 0
			AND depreciation_amount_months >= 0
		),
	CONSTRAINT ck_asset_item_details_remaining
		CHECK (remaining_amount <= current_cost)
		
) ENGINE=InnoDB COMMENT='B. Chi tiết tài sản/Vật tư';

-- J. Lịch sử nghiệp vụ tài sản
CREATE TABLE IF NOT EXISTS acct_asset_item_history (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT 		COMMENT 'Id',

    -- Tài sản và phiếu nghiệp vụ
    acct_asset_items_parent_id BIGINT UNSIGNED NOT NULL 		COMMENT 'Hồ sơ mẹ ban đầu id: POS001',
	acct_asset_items_id BIGINT UNSIGNED NOT NULL 				COMMENT 'ID: POS001-1/POS001-2',
    acct_asset_operation_document_id BIGINT UNSIGNED NOT NULL 	COMMENT 'ID Phiếu nghiệp Ghi tăng/ tài sản',
    acct_asset_operation_document_code VARCHAR(50) NOT NULL 	COMMENT 'Mã phiếu: GT-2026-0019, DCNG-2027-0002, SCBD-2028-0001',

    -- Thông tin sự kiện
    event_date DATE NOT NULL 				COMMENT 'Ngày phát sinh/ghi nhận sự kiện', 
    event_type VARCHAR(30) NOT NULL 		COMMENT 'Loại sự kiện: QUANTITY_INCREASE/COST_ADJUSTMENT/REPAIR_MAINTENANCE',
    description VARCHAR(1000) NULL 			COMMENT 'Diễn giải nội dung nghiệp vụ phát sinh',

    -- Nguồn chứng từ
    source_type VARCHAR(30) NULL 			COMMENT 'Nguồn nghiệp vụ: PURCHASE_INVOICE/WAREHOUSE_RECEIPT/OTHER',
    source_document_code VARCHAR(100) NULL 	COMMENT 'Mã chứng từ nguồn snapshot: số hóa đơn mua, số phiếu nhập kho hoặc chứng từ khác',

    -- Người phụ trách
    hr_employee_id BIGINT UNSIGNED NULL 	COMMENT 'Người phụ trách liên quan',
    hr_employee_name VARCHAR(255) NULL 		COMMENT 'Tên người phụ trách snapshot',

    -- Giá trị phát sinh
    cost_amount DECIMAL(19,4) NOT NULL DEFAULT 0 		COMMENT 'Chi phí thực tế (đ)',
    cost_change_amount DECIMAL(19,4) NOT NULL DEFAULT 0 COMMENT 'Thay đổi nguyên giá (₫)',
    cost_after_amount DECIMAL(19,4) NOT NULL DEFAULT 0 	COMMENT 'Nguyên giá sau sự kiện (₫)',

    -- Thông tin hệ thống
    created_date DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    created_by VARCHAR(100) NOT NULL,

    PRIMARY KEY (id) 
) ENGINE=InnoDB COMMENT='J. Lịch sử nghiệp vụ tài sản';




