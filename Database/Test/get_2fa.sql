USE ProfileDB;
GO

DECLARE @Username VARCHAR(50) = 'Test2';
DECLARE @ApiPassword VARCHAR(MAX) = 'A1D324F0C0231EE21AB232FEE--';
DECLARE @OutputAccessToken VARCHAR(256);
DECLARE @OutputRefreshToken VARCHAR(256);

DECLARE @OutputTotpSecret VARCHAR(MAX);

EXEC CW1.usp_login
    @Username = @Username,
    @ApiPassword = @ApiPassword,
    @OutputAccessToken = @OutputAccessToken OUTPUT,
    @OutputRefreshToken = @OutputRefreshToken OUTPUT;

EXEC CW1.usp_get_my_twofa
    @AccessToken = @OutputAccessToken,
    @RefreshToken = @OutputRefreshToken,
    @TotpSecret = @OutputTotpSecret OUTPUT,
    @OutputAccessToken = @OutputAccessToken OUTPUT,
    @OutputRefreshToken = @OutputRefreshToken OUTPUT;

Select @OutputTotpSecret;