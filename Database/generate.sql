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
    profile_pic TEXT,
    create_at DATETIME NOT NULL,
    delete_at DATETIME,
    twofa_totp_secret TEXT,
    twofa_recovery_codes TEXT,
    user_role VARCHAR(10),
    access_token TEXT,
    expire_at DATETIME,
    refresh_token TEXT,
    CONSTRAINT PK_ID PRIMARY KEY (id),
    CONSTRAINT CK_ID CHECK (id >= 0 AND id <= 4294967295),
    CHECK (user_role IN ('user', 'admin'))
    );
END;
GO


IF OBJECT_ID(N'ProfileDB.dbo.user_username', N'U') IS NULL
BEGIN
CREATE TABLE ProfileDB.dbo.user_username (
    username VARCHAR(50) NOT NULL,
    user_id  BIGINT,
    CONSTRAINT PK_user_username PRIMARY KEY (username),
    CONSTRAINT FK_user_username_users FOREIGN KEY (user_id) REFERENCES ProfileDB.dbo.users (id)
);
END;
GO

IF OBJECT_ID(N'ProfileDB.dbo.user_password', N'U') IS NULL
BEGIN
CREATE TABLE ProfileDB.dbo.user_password (
    user_id  BIGINT,
    user_password TEXT NOT NULL,
    create_at TIMESTAMP NOT NULL,
    CONSTRAINT FK_user_password_users FOREIGN KEY (user_id) REFERENCES ProfileDB.dbo.users (id)
);
END;
GO

IF OBJECT_ID(N'ProfileDB.dbo.user_preference', N'U') IS NULL
BEGIN
CREATE TABLE ProfileDB.dbo.user_preference (
    user_id  BIGINT,
    preference VARCHAR(10),
    CONSTRAINT FK_user_preference_users FOREIGN KEY (user_id) REFERENCES ProfileDB.dbo.users (id),
    CHECK (preference IN (
        'walk', 'jog', 'run', 'hike', 'bike', 'drive', 'swim', 'dive',
        'solo', 'pet', 'couple', 'group',
        'street', 'park', 'heritage', 'hill', 'forest', 'beach'
    ))
);
END;
GO