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

DECLARE @MyPreferences AS CW1.PreferenceList;

INSERT INTO @MyPreferences
VALUES ('swim'), ('couple'), ('hill');

Select * from ProfileDB.CW1.user_preference 
Where user_id = (Select user_id from ProfileDB.CW1.user_username where username like @Username);

EXEC CW1.usp_update_preference
    @OutputAccessToken,
    @OutputRefreshToken,
    @MyPreferences,
    @OutputAccessToken = @OutputAccessToken OUTPUT,
    @OutputRefreshToken = @OutputRefreshToken OUTPUT;

Select * from ProfileDB.CW1.user_preference 
Where user_id = (Select user_id from ProfileDB.CW1.user_username where username like @Username);
