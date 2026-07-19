-- Migration: Thêm cột cho chức năng đổi trả hàng nâng cao
-- Chạy trên database DB_Dkpl_Sports

IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID('returns') AND name = 'returnType')
    ALTER TABLE returns ADD returnType NVARCHAR(20) NOT NULL DEFAULT 'return';

IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID('returns') AND name = 'images')
    ALTER TABLE returns ADD images NVARCHAR(MAX) NULL;

IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID('returns') AND name = 'adminNote')
    ALTER TABLE returns ADD adminNote NVARCHAR(500) NULL;

IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID('returns') AND name = 'updatedAt')
    ALTER TABLE returns ADD updatedAt DATETIME NULL;

PRINT 'Migration returns hoàn tất.';
