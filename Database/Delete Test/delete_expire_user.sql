USE ProfileDB;
GO

DECLARE @Username VARCHAR(50) = 'Delete Test';
DECLARE @ApiPassword VARCHAR(MAX) = 'noPassword';
DECLARE @OutputAccessToken VARCHAR(256);
DECLARE @OutputRefreshToken VARCHAR(256);

EXEC CW1.usp_register
    @Username = @Username,
    @ApiPassword = @ApiPassword,
    @OutputAccessToken = @OutputAccessToken OUTPUT,
    @OutputRefreshToken = @OutputRefreshToken OUTPUT;

Select * from ProfileDB.CW1.users;

EXEC CW1.usp_delete_me
    @AccessToken = @OutputAccessToken,
    @RefreshToken = @OutputRefreshToken,
    @OutputAccessToken = @OutputAccessToken OUTPUT,
    @OutputRefreshToken = @OutputRefreshToken OUTPUT;

UPDATE target SET 
    target.delete_at = DATEADD("day", -31, GETDATE())
    FROM ProfileDB.CW1.users target
    OUTER APPLY (
            SELECT TOP 1 n.username
            FROM ProfileDB.CW1.user_username n 
            WHERE target.id = n.user_id
            ORDER BY n.create_at DESC
        ) u
    WHERE u.username = @Username;

EXEC CW1.usp_delete_all_expire_user    

Select * from ProfileDB.CW1.users;