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

EXEC CW1.usp_get_me
    @AccessToken = @OutputAccessToken,
    @RefreshToken = @OutputRefreshToken,
    @OutputAccessToken = @OutputAccessToken OUTPUT,
    @OutputRefreshToken = @OutputRefreshToken OUTPUT;

EXEC CW1.usp_update_profile
    @AccessToken = @OutputAccessToken,
    @RefreshToken = @OutputRefreshToken,
    @CountryCode = "GBR",
    @LanguageCode = "en-GB",
    @Email = "test@student.plymouth.ac.uk",
    @ProfilePic = "https://picsum.photos/200",
    @OutputAccessToken = @OutputAccessToken OUTPUT,
    @OutputRefreshToken = @OutputRefreshToken OUTPUT;

EXEC CW1.usp_get_me
    @AccessToken = @OutputAccessToken,
    @RefreshToken = @OutputRefreshToken,
    @OutputAccessToken = @OutputAccessToken OUTPUT,
    @OutputRefreshToken = @OutputRefreshToken OUTPUT;