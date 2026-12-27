Select * from ProfileDB.CW1.user_register_log;

DECLARE @Username VARCHAR(50) = 'Register Test';
DECLARE @ApiPassword VARCHAR(MAX) = 'simplepassword';
DECLARE @OutputAccessToken VARCHAR(256);
DECLARE @OutputRefreshToken VARCHAR(256);

EXEC CW1.usp_register 
    @Username = @Username,
    @ApiPassword = @ApiPassword,
    @OutputAccessToken = @OutputAccessToken OUTPUT,
    @OutputRefreshToken = @OutputRefreshToken OUTPUT;

Select * from ProfileDB.CW1.user_register_log;