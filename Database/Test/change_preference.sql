USE ProfileDB;
GO

DECLARE @Username VARCHAR(50) = 'Test';
DECLARE @ApiPassword VARCHAR(MAX) = 'A1D324F0C0231EE21AB232FEE--';
DECLARE @OutputAccessToken VARCHAR(256);
DECLARE @OutputRefreshToken VARCHAR(256);

EXEC dbo.usp_login
    @Username = @Username,
    @ApiPassword = @ApiPassword,
    @OutputAccessToken = @OutputAccessToken OUTPUT,
    @OutputRefreshToken = @OutputRefreshToken OUTPUT;

SELECT @OutputAccessToken, @OutputRefreshToken;

DECLARE @MyPreferences AS dbo.PreferenceList;

INSERT INTO @MyPreferences
VALUES ('run'), ('solo'), ('hill'), ('street');

EXEC dbo.usp_update_preference
    @OutputAccessToken,
    @OutputRefreshToken,
    @MyPreferences,
    @OutputAccessToken = @OutputAccessToken OUTPUT,
    @OutputRefreshToken = @OutputRefreshToken OUTPUT;


