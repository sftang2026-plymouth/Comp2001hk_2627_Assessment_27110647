IF NOT EXISTS (SELECT name FROM sys.databases WHERE name = N'ProfileDB')
BEGIN
    Create database ProfileDB;
END;
GO

IF OBJECT_ID(N'ProfileDB.dbo.users', N'U') IS NULL
BEGIN
CREATE TABLE ProfileDB.dbo.users (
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
    saltpassword VARBINARY NOT NULL,
    salt VARBINARY NOT NULL,
    create_at DATETIME NOT NULL,
    CONSTRAINT FK_user_password_users FOREIGN KEY (user_id) REFERENCES ProfileDB.dbo.users (id)
);
END;
GO

IF OBJECT_ID(N'ProfileDB.dbo.user_refreshtoken', N'U') IS NULL
BEGIN
CREATE TABLE ProfileDB.dbo.user_refreshtoken (
    user_id  BIGINT,
    refresh_token VARBINARY(MAX) NOT NULL,
    expire_at DATETIME NOT NULL,
    CONSTRAINT FK_user_refreshtoken_users FOREIGN KEY (user_id) REFERENCES ProfileDB.dbo.users (id)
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

USE ProfileDB;
GO

CREATE OR ALTER PROCEDURE dbo.usp_register
    @Username VARCHAR(50),
    @ApiPassword TEXT,
    @OutputAccessToken VARCHAR(MAX) OUTPUT,
    @OutputRefreshToken VARCHAR(MAX) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM ProfileDB.dbo.user_username WHERE username like @Username)
    BEGIN
        DECLARE @InsertedIDs TABLE (ID INT);
        DECLARE @NOW DATETIME = GETDATE()
        DECLARE @Salt VARBINARY(16) = CRYPT_GEN_RANDOM(16);

        INSERT INTO ProfileDB.dbo.users (create_at, expire_at)
        OUTPUT INSERTED.id INTO @InsertedIDs
        VALUES (@NOW, DATEADD("day", 7, @NOW))

        INSERT INTO ProfileDB.dbo.user_username
        VALUES (@Username, (SELECT ID FROM @InsertedIDs))
        
        INSERT INTO ProfileDB.dbo.user_password
        VALUES ((SELECT ID FROM @InsertedIDs), HASHBYTES('SHA2_256', @Salt + CAST(@ApiPassword AS VARBINARY(MAX))), @Salt, @NOW)

        DECLARE @RawBytes VARBINARY(MAX) = 
            CRYPT_GEN_RANDOM(16) + CAST(';' + @username + ';' + CONVERT(VARCHAR(23), @NOW, 121) + ';' AS VARBINARY(MAX));
        DECLARE @AccessToken VARCHAR(MAX) = CAST('' AS XML).value('xs:base64Binary(sql:variable("@RawBytes"))', 'VARCHAR(MAX)')
        
        UPDATE ProfileDB.dbo.users SET 
            access_token = @AccessToken, 
            expire_at = DATEADD(minute, 15, @NOW) 
            WHERE user_id = (SELECT ID FROM @InsertedIDs)

        DECLARE @RawBytes2 VARBINARY(MAX) = 
            CRYPT_GEN_RANDOM(32) + CAST(';' + @username + ';' + CONVERT(VARCHAR(23), @NOW, 121) + ';' AS VARBINARY(MAX));
        DECLARE @RefreshToken VARCHAR(MAX) = CAST('' AS XML).value('xs:base64Binary(sql:variable("@RawBytes2"))', 'VARCHAR(MAX)')
 
        INSERT INTO ProfileDB.dbo.user_refreshtoken
        VALUES ((SELECT ID FROM @InsertedIDs), @RefreshToken, DATEADD(day, 7, @NOW))

        SET @OutputAccessToken = @AccessToken
        SET @OutputRefreshToken = @RefreshToken

        RETURN 0;
    END
    ELSE
        RETURN 1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_login
    @Username VARCHAR(50),
    @ApiPassword TEXT,
    @OutputAccessToken VARCHAR(MAX) OUTPUT,
    @OutputRefreshToken VARCHAR(MAX) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @user_id BIGINT

    SELECT @user_id = users.id
    FROM ProfileDB.dbo.users u
    OUTER APPLY (
        SELECT TOP 1 n.username
        FROM ProfileDB.dbo.user_username n 
        WHERE u.id = n.user_id
        ORDER BY n.create_at DESC
    ) v
    OUTER APPLY (
        SELECT TOP 1 p.saltpassword, p.salt
        FROM ProfileDB.dbo.user_password p
        WHERE u.id = p.user_id
        ORDER BY p.create_at DESC
    ) w
    WHERE v.username = @Username and w.user_password = HASHBYTES('SHA2_256', w.salt + CAST(@ApiPassword AS VARBINARY(MAX)))

    DECLARE @RawBytes VARBINARY(MAX) = 
            CRYPT_GEN_RANDOM(16) + CAST(';' + @username + ';' + CONVERT(VARCHAR(23), @NOW, 121) + ';' AS VARBINARY(MAX));
    DECLARE @AccessToken VARCHAR(MAX) = CAST('' AS XML).value('xs:base64Binary(sql:variable("@RawBytes"))', 'VARCHAR(MAX)')
    
    UPDATE ProfileDB.dbo.users SET 
        access_token = @AccessToken, 
        expire_at = DATEADD(minute, 15, @NOW) 
        WHERE user_id = (SELECT ID FROM @InsertedIDs)

    DECLARE @RawBytes2 VARBINARY(MAX) = 
        CRYPT_GEN_RANDOM(32) + CAST(';' + @username + ';' + CONVERT(VARCHAR(23), @NOW, 121) + ';' AS VARBINARY(MAX));
    DECLARE @RefreshToken VARCHAR(MAX) = CAST('' AS XML).value('xs:base64Binary(sql:variable("@RawBytes2"))', 'VARCHAR(MAX)')

    INSERT INTO ProfileDB.dbo.user_refreshtoken
    VALUES ((SELECT ID FROM @InsertedIDs), @RefreshToken, DATEADD(day, 7, @NOW))

    SET @OutputAccessToken = @AccessToken
    SET @OutputRefreshToken = @RefreshToken

    -- SELECT @OutputAccessToken = u.access_token, @OutputRefreshToken = r.refresh_token
    -- FROM ProfileDB.dbo.users u
    -- OUTER APPLY (
    --     SELECT TOP 1 n.refresh_token
    --     FROM ProfileDB.dbo.user_refreshtoken n 
    --     WHERE u.id = n.user_id
    --     ORDER BY n.expire_at DESC
    -- ) r
    -- WHERE u.id = @user_id
END;
GO