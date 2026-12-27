USE ProfileDB;
GO

CREATE OR ALTER PROCEDURE CW1.usp_register
    @Username VARCHAR(50),
    @ApiPassword VARCHAR(MAX),
    @OutputAccessToken VARCHAR(256) OUTPUT,
    @OutputRefreshToken VARCHAR(256) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM ProfileDB.CW1.user_username WHERE username like @Username)
    BEGIN
        DECLARE @InsertedIDs TABLE (ID INT);
        DECLARE @NOW DATETIME = GETDATE();
        DECLARE @Salt VARBINARY(16) = CRYPT_GEN_RANDOM(16);

        INSERT INTO ProfileDB.CW1.users (create_at, expire_at)
        OUTPUT INSERTED.id INTO @InsertedIDs
        VALUES (@NOW, DATEADD("day", 7, @NOW));

        INSERT INTO ProfileDB.CW1.user_username
        VALUES (@Username, (SELECT ID FROM @InsertedIDs), @NOW);
        
        INSERT INTO ProfileDB.CW1.user_password
        VALUES ((SELECT ID FROM @InsertedIDs), HASHBYTES('SHA2_256', @Salt + CAST(@ApiPassword AS VARBINARY(256))), @Salt, @NOW);

        DECLARE @RawBytes VARBINARY(256) = 
            CRYPT_GEN_RANDOM(16) + CAST(';' + @username + ';' + CONVERT(VARCHAR(23), @NOW, 121) + ';' AS VARBINARY(256));
        DECLARE @AccessToken VARCHAR(256) = CAST('' AS XML).value('xs:base64Binary(sql:variable("@RawBytes"))', 'VARCHAR(256)');
        
        UPDATE ProfileDB.CW1.users SET 
            access_token = @AccessToken, 
            expire_at = DATEADD(minute, 15, @NOW) 
            WHERE id = (SELECT ID FROM @InsertedIDs);

        DECLARE @RawBytes2 VARBINARY(256) = 
            CRYPT_GEN_RANDOM(32) + CAST(';' + @username + ';' + CONVERT(VARCHAR(23), @NOW, 121) + ';' AS VARBINARY(256));
        DECLARE @RefreshToken VARCHAR(256) = CAST('' AS XML).value('xs:base64Binary(sql:variable("@RawBytes2"))', 'VARCHAR(256)');
 
        INSERT INTO ProfileDB.CW1.user_refreshtoken
        VALUES ((SELECT ID FROM @InsertedIDs), @RefreshToken, DATEADD(day, 7, @NOW));

        SET @OutputAccessToken = @AccessToken;
        SET @OutputRefreshToken = @RefreshToken;

        RETURN 0;
    END
    ELSE
        THROW 50003, 'Username is used', 1;
        RETURN 1;
END;
GO

CREATE OR ALTER PROCEDURE CW1.usp_login
    @Username VARCHAR(50),
    @ApiPassword VARCHAR(MAX),
    @OutputAccessToken VARCHAR(256) OUTPUT,
    @OutputRefreshToken VARCHAR(256) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @User_id BIGINT;
    DECLARE @NOW DATETIME = GETDATE();

    SELECT @User_id = u.id
    FROM ProfileDB.CW1.users u
    OUTER APPLY (
        SELECT TOP 1 n.username
        FROM ProfileDB.CW1.user_username n 
        WHERE u.id = n.user_id
        ORDER BY n.create_at DESC
    ) v
    OUTER APPLY (
        SELECT TOP 1 p.saltpassword, p.salt
        FROM ProfileDB.CW1.user_password p
        WHERE u.id = p.user_id
        ORDER BY p.create_at DESC
    ) w
    WHERE v.username = @Username 
        and w.saltpassword = HASHBYTES('SHA2_256', w.salt + CAST(@ApiPassword AS VARBINARY(256)))
        and u.delete_at is null;

    IF @User_id IS NOT NULL 
    BEGIN
        DECLARE @RawBytes VARBINARY(256) = 
                CRYPT_GEN_RANDOM(16) + CAST(';' + @username + ';' + CONVERT(VARCHAR(23), @NOW, 121) + ';' AS VARBINARY(256));
        DECLARE @AccessToken VARCHAR(256) = CAST('' AS XML).value('xs:base64Binary(sql:variable("@RawBytes"))', 'VARCHAR(256)');
        
        UPDATE ProfileDB.CW1.users SET 
            access_token = @AccessToken, 
            expire_at = DATEADD(minute, 15, @NOW) 
            WHERE id = @User_id;

        DECLARE @RawBytes2 VARBINARY(256) = 
            CRYPT_GEN_RANDOM(32) + CAST(';' + @username + ';' + CONVERT(VARCHAR(23), @NOW, 121) + ';' AS VARBINARY(256));
        DECLARE @RefreshToken VARCHAR(256) = CAST('' AS XML).value('xs:base64Binary(sql:variable("@RawBytes2"))', 'VARCHAR(256)');

        INSERT INTO ProfileDB.CW1.user_refreshtoken
        VALUES (@User_id, @RefreshToken, DATEADD(day, 7, @NOW));

        SET @OutputAccessToken = @AccessToken;
        SET @OutputRefreshToken = @RefreshToken;

        RETURN 0;
    END;
    ELSE
        THROW 50001, 'Username or Password incorrect.', 1;
        RETURN 1;
END;
GO

CREATE OR ALTER PROCEDURE CW1.usp_check_token
    @AccessToken VARCHAR(MAX),
    @RefreshToken VARCHAR(MAX),
    @User_id BIGINT OUTPUT,
    @OutputAccessToken VARCHAR(MAX) OUTPUT,
    @OutputRefreshToken VARCHAR(MAX) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @NOW DATETIME = GETDATE();

    IF EXISTS (
        SELECT 1
        FROM ProfileDB.CW1.users u
        OUTER APPLY (
            SELECT TOP 1 n.refresh_token, n.expire_at
            FROM ProfileDB.CW1.user_refreshtoken n 
            WHERE u.id = n.user_id and u.delete_at is null
            ORDER BY n.expire_at DESC
        ) r
        WHERE u.access_token like @AccessToken and r.refresh_token like @RefreshToken
            and r.expire_at >= @NOW
    )
    BEGIN
        IF NOT EXISTS (
            SELECT 1
            FROM ProfileDB.CW1.users u
            WHERE u.access_token like @AccessToken and u.expire_at >= @NOW
        )
        BEGIN
            DECLARE @Username VARCHAR(50);

            SELECT @User_id = u.id, @Username = v.username
            FROM ProfileDB.CW1.users u
            OUTER APPLY (
                SELECT TOP 1 n.username
                FROM ProfileDB.CW1.user_username n 
                WHERE u.id = n.user_id
                ORDER BY n.create_at DESC
            ) v
            WHERE u.access_token like @AccessToken;

            DECLARE @RawBytes VARBINARY(256) = 
                    CRYPT_GEN_RANDOM(16) + CAST(';' + @Username + ';' + CONVERT(VARCHAR(23), @NOW, 121) + ';' AS VARBINARY(256));
            DECLARE @NewAccessToken VARCHAR(256) = CAST('' AS XML).value('xs:base64Binary(sql:variable("@RawBytes"))', 'VARCHAR(256)');
            
            UPDATE ProfileDB.CW1.users SET 
                access_token = @AccessToken, 
                expire_at = DATEADD(minute, 15, @NOW) 
                WHERE id = @User_id;

            DECLARE @RawBytes2 VARBINARY(256) = 
                CRYPT_GEN_RANDOM(32) + CAST(';' + @Username + ';' + CONVERT(VARCHAR(23), @NOW, 121) + ';' AS VARBINARY(256));
            DECLARE @NewRefreshToken VARCHAR(256) = CAST('' AS XML).value('xs:base64Binary(sql:variable("@RawBytes2"))', 'VARCHAR(256)');

            INSERT INTO ProfileDB.CW1.user_refreshtoken
            VALUES (@User_id, @RefreshToken, DATEADD(day, 7, @NOW));          

            SET @OutputAccessToken = @NewAccessToken;
            SET @OutputRefreshToken = @NewRefreshToken;

            RETURN 0;
        END;
        ELSE

            SELECT @User_id = u.id
            FROM ProfileDB.CW1.users u
            WHERE u.access_token like @AccessToken;

            SET @OutputAccessToken = @AccessToken;
            SET @OutputRefreshToken = @RefreshToken;

            RETURN 0;
    END;
    ELSE
        THROW 50002, 'Token expire, please login again.', 1;
        RETURN 1;
END;
GO

CREATE OR ALTER PROCEDURE CW1.usp_set_twofa
    @AccessToken VARCHAR(MAX),
    @RefreshToken VARCHAR(MAX),
    @TotpSecret TEXT,
    @RecoveryCode TEXT,
    @OutputAccessToken VARCHAR(MAX) OUTPUT,
    @OutputRefreshToken VARCHAR(MAX) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @User_id BIGINT;
    EXEC CW1.usp_check_token
        @AccessToken = @AccessToken,
        @RefreshToken = @RefreshToken,
        @User_id = @User_id OUTPUT,
        @OutputAccessToken = @OutputAccessToken OUTPUT,
        @OutputRefreshToken = @OutputRefreshToken OUTPUT;

    IF @User_id IS NOT NULL
    BEGIN
        UPDATE ProfileDB.CW1.users SET 
            twofa_totp_secret = @TotpSecret, 
            twofa_recovery_codes = @RecoveryCode
            WHERE id = @User_id;

        RETURN 0;
    END;
    ELSE
        RETURN 1;
END;
GO


CREATE OR ALTER PROCEDURE CW1.usp_get_my_twofa
    @AccessToken VARCHAR(MAX),
    @RefreshToken VARCHAR(MAX),
    @TotpSecret TEXT OUTPUT,
    @OutputAccessToken VARCHAR(MAX) OUTPUT,
    @OutputRefreshToken VARCHAR(MAX) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @User_id BIGINT;
    EXEC CW1.usp_check_token
        @AccessToken = @AccessToken,
        @RefreshToken = @RefreshToken,
        @User_id = @User_id OUTPUT,
        @OutputAccessToken = @OutputAccessToken OUTPUT,
        @OutputRefreshToken = @OutputRefreshToken OUTPUT;

    IF @User_id IS NOT NULL
    BEGIN
        SELECT @TotpSecret = u.twofa_totp_secret
        FROM ProfileDB.CW1.users u
        WHERE u.id = @User_id;

        RETURN 0;
    END;
    ELSE
        RETURN 1;
END;
GO


CREATE OR ALTER PROCEDURE CW1.usp_remove_user_twofa
    @AccessToken VARCHAR(MAX),
    @RefreshToken VARCHAR(MAX),
    @Username VARCHAR(50),
    @OutputAccessToken VARCHAR(MAX) OUTPUT,
    @OutputRefreshToken VARCHAR(MAX) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @User_id BIGINT;
    DECLARE @User_role VARCHAR(10);
    EXEC CW1.usp_check_token
        @AccessToken = @AccessToken,
        @RefreshToken = @RefreshToken,
        @User_id = @User_id OUTPUT,
        @OutputAccessToken = @OutputAccessToken OUTPUT,
        @OutputRefreshToken = @OutputRefreshToken OUTPUT;

    SELECT @User_role = u.user_role
    FROM ProfileDB.CW1.users u
    WHERE u.id = @User_id

    IF @User_id IS NOT NULL AND @User_role = 'admin'
    BEGIN
        DECLARE @User_id_modify BIGINT;
        SELECT @User_id_modify = u.id
        FROM ProfileDB.CW1.users u
        OUTER APPLY (
            SELECT TOP 1 n.username
            FROM ProfileDB.CW1.user_username n 
            WHERE u.id = n.user_id
            ORDER BY n.create_at DESC
        ) v
        WHERE v.username = @Username and u.delete_at is null;

        IF @User_id_modify IS NOT NULL
        BEGIN
            UPDATE ProfileDB.CW1.users SET 
                twofa_totp_secret = null, 
                twofa_recovery_codes = null
                WHERE id = @User_id_modify;

            IF @@ROWCOUNT = 1
            BEGIN
                RETURN 0;
            END;
            ELSE
                RETURN 1;
        END;
        ELSE
            RETURN 1;
    END;
    ELSE
        THROW 50005, 'User role has no permission to access', 1;
        RETURN 1;
END;
GO


CREATE OR ALTER PROCEDURE CW1.usp_change_password
    @AccessToken VARCHAR(MAX),
    @RefreshToken VARCHAR(MAX),
    @ApiPassword VARCHAR(MAX),
    @OutputAccessToken VARCHAR(MAX) OUTPUT,
    @OutputRefreshToken VARCHAR(MAX) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @User_id BIGINT;
    EXEC CW1.usp_check_token
        @AccessToken = @AccessToken,
        @RefreshToken = @RefreshToken,
        @User_id = @User_id OUTPUT,
        @OutputAccessToken = @OutputAccessToken OUTPUT,
        @OutputRefreshToken = @OutputRefreshToken OUTPUT;

    IF NOT EXISTS (
        SELECT 1
        FROM user_password w
        WHERE w.user_id = @User_id 
        and w.saltpassword = HASHBYTES('SHA2_256', w.salt + CAST(@ApiPassword AS VARBINARY(256)))
    )
    BEGIN
        DECLARE @NOW DATETIME = GETDATE();
        DECLARE @Salt VARBINARY(16) = CRYPT_GEN_RANDOM(16);

        INSERT INTO ProfileDB.CW1.user_password
        VALUES (@User_id, HASHBYTES('SHA2_256', @Salt + CAST(@ApiPassword AS VARBINARY(256))), @Salt, @NOW);

        RETURN 0;
    END;
    ELSE
        SET @OutputAccessToken = NULL;
        SET @OutputRefreshToken = NULL;
        THROW 50004, 'Using previous password is not allowed', 1;
        RETURN 1;
END;
GO



CREATE OR ALTER PROCEDURE CW1.usp_update_preference
    @AccessToken VARCHAR(MAX),
    @RefreshToken VARCHAR(MAX),
    @UserPreferences CW1.PreferenceList READONLY,
    @OutputAccessToken VARCHAR(MAX) OUTPUT,
    @OutputRefreshToken VARCHAR(MAX) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @User_id BIGINT;
    EXEC CW1.usp_check_token
        @AccessToken = @AccessToken,
        @RefreshToken = @RefreshToken,
        @User_id = @User_id OUTPUT,
        @OutputAccessToken = @OutputAccessToken OUTPUT,
        @OutputRefreshToken = @OutputRefreshToken OUTPUT;

    IF @User_id IS NOT NULL
    BEGIN
        INSERT INTO ProfileDB.CW1.user_preference
        SELECT @User_id, p.preference
        FROM @UserPreferences AS p
        WHERE NOT EXISTS (
            SELECT 1
            FROM ProfileDB.CW1.user_preference AS t
            WHERE t.user_id = @User_id and t.preference = p.preference
        )

        DELETE t
        FROM ProfileDB.CW1.user_preference AS t
        WHERE NOT EXISTS (
            SELECT 1
            FROM @UserPreferences AS p
            WHERE t.user_id = @User_id and t.preference = p.preference
        ) and t.user_id = @User_id;

        RETURN 0;
    END;
    ELSE
        RETURN 1;
END;
GO

CREATE OR ALTER PROCEDURE CW1.usp_update_profile
    @AccessToken VARCHAR(MAX),
    @RefreshToken VARCHAR(MAX),
    @CountryCode VARCHAR(3),
    @LanguageCode VARCHAR(42),
    @Email VARCHAR(64),
    @ProfilePic TEXT,
    @OutputAccessToken VARCHAR(MAX) OUTPUT,
    @OutputRefreshToken VARCHAR(MAX) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @User_id BIGINT;
    EXEC CW1.usp_check_token
        @AccessToken = @AccessToken,
        @RefreshToken = @RefreshToken,
        @User_id = @User_id OUTPUT,
        @OutputAccessToken = @OutputAccessToken OUTPUT,
        @OutputRefreshToken = @OutputRefreshToken OUTPUT;

    IF @User_id IS NOT NULL
    BEGIN
        UPDATE ProfileDB.CW1.users SET 
            country_code = @CountryCode,
            language_code = @LanguageCode,
            email = @Email,
            profile_pic = @ProfilePic
            WHERE id = @User_id;

        RETURN 0;
    END;
    ELSE
        RETURN 1;
END;
GO


CREATE OR ALTER PROCEDURE CW1.usp_delete_me
    @AccessToken VARCHAR(MAX),
    @RefreshToken VARCHAR(MAX),
    @OutputAccessToken VARCHAR(MAX) OUTPUT,
    @OutputRefreshToken VARCHAR(MAX) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @User_id BIGINT;
    EXEC CW1.usp_check_token
        @AccessToken = @AccessToken,
        @RefreshToken = @RefreshToken,
        @User_id = @User_id OUTPUT,
        @OutputAccessToken = @OutputAccessToken OUTPUT,
        @OutputRefreshToken = @OutputRefreshToken OUTPUT;

    IF @User_id IS NOT NULL
    BEGIN
        DECLARE @NOW DATETIME = GETDATE();
        UPDATE ProfileDB.CW1.users SET 
            delete_at = @NOW
            WHERE id = @User_id;

        IF @@ROWCOUNT = 1
        BEGIN
            SET @OutputAccessToken = NULL;
            SET @OutputRefreshToken = NULL;
            RETURN 0;
        END;
        ELSE
            RETURN 1;
    END;
    ELSE
        RETURN 1;
END;
GO


CREATE OR ALTER PROCEDURE CW1.usp_delete_user
    @AccessToken VARCHAR(MAX),
    @RefreshToken VARCHAR(MAX),
    @Username VARCHAR(50),
    @OutputAccessToken VARCHAR(MAX) OUTPUT,
    @OutputRefreshToken VARCHAR(MAX) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @User_id BIGINT;
    DECLARE @User_role VARCHAR(10);
    EXEC CW1.usp_check_token
        @AccessToken = @AccessToken,
        @RefreshToken = @RefreshToken,
        @User_id = @User_id OUTPUT,
        @OutputAccessToken = @OutputAccessToken OUTPUT,
        @OutputRefreshToken = @OutputRefreshToken OUTPUT;

    SELECT @User_role = u.user_role
    FROM ProfileDB.CW1.users u
    WHERE u.id = @User_id

    IF @User_id IS NOT NULL AND @User_role = 'admin'
    BEGIN
        DECLARE @User_id_delete BIGINT;
        SELECT @User_id_delete = u.id
        FROM ProfileDB.CW1.users u
        OUTER APPLY (
            SELECT TOP 1 n.username
            FROM ProfileDB.CW1.user_username n 
            WHERE u.id = n.user_id
            ORDER BY n.create_at DESC
        ) v
        WHERE v.username = @Username and u.delete_at is null;

        IF @User_id_delete IS NOT NULL
        BEGIN
            DECLARE @NOW DATETIME = GETDATE();
            UPDATE ProfileDB.CW1.users SET 
                delete_at = @NOW
                WHERE id = @User_id_delete;

            IF @@ROWCOUNT = 1
            BEGIN
                RETURN 0;
            END;
            ELSE
                RETURN 1;
        END;
        ELSE
            RETURN 1;
    END;
    ELSE
        THROW 50005, 'User role has no permission to access', 1;
        RETURN 1;
END;
GO


CREATE OR ALTER PROCEDURE CW1.usp_undo_delete_user
    @AccessToken VARCHAR(MAX),
    @RefreshToken VARCHAR(MAX),
    @Username VARCHAR(50),
    @OutputAccessToken VARCHAR(MAX) OUTPUT,
    @OutputRefreshToken VARCHAR(MAX) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @User_id BIGINT;
    DECLARE @User_role VARCHAR(10);
    EXEC CW1.usp_check_token
        @AccessToken = @AccessToken,
        @RefreshToken = @RefreshToken,
        @User_id = @User_id OUTPUT,
        @OutputAccessToken = @OutputAccessToken OUTPUT,
        @OutputRefreshToken = @OutputRefreshToken OUTPUT;

    SELECT @User_role = u.user_role
    FROM ProfileDB.CW1.users u
    WHERE u.id = @User_id

    IF @User_id IS NOT NULL AND @User_role = 'admin'
    BEGIN
        DECLARE @User_id_modify BIGINT;
        SELECT @User_id_modify = u.id
        FROM ProfileDB.CW1.users u
        OUTER APPLY (
            SELECT TOP 1 n.username
            FROM ProfileDB.CW1.user_username n 
            WHERE u.id = n.user_id
            ORDER BY n.create_at DESC
        ) v
        WHERE v.username = @Username and u.delete_at is not null;

        IF @User_id_modify IS NOT NULL
        BEGIN
            DECLARE @NOW DATETIME = GETDATE();
            UPDATE ProfileDB.CW1.users SET 
                delete_at = null
                WHERE id = @User_id_modify;

            IF @@ROWCOUNT = 1
            BEGIN
                RETURN 0;
            END;
            ELSE
                RETURN 1;
        END;
        ELSE
            RETURN 1;
    END;
    ELSE
        THROW 50005, 'User role has no permission to access', 1;
        RETURN 1;
END;
GO

CREATE OR ALTER PROCEDURE CW1.usp_delete_all_expire_user
AS
BEGIN
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRANSACTION

        DECLARE @NOW DATETIME = GETDATE();

        Update target
            SET user_id = null
            FROM ProfileDB.CW1.user_username target
            left join ProfileDB.CW1.users u ON target.user_id = u.id
            WHERE u.delete_at is not null and DATEADD("day", 30, u.delete_at) <= @NOW

        Delete target
            FROM ProfileDB.CW1.user_password target
            left join ProfileDB.CW1.users u ON target.user_id = u.id
            WHERE u.delete_at is not null and DATEADD("day", 30, u.delete_at) <= @NOW

        Delete target
            FROM ProfileDB.CW1.user_password target
            left join ProfileDB.CW1.users u ON target.user_id = u.id
            WHERE u.delete_at is not null and DATEADD("day", 30, u.delete_at) <= @NOW

        Delete target
            FROM ProfileDB.CW1.user_preference target
            left join ProfileDB.CW1.users u ON target.user_id = u.id
            WHERE u.delete_at is not null and DATEADD("day", 30, u.delete_at) <= @NOW

        Delete target
            FROM ProfileDB.CW1.user_refreshtoken target
            left join ProfileDB.CW1.users u ON target.user_id = u.id
            WHERE u.delete_at is not null and DATEADD("day", 30, u.delete_at) <= @NOW

        Delete target
            FROM ProfileDB.CW1.user_audit_log target
            left join ProfileDB.CW1.users u ON target.user_id = u.id
            WHERE u.delete_at is not null and DATEADD("day", 30, u.delete_at) <= @NOW

         Delete target
            FROM ProfileDB.CW1.user_register_log target
            left join ProfileDB.CW1.users u ON target.user_id = u.id
            WHERE u.delete_at is not null and DATEADD("day", 30, u.delete_at) <= @NOW       

        DELETE u FROM ProfileDB.CW1.users u
        WHERE u.delete_at is not null and DATEADD("day", 30, u.delete_at) <= @NOW

        COMMIT TRANSACTION
    END TRY
    BEGIN CATCH 
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW;
    END CATCH;
END;
GO


CREATE OR ALTER PROCEDURE CW1.usp_update_username
    @AccessToken VARCHAR(MAX),
    @RefreshToken VARCHAR(MAX),
    @Username VARCHAR(50) OUTPUT,
    @OutputAccessToken VARCHAR(MAX) OUTPUT,
    @OutputRefreshToken VARCHAR(MAX) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @User_id BIGINT;
    EXEC CW1.usp_check_token
        @AccessToken = @AccessToken,
        @RefreshToken = @RefreshToken,
        @User_id = @User_id OUTPUT,
        @OutputAccessToken = @OutputAccessToken OUTPUT,
        @OutputRefreshToken = @OutputRefreshToken OUTPUT;

    IF EXISTS (SELECT 1 FROM ProfileDB.CW1.user_username WHERE username like @Username)
        THROW 50003, 'Username is used', 1;
        
    DECLARE @NOW DATETIME = GETDATE();
    IF NOT EXISTS (SELECT 1 FROM (SELECT TOP 1 n.username, n.create_at
            FROM ProfileDB.CW1.user_username n 
            WHERE n.user_id = @User_id
            ORDER BY n.create_at DESC) v
        WHERE DATEADD("day", 1, v.create_at) <= @NOW )
        THROW 50006, 'Cannot change Username too soon', 1;

    INSERT INTO ProfileDB.CW1.user_username
    VALUES (@Username, @User_id, @NOW);

    RETURN 0;
END;
GO

CREATE OR ALTER PROCEDURE CW1.usp_get_me
    @AccessToken VARCHAR(MAX),
    @RefreshToken VARCHAR(MAX),
    @OutputAccessToken VARCHAR(MAX) OUTPUT,
    @OutputRefreshToken VARCHAR(MAX) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @User_id BIGINT;
    EXEC CW1.usp_check_token
        @AccessToken = @AccessToken,
        @RefreshToken = @RefreshToken,
        @User_id = @User_id OUTPUT,
        @OutputAccessToken = @OutputAccessToken OUTPUT,
        @OutputRefreshToken = @OutputRefreshToken OUTPUT;

    IF @User_id IS NOT NULL
    BEGIN
        SELECT v.username, u.country_code, u.language_code, u.email, u.profile_pic, u.user_role
        FROM ProfileDB.CW1.users u
        OUTER APPLY (
            SELECT TOP 1 n.username
            FROM ProfileDB.CW1.user_username n 
            WHERE u.id = n.user_id
            ORDER BY n.create_at DESC
        ) v
        WHERE u.id = @User_id and u.delete_at is null;
    
        RETURN 0;
    END;
    ELSE
        RETURN 1;
END;
GO

CREATE OR ALTER PROCEDURE CW1.usp_get_user
    @AccessToken VARCHAR(MAX),
    @RefreshToken VARCHAR(MAX),
    @Username VARCHAR(50),
    @OutputAccessToken VARCHAR(MAX) OUTPUT,
    @OutputRefreshToken VARCHAR(MAX) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @User_id BIGINT;
    EXEC CW1.usp_check_token
        @AccessToken = @AccessToken,
        @RefreshToken = @RefreshToken,
        @User_id = @User_id OUTPUT,
        @OutputAccessToken = @OutputAccessToken OUTPUT,
        @OutputRefreshToken = @OutputRefreshToken OUTPUT;

    IF @User_id IS NOT NULL
    BEGIN
        SELECT v.username, u.country_code, u.language_code, u.email, u.profile_pic, u.user_role
        FROM ProfileDB.CW1.users u
        OUTER APPLY (
            SELECT TOP 1 n.username
            FROM ProfileDB.CW1.user_username n 
            WHERE u.id = n.user_id
            ORDER BY n.create_at DESC
        ) v
        WHERE v.username = @Username and u.delete_at is null;
    
        RETURN 0;
    END;
    ELSE
        RETURN 1;
END;
GO



CREATE OR ALTER PROCEDURE CW1.usp_get_all_users
    @AccessToken VARCHAR(MAX),
    @RefreshToken VARCHAR(MAX),
    @OutputAccessToken VARCHAR(MAX) OUTPUT,
    @OutputRefreshToken VARCHAR(MAX) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @User_id BIGINT;
    DECLARE @User_role VARCHAR(10);
    EXEC CW1.usp_check_token
        @AccessToken = @AccessToken,
        @RefreshToken = @RefreshToken,
        @User_id = @User_id OUTPUT,
        @OutputAccessToken = @OutputAccessToken OUTPUT,
        @OutputRefreshToken = @OutputRefreshToken OUTPUT;

    SELECT @User_role = u.user_role
    FROM ProfileDB.CW1.users u
    WHERE u.id = @User_id

    IF @User_id IS NOT NULL AND @User_role = 'admin'
    BEGIN
        SELECT * FROM ProfileDB.CW1.vw_active_users;
    
        RETURN 0;
    END;
    ELSE
        THROW 50005, 'User role has no permission to access', 1;
        RETURN 1;
END;
GO

CREATE OR ALTER PROCEDURE CW1.usp_get_my_stat
    @AccessToken VARCHAR(MAX),
    @RefreshToken VARCHAR(MAX),
    @OutputAccessToken VARCHAR(MAX) OUTPUT,
    @OutputRefreshToken VARCHAR(MAX) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @User_id BIGINT;
    EXEC CW1.usp_check_token
        @AccessToken = @AccessToken,
        @RefreshToken = @RefreshToken,
        @User_id = @User_id OUTPUT,
        @OutputAccessToken = @OutputAccessToken OUTPUT,
        @OutputRefreshToken = @OutputRefreshToken OUTPUT;

    IF @User_id IS NOT NULL
    BEGIN
        SELECT a.total_distance, a.total_activity_count, a.total_activity_time, 
            a.total_trail_count, a.total_site_visit_count
        FROM ActivityDB.CW1.vw_get_stat a
        WHERE a.user_id = @User_id
    
        RETURN 0;
    END;
    ELSE
        RETURN 1;
END;
GO

CREATE OR ALTER PROCEDURE CW1.usp_get_my_saved_trail
    @AccessToken VARCHAR(MAX),
    @RefreshToken VARCHAR(MAX),
    @OutputAccessToken VARCHAR(MAX) OUTPUT,
    @OutputRefreshToken VARCHAR(MAX) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @User_id BIGINT;
    EXEC CW1.usp_check_token
        @AccessToken = @AccessToken,
        @RefreshToken = @RefreshToken,
        @User_id = @User_id OUTPUT,
        @OutputAccessToken = @OutputAccessToken OUTPUT,
        @OutputRefreshToken = @OutputRefreshToken OUTPUT;

    IF @User_id IS NOT NULL
    BEGIN
        SELECT b.name, b.lat_lng_z, b.description, b.difficulty, b.type, b.thumbnail
        FROM TrailDB.CW1.vw_bookmarks b
        WHERE b.user_id = @User_id
    
        RETURN 0;
    END;
    ELSE
        RETURN 1;
END;
GO

CREATE OR ALTER VIEW CW1.vw_active_users AS
SELECT v.username, u.country_code, u.language_code, u.email, u.profile_pic, u.user_role
FROM ProfileDB.CW1.users u
OUTER APPLY (
    SELECT TOP 1 n.username
    FROM ProfileDB.CW1.user_username n 
    WHERE u.id = n.user_id
    ORDER BY n.create_at DESC
) v
WHERE u.delete_at is null;
GO

CREATE OR ALTER VIEW CW1.vw_users AS
SELECT u.id, v.username, u.country_code, u.language_code, u.email, u.profile_pic, u.user_role
FROM ProfileDB.CW1.users u
OUTER APPLY (
    SELECT TOP 1 n.username
    FROM ProfileDB.CW1.user_username n 
    WHERE u.id = n.user_id
    ORDER BY n.create_at DESC
) v
WHERE u.delete_at is null;
GO

CREATE OR ALTER VIEW CW1.vw_user_preferences AS
select user_id,
    case when new_preference like '% walk %' then 1 else 0 end as walk,
    case when new_preference like '% jog %' then 1 else 0 end as jog,
    case when new_preference like '% run %' then 1 else 0 end as run,
    case when new_preference like '% hike %' then 1 else 0 end as hike,
    case when new_preference like '% drive %' then 1 else 0 end as drive,
    case when new_preference like '% swim %' then 1 else 0 end as swim,
    case when new_preference like '% dive %' then 1 else 0 end as dive,
    case when new_preference like '% solo %' then 1 else 0 end as solo,
    case when new_preference like '% pet %' then 1 else 0 end as pet,
    case when new_preference like '% couple %' then 1 else 0 end as couple,
    case when new_preference like '% clan %' then 1 else 0 end as clan,
    case when new_preference like '% street %' then 1 else 0 end as street,
    case when new_preference like '% park %' then 1 else 0 end as park,
    case when new_preference like '% heritage %' then 1 else 0 end as heritage,
    case when new_preference like '% hill %' then 1 else 0 end as hill,
    case when new_preference like '% forest %' then 1 else 0 end as forest,
    case when new_preference like '% beach %' then 1 else 0 end as beach
from (
    select user_id, string_agg(' ' + preference + ' ', '|') as new_preference
    from ProfileDB.CW1.user_preference
    group by user_id
) as p
GO

CREATE OR ALTER TRIGGER CW1.trg_register_log
ON ProfileDB.CW1.user_username
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM inserted) RETURN;

    INSERT INTO ProfileDB.CW1.user_register_log (
        user_id, new_username, register_at
    )
    SELECT i.user_id, i.username, GETDATE()
    FROM inserted i
    OUTER APPLY
    (
        SELECT COUNT(username) as username_count, user_id
        FROM ProfileDB.CW1.user_username
        GROUP BY user_id
    ) u
    WHERE u.username_count = 1 and i.user_id = u.user_id;
END;
GO

CREATE OR ALTER TRIGGER CW1.trg_user_log
ON ProfileDB.CW1.users
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM inserted) RETURN;

    INSERT INTO ProfileDB.CW1.user_audit_log (
        user_id, old_user_role, new_user_role, update_by, update_at
    )
    SELECT i.id, d.user_role, i.user_role, SUSER_SNAME(), GETDATE()
    FROM inserted i
    INNER JOIN deleted d ON i.id = d.id
    WHERE ISNULL(i.user_role, '') <> ISNULL(d.user_role, '');
END;
GO