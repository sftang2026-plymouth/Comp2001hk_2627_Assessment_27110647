DECLARE @OutputAccessToken VARCHAR(256);
DECLARE @OutputRefreshToken VARCHAR(256);
DECLARE @User_id BIGINT;

EXEC CW1.usp_login 
    @Username = 'Test2',
    @ApiPassword = 'A1D324F0C0231EE21AB232FEE--',
    @OutputAccessToken = @OutputAccessToken OUTPUT,
    @OutputRefreshToken = @OutputRefreshToken OUTPUT;

EXEC CW1.usp_check_token
    @AccessToken = @OutputAccessToken,
    @RefreshToken = @OutputRefreshToken,
    @User_id = @User_id Output,
    @OutputAccessToken = @OutputAccessToken OUTPUT,
    @OutputRefreshToken = @OutputRefreshToken OUTPUT;

SELECT @OutputAccessToken, @OutputRefreshToken, @User_id;