USE ProfileDB;
GO

DECLARE @Username VARCHAR(50) = 'Test2';
DECLARE @ApiPassword VARCHAR(MAX) = 'A1D324F0C0231EE21AB232FEE--';
DECLARE @OutputAccessToken VARCHAR(256);
DECLARE @OutputRefreshToken VARCHAR(256);

EXEC CW1.usp_login
    @Username = @Username,
    @ApiPassword = @ApiPassword,
    @OutputAccessToken = @OutputAccessToken OUTPUT,
    @OutputRefreshToken = @OutputRefreshToken OUTPUT;

Select id, delete_at From ProfileDB.CW1.users 
Where id = (Select user_id from ProfileDB.CW1.user_username where username like @Username);

EXEC CW1.usp_delete_me
    @AccessToken = @OutputAccessToken,
    @RefreshToken = @OutputRefreshToken,
    @OutputAccessToken = @OutputAccessToken OUTPUT,
    @OutputRefreshToken = @OutputRefreshToken OUTPUT;
    
Select id, delete_at From ProfileDB.CW1.users 
Where id = (Select user_id from ProfileDB.CW1.user_username where username like @Username);