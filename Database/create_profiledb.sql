IF NOT EXISTS (SELECT name FROM sys.databases WHERE name = N'ProfileDB')
BEGIN
    Create database ProfileDB;
END;
GO

IF EXISTS (SELECT name FROM sys.schemas WHERE name = N'CW1')
BEGIN
    EXEC('DROP SCHEMA CW1');
END;
GO

CREATE SCHEMA CW1 AUTHORIZATION dbo;
GO

IF OBJECT_ID(N'ProfileDB.CW1.users', N'U') IS NULL
BEGIN
CREATE TABLE ProfileDB.CW1.users (
    id BIGINT IDENTITY(1,1) NOT NULL,
    country_code VARCHAR(3),
    language_code VARCHAR(42),
    email VARCHAR(64),
    profile_pic TEXT,
    create_at DATETIME NOT NULL,
    delete_at DATETIME,
    twofa_totp_secret TEXT,
    twofa_recovery_codes TEXT,
    user_role VARCHAR(10),
    access_token VARCHAR(MAX),
    expire_at DATETIME,
    CONSTRAINT PK_ID PRIMARY KEY (id),
    CONSTRAINT CK_ID CHECK (id >= 0 AND id <= 4294967295),
    CHECK (user_role IN ('user', 'admin'))
    );
END;
GO


IF OBJECT_ID(N'ProfileDB.CW1.user_username', N'U') IS NULL
BEGIN
CREATE TABLE ProfileDB.CW1.user_username (
    username VARCHAR(50) NOT NULL,
    user_id  BIGINT,
    create_at DATETIME NOT NULL,
    CONSTRAINT PK_user_username PRIMARY KEY (username),
    CONSTRAINT FK_user_username_users FOREIGN KEY (user_id) REFERENCES ProfileDB.CW1.users (id)
);
END;
GO

IF OBJECT_ID(N'ProfileDB.CW1.user_password', N'U') IS NULL
BEGIN
CREATE TABLE ProfileDB.CW1.user_password (
    user_id  BIGINT NOT NULL,
    saltpassword VARBINARY(MAX) NOT NULL,
    salt VARBINARY(MAX) NOT NULL,
    create_at DATETIME NOT NULL,
    CONSTRAINT FK_user_password_users FOREIGN KEY (user_id) REFERENCES ProfileDB.CW1.users (id)
);
END;
GO

IF OBJECT_ID(N'ProfileDB.CW1.user_refreshtoken', N'U') IS NULL
BEGIN
CREATE TABLE ProfileDB.CW1.user_refreshtoken (
    user_id  BIGINT NOT NULL,
    refresh_token VARCHAR(MAX) NOT NULL,
    expire_at DATETIME NOT NULL,
    CONSTRAINT FK_user_refreshtoken_users FOREIGN KEY (user_id) REFERENCES ProfileDB.CW1.users (id)
);
END;
GO

IF OBJECT_ID(N'ProfileDB.CW1.user_preference', N'U') IS NULL
BEGIN
CREATE TABLE ProfileDB.CW1.user_preference (
    user_id  BIGINT NOT NULL,
    preference VARCHAR(10) NOT NULL,
    CONSTRAINT FK_user_preference_users FOREIGN KEY (user_id) REFERENCES ProfileDB.CW1.users (id),
    CONSTRAINT UQ_user_preference_userid_preference UNIQUE (user_id, preference),
    CHECK (preference IN (
        'walk', 'jog', 'run', 'hike', 'bike', 'drive', 'swim', 'dive',
        'solo', 'pet', 'couple', 'clan',
        'street', 'park', 'heritage', 'hill', 'forest', 'beach'
    ))
);
END;
GO

IF OBJECT_ID(N'ProfileDB.CW1.user_audit_log', N'U') IS NULL
BEGIN
CREATE TABLE ProfileDB.CW1.user_audit_log (
    user_id  BIGINT,
    old_user_role VARCHAR(10),
    new_user_role VARCHAR(10),
    update_by VARCHAR(50),
    update_at DATETIME,
    CONSTRAINT FK_user_audit_log_users FOREIGN KEY (user_id) REFERENCES ProfileDB.CW1.users (id)
);
END;
GO

IF OBJECT_ID(N'ProfileDB.CW1.user_register_log', N'U') IS NULL
BEGIN
CREATE TABLE ProfileDB.CW1.user_register_log (
    user_id  BIGINT,
    new_username VARCHAR(50),
    register_at DATETIME,
    CONSTRAINT FK_user_register_log_users FOREIGN KEY (user_id) REFERENCES ProfileDB.CW1.users (id)
);
END;
GO

USE ProfileDB;
GO

IF TYPE_ID(N'CW1.PreferenceList') IS NULL
BEGIN
CREATE TYPE CW1.PreferenceList AS TABLE (
    preference VARCHAR(10) NOT NULL PRIMARY KEY
);
END;
GO