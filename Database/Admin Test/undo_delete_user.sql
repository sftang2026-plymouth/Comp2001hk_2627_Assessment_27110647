USE ProfileDB;
GO

DECLARE @Username VARCHAR(50) = 'Admin Test';
DECLARE @ApiPassword VARCHAR(MAX) = '0C02324F1A1EE232DEF1AB23E';
DECLARE @OutputAccessToken VARCHAR(256);
DECLARE @OutputRefreshToken VARCHAR(256);

DECLARE @TargetUsername VARCHAR(50) = 'Test2';

EXEC CW1.usp_login 
    @Username = @Username,
    @ApiPassword = @ApiPassword,
    @OutputAccessToken = @OutputAccessToken OUTPUT,
    @OutputRefreshToken = @OutputRefreshToken OUTPUT;

EXEC CW1.usp_undo_delete_user
    @AccessToken = @OutputAccessToken,
    @RefreshToken = @OutputRefreshToken,
    @Username = @TargetUsername,
    @OutputAccessToken = @OutputAccessToken OUTPUT,
    @OutputRefreshToken = @OutputRefreshToken OUTPUT;
