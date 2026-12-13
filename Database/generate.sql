IF NOT EXISTS (SELECT name FROM sys.databases WHERE name = N'ProfileDB')
BEGIN
    Create database ProfileDB;
END;
GO

IF OBJECT_ID(N'ProfileDB.dbo.users', N'U') IS NULL
BEGIN
CREATE TABLE ProfileDB.dbo.users (
    id BIGINT IDENTITY(1,1) NOT NULL,
    country_code VARCHAR(3) NOT NULL,
    language_code VARCHAR(42) NOT NULL,
    email VARCHAR(64),
    create_at DATETIME NOT NULL,
    delete_at DATETIME,
    twofa_totp_secret TEXT,
    twofa_recovery_codes TEXT,
    CONSTRAINT PK_ID PRIMARY KEY (id),
    CONSTRAINT CK_ID CHECK (id >= 0 AND id <= 4294967295));
END;