USE ProfileDB;
GO

DECLARE @Username VARCHAR(50) = 'Admin Test';
DECLARE @ApiPassword VARCHAR(MAX) = '0C02324F1A1EE232DEF1AB23E';
DECLARE @OutputAccessToken VARCHAR(256);
DECLARE @OutputRefreshToken VARCHAR(256);

EXEC CW1.usp_login
    @Username = @Username,
    @ApiPassword = @ApiPassword,
    @OutputAccessToken = @OutputAccessToken OUTPUT,
    @OutputRefreshToken = @OutputRefreshToken OUTPUT;

EXEC CW1.usp_get_all_users
    @OutputAccessToken,
    @OutputRefreshToken,
    @OutputAccessToken = @OutputAccessToken OUTPUT,
    @OutputRefreshToken = @OutputRefreshToken OUTPUT;