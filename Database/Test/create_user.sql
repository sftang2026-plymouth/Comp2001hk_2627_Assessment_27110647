USE ProfileDB;
GO

DECLARE @Username VARCHAR(50) = 'Test';
DECLARE @ApiPassword VARCHAR(MAX) = 'A1D324F0C0231EE21AB232FEE';
DECLARE @OutputAccessToken VARCHAR(256);
DECLARE @OutputRefreshToken VARCHAR(256);

EXEC dbo.usp_register 
    @Username = @Username,
    @ApiPassword = @ApiPassword,
    @OutputAccessToken = @OutputAccessToken OUTPUT,
    @OutputRefreshToken = @OutputRefreshToken OUTPUT;

SELECT @OutputAccessToken, @OutputRefreshToken;
