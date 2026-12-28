USE ProfileDB;
GO

DECLARE @Username VARCHAR(50) = 'Test';
DECLARE @ApiPassword VARCHAR(MAX) = 'A1D324F0C0231EE21AB232FEE';
DECLARE @UpdateUsername VARCHAR(MAX) = 'Test2';
DECLARE @OutputAccessToken VARCHAR(256);
DECLARE @OutputRefreshToken VARCHAR(256);

EXEC CW1.usp_login
    @Username = @Username,
    @ApiPassword = @ApiPassword,
    @OutputAccessToken = @OutputAccessToken OUTPUT,
    @OutputRefreshToken = @OutputRefreshToken OUTPUT;
    
UPDATE target SET 
    target.create_at = DATEADD("day", -2, GETDATE())
    FROM ProfileDB.CW1.user_username target
    WHERE target.username = @Username;

SELECT * from ProfileDB.CW1.user_username
Where user_id = (Select user_id from ProfileDB.CW1.user_username where username like @Username);

EXEC CW1.usp_update_username
    @OutputAccessToken,
    @OutputRefreshToken,
    @UpdateUsername,
    @OutputAccessToken = @OutputAccessToken OUTPUT,
    @OutputRefreshToken = @OutputRefreshToken OUTPUT;

SELECT * from ProfileDB.CW1.user_username
Where user_id = (Select user_id from ProfileDB.CW1.user_username where username like @Username);